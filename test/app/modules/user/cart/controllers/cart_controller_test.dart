import 'package:airbar/app/data/repositories/cart_repository.dart';
import 'package:airbar/app/data/repositories/product_portion_repository.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/modules/user/cart/controllers/cart_controller.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../../test_support.dart';

class TestCartController extends CartController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> refreshUser() async {}
}

class FakeCartRepository extends CartRepository {
  List<CartItem> items = [];
  final updates =
      <({int userId, int productId, int quantity, int? portionId})>[];

  @override
  Future<List<dynamic>> getUserCart(int userId) async => items;

  @override
  Future<dynamic> updateCartItem({
    required int userId,
    required int productId,
    required int quantity,
    int? productPortionId,
  }) async {
    updates.add((
      userId: userId,
      productId: productId,
      quantity: quantity,
      portionId: productPortionId,
    ));
    items = items
        .map(
          (item) => item.productId == productId
              ? item.copyWith(quantity: quantity)
              : item,
        )
        .toList();
  }
}

class FakeProductRepository extends ProductRepository {
  FakeProductRepository(this.products);
  final Map<int, Product> products;

  @override
  Future<dynamic> getProductById(int productId) async => products[productId];
}

class FakePortionRepository extends ProductPortionRepository {
  FakePortionRepository(this.portions);
  final Map<int, ProductPortion> portions;

  @override
  Future<ProductPortion?> getPortionById(int portionId) async =>
      portions[portionId];
}

void main() {
  final now = DateTime(2026);
  late FakeCartRepository cartRepository;
  late TestAuthService authService;
  late CartController controller;
  late Product product;
  late ProductPortion portion;

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    Get.put<StorageService>(MemoryStorageService());
    cartRepository = FakeCartRepository();
    product = Product(
      id: 8,
      name: 'Bière',
      price: 4,
      categoryId: 1,
      stockQuantity: 2,
      trackStock: true,
      createdAt: now,
      updatedAt: now,
    );
    portion = ProductPortion(
      id: 3,
      productId: 8,
      name: '50 cl',
      quantity: 0.5,
      price: 2.5,
      createdAt: now,
      updatedAt: now,
    );
    authService = TestAuthService()
      ..currentUser.value = User(
        id: 12,
        email: 'member@example.invalid',
        passwordHash: '',
        role: UserRole.user,
        pin: '',
        firstName: 'Alex',
        lastName: 'Membre',
        createdAt: now,
        updatedAt: now,
      );
    Get.put<CartRepository>(cartRepository);
    Get.put<ProductRepository>(FakeProductRepository({product.id!: product}));
    Get.put<ProductPortionRepository>(
      FakePortionRepository({portion.id!: portion}),
    );
    Get.put<AuthService>(authService);
    controller = Get.put(TestCartController());
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  CartItem cartItem({int quantity = 1}) => CartItem(
    userId: 12,
    productId: product.id!,
    productPortionId: portion.id,
    quantity: quantity,
    addedAt: now,
  );

  testWidgets('met à jour la quantité et recalcule le total', (tester) async {
    cartRepository.items = [cartItem()];
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));

    await controller.updateQuantity(
      CartItemWithProduct(cartItem(), product, portion),
      2,
    );

    expect(cartRepository.updates, [
      (userId: 12, productId: 8, quantity: 2, portionId: 3),
    ]);
    expect(controller.cartItems.single.quantity, 2);
    expect(controller.total.value, 5);
  });

  testWidgets('refuse une quantité qui dépasse le stock vrac total', (
    tester,
  ) async {
    product
      ..isBulkProduct = true
      ..stockQuantity = 1
      ..bulkTotalQuantity = 1
      ..currentUnitRemaining = 0.25
      ..bulkUnit = 'litres';
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));

    await controller.updateQuantity(
      CartItemWithProduct(cartItem(), product, portion),
      4,
    );

    expect(cartRepository.updates, isEmpty);
    Get.closeAllSnackbars();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
