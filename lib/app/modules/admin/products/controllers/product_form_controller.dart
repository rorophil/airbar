import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';
import '../../../../data/repositories/product_repository.dart';
import '../../../../data/repositories/product_portion_repository.dart';
import '../../../../data/repositories/category_repository.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/values/app_strings.dart';
import 'products_controller.dart';

/// Controller du formulaire produit (Admin)
///
/// Gère la création et modification des produits du catalogue.
/// Support des produits réguliers et en vrac avec portions multiples.
///
/// Fonctionnalités principales:
/// - Création de produit: nom, description, prix, catégorie, stock
/// - Modification de produit: tous les champs modifiables
/// - Support produits réguliers: stockQuantity en unités entières
/// - Support produits en vrac: bulkUnit, bulkTotalQuantity, portions
/// - Gestion des portions: nom, quantité, prix (ex: 25cl = 0.25L, 2.50€)
/// - Option trackStock: activer/désactiver la gestion de stock
/// - Validation complète des champs et cohérence des données
///
/// Produits en vrac (isBulkProduct = true):
/// - bulkUnit: unité de mesure (ex: "litres", "kg")
/// - bulkTotalQuantity: capacité d'une unité complète (ex: 6L par fût)
/// - currentUnitRemaining: quantité restante dans l'unité entamée
/// - portions: liste des tailles de service disponibles
/// - Au moins 1 portion requise pour produits en vrac
///
/// Gestion de stock (trackStock):
/// - true (défaut): stock géré, validation lors des ventes, alertes stock faible
/// - false: stock non géré, pas de validation ni déduction
///
/// Workflow portions (produits en vrac):
/// 1. Ajout/modification de portions via dialog
/// 2. Suppression de portions existantes et recréation (update)
/// 3. Validation: au moins 1 portion requise
///
/// Note: Les portions sont créées/supprimées via ProductPortionRepository.
class ProductFormController extends GetxController {
  final ProductRepository _productRepository = Get.find();
  final ProductPortionRepository _portionRepository = Get.find();
  final CategoryRepository _categoryRepository = Get.find();

  // Form controllers
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final stockQuantityController = TextEditingController();
  final minStockAlertController = TextEditingController();
  final bulkUnitController = TextEditingController();
  final bulkTotalQuantityController = TextEditingController();
  final currentUnitRemainingController = TextEditingController();

  // Observables
  final isLoading = false.obs;
  final isEdit = false.obs;
  final categories = <ProductCategory>[].obs;
  final selectedCategory = Rxn<int>();
  final isActive = true.obs;
  final isBulkProduct = false.obs;
  final trackStock = true.obs;

  // Portions management
  final portions = <PortionData>[].obs;

  // Form key
  final formKey = GlobalKey<FormState>();

  Product? productToEdit;

  ProductFormController() {
    Trace.create('ProductFormController');
  }

  @override
  void onInit() {
    Trace.call('ProductFormController', 'onInit');
    super.onInit();
    loadCategories();

    // Check if editing
    final args = Get.arguments;
    if (args != null) {
      isEdit.value = args['isEdit'] ?? false;
      productToEdit = args['product'];

      if (productToEdit != null) {
        nameController.text = productToEdit!.name;
        descriptionController.text = productToEdit!.description ?? '';
        priceController.text = productToEdit!.price.toString();
        stockQuantityController.text = productToEdit!.stockQuantity.toString();
        minStockAlertController.text = productToEdit!.minStockAlert.toString();
        selectedCategory.value = productToEdit!.categoryId;
        isActive.value = productToEdit!.isActive;
        isBulkProduct.value = productToEdit!.isBulkProduct;
        trackStock.value = productToEdit!.trackStock;

        if (productToEdit!.isBulkProduct) {
          bulkUnitController.text = productToEdit!.bulkUnit ?? '';
          bulkTotalQuantityController.text =
              productToEdit!.bulkTotalQuantity?.toString() ?? '';
          currentUnitRemainingController.text =
              productToEdit!.currentUnitRemaining?.toString() ?? '';

          // Load portions for this product
          loadPortions();
        }
      }
    }
  }

  @override
  void onClose() {
    Trace.dispose('ProductFormController');
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockQuantityController.dispose();
    minStockAlertController.dispose();
    bulkUnitController.dispose();
    bulkTotalQuantityController.dispose();
    currentUnitRemainingController.dispose();
    super.onClose();
  }

  /// Load portions for the product
  Future<void> loadPortions() async {
    Trace.call('ProductFormController', 'loadPortions');
    if (productToEdit == null || !productToEdit!.isBulkProduct) return;

    try {
      final result = await _portionRepository.getProductPortions(
        productToEdit!.id!,
      );

      portions.value = result
          .map(
            (p) => PortionData(
              id: p.id,
              name: p.name,
              quantity: p.quantity,
              price: p.price,
            ),
          )
          .toList();
    } catch (e) {
      print('Load portions error: $e');
    }
  }

