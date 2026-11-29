import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';
import '../controllers/cart_controller.dart';
import '../../../../core/values/app_colors.dart';
import '../../../../core/values/app_strings.dart';

/// Vue du module Cart (Panier utilisateur)
///
/// Affiche le panier d'achat avec possibilité de modifier les quantités,
/// supprimer des articles et procéder au paiement.
///
/// Composants principaux:
/// - AppBar: Titre + Bouton vider panier (si articles présents)
/// - Liste articles: Cards avec nom, prix, quantité, sous-total, boutons +/-
/// - Solde utilisateur: Affichage du solde actuel
/// - Total panier: Somme de tous les articles
/// - Bouton Payer: Navigation vers CheckoutView
///
/// Interactions:
/// - Tap + → Incrémente quantité (avec validation stock)
/// - Tap - → Décrémente quantité (si = 0, suppression)
/// - Tap supprimer → Retire l'article du panier
/// - Tap vider panier → Confirmation puis vidage complet
/// - Tap Payer → Vérification solde puis navigation checkout
///
/// Validation:
/// - Stock disponible vérifié avant modification de quantité
/// - Solde vérifié avant accès au paiement
/// - Panier vide → Message "Panier vide" avec retour boutique
class CartView extends GetView<CartController> {
  CartView({Key? key}) : super(key: key) {
    Trace.create('CartView');
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('CartView', 'build');
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppStrings.cart),
            Obx(
              () => Text(
                'Votre solde est de ${controller.userBalance.toStringAsFixed(2)} €',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textWhite,
        actions: [
          // Bouton vider panier (affiché uniquement si articles présents)
          Obx(
            () => controller.cartItems.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.delete_sweep),
                    onPressed: () => _confirmClearCart(context),
                    tooltip: 'Vider le panier',
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          // Indicateur de chargement
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          // Message panier vide
          if (controller.cartItems.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 100.sp,
                    color: AppColors.textHint,
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'Votre panier est vide',
                    style: TextStyle(
                      fontSize: 18.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 24.h),
                  ElevatedButton.icon(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.shopping_bag),
                    label: const Text('Continuer mes achats'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textWhite,
                      padding: EdgeInsets.symmetric(
                        horizontal: 24.w,
                        vertical: 12.h,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Cart items list
              Expanded(
                child: RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: ListView.separated(
                    padding: EdgeInsets.all(16.w),
                    itemCount: controller.cartItems.length,
                    separatorBuilder: (context, index) =>
                        SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      return _CartItemCard(index: index);
                    },
                  ),
                ),
              ),

              // Bottom summary and checkout
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            AppStrings.total,
                            style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Obx(
                            () => Text(
                              '${controller.total.value.toStringAsFixed(2)} €',
                              style: TextStyle(
                                fontSize: 24.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: controller.goToCheckout,
                          icon: const Icon(Icons.payment),
                          label: const Text(AppStrings.checkout),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textWhite,
                            minimumSize: Size.fromHeight(56.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  void _confirmClearCart(BuildContext context) {
    Trace.call('CartView', '_confirmClearCart');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vider le panier'),
        content: const Text('Êtes-vous sûr de vouloir vider votre panier ?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.clearCart();
            },
            child: const Text(
              AppStrings.confirm,
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends GetView<CartController> {
  final int index;

  _CartItemCard({required this.index}) {
    Trace.create('_CartItemCard');
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('_CartItemCard', 'build');
    return Obx(() {
      // Reactive: rebuild when cartItems changes
      if (index >= controller.cartItems.length) {
        return const SizedBox.shrink();
      }

      final item = controller.cartItems[index];
      final product = item.product;

      if (product == null) {
        return const SizedBox.shrink();
      }

      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              // Product image placeholder
              Container(
                width: 80.w,
                height: 80.w,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.local_drink,
                  size: 40.sp,
                  color: AppColors.primary,
                ),
              ),

              SizedBox(width: 12.w),

              // Product details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.displayName,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '${item.effectivePrice.toStringAsFixed(2)} € / unité',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        // Quantity controls
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.primary),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove),
                                iconSize: 18.sp,
                                padding: EdgeInsets.all(4.w),
                                constraints: BoxConstraints(
                                  minWidth: 32.w,
                                  minHeight: 32.w,
                                ),
                                onPressed: () {
                                  final currentItem =
                                      controller.cartItems[index];
                                  controller.updateQuantity(
                                    currentItem,
                                    currentItem.quantity - 1,
                                  );
                                },
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 12.w),
                                child: Text(
                                  '${item.quantity}',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add),
                                iconSize: 18.sp,
                                padding: EdgeInsets.all(4.w),
                                constraints: BoxConstraints(
                                  minWidth: 32.w,
                                  minHeight: 32.w,
                                ),
                                onPressed: () {
                                  final currentItem =
                                      controller.cartItems[index];
                                  controller.updateQuantity(
                                    currentItem,
                                    currentItem.quantity + 1,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Subtotal
                        Text(
                          '${(item.effectivePrice * item.quantity).toStringAsFixed(2)} €',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(width: 8.w),

              // Remove button
              IconButton(
                icon: const Icon(Icons.delete_outline),
                color: AppColors.error,
                onPressed: () => _confirmRemove(context, item),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _confirmRemove(BuildContext context, CartItemWithProduct item) {
    Trace.call('_CartItemCard', '_confirmRemove');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Retirer l\'article'),
        content: Text(
          'Retirer ${item.product?.name ?? 'cet article'} du panier ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text(AppStrings.cancel),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.removeItem(item);
            },
            child: const Text(
              AppStrings.confirm,
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
