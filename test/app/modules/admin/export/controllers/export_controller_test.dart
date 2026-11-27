import 'dart:io';

import 'package:airbar/app/data/repositories/category_repository.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/data/repositories/transaction_repository.dart';
import 'package:airbar/app/data/repositories/user_repository.dart';
import 'package:airbar/app/modules/admin/export/controllers/export_controller.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../../../test_support.dart';

class FakeProductRepository extends ProductRepository {
  FakeProductRepository(this.products);
  final List<Product> products;

  @override
  Future<List<dynamic>> getAllProducts({bool forceRefresh = false}) async =>
      products;
}

class FakeCategoryRepository extends CategoryRepository {
  @override
  Future<List<dynamic>> getAllCategories({bool forceRefresh = false}) async =>
      [];
}

class FakeFilePicker extends FilePicker {
  FakeFilePicker(this.directory);
  final String directory;

  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    bool lockParentWindow = false,
    String? initialDirectory,
  }) async => directory;
}

void main() {
  testWidgets('exporte le stock entamé comme faible et non en rupture', (
    tester,
  ) async {
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('airbar-export-'),
    );
    expect(directory, isNotNull);
    final exportDirectory = directory!;
    addTearDown(() async {
      Get.reset();
      for (final entity in exportDirectory.listSync()) {
        await entity.delete();
      }
      await exportDirectory.delete();
    });
    final now = DateTime(2026);
    final product = Product(
      id: 1,
      name: 'Bière',
      price: 2,
      categoryId: 1,
      isActive: true,
      trackStock: true,
      isBulkProduct: true,
      stockQuantity: 0,
      bulkTotalQuantity: 2,
      currentUnitRemaining: 0.5,
      minStockAlert: 1,
      createdAt: now,
      updatedAt: now,
    );
    Get.put<StorageService>(MemoryStorageService());
    Get.put<ProductRepository>(FakeProductRepository([product]));
    Get.put<CategoryRepository>(FakeCategoryRepository());
    Get.put<TransactionRepository>(TransactionRepository());
    Get.put<UserRepository>(UserRepository());
    FilePicker.platform = FakeFilePicker(exportDirectory.path);
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));

    await tester.runAsync(
      () => Get.put(ExportController()).exportLowStockProducts(),
    );
    await tester.pumpAndSettle(const Duration(seconds: 6));

    final csv = await tester.runAsync(
      () => (exportDirectory.listSync().single as File).readAsString(),
    );
    expect(csv, contains('STOCK FAIBLE'));
    expect(csv, isNot(contains('RUPTURE')));
  });
}
