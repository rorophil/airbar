import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/data/repositories/stock_repository.dart';
import 'package:airbar/app/modules/admin/stock/controllers/stock_controller.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../../../test_support.dart';

class TestStockController extends StockController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestProductRepository extends ProductRepository {
  final products = <Product>[];

  @override
  Future<List<dynamic>> getAllProducts({bool forceRefresh = false}) async =>
      products;
}

class TestStockRepository extends StockRepository {}

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  final now = DateTime(2026);
  late StockController controller;

  Product product(
    int id,
    String name, {
    int stock = 10,
    int minimum = 5,
    bool tracked = true,
    String? description,
  }) => Product(
    id: id,
    name: name,
    price: 1,
    categoryId: 1,
    stockQuantity: stock,
    minStockAlert: minimum,
    trackStock: tracked,
    description: description,
    createdAt: now,
    updatedAt: now,
  );

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    Get.put<StorageService>(MemoryStorageService());
    Get.put<ProductRepository>(TestProductRepository());
    Get.put<StockRepository>(TestStockRepository());
    Get.put<AuthService>(TestAuthService());
    controller = Get.put(TestStockController());
  });

  tearDown(() async {
    Get.reset();
    Get.testMode = false;
  });

  test('recherche sur le nom et la description', () {
    final juice = product(1, 'Jus', description: 'Pomme');
    final soda = product(2, 'Soda');
    controller.products.assignAll([juice, soda]);

    controller.updateSearchQuery('POMME');
    expect(controller.filteredProducts, [juice]);

    controller.updateSearchQuery('absent');
    expect(controller.filteredProducts, isEmpty);

    controller.updateSearchQuery('');
    expect(controller.filteredProducts, [juice, soda]);
  });

  test('indique correctement les niveaux de stock et le stock non suivi', () {
    final out = product(1, 'Rupture', stock: 0);
    final low = product(2, 'Bas', stock: 5);
    final good = product(3, 'Bon');
    final untracked = product(4, 'Café', tracked: false, stock: 0);

    expect(controller.getStockStatus(out), 'Rupture');
    expect(controller.getStockStatus(low), 'Stock faible');
    expect(controller.getStockStatus(good), 'Stock OK');
    expect(controller.getStockStatus(untracked), 'Stock non géré');

    expect(controller.getStockColor(out).toARGB32(), 0xFFF44336);
    expect(controller.getStockColor(low).toARGB32(), 0xFFFF9800);
    expect(controller.getStockColor(good).toARGB32(), 0xFF4CAF50);
    expect(controller.getStockColor(untracked).toARGB32(), 0xFF9E9E9E);
  });

  test('tient compte de l’unité entamée dans le statut et les alertes', () async {
    final opened = product(1, 'Entamé', stock: 0, minimum: 1)
      ..isBulkProduct = true
      ..bulkTotalQuantity = 6
      ..currentUnitRemaining = 1;
    final aboveThreshold = product(2, 'Disponible', stock: 1, minimum: 1)
      ..isBulkProduct = true
      ..bulkTotalQuantity = 6
      ..currentUnitRemaining = 1;
    final empty = opened.copyWith(id: 3, currentUnitRemaining: 0);
    final untracked = opened.copyWith(id: 4, trackStock: false);
    final repository = Get.find<ProductRepository>() as TestProductRepository;
    repository.products.addAll([opened, aboveThreshold, empty, untracked]);

    await controller.loadData();

    expect(controller.getStockStatus(opened), 'Stock faible');
    expect(controller.getStockColor(opened).toARGB32(), 0xFFFF9800);
    expect(controller.getStockStatus(aboveThreshold), 'Stock OK');
    expect(controller.getStockStatus(empty), 'Rupture');
    expect(controller.lowStockProducts, [opened, empty]);
  });
}
