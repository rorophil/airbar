import 'package:airbar/app/data/repositories/cart_repository.dart';
import 'package:airbar/app/data/repositories/category_repository.dart';
import 'package:airbar/app/data/repositories/product_portion_repository.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/core/values/app_colors.dart';
import 'package:airbar/app/modules/cashier/controllers/cashier_controller.dart';
import 'package:airbar/app/modules/cashier/views/cashier_view.dart';
import 'package:airbar/app/modules/user/shop/controllers/shop_controller.dart';
import 'package:airbar/app/modules/user/shop/views/shop_view.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar/app/widgets/product_catalog_card.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../test_support.dart';

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestCashierController extends CashierController {
  final additions = <({int productId, int quantity, int? portionId})>[];

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void addToCashierCart(Product product, int quantity, {int? portionId}) {
    additions.add((
      productId: product.id!,
      quantity: quantity,
      portionId: portionId,
    ));
  }
}

class LiveCashierController extends CashierController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestShopController extends ShopController {
  final additions = <({int productId, int quantity, int? portionId})>[];

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> addToCart(
    Product product,
    int quantity, {
    int? productPortionId,
  }) async {
    additions.add((
      productId: product.id!,
      quantity: quantity,
      portionId: productPortionId,
    ));
  }
}

class LiveShopController extends ShopController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class RecordingCartRepository extends CartRepository {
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
  final now = DateTime(2026);
  final regular = Product(
    id: 1,
    name: 'Eau',
    description: 'Plate',
    price: 2,
    categoryId: 1,
    stockQuantity: 4,
    trackStock: true,
    createdAt: now,
    updatedAt: now,
  );
  final bulk = Product(
    id: 2,
    name: 'Bière',
    price: 0,
    categoryId: 1,
    stockQuantity: 0,
    trackStock: true,
    isBulkProduct: true,
    bulkUnit: 'L',
    bulkTotalQuantity: 6,
    currentUnitRemaining: 1,
    createdAt: now,
    updatedAt: now,
  );
  final portion = ProductPortion(
    id: 3,
    productId: 2,
    name: '25 cl',
    quantity: 0.25,
    price: 1.5,
    createdAt: now,
    updatedAt: now,
  );

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    Get.put<StorageService>(MemoryStorageService());
    Get.put<ProductRepository>(ProductRepository());
    Get.put<CategoryRepository>(CategoryRepository());
    Get.put<ProductPortionRepository>(ProductPortionRepository());
    Get.put<CartRepository>(RecordingCartRepository());
    Get.put<AuthService>(TestAuthService());
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  Future<void> showView(
    WidgetTester tester,
    Widget view, {
    Size size = const Size(1200, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(1024, 768),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (_, child) => GetMaterialApp(home: view),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final cashier in [false, true]) {
    testWidgets(
      '${cashier ? "caisse" : "boutique"} : ajout réel après fermeture du détail',
      (tester) async {
        Get.find<AuthService>().currentUser.value = User(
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
        LiveCashierController? cashierController;
        if (cashier) {
          final controller = Get.put(LiveCashierController());
          cashierController = controller;
          Get.put<CashierController>(controller);
          controller.products.assignAll([regular]);
        } else {
          final controller = Get.put(LiveShopController());
          Get.put<ShopController>(controller);
          controller.filteredProducts.assignAll([regular]);
        }
        await showView(
          tester,
          cashier ? const CashierView() : const ShopView(),
        );
        await tester.tap(find.text('Eau'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ajouter au panier'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        if (cashier) {
          expect(cashierController!.cashierCart.single.quantity, 1);
        } else {
          final cart = Get.find<CartRepository>() as RecordingCartRepository;
          expect(cart.additions, 1);
        }
      },
    );

    for (final size in [const Size(1200, 900), const Size(375, 812)]) {
      testWidgets(
        '${cashier ? "caisse" : "boutique"} : détail et portion (${size.width} px)',
        (tester) async {
          late final List<({int productId, int quantity, int? portionId})>
          additions;
          if (cashier) {
            final controller = Get.put(TestCashierController());
            Get.put<CashierController>(controller);
            controller.products.assignAll([regular, bulk]);
            controller.productPortions[2] = [portion];
            additions = controller.additions;
          } else {
            final controller = Get.put(TestShopController());
            Get.put<ShopController>(controller);
            controller.filteredProducts.assignAll([regular, bulk]);
            controller.productPortions[2] = [portion];
            additions = controller.additions;
          }
          await showView(
            tester,
            cashier ? const CashierView() : const ShopView(),
            size: size,
          );
          expect(
            find.byIcon(cashier ? Icons.shopping_bag : Icons.help_outline),
            findsWidgets,
          );
          final stockIcon = tester.widget<Icon>(
            find.descendant(
              of: find.byType(BulkProductCatalogCard),
              matching: find.byIcon(Icons.inventory_2),
            ),
          );
          expect(stockIcon.color, isNot(AppColors.stockOut));

          await tester.tap(find.text('Eau'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).last, '2');
          await tester.tap(find.text('Ajouter au panier').last);
          await tester.pumpAndSettle();
          expect(additions.single, (
            productId: 1,
            quantity: 2,
            portionId: null,
          ));

          await tester.tap(find.text('25 cl'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          await tester.enterText(find.byType(TextField).last, '3');
          await tester.tap(find.text('Ajouter au panier').last);
          await tester.pumpAndSettle();
          expect(additions.last, (productId: 2, quantity: 3, portionId: 3));
        },
      );
    }

    for (final trackStock in [false, true]) {
      testWidgets(
        '${cashier ? "caisse" : "boutique"} : stock ${trackStock ? "épuisé" : "non géré"}',
        (tester) async {
          final item = bulk.copyWith(
            trackStock: trackStock,
            currentUnitRemaining: 0,
          );
          if (cashier) {
            final controller = Get.put(TestCashierController());
            Get.put<CashierController>(controller);
            controller.products.assignAll([item]);
            controller.productPortions[2] = [portion];
          } else {
            final controller = Get.put(TestShopController());
            Get.put<ShopController>(controller);
            controller.filteredProducts.assignAll([item]);
            controller.productPortions[2] = [portion];
          }
          await showView(
            tester,
            cashier ? const CashierView() : const ShopView(),
          );
          final cartIcon = tester.widget<Icon>(
            find.descendant(
              of: find.byType(BulkProductCatalogCard),
              matching: find.byIcon(Icons.add_shopping_cart),
            ),
          );
          expect(
            cartIcon.color,
            trackStock
                ? (cashier ? AppColors.textSecondary : AppColors.textHint)
                : AppColors.primary,
          );
          await tester.tap(find.text('25 cl'));
          await tester.pumpAndSettle();
          expect(
            find.byType(AlertDialog),
            trackStock ? findsNothing : findsOneWidget,
          );
        },
      );
    }
  }
}
