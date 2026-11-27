import 'package:airbar/app/data/repositories/cart_repository.dart';
import 'package:airbar/app/data/repositories/category_repository.dart';
import 'package:airbar/app/data/repositories/product_portion_repository.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/modules/user/shop/controllers/shop_controller.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../../../test_support.dart';

class TestShopController extends ShopController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class FakeCartRepository extends CartRepository {
  int additions = 0;

  @override
  Future<dynamic> addToCart({
    required int userId,
    required int productId,
    required int quantity,
    int? productPortionId,
  }) async {
    additions++;
  }

  @override
  Future<List<dynamic>> getUserCart(int userId) async => [];
}

void main() {
  setUpAll(configureStoragePlugin);

  testWidgets('refuse une portion inconnue et une quantité invalide', (
    tester,
  ) async {
    final now = DateTime(2026);
    final product = Product(
      id: 1,
      name: 'Bière',
      price: 2,
      categoryId: 1,
      trackStock: false,
      createdAt: now,
      updatedAt: now,
    );
    final auth = TestAuthService()
      ..currentUser.value = User(
        id: 1,
        email: 'member@example.invalid',
        passwordHash: '',
        role: UserRole.user,
        pin: '',
        firstName: 'Alex',
        lastName: 'Membre',
        createdAt: now,
        updatedAt: now,
      );
    final cart = FakeCartRepository();
    Get.put<StorageService>(MemoryStorageService());
    Get.put<ProductRepository>(ProductRepository());
    Get.put<CategoryRepository>(CategoryRepository());
    Get.put<ProductPortionRepository>(ProductPortionRepository());
    Get.put<CartRepository>(cart);
    Get.put<AuthService>(auth);
    final controller = Get.put(TestShopController());
    addTearDown(Get.reset);
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));

    await controller.addToCart(product, 1, productPortionId: 99);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(cart.additions, 0);
    await controller.addToCart(product, 0);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(cart.additions, 0);
  });
}
