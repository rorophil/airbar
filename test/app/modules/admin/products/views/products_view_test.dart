import 'package:airbar/app/core/values/app_colors.dart';
import 'package:airbar/app/data/repositories/category_repository.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/modules/admin/products/controllers/products_controller.dart';
import 'package:airbar/app/modules/admin/products/views/products_view.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../../../test_support.dart';

class TestProductsController extends ProductsController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  setUpAll(configureStoragePlugin);

  testWidgets('affiche le stock entamé comme faible et non épuisé', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(Get.reset);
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
      minStockAlert: 1,
      createdAt: now,
      updatedAt: now,
    );
    Get.put<StorageService>(MemoryStorageService());
    Get.put<ProductRepository>(ProductRepository());
    Get.put<CategoryRepository>(CategoryRepository());
    final controller = Get.put(TestProductsController());
    Get.put<ProductsController>(controller);
    controller.filteredProducts.assignAll([product]);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(1200, 900),
        builder: (_, child) => const GetMaterialApp(home: ProductsView()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<Icon>(find.byIcon(Icons.inventory_2)).color,
      AppColors.stockLow,
    );
  });
}
