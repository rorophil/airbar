import 'package:airbar/app/core/values/app_colors.dart';
import 'package:airbar/app/widgets/product_details_sheet.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets('sélectionne une portion avant son ajout au panier', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final now = DateTime(2026);
    final product = Product(
      id: 1,
      name: 'Bière',
      price: 2,
      categoryId: 1,
      isBulkProduct: true,
      trackStock: true,
      stockQuantity: 0,
      bulkTotalQuantity: 6,
      currentUnitRemaining: 1,
      bulkUnit: 'L',
      createdAt: now,
      updatedAt: now,
    );
    final portion = ProductPortion(
      id: 2,
      productId: 1,
      name: '25 cl',
      quantity: 0.25,
      price: 2,
      createdAt: now,
      updatedAt: now,
    );
    ({int quantity, int? portionId})? addition;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, child) => GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showProductDetailsSheet(
                  context,
                  product: product,
                  portions: [portion],
                  portionBorderColor: AppColors.textHint,
                  onAdd: (quantity, portionId) {
                    addition = (quantity: quantity, portionId: portionId);
                  },
                ),
                child: const Text('Ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Sélectionnez une portion'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(
      tester.widget<Text>(find.text('Stock disponible: 1.00 L')).style?.color,
      AppColors.success,
    );
    await tester.ensureVisible(find.text('25 cl'));
    await tester.tap(find.text('25 cl'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '3');
    await tester.ensureVisible(find.text('Ajouter au panier'));
    await tester.tap(find.text('Ajouter au panier'));
    await tester.pumpAndSettle();

    expect(addition, (quantity: 3, portionId: 2));
    expect(find.text('Choisissez une portion:'), findsNothing);
  });
}
