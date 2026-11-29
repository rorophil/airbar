import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../core/values/app_colors.dart';
import '../core/values/app_strings.dart';
import '../utils/product_stock.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';

void showProductDetailsSheet(
  BuildContext context, {
  required Product product,
  required List<ProductPortion> portions,
  required Color portionBorderColor,
  required void Function(int quantity, int? portionId) onAdd,
}) {
  Trace.call('ProductDetailsSheet', 'showProductDetailsSheet');
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (_) => SafeArea(
      top: false,
      child: _ProductDetailsSheet(
        product: product,
        portions: portions,
        portionBorderColor: portionBorderColor,
        onAdd: onAdd,
      ),
    ),
  );
}

class _ProductDetailsSheet extends StatefulWidget {
  _ProductDetailsSheet({
    required this.product,
    required this.portions,
    required this.portionBorderColor,
    required this.onAdd,
  }) {
    Trace.create('_ProductDetailsSheet');
  }

  final Product product;
  final List<ProductPortion> portions;
  final Color portionBorderColor;
  final void Function(int quantity, int? portionId) onAdd;

  @override
  State<_ProductDetailsSheet> createState() => _ProductDetailsSheetState();
}

class _ProductDetailsSheetState extends State<_ProductDetailsSheet> {
  final quantityController = TextEditingController(text: '1');
  final selectedPortion = Rxn<ProductPortion>();

  Product get product => widget.product;

  @override
  void initState() {
    super.initState();
    Trace.create('_ProductDetailsSheetState');
  }

  @override
  void dispose() {
    Trace.dispose('_ProductDetailsSheetState');
    quantityController.dispose();
    selectedPortion.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('_ProductDetailsSheetState', 'build');
    if (product.isBulkProduct) {
      return _buildBulkProductSheet();
    }

    return _buildRegularProductSheet();
  }

  Widget _buildRegularProductSheet() {
    Trace.call('_ProductDetailsSheetState', '_buildRegularProductSheet');
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.name,
              style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold),
            ),

            SizedBox(height: 8.h),

            if (product.description != null)
              Text(
                product.description!,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.textSecondary,
                ),
              ),

            SizedBox(height: 16.h),

            Row(
              children: [
                Text('Prix: ', style: TextStyle(fontSize: 16.sp)),
                Text(
                  '${product.price.toStringAsFixed(2)} €',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),

            SizedBox(height: 8.h),

            if (product.trackStock)
              Text(
                'Stock disponible: ${product.stockQuantity}',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: product.stockQuantity > 0
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),

            SizedBox(height: 24.h),

            Row(
              children: [
                Text('Quantité:', style: TextStyle(fontSize: 16.sp)),
                SizedBox(width: 16.w),
                SizedBox(
                  width: 100.w,
                  child: TextField(
                    controller: quantityController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 8.h,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 24.h),

            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton.icon(
                onPressed: (!product.trackStock || product.stockQuantity > 0)
                    ? () {
                        final quantity =
                            int.tryParse(quantityController.text) ?? 1;
                        if (quantity > 0) {
                          final onAdd = widget.onAdd;
                          Get.back();
                          onAdd(quantity, null);
                        }
                      }
                    : null,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text(AppStrings.addToCart),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.textWhite,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBulkProductSheet() {
    Trace.call('_ProductDetailsSheetState', '_buildBulkProductSheet');
    final portions = widget.portions;

    return Padding(
      padding: EdgeInsets.all(24.w),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                  child: Text(
                    'Produit en vrac',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 8.h),

            if (product.description != null)
              Text(
                product.description!,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.textSecondary,
                ),
              ),

            SizedBox(height: 8.h),

            if (product.bulkUnit != null && product.bulkTotalQuantity != null)
              Text(
                'Contenance: ${product.bulkTotalQuantity} ${product.bulkUnit}',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSecondary,
                ),
              ),

            SizedBox(height: 16.h),

            if (product.trackStock)
              Text(
                'Stock disponible: ${availableProductStock(product).toStringAsFixed(2)} ${product.bulkUnit ?? "unité(s)"}',
                style: TextStyle(
                  fontSize: 14.sp,
                  color: availableProductStock(product) > 0
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),

            SizedBox(height: 16.h),

            Text(
              'Choisissez une portion:',
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
            ),

            SizedBox(height: 12.h),

            if (portions.isEmpty)
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  'Aucune portion disponible pour ce produit',
                  style: TextStyle(fontSize: 14.sp, color: AppColors.error),
                ),
              )
            else
              ...portions
                  .where((p) => p.isActive)
                  .map(
                    (portion) => Obx(() {
                      final isSelected =
                          selectedPortion.value?.id == portion.id;
                      return InkWell(
                        onTap: () => selectedPortion.value = portion,
                        child: Container(
                          margin: EdgeInsets.only(bottom: 8.h),
                          padding: EdgeInsets.all(12.w),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withOpacity(0.1)
                                : AppColors.surface,
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : widget.portionBorderColor,
                              width: isSelected ? 2 : 1,
                            ),
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      portion.name,
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${portion.quantity} ${product.bulkUnit ?? ""}',
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${portion.price.toStringAsFixed(2)} €',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),

            SizedBox(height: 24.h),

            Obx(() {
              if (selectedPortion.value == null) return const SizedBox.shrink();

              return Column(
                children: [
                  Row(
                    children: [
                      Text('Quantité:', style: TextStyle(fontSize: 16.sp)),
                      SizedBox(width: 16.w),
                      SizedBox(
                        width: 100.w,
                        child: TextField(
                          controller: quantityController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textAlign: TextAlign.center,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 8.h,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                ],
              );
            }),

            Obx(
              () => SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton.icon(
                  onPressed:
                      ((!product.trackStock ||
                              availableProductStock(product) > 0) &&
                          selectedPortion.value != null)
                      ? () {
                          final quantity =
                              int.tryParse(quantityController.text) ?? 1;
                          if (quantity > 0) {
                            final portionId = selectedPortion.value?.id;
                            final onAdd = widget.onAdd;
                            Get.back();
                            onAdd(quantity, portionId);
                          }
                        }
                      : null,
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text(
                    selectedPortion.value == null
                        ? 'Sélectionnez une portion'
                        : AppStrings.addToCart,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
