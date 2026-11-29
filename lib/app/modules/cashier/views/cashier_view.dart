import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../controllers/cashier_controller.dart';
import '../../../core/values/app_colors.dart';
import '../../../widgets/product_catalog_card.dart';
import '../../../widgets/product_details_sheet.dart';
import '../../../widgets/product_portion_dialog.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';

/// Vue principale du module Caisse
class CashierView extends GetView<CashierController> {
  CashierView({Key? key}) : super(key: key) {
    Trace.create('CashierView');
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('CashierView', 'build');
    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mode Caisse'),
            Obx(
              () => Text(
                controller.cashierName,
                style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.dashboard),
            onPressed: controller.goBackToDashboard,
            tooltip: 'Retour au dashboard',
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          return Row(
            children: [
              // Partie gauche: Grille de produits
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    // Barre de recherche
                    Padding(
                      padding: EdgeInsets.all(16.w),
                      child: TextField(
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Rechercher un produit...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                        ),
                        onChanged: controller.updateSearchQuery,
                      ),
                    ),

                    // Filtres catégories
                    if (controller.categories.isNotEmpty)
                      SizedBox(
                        height: 50.h,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(horizontal: 16.w),
                          children: [
                            // Chip "Tous"
                            Padding(
                              padding: EdgeInsets.only(right: 8.w),
                              child: Obx(
                                () => ChoiceChip(
                                  label: const Text('Tous'),
                                  selected:
                                      controller.selectedCategoryId.value ==
                                      null,
                                  onSelected: (_) =>
                                      controller.filterByCategory(null),
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color:
                                        controller.selectedCategoryId.value ==
                                            null
                                        ? Colors.white
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                            // Chips des catégories
                            ...controller.categories.map(
                              (cat) => Padding(
                                padding: EdgeInsets.only(right: 8.w),
                                child: Obx(
                                  () => ChoiceChip(
                                    label: Text(cat.name),
                                    selected:
                                        controller.selectedCategoryId.value ==
                                        cat.id,
                                    onSelected: (_) =>
                                        controller.filterByCategory(cat.id),
                                    selectedColor: AppColors.primary,
                                    labelStyle: TextStyle(
                                      color:
                                          controller.selectedCategoryId.value ==
                                              cat.id
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Grille de produits
                    Expanded(
                      child: Obx(() {
                        if (controller.filteredProducts.isEmpty) {
                          return Center(
                            child: Text(
                              'Aucun produit trouvé',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          padding: EdgeInsets.all(12.w),
                          itemCount: controller.filteredProducts.length,
                          itemBuilder: (context, index) {
                            final product = controller.filteredProducts[index];
                            if (product.isBulkProduct) {
                              return BulkProductCatalogCard(
                                product: product,
                                portions: controller.getPortionsForProduct(
                                  product.id!,
                                ),
                                icon: Icons.local_drink,
                                iconBackgroundColor: AppColors.primary,
                                disabledColor: AppColors.textSecondary,
                                onPortionTap: (portion) =>
                                    showProductPortionDialog(
                                      context,
                                      product: product,
                                      portion: portion,
                                      onAdd: (quantity) =>
                                          controller.addToCashierCart(
                                            product,
                                            quantity,
                                            portionId: portion.id,
                                          ),
                                    ),
                              );
                            }
                            return ProductCatalogCard(
                              product: product,
                              icon: Icons.shopping_bag,
                              iconBackgroundColor: AppColors.primary,
                              disabledColor: AppColors.textSecondary,
                              onTap: () => showProductDetailsSheet(
                                context,
                                product: product,
                                portions: const [],
                                portionBorderColor: AppColors.textSecondary,
                                onAdd: (quantity, portionId) =>
                                    controller.addToCashierCart(
                                      product,
                                      quantity,
                                      portionId: portionId,
                                    ),
                              ),
                            );
                          },
                        );
                      }),
                    ),
                  ],
                ),
              ),

              // Partie droite: Panier en temps réel
              Container(
                width: 300.w,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border(left: BorderSide(color: Colors.grey.shade300)),
                ),
                child: Column(
                  children: [
                    // En-tête du panier
                    Container(
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Panier',
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Flexible(
                            child: Obx(
                              () => Text(
                                '${controller.cashierCart.length} article(s)',
                                textAlign: TextAlign.end,
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Liste des articles
                    Expanded(
                      child: Obx(() {
                        if (controller.cashierCart.isEmpty) {
                          return Center(
                            child: Text(
                              'Panier vide',
                              style: TextStyle(
                                fontSize: 16.sp,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        }

                        return ListView.builder(
                          itemCount: controller.cashierCart.length,
                          itemBuilder: (context, index) {
                            final item = controller.cashierCart[index];
                            return _buildCartItem(item, index);
                          },
                        );
                      }),
                    ),

                    // Total et boutons d'action
                    Container(
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade300),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Total
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'TOTAL',
                                style: TextStyle(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Obx(
                                () => Text(
                                  '${controller.total.toStringAsFixed(2)} €',
                                  style: TextStyle(
                                    fontSize: 20.sp,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 16.h),

                          // Boutons
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: controller.clearCart,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.background,
                                  ),
                                  child: const Text('Vider'),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                flex: 2,
                                child: ElevatedButton(
                                  onPressed: controller.goToCheckout,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                  ),
                                  child: const Text(
                                    'Valider',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  /// Construit un widget pour un article du panier
  ///
  /// [item] L'article à afficher ([CashSaleItem])
  /// [index] L'index de l'article dans la liste (pour modification/suppression)
  ///
  /// Affiche:
  /// - Nom d'affichage (avec portion si applicable)
  /// - Prix effectif
  /// - Contrôles de quantité: boutons -/+ et suppression
  ///
  /// Actions:
  /// - Bouton "-": Réduit la quantité (supprime si 0)
  /// - Bouton "+": Augmente la quantité
  /// - Bouton poubelle: Supprime l'article du panier
  Widget _buildCartItem(CashSaleItem item, int index) {
    Trace.call('CashierView', '_buildCartItem');
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      padding: EdgeInsets.all(8.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayName,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${item.effectivePrice.toStringAsFixed(2)} €',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle),
                onPressed: () =>
                    controller.updateQuantity(index, item.quantity - 1),
                iconSize: 20.sp,
              ),
              Text('${item.quantity}', style: TextStyle(fontSize: 14.sp)),
              IconButton(
                icon: const Icon(Icons.add_circle),
                onPressed: () =>
                    controller.updateQuantity(index, item.quantity + 1),
                iconSize: 20.sp,
              ),
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () => controller.removeFromCart(index),
                color: AppColors.error,
                iconSize: 20.sp,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
