import 'package:airbar/app/widgets/product_portion_dialog.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  testWidgets('ferme le dialogue avant de transmettre la quantité', (
    tester,
  ) async {
    final now = DateTime(2026);
    final product = Product(
      id: 1,
      name: 'Bière',
      price: 2,
      categoryId: 1,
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
    int? added;
    bool? dialogOpen;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, child) => GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showProductPortionDialog(
                  context,
                  product: product,
                  portion: portion,
                  onAdd: (quantity) {
                    added = quantity;
                    dialogOpen = Get.isDialogOpen;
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
    expect(find.text('25 cl'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '3');
    await tester.tap(find.text('Ajouter au panier'));
    await tester.pumpAndSettle();

    expect(added, 3);
    expect(dialogOpen, isFalse);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
