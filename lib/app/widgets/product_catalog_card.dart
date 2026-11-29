import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../core/values/app_colors.dart';
import '../utils/product_stock.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';

Color _stockColor(Product product) {
  return switch (productStockLevel(product)) {
    ProductStockLevel.untracked => AppColors.textHint,
    ProductStockLevel.out => AppColors.stockOut,
    ProductStockLevel.low => AppColors.stockLow,
    ProductStockLevel.good => AppColors.stockOk,
  };
}

class ProductCatalogCard extends StatelessWidget {
  ProductCatalogCard({
    super.key,
    required this.product,
    required this.icon,
    required this.iconBackgroundColor,
    required this.disabledColor,
    required this.onTap,
  }) {
    Trace.create('ProductCatalogCard');
  }

  final Product product;
  final IconData icon;
  final Color iconBackgroundColor;
  final Color disabledColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Trace.call('ProductCatalogCard', 'build');
    return Card(
      elevation: 3,
      margin: EdgeInsets.only(bottom: 12.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8.r),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              Container(
                width: 70.w,
                height: 70.h,
                decoration: BoxDecoration(
                  color: iconBackgroundColor.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(icon, size: 36.sp, color: AppColors.primary),
              ),

              SizedBox(width: 12.w),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    SizedBox(height: 4.h),

                    if (product.description != null &&
                        product.description!.isNotEmpty)
                      Text(
                        product.description!,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                    SizedBox(height: 6.h),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${product.price.toStringAsFixed(2)} €',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        if (product.trackStock)
                          Row(
                            children: [
                              Icon(
                                Icons.inventory_2,
                                size: 14.sp,
                                color: _stockColor(product),
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                '${product.stockQuantity}',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: _stockColor(product),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(width: 8.w),

              Icon(
                Icons.add_shopping_cart,
                size: 24.sp,
                color: (!product.trackStock || product.stockQuantity > 0)
                    ? AppColors.primary
                    : disabledColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BulkProductCatalogCard extends StatelessWidget {
  BulkProductCatalogCard({
    super.key,
    required this.product,
    required this.portions,
    required this.icon,
    required this.iconBackgroundColor,
    required this.disabledColor,
    required this.onPortionTap,
  }) {
    Trace.create('BulkProductCatalogCard');
  }

  final Product product;
  final List<ProductPortion> portions;
  final IconData icon;
  final Color iconBackgroundColor;
  final Color disabledColor;
  final ValueChanged<ProductPortion> onPortionTap;

  @override
  Widget build(BuildContext context) {
    Trace.call('BulkProductCatalogCard', 'build');
    final activePortions = portions.where((p) => p.isActive).toList();

    return Card(
      elevation: 3,
      margin: EdgeInsets.only(bottom: 12.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50.w,
                  height: 50.h,
                  decoration: BoxDecoration(
                    color: iconBackgroundColor.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Icon(icon, size: 28.sp, color: AppColors.primary),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 2.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 2.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Text(
                          'Produit en vrac',
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (product.trackStock)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Icon(
                        Icons.inventory_2,
                        size: 18.sp,
                        color: _stockColor(product),
                      ),
                      Text(
                        '${product.stockQuantity}',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: _stockColor(product),
                        ),
                      ),
                    ],
                  ),
              ],
            ),

            if (product.bulkUnit != null && product.bulkTotalQuantity != null)
              Padding(
                padding: EdgeInsets.only(top: 8.h, bottom: 4.h),
                child: Text(
                  'Contenance: ${product.bulkTotalQuantity} ${product.bulkUnit}',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontStyle: FontStyle.italic,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),

            Divider(height: 16.h),

            if (activePortions.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 8.h),
                child: Text(
                  'Aucune portion disponible',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: AppColors.error,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              ...activePortions.map(
                (portion) => InkWell(
                  onTap:
                      (!product.trackStock ||
                          availableProductStock(product) > 0)
                      ? () => onPortionTap(portion)
                      : null,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      vertical: 8.h,
                      horizontal: 8.w,
                    ),
                    margin: EdgeInsets.only(bottom: 6.h),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.3),
                        width: 1,
                      ),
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
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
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
                        Row(
                          children: [
                            Text(
                              '${portion.price.toStringAsFixed(2)} €',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Icon(
                              Icons.add_shopping_cart,
                              size: 20.sp,
                              color:
                                  (!product.trackStock ||
                                      availableProductStock(product) > 0)
                                  ? AppColors.primary
                                  : disabledColor,
                            ),
                          ],
                        ),
                      ],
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
