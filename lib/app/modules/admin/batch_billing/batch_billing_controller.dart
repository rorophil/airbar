import 'dart:convert';
import 'dart:math';

import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/product_portion_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/repositories/user_repository.dart';
import '../../../services/auth_service.dart';
import '../../../services/server_config_service.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';

class BillingSelection {
  BillingSelection(this.userId, this.product, this.portion, this.quantity) {
    Trace.create('BillingSelection');
  }
  final int userId;
  final Product product;
  final ProductPortion? portion;
  final int quantity;
  double get price {
    Trace.call('BillingSelection', 'price');
    return portion?.price ?? product.price;
  }

  String get name {
    Trace.call('BillingSelection', 'name');
    return portion == null
        ? product.name
        : '${product.name} - ${portion!.name}';
  }
}

class BatchBillingController extends GetxController {
  BatchBillingController() {
    Trace.create('BatchBillingController');
  }

  static const _pendingKey = 'pending_batch_billing_v1';
  final users = <User>[].obs;
  final products = <Product>[].obs;
  final categories = <ProductCategory>[].obs;
  final selectedCategoryId = Rxn<int>();
  final portions = <int, List<ProductPortion>>{}.obs;
  final selected = <int>{}.obs;
  final selections = <BillingSelection>[].obs;
  final loading = true.obs;
  final processing = false.obs;
  final error = ''.obs;
  final pending = Rx<Map<String, dynamic>?>(null);
  final userSearch = ''.obs;
  final productSearch = ''.obs;
  final result = <Transaction>[].obs;
  final membersLocked = false.obs;
  bool _confirmingMembers = false;

  @override
  void onInit() {
    super.onInit();
    Trace.call('BatchBillingController', 'onInit');
    load();
  }

  @override
  void onClose() {
    Trace.dispose('BatchBillingController');
    super.onClose();
  }

