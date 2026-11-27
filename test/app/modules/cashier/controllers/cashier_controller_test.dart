import 'package:airbar/app/data/repositories/product_portion_repository.dart';
import 'package:airbar/app/modules/cashier/controllers/cashier_controller.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../../test_support.dart';

class TestCashierController extends CashierController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestPortionRepository extends ProductPortionRepository {}

void main() {
  final now = DateTime(2026);
  late CashierController controller;

  Product product(
    int id,
    String name, {
    String? description,
    int categoryId = 1,
    bool active = true,
    double price = 2,
  }) => Product(
    id: id,
    name: name,
    description: description,
    price: price,
    categoryId: categoryId,
    isActive: active,
    createdAt: now,
    updatedAt: now,
  );

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    Get.put<StorageService>(MemoryStorageService());
    Get.put<ProductPortionRepository>(TestPortionRepository());
    Get.put<AuthService>(TestAuthService());
    controller = Get.put(TestCashierController());
  });

  tearDown(() async {
    Get.reset();
    Get.testMode = false;
  });

  test('filtre les produits actifs par catégorie et recherche', () {
    final juice = product(1, 'Jus de pomme', description: 'Bio');
    final soda = product(2, 'Soda', categoryId: 2);
    final hidden = product(3, 'Jus archivé', active: false);
    controller.products.assignAll([juice, soda, hidden]);

    expect(controller.filteredProducts, [juice, soda]);

    controller.filterByCategory(2);
    expect(controller.filteredProducts, [soda]);

    controller.updateSearchQuery('JUS');
    expect(controller.filteredProducts, isEmpty);

    controller.filterByCategory(null);
    expect(controller.filteredProducts, [juice]);

    controller.updateSearchQuery('bio');
    expect(controller.filteredProducts, [juice]);
  });

  test('calcule le total à partir des prix effectifs et quantités', () {
    final regular = product(1, 'Eau', price: 1.5);
    final bulk = product(2, 'Bière', price: 0);
    final portion = ProductPortion(
      id: 8,
      productId: 2,
      name: '25 cl',
      quantity: 0.25,
      price: 2.25,
      createdAt: now,
      updatedAt: now,
    );
    controller.cashierCart.assignAll([
      CashSaleItem(product: regular, quantity: 2),
      CashSaleItem(product: bulk, quantity: 2, portion: portion),
    ]);

    expect(controller.total, 7.5);
    expect(controller.cashierCart.last.displayName, 'Bière - 25 cl');
    expect(controller.cashierCart.last.subtotal, 4.5);
  });
}
