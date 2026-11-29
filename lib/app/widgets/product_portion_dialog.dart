import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../core/values/app_colors.dart';
import 'package:airbar/app/core/utils/trace_logger.dart';

void showProductPortionDialog(
  BuildContext context, {
  required Product product,
  required ProductPortion portion,
  required ValueChanged<int> onAdd,
}) {
  Trace.call('ProductPortionDialog', 'showProductPortionDialog');
  showDialog<void>(
    context: context,
    builder: (_) =>
        _ProductPortionDialog(product: product, portion: portion, onAdd: onAdd),
  );
}

class _ProductPortionDialog extends StatefulWidget {
  _ProductPortionDialog({
    required this.product,
    required this.portion,
    required this.onAdd,
  }) {
    Trace.create('_ProductPortionDialog');
  }

  final Product product;
  final ProductPortion portion;
  final ValueChanged<int> onAdd;

  @override
  State<_ProductPortionDialog> createState() => _ProductPortionDialogState();
}

class _ProductPortionDialogState extends State<_ProductPortionDialog> {
  final _quantityController = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    Trace.create('_ProductPortionDialogState');
  }

  @override
  void dispose() {
    Trace.dispose('_ProductPortionDialogState');
    _quantityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Trace.call('_ProductPortionDialogState', 'build');
    final product = widget.product;
    final portion = widget.portion;
    return AlertDialog(
      title: Text(portion.name),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.name,
            style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
          ),
          SizedBox(height: 8.h),
          Text(
            'Prix: ${portion.price.toStringAsFixed(2)} €',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Quantité: ${portion.quantity} ${product.bulkUnit ?? ""}',
            style: TextStyle(fontSize: 14.sp),
          ),
          SizedBox(height: 16.h),
          TextField(
            controller: _quantityController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Quantité',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 12.h,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Annuler')),
        ElevatedButton(
          onPressed: () {
            final quantity = int.tryParse(_quantityController.text) ?? 1;
            if (quantity > 0) {
              final onAdd = widget.onAdd;
              Get.back();
              onAdd(quantity);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textWhite,
          ),
          child: const Text('Ajouter au panier'),
        ),
      ],
    );
  }
}