  Future<void> load() async {
    Trace.call('BatchBillingController', 'load');
    loading.value = true;
    error.value = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_pendingKey);
      if (raw != null) {
        pending.value = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      }
      final userList = await Get.find<UserRepository>().getAllUsers();
      final productList = await Get.find<ProductRepository>().getActiveProducts(
        forceRefresh: true,
      );
      final categoryList = await Get.find<CategoryRepository>()
          .getAllCategories(forceRefresh: true);
      users.assignAll(userList.cast<User>().where((user) => user.isActive));
      products.assignAll(
        productList.cast<Product>().where(
          (product) => product.isActive && !product.isDeleted,
        ),
      );
      categories.assignAll(categoryList.cast<ProductCategory>());
      if (selectedCategoryId.value != null &&
          !categories.any(
            (category) => category.id == selectedCategoryId.value,
          )) {
        selectedCategoryId.value = null;
      }
      final allPortions = <int, List<ProductPortion>>{};
      for (final product in products.where(
        (product) => product.isBulkProduct,
      )) {
        final items = await Get.find<ProductPortionRepository>()
            .getProductPortions(product.id!);
        allPortions[product.id!] = items.cast<ProductPortion>();
      }
      portions.assignAll(allPortions);
    } catch (e) {
      error.value = 'Impossible de charger les données : $e';
    } finally {
      loading.value = false;
    }
  }

  void toggleUser(int id, bool enabled) {
    Trace.call('BatchBillingController', 'toggleUser');
    if (membersLocked.value || pending.value != null || processing.value) {
      return;
    }
    if (enabled) {
      selected.add(id);
    } else {
      selected.remove(id);
    }
  }

  Future<void> add(Product product, ProductPortion? portion) async {
    Trace.call('BatchBillingController', 'add');
    if (pending.value != null || processing.value || _confirmingMembers) return;
    if (selected.isEmpty) {
      Get.snackbar('Sélection requise', 'Cochez au moins un membre.');
      return;
    }
    if (!membersLocked.value) {
      _confirmingMembers = true;
      Get.closeAllSnackbars();
      bool? confirmed;
      try {
        confirmed = await Get.dialog<bool>(
          AlertDialog(
            title: const Text('Confirmer les membres'),
            content: Text(
              'Avez-vous sélectionné tous les membres à facturer ? '
              '${selected.length} membre(s) sélectionné(s). '
              'La liste sera verrouillée ; réinitialisez le lot pour la modifier.',
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Modifier les membres'),
              ),
              FilledButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Oui, continuer'),
              ),
            ],
          ),
        );
      } finally {
        _confirmingMembers = false;
      }
      if (confirmed != true ||
          isClosed ||
          pending.value != null ||
          processing.value ||
          selected.isEmpty) {
        return;
      }
      membersLocked.value = true;
    }
    for (final id in selected) {
      final index = selections.indexWhere(
        (line) =>
            line.userId == id &&
            line.product.id == product.id &&
            line.portion?.id == portion?.id,
      );
      if (index < 0) {
        selections.add(BillingSelection(id, product, portion, 1));
      } else {
        final line = selections[index];
        selections[index] = BillingSelection(
          id,
          product,
          portion,
          line.quantity + 1,
        );
      }
    }
  }

  Future<void> resetSelections() async {
    Trace.call('BatchBillingController', 'resetSelections');
    if (pending.value != null ||
        processing.value ||
        _confirmingMembers ||
        (selected.isEmpty && selections.isEmpty && !membersLocked.value)) {
      return;
    }
    Get.closeAllSnackbars();
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Réinitialiser les sélections'),
        content: const Text(
          'Les membres sélectionnés et tous les articles du lot seront effacés.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Réinitialiser'),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        isClosed ||
        pending.value != null ||
        processing.value) {
      return;
    }
    selected.clear();
    selections.clear();
    membersLocked.value = false;
  }

  void changeQuantity(BillingSelection line, int change) {
    Trace.call('BatchBillingController', 'changeQuantity');
    if (pending.value != null || processing.value) return;
    final index = selections.indexOf(line);
    if (index < 0) return;
    if (line.quantity + change <= 0) {
      selections.removeAt(index);
    } else {
      selections[index] = BillingSelection(
        line.userId,
        line.product,
        line.portion,
        line.quantity + change,
      );
    }
  }

  double userTotal(int userId) {
    Trace.call('BatchBillingController', 'userTotal');
    return selections
        .where((line) => line.userId == userId)
        .fold(0.0, (total, line) => total + line.price * line.quantity);
  }

  double stockRequired(int productId) {
    Trace.call('BatchBillingController', 'stockRequired');
    return selections
        .where((line) => line.product.id == productId)
        .fold(
          0.0,
          (total, line) =>
              total + line.quantity * (line.portion?.quantity ?? 1),
        );
  }

  Future<void> confirm({bool cancelPending = false}) async {
    Trace.call('BatchBillingController', 'confirm');
    if (processing.value) return;
    final current = pending.value;
    if (current == null &&
        (selected.isEmpty ||
            selections.isEmpty ||
            selected.any(
              (id) => !selections.any((line) => line.userId == id),
            ))) {
      Get.snackbar(
        'Sélection incomplète',
        'Chaque membre coché doit avoir au moins un article.',
      );
      return;
    }
    final admin = Get.find<AuthService>().currentUser.value;
    if (admin?.id == null) {
      Get.snackbar('Erreur', 'Administrateur non identifié.');
      return;
    }
    if (current != null &&
        (current['adminId'] != admin!.id ||
            current['server'] != Get.find<ServerConfigService>().serverUrl)) {
      Get.snackbar(
        'Reprise impossible',
        'Reconnectez-vous avec le même administrateur et le même serveur.',
      );
      return;
    }
    var pinValue = '';
    var showPin = false;
    Get.closeAllSnackbars();
    final confirmed = await Get.dialog<bool>(
      StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            cancelPending
                ? 'Annuler la demande en attente'
                : current == null
                ? 'Confirmer la facturation'
                : 'Reprendre la facturation',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cancelPending
                      ? 'Le serveur empêchera toute facturation ultérieure. Si le lot a déjà été facturé, son résultat sera affiché.'
                      : current == null
                      ? 'Les comptes peuvent devenir négatifs. Les prix définitifs seront ceux du serveur au moment du traitement.'
                      : 'Le résultat précédent est incertain. La même demande sera reprise sans double facturation.',
                ),
                const SizedBox(height: 16),
                const Text(
                  'Entrez votre code PIN administrateur',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Center(
                  child: SizedBox(
                    width: 220,
                    child: TextField(
                      autofocus: true,
                      obscureText: !showPin,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      textAlign: TextAlign.center,
                      maxLength: 4,
                      enableSuggestions: false,
                      autocorrect: false,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 8,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '••••',
                        prefixIcon: const Icon(Icons.pin),
                        suffixIcon: IconButton(
                          tooltip: showPin ? 'Masquer' : 'Afficher',
                          icon: Icon(
                            showPin ? Icons.visibility_off : Icons.visibility,
                          ),
                          onPressed: () => setState(() => showPin = !showPin),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (value) => setState(() => pinValue = value),
                      onSubmitted: (_) {
                        if (pinValue.length == 4) Get.back(result: true);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: pinValue.length == 4
                  ? () => Get.back(result: true)
                  : null,
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) {
      return;
    }
    processing.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final data =
          current ??
          {
            'key': List.generate(
              24,
              (_) => Random.secure()
                  .nextInt(256)
                  .toRadixString(16)
                  .padLeft(2, '0'),
            ).join(),
            'adminId': admin!.id,
            'server': Get.find<ServerConfigService>().serverUrl,
            'lines': selections
                .map(
                  (line) => BatchBillingLine(
                    userId: line.userId,
                    productId: line.product.id!,
                    productPortionId: line.portion?.id,
                    quantity: line.quantity,
                  ).toJson(),
                )
                .toList(),
            'preview': selections.map((line) {
              final member = users.firstWhere((user) => user.id == line.userId);
              return {
                'member': '${member.firstName} ${member.lastName}',
                'product': line.name,
                'quantity': line.quantity,
                'price': line.price,
              };
            }).toList(),
          };
      if (current == null) {
        if (!await prefs.setString(_pendingKey, jsonEncode(data))) {
          throw StateError(
            'Impossible d’enregistrer la demande avant son envoi.',
          );
        }
        pending.value = data;
      }
      final lines = (data['lines'] as List)
          .map(
            (line) => BatchBillingLine.fromJson(
              Map<String, dynamic>.from(line as Map),
            ),
          )
          .toList();
      final repository = Get.find<TransactionRepository>();
      final sales = cancelPending
          ? await repository.cancelBatch(
              requestKey: data['key'] as String,
              adminId: admin!.id!,
              adminPin: pinValue,
              lines: lines,
            )
          : await repository.chargeBatch(
              requestKey: data['key'] as String,
              adminId: admin!.id!,
              adminPin: pinValue,
              lines: lines,
            );
      if (!await prefs.remove(_pendingKey)) {
        throw StateError(
          'Facturation enregistrée mais suppression de la demande en attente impossible.',
        );
      }
      pending.value = null;
      result.assignAll(sales);
      if (sales.isNotEmpty) {
        selected.clear();
        selections.clear();
        membersLocked.value = false;
      } else {
        Get.snackbar('Demande annulée', 'Aucun membre n’a été facturé.');
      }
      await Get.find<AuthService>().refreshUser();
      await load();
    } on BusinessException catch (e) {
      if (current == null && pending.value != null) {
        final prefs = await SharedPreferences.getInstance();
        if (await prefs.remove(_pendingKey)) {
          pending.value = null;
        } else {
          Get.snackbar(
            'Reprise nécessaire',
            'Impossible de supprimer la demande enregistrée ; reprenez-la avant de créer un nouveau lot.',
          );
        }
      }
      Get.snackbar(
        'Facturation refusée',
        e.message,
        duration: const Duration(seconds: 8),
      );
    } catch (e) {
      if (pending.value == null) {
        Get.snackbar(
          'Envoi impossible',
          'La demande n’a pas été envoyée : $e',
          duration: const Duration(seconds: 10),
        );
      } else {
        Get.snackbar(
          'Résultat incertain',
          'Ne créez pas de nouveau lot. Reprenez la demande : $e',
          duration: const Duration(seconds: 10),
        );
      }
    } finally {
      processing.value = false;
    }
  }
}
