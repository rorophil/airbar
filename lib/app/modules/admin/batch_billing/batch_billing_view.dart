import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/values/app_colors.dart';
import '../../../utils/product_stock.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';
import 'batch_billing_controller.dart';

class BatchBillingView extends GetView<BatchBillingController> {
  BatchBillingView({super.key}) {
    Trace.create('BatchBillingView');
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('BatchBillingView', 'build');
    return Scaffold(
      appBar: AppBar(title: const Text('Facturation par lot')),
      body: Obx(() {
        if (controller.loading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.error.value.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(controller.error.value),
                TextButton(
                  onPressed: controller.load,
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.pending.value != null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Une demande précédente attend une reprise. Aucun nouveau lot ne peut être envoyé avant sa résolution.',
                        style: TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  if (controller.result.isNotEmpty) ...[
                    const Text(
                      'Facturation enregistrée',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ...controller.result.map(
                      (sale) => Text(
                        '${_userName(sale.userId)} : ${sale.totalAmount.toStringAsFixed(2)} €'
                        ' — solde ${sale.balanceAfter?.toStringAsFixed(2) ?? '—'} €',
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  const Text(
                    'Cochez tous les membres à facturer, puis choisissez les produits. Après confirmation, réinitialisez le lot pour modifier les membres.',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 700) {
                        return Column(
                          children: [
                            _members(),
                            const SizedBox(height: 16),
                            _products(),
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _members()),
                          const SizedBox(width: 16),
                          Expanded(child: _products()),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  _summary(),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed:
                        controller.pending.value == null &&
                            !controller.processing.value &&
                            (controller.selected.isNotEmpty ||
                                controller.selections.isNotEmpty ||
                                controller.membersLocked.value)
                        ? controller.resetSelections
                        : null,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Réinitialiser les sélections'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: controller.processing.value
                        ? null
                        : () => controller.confirm(),
                    icon: controller.processing.value
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.receipt_long),
                    label: Text(
                      controller.pending.value == null
                          ? 'Vérifier et facturer'
                          : 'Reprendre la demande',
                    ),
                  ),
                  if (controller.pending.value != null)
                    TextButton(
                      onPressed: controller.processing.value
                          ? null
                          : () => controller.confirm(cancelPending: true),
                      child: const Text('Annuler la demande en attente'),
                    ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  String _userName(int? id) {
    Trace.call('BatchBillingView', '_userName');
    final users = controller.users.where((user) => user.id == id);
    if (users.isEmpty) return 'Membre #$id';
    return '${users.first.firstName} ${users.first.lastName}';
  }

  Widget _members() {
    Trace.call('BatchBillingView', '_members');
    return Obx(() {
      final query = controller.userSearch.value.toLowerCase();
      final membersLocked =
          controller.membersLocked.value ||
          controller.pending.value != null ||
          controller.processing.value;
      final members = controller.users
          .where(
            (user) => '${user.firstName} ${user.lastName}'
                .toLowerCase()
                .contains(query),
          )
          .toList();
      return _panel(
        'Membres cochés : ${controller.selected.length}'
        '${controller.membersLocked.value ? ' (verrouillés)' : ''}',
        TextField(
          enabled: controller.pending.value == null,
          onChanged: (value) => controller.userSearch.value = value,
          decoration: const InputDecoration(
            labelText: 'Rechercher un membre',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        members.isEmpty
            ? const Center(child: Text('Aucun membre trouvé'))
            : ListView.builder(
                itemCount: members.length,
                itemBuilder: (_, index) {
                  final user = members[index];
                  return CheckboxListTile(
                    title: Text('${user.firstName} ${user.lastName}'),
                    subtitle: Text(
                      'Solde : ${user.balance.toStringAsFixed(2)} €',
                    ),
                    value: controller.selected.contains(user.id),
                    onChanged: !membersLocked
                        ? (value) =>
                              controller.toggleUser(user.id!, value ?? false)
                        : null,
                  );
                },
              ),
      );
    });
  }

  Widget _products() {
    Trace.call('BatchBillingView', '_products');
    return Obx(() {
      final query = controller.productSearch.value.toLowerCase();
      final categoryId = controller.selectedCategoryId.value;
      final editable =
          controller.pending.value == null && !controller.processing.value;
      final products = controller.products
          .where(
            (p) =>
                p.name.toLowerCase().contains(query) &&
                (categoryId == null || p.categoryId == categoryId),
          )
          .toList();
      return _panel(
        'Produits et portions',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              enabled: controller.pending.value == null,
              onChanged: (value) => controller.productSearch.value = value,
              decoration: const InputDecoration(
                labelText: 'Rechercher un produit',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _categoryChip('Tous', null, categoryId, editable),
                  ...controller.categories
                      .where((category) => category.id != null)
                      .map(
                        (category) => _categoryChip(
                          category.name,
                          category.id,
                          categoryId,
                          editable,
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
        products.isEmpty
            ? const Center(child: Text('Aucun produit trouvé'))
            : ListView(
                children: products.map((product) {
                  final portions =
                      controller.portions[product.id] ?? <ProductPortion>[];
                  if (!product.isBulkProduct) {
                    return ListTile(
                      title: Text(product.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${product.price.toStringAsFixed(2)} €'),
                          if (product.trackStock) _stockInfo(product),
                        ],
                      ),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: editable
                          ? () => controller.add(product, null)
                          : null,
                    );
                  }
                  return ExpansionTile(
                    title: Text(product.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          portions.isEmpty
                              ? 'Aucune portion disponible'
                              : 'Choisir une portion',
                        ),
                        if (product.trackStock) _stockInfo(product),
                      ],
                    ),
                    children: portions
                        .map(
                          (portion) => ListTile(
                            title: Text(portion.name),
                            subtitle: Text(
                              '${portion.price.toStringAsFixed(2)} €',
                            ),
                            trailing: const Icon(Icons.add_circle_outline),
                            onTap: editable
                                ? () => controller.add(product, portion)
                                : null,
                          ),
                        )
                        .toList(),
                  );
                }).toList(),
              ),
      );
    });
  }

  Widget _categoryChip(String label, int? id, int? selectedId, bool enabled) {
    Trace.call('BatchBillingView', '_categoryChip');
    final selected = id == selectedId;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: enabled
            ? (_) => controller.selectedCategoryId.value = id
            : null,
        selectedColor: AppColors.primary,
        checkmarkColor: enabled ? AppColors.textWhite : null,
        labelStyle: TextStyle(
          color: selected && enabled
              ? AppColors.textWhite
              : AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _stockInfo(Product product) {
    Trace.call('BatchBillingView', '_stockInfo');
    final capacity = product.bulkTotalQuantity;
    final remaining = product.currentUnitRemaining;
    if (product.stockQuantity < 0 ||
        (remaining != null &&
            (!remaining.isFinite ||
                remaining < 0 ||
                (product.isBulkProduct &&
                    capacity != null &&
                    remaining > capacity))) ||
        (product.isBulkProduct &&
            (capacity == null || !capacity.isFinite || capacity <= 0))) {
      return Text(
        'Stock invalide : vérifiez la configuration du produit.',
        style: TextStyle(color: Colors.red.shade800),
      );
    }

    final available = availableProductStock(product);
    if (!available.isFinite) {
      return Text(
        'Stock invalide : vérifiez la configuration du produit.',
        style: TextStyle(color: Colors.red.shade800),
      );
    }
    final unit = product.isBulkProduct
        ? (product.bulkUnit?.isNotEmpty == true ? product.bulkUnit! : 'unités')
        : 'unités';
    final current = _formatStock(available);
    final bulkCurrent = product.isBulkProduct
        ? '\nActuellement : ${product.stockQuantity} unité(s) complète(s), '
              'unité entamée : ${_formatStock(remaining ?? 0)} / ${_formatStock(capacity!)} $unit'
        : '';
    if (controller.pending.value != null) {
      return Text(
        'Stock actuel estimé : $current $unit$bulkCurrent\n'
        'Prévision indisponible : demande en attente.',
      );
    }
    final required = controller.stockRequired(product.id!);
    final after = available - required;
    final insufficient = available < required;
    var bulkAfter = '';
    if (product.isBulkProduct && !insufficient) {
      final unopened = required <= (remaining ?? 0)
          ? 0
          : ((required - (remaining ?? 0)) / capacity!).ceil();
      final afterRemaining = (remaining ?? 0) - required + unopened * capacity!;
      bulkAfter =
          '\nPrévision : ${product.stockQuantity - unopened} unité(s) complète(s), '
          'unité entamée : ${_formatStock(afterRemaining)} / ${_formatStock(capacity)} $unit';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Stock actuel estimé : $current $unit$bulkCurrent\n'
          'Après le lot : ${_formatStock(after)} $unit$bulkAfter',
        ),
        if (insufficient)
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: Colors.red.shade800,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Stock insuffisant pour ce lot',
                  style: TextStyle(
                    color: Colors.red.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  String _formatStock(double value) {
    Trace.call('BatchBillingView', '_formatStock');
    final rounded = double.parse(value.toStringAsPrecision(12));
    final text = rounded.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  Widget _panel(String title, Widget search, Widget content) {
    Trace.call('BatchBillingView', '_panel');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            search,
            const SizedBox(height: 8),
            SizedBox(height: 300, child: content),
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    Trace.call('BatchBillingView', '_summary');
    final pending = controller.pending.value;
    if (pending != null) {
      final preview = pending['preview'];
      if (preview is! List) {
        return const Text('Détails de la demande en attente indisponibles.');
      }
      final total = preview.fold<double>(0, (sum, entry) {
        final item = Map<String, dynamic>.from(entry as Map);
        return sum +
            (item['price'] as num).toDouble() * (item['quantity'] as int);
      });
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Demande en attente',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Prix estimés lors de la préparation ; les prix définitifs peuvent différer.',
          ),
          ...preview.map((entry) {
            final item = Map<String, dynamic>.from(entry as Map);
            final price = (item['price'] as num).toDouble();
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${item['member']} — ${item['product']}'),
              subtitle: Text(
                '${item['quantity']} × ${price.toStringAsFixed(2)} €',
              ),
            );
          }),
          Text(
            'Total estimé : ${total.toStringAsFixed(2)} €',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      );
    }
    final ids = {
      ...controller.selected,
      ...controller.selections.map((line) => line.userId),
    };
    if (ids.isEmpty) return const Text('Aucun membre sélectionné.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Récapitulatif estimatif',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const Text('Les prix définitifs peuvent changer avant la validation.'),
        ...ids.map((id) {
          final lines = controller.selections
              .where((line) => line.userId == id)
              .toList();
          final matchingUsers = controller.users.where((user) => user.id == id);
          final balance = matchingUsers.isEmpty
              ? 0.0
              : matchingUsers.first.balance;
          final total = controller.userTotal(id);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Divider(),
              Text(
                '${_userName(id)} — ${total.toStringAsFixed(2)} € — solde estimé ${(balance - total).toStringAsFixed(2)} €',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: balance - total < 0
                      ? AppColors.error
                      : AppColors.textPrimary,
                ),
              ),
              if (lines.isEmpty)
                Text(
                  controller.membersLocked.value
                      ? 'Aucun article : ajoutez un produit ou réinitialisez le lot.'
                      : 'Aucun article : ajoutez un produit ou décochez ce membre.',
                ),
              ...lines.map(
                (line) => Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${line.name} — ${line.price.toStringAsFixed(2)} €',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Retirer une unité',
                      onPressed:
                          controller.pending.value == null &&
                              !controller.processing.value
                          ? () => controller.changeQuantity(line, -1)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Text('${line.quantity}'),
                    IconButton(
                      tooltip: 'Ajouter une unité',
                      onPressed:
                          controller.pending.value == null &&
                              !controller.processing.value
                          ? () => controller.changeQuantity(line, 1)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
        const Divider(),
        Text(
          'Total estimé : ${controller.selections.fold<double>(0, (total, line) => total + line.price * line.quantity).toStringAsFixed(2)} €',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