  /// Load categories
  Future<void> loadCategories() async {
    Trace.call('ProductFormController', 'loadCategories');
    try {
      final result = await _categoryRepository.getAllCategories(
        forceRefresh: true,
      );
      categories.value = List<ProductCategory>.from(result);
    } catch (e) {
      Get.snackbar(
        'Erreur',
        'Impossible de charger les catégories: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  /// Validate and submit form
  Future<void> submit() async {
    Trace.call('ProductFormController', 'submit');
    if (!formKey.currentState!.validate()) {
      return;
    }

    if (selectedCategory.value == null) {
      Get.snackbar(
        'Erreur',
        'Veuillez sélectionner une catégorie',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    // Validate bulk product fields
    if (isBulkProduct.value) {
      if (bulkUnitController.text.trim().isEmpty) {
        Get.snackbar(
          'Erreur',
          'L\'unité est requise pour un produit en vrac',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      final bulkQty = double.tryParse(bulkTotalQuantityController.text);
      if (bulkQty == null || bulkQty <= 0) {
        Get.snackbar(
          'Erreur',
          'La quantité totale doit être positive',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      if (portions.isEmpty) {
        Get.snackbar(
          'Erreur',
          'Veuillez ajouter au moins une portion pour ce produit en vrac',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
    }

    try {
      isLoading.value = true;

      // For bulk products, price is optional (defaults to 0)
      final price = priceController.text.isEmpty
          ? 0.0
          : double.parse(priceController.text);
      // Champs de stock grisés (trackStock = false) : on conserve la valeur
      // existante, ou 0 / seuil par défaut pour un nouveau produit
      final stockQuantity =
          int.tryParse(stockQuantityController.text.trim()) ??
          productToEdit?.stockQuantity ??
          0;
      final minStockAlert =
          int.tryParse(minStockAlertController.text.trim()) ??
          productToEdit?.minStockAlert ??
          AppConstants.defaultMinStockAlert;

      final bulkUnit = isBulkProduct.value
          ? bulkUnitController.text.trim()
          : null;
      final bulkTotalQuantity = isBulkProduct.value
          ? double.parse(bulkTotalQuantityController.text)
          : null;
      final currentUnitRemaining =
          isBulkProduct.value && currentUnitRemainingController.text.isNotEmpty
          ? double.parse(currentUnitRemainingController.text)
          : null;

      if (isEdit.value && productToEdit != null) {
        // Update product
        await _productRepository.updateProduct(
          productId: productToEdit!.id!,
          name: nameController.text.trim(),
          description: descriptionController.text.trim(),
          price: price,
          categoryId: selectedCategory.value!,
          minStockAlert: minStockAlert,
          stockQuantity: stockQuantity,
          isBulkProduct: isBulkProduct.value,
          bulkUnit: bulkUnit,
          bulkTotalQuantity: bulkTotalQuantity,
          currentUnitRemaining: currentUnitRemaining,
          trackStock: trackStock.value,
          expectedUpdatedAt: productToEdit!.updatedAt,
        );

        // Update portions if bulk product
        if (isBulkProduct.value) {
          await _updatePortions(productToEdit!.id!);
        }

        // updateProduct ne gère pas isActive : bascule dédiée si modifié
        if (isActive.value != productToEdit!.isActive) {
          await _productRepository.toggleActiveStatus(
            productToEdit!.id!,
            isActive.value,
          );
        }

        // Reload products list
        try {
          Get.find<ProductsController>().loadData();
        } catch (e) {
          // ProductsController might not be in memory, ignore
        }

        // Return to previous screen
        Get.back(result: true);

        // Show success message
        Get.snackbar(
          'Succès',
          AppStrings.successUpdate,
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      } else {
        // Create product
        final newProduct = await _productRepository.createProduct(
          name: nameController.text.trim(),
          description: descriptionController.text.trim(),
          price: price,
          categoryId: selectedCategory.value!,
          stockQuantity: stockQuantity,
          minStockAlert: minStockAlert,
          isBulkProduct: isBulkProduct.value,
          bulkUnit: bulkUnit,
          bulkTotalQuantity: bulkTotalQuantity,
          currentUnitRemaining: currentUnitRemaining,
          trackStock: trackStock.value,
        );

        // Create portions if bulk product
        if (isBulkProduct.value && newProduct.id != null) {
          await _createPortions(newProduct.id!);
        }

        // createProduct crée toujours un produit actif : désactivation si demandé
        if (!isActive.value && newProduct.id != null) {
          await _productRepository.toggleActiveStatus(newProduct.id!, false);
        }

        // Reload products list
        try {
          Get.find<ProductsController>().loadData();
        } catch (e) {
          // ProductsController might not be in memory, ignore
        }

        // Return to previous screen
        Get.back(result: true);

        // Show success message
        Get.snackbar(
          'Succès',
          'Produit créé avec succès',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Erreur',
        e is BusinessException
            ? e.message
            : 'Impossible de sauvegarder le produit: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Create portions for a new product
  Future<void> _createPortions(int productId) async {
    Trace.call('ProductFormController', '_createPortions');
    for (var i = 0; i < portions.length; i++) {
      final p = portions[i];
      await _portionRepository.createPortion(
        productId: productId,
        name: p.name,
        quantity: p.quantity,
        price: p.price,
        displayOrder: i,
      );
    }
  }

  /// Update portions for existing product
  Future<void> _updatePortions(int productId) async {
    Trace.call('ProductFormController', '_updatePortions');
    // For simplicity, we'll delete all existing portions and create new ones
    // In a production app, you might want to update them individually
    try {
      final existing = await _portionRepository.getProductPortions(productId);

      // Delete existing portions
      for (var portion in existing) {
        if (portion.id != null) {
          await _portionRepository.deletePortion(portion.id!);
        }
      }

      // Create new portions
      await _createPortions(productId);
    } catch (e) {
      print('Update portions error: $e');
      rethrow;
    }
  }

  /// Add a new portion
  void addPortion(String name, double quantity, double price) {
    Trace.call('ProductFormController', 'addPortion');
    portions.add(PortionData(name: name, quantity: quantity, price: price));
  }

  /// Remove a portion
  void removePortion(int index) {
    Trace.call('ProductFormController', 'removePortion');
    portions.removeAt(index);
  }

  /// Show dialog to add/edit portion
  Future<void> showPortionDialog({int? index}) async {
    Trace.call('ProductFormController', 'showPortionDialog');
    final nameCtrl = TextEditingController();
    final quantityCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    if (index != null) {
      final portion = portions[index];
      nameCtrl.text = portion.name;
      quantityCtrl.text = portion.quantity.toString();
      priceCtrl.text = portion.price.toString();
    }

    return Get.dialog(
      AlertDialog(
        title: Text(
          index == null ? 'Ajouter une portion' : 'Modifier la portion',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom (ex: 25cl, 33cl, 50cl)',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: quantityCtrl,
              decoration: InputDecoration(
                labelText: 'Quantité en ${bulkUnitController.text}',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
            SizedBox(height: 16),
            TextField(
              controller: priceCtrl,
              decoration: const InputDecoration(
                labelText: 'Prix (€)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final quantity = double.tryParse(quantityCtrl.text);
              final price = double.tryParse(priceCtrl.text);

              if (name.isEmpty || quantity == null || price == null) {
                Get.snackbar(
                  'Erreur',
                  'Veuillez remplir tous les champs correctement',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              if (index == null) {
                addPortion(name, quantity, price);
              } else {
                portions[index] = PortionData(
                  id: portions[index].id,
                  name: name,
                  quantity: quantity,
                  price: price,
                );
              }

              Get.back();
            },
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  /// Validate name
  String? validateName(String? value) {
    Trace.call('ProductFormController', 'validateName');
    if (value == null || value.isEmpty) {
      return 'Nom requis';
    }
    return null;
  }

  /// Validate price
  String? validatePrice(String? value) {
    Trace.call('ProductFormController', 'validatePrice');
    // For bulk products, price is optional (portions define the prices)
    if (isBulkProduct.value) {
      if (value == null || value.isEmpty) {
        return null; // Optional for bulk products
      }
      final price = double.tryParse(value);
      if (price == null || price < 0) {
        return 'Prix invalide';
      }
      return null;
    }

    // For regular products, price is required
    if (value == null || value.isEmpty) {
      return 'Prix requis';
    }
    final price = double.tryParse(value);
    if (price == null || price < 0) {
      return 'Prix invalide';
    }
    if (price <= 0) {
      return 'Prix doit être positif';
    }
    return null;
  }

  /// Validate stock
  String? validateStock(String? value) {
    Trace.call('ProductFormController', 'validateStock');
    if (value == null || value.isEmpty) {
      return 'Quantité requise';
    }
    final stock = int.tryParse(value);
    if (stock == null || stock < 0) {
      return 'Quantité invalide';
    }
    return null;
  }

  /// Validate min stock alert
  String? validateMinStock(String? value) {
    Trace.call('ProductFormController', 'validateMinStock');
    if (value == null || value.isEmpty) {
      return 'Seuil requis';
    }
    final minStock = int.tryParse(value);
    if (minStock == null || minStock < 0) {
      return 'Seuil invalide';
    }
    return null;
  }
}

/// Data class for managing portions in the form
class PortionData {
  final int? id;
  final String name;
  final double quantity;
  final double price;

  PortionData({
    this.id,
    required this.name,
    required this.quantity,
    required this.price,
  }) {
    Trace.create('PortionData');
  }
}
