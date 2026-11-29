import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../controllers/shop_controller.dart';
import '../../../../core/values/app_colors.dart';
import '../../../../core/values/app_strings.dart';
import '../../../../widgets/product_catalog_card.dart';
import '../../../../widgets/product_details_sheet.dart';
import '../../../../widgets/product_portion_dialog.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';

/// Vue du module Shop (Boutique utilisateur)
///
/// Affiche le catalogue de produits disponibles avec filtrage par catégorie et recherche.
/// Interface principale pour les achats des membres de l'aéro-club.
///
/// Composants principaux:
/// - AppBar: Titre + Badge panier + Bouton admin (si admin)
/// - Barre de recherche: Filtrage par texte (nom/description)
/// - Filtres catégories: Chips horizontaux scrollables
/// - Grille de produits: Cards avec image, nom, prix, stock, +panier
/// - Bouton panier flottant: Accès rapide au panier
///
/// Interactions:
/// - Tap catégorie → Filtre les produits
/// - Texte recherche → Filtre en temps réel
/// - Tap produit → Dialog pour sélectionner quantité/portion + ajouter
/// - Tap panier → Navigation vers CartView
/// - Tap admin → Navigation vers DashboardView (admins uniquement)
///
/// Gestion des produits en vrac:
/// - Si isBulkProduct = true, affiche les portions disponibles (25cl, 50cl, etc.)
/// - Prix et stock affichés selon la portion sélectionnée
class ShopView extends GetView<ShopController> {
  ShopView({Key? key}) : super(key: key) {
    Trace.create('ShopView');
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('ShopView', 'build');
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: kToolbarHeight + 40.h,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppStrings.shop),
            Obx(
              () => Text(
                controller.userName,
                style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w500),
              ),
            ),
            Obx(
              () => Text(
                'Votre solde est de ${controller.userBalance.toStringAsFixed(2)} €',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textWhite,
        actions: [
          // Icône panier avec badge indiquant le nombre d'articles
          Obx(
            () => Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: controller.goToCart,
                ),
                if (controller.cartItemCount.value > 0)
                  Positioned(
                    right: 4,
                    top: 4,
                    // Le badge ne doit pas intercepter les clics sur l'icône
                    child: IgnorePointer(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4.w,
                          vertical: 1.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        constraints: BoxConstraints(
                          minWidth: 16.w,
                          minHeight: 16.w,
                        ),
                        child: Text(
                          '${controller.cartItemCount.value}',
                          style: TextStyle(
                            color: AppColors.textWhite,
                            fontSize: 10.sp,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Cashier mode button (accessible par tous les membres)
          IconButton(
            icon: const Icon(Icons.point_of_sale),
            onPressed: () => Get.toNamed('/cashier'),
            tooltip: 'Mode Caisse',
          ),
          // Admin dashboard button (only for admins)
          if (controller.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              onPressed: controller.goToAdminDashboard,
              tooltip: 'Dashboard Admin',
            ),
          // Logout button
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: controller.logout,
            tooltip: AppStrings.logout,
          ),
          SizedBox(width: 8.w),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: controller.refresh,
            child: Column(
              children: [
                // Search bar
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: TextField(
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: AppStrings.search,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: Obx(
                        () => controller.searchQuery.value.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  controller.updateSearchQuery('');
                                },
                              )
                            : const SizedBox.shrink(),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                    onChanged: controller.updateSearchQuery,
                  ),
                ),

                // Category filters
                if (controller.categories.isNotEmpty)
                  SizedBox(
                    height: 50.h,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      children: [
                        // All categories chip
                        Padding(
                          padding: EdgeInsets.only(right: 8.w),
                          child: Obx(
                            () => ChoiceChip(
                              label: const Text('Tous'),
                              selected:
                                  controller.selectedCategoryId.value == null,
                              onSelected: (_) =>
                                  controller.selectCategory(null),
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color:
                                    controller.selectedCategoryId.value == null
                                    ? AppColors.textWhite
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        // Category chips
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
                                    controller.selectCategory(cat.id),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color:
                                      controller.selectedCategoryId.value ==
                                          cat.id
                                      ? AppColors.textWhite
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                SizedBox(height: 8.h),

                // Products grid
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
                            icon: controller.getIconForCategory(
                              controller.getCategoryForProduct(product),
                            ),
                            iconBackgroundColor: AppColors.primaryLight,
                            disabledColor: AppColors.textHint,
                            onPortionTap: (portion) => showProductPortionDialog(
                              context,
                              product: product,
                              portion: portion,
                              onAdd: (quantity) => controller.addToCart(
                                product,
                                quantity,
                                productPortionId: portion.id,
                              ),
                            ),
                          );
                        }
                        return ProductCatalogCard(
                          product: product,
                          icon: controller.getIconForCategory(
                            controller.getCategoryForProduct(product),
                          ),
                          iconBackgroundColor: AppColors.primaryLight,
                          disabledColor: AppColors.textHint,
                          onTap: () => showProductDetailsSheet(
                            context,
                            product: product,
                            portions: const [],
                            portionBorderColor: AppColors.textHint,
                            onAdd: (quantity, portionId) =>
                                controller.addToCart(
                                  product,
                                  quantity,
                                  productPortionId: portionId,
                                ),
                          ),
                        );
                      },
                    );
                  }),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
