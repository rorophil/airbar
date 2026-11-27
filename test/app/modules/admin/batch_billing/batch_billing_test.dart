import 'package:airbar/app/modules/admin/batch_billing/batch_billing_controller.dart';
import 'package:airbar/app/modules/admin/batch_billing/batch_billing_view.dart';
import 'package:airbar/app/data/repositories/category_repository.dart';
import 'package:airbar/app/data/repositories/product_repository.dart';
import 'package:airbar/app/data/repositories/transaction_repository.dart';
import 'package:airbar/app/data/repositories/user_repository.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar/app/services/server_config_service.dart';
import 'package:airbar/app/services/storage_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestBatchBillingController extends BatchBillingController {
  @override
  Future<void> load() async {
    loading.value = false;
  }
}

class FakeStorage extends StorageService {
  // The fake must not initialize the real storage service.
  @override
  // ignore: must_call_super
  Future<void> onInit() async {}
}

class FakeAuth extends AuthService {
  // The fake must not clear the real authentication session.
  @override
  // ignore: must_call_super
  void onInit() {}
  @override
  Future<void> refreshUser() async {}
}

class FakeServer extends ServerConfigService {
  // The fake must not load the real server configuration.
  @override
  // ignore: must_call_super
  Future<void> onInit() async {}
  @override
  String get serverUrl => 'http://example.invalid/';
}

class FakeUsers extends UserRepository {
  FakeUsers(this.items);
  final List<User> items;
  @override
  Future<List<dynamic>> getAllUsers() async => items;
}

class FakeProducts extends ProductRepository {
  FakeProducts(this.items);
  final List<Product> items;
  @override
  Future<List<dynamic>> getActiveProducts({bool forceRefresh = false}) async =>
      items;
}

class FakeCategories extends CategoryRepository {
  FakeCategories(this.items);
  final List<ProductCategory> items;
  final refreshes = <bool>[];
  @override
  Future<List<dynamic>> getAllCategories({bool forceRefresh = false}) async {
    refreshes.add(forceRefresh);
    return items;
  }
}

class FakeTransactions extends TransactionRepository {
  final keys = <String>[];
  final cancellations = <String>[];
  bool failNext = true;
  @override
  Future<List<Transaction>> chargeBatch({
    required String requestKey,
    required int adminId,
    required String adminPin,
    required List<BatchBillingLine> lines,
  }) async {
    expect(adminPin, '1234');
    keys.add(requestKey);
    if (failNext) {
      failNext = false;
      throw Exception('Connexion perdue');
    }
    return [
      Transaction(
        id: 1,
        userId: lines.first.userId,
        type: TransactionType.purchase,
        totalAmount: 5,
        timestamp: DateTime(2026),
        balanceAfter: -5,
      ),
    ];
  }

  @override
  Future<List<Transaction>> cancelBatch({
    required String requestKey,
    required int adminId,
    required String adminPin,
    required List<BatchBillingLine> lines,
  }) async {
    expect(adminPin, '1234');
    cancellations.add(requestKey);
    return [];
  }
}

void main() {
  tearDown(Get.reset);

  testWidgets('prévoit le stock cumulé et signale les insuffisances', (
    tester,
  ) async {
    final controller = Get.put<BatchBillingController>(
      TestBatchBillingController(),
    );
    final now = DateTime(2026);
    final meal = Product(
      id: 1,
      name: 'Repas',
      price: 5,
      categoryId: 1,
      stockQuantity: 1,
      trackStock: true,
      createdAt: now,
      updatedAt: now,
    );
    final bulk = Product(
      id: 2,
      name: 'Bière',
      price: 0,
      categoryId: 1,
      stockQuantity: 1,
      trackStock: true,
      isBulkProduct: true,
      bulkTotalQuantity: 6,
      currentUnitRemaining: 1,
      bulkUnit: 'litres',
      createdAt: now,
      updatedAt: now,
    );
    final untracked = Product(
      id: 3,
      name: 'Café',
      price: 1,
      categoryId: 1,
      trackStock: false,
      createdAt: now,
      updatedAt: now,
    );
    final large = ProductPortion(
      id: 1,
      productId: 2,
      name: '50 cl',
      quantity: 0.5,
      price: 2,
      createdAt: now,
      updatedAt: now,
    );
    final small = ProductPortion(
      id: 2,
      productId: 2,
      name: '25 cl',
      quantity: 0.25,
      price: 1,
      createdAt: now,
      updatedAt: now,
    );
    controller.products.assignAll([meal, bulk, untracked]);
    controller.portions[2] = [large, small];
    controller.toggleUser(1, true);
    controller.toggleUser(2, true);
    controller.toggleUser(2, false);
    controller.selections.assignAll([
      BillingSelection(1, meal, null, 1),
      BillingSelection(2, meal, null, 1),
      BillingSelection(1, bulk, large, 1),
      BillingSelection(2, bulk, large, 1),
      BillingSelection(1, bulk, small, 1),
    ]);
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GetMaterialApp(home: BatchBillingView()));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Stock actuel estimé : 1 unités'),
      findsOneWidget,
    );
    expect(find.textContaining('Après le lot : -1 unités'), findsOneWidget);
    expect(find.text('Stock insuffisant pour ce lot'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(
      find.textContaining('Stock actuel estimé : 7 litres'),
      findsOneWidget,
    );
    expect(find.textContaining('Après le lot : 5.75 litres'), findsOneWidget);
    expect(
      find.textContaining(
        'Actuellement : 1 unité(s) complète(s), unité entamée : 1 / 6 litres',
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'Prévision : 0 unité(s) complète(s), unité entamée : 5.75 / 6 litres',
      ),
      findsOneWidget,
    );
    final coffee = find.widgetWithText(ListTile, 'Café');
    expect(
      find.descendant(of: coffee, matching: find.textContaining('Stock')),
      findsNothing,
    );

    controller.changeQuantity(
      controller.selections.firstWhere(
        (line) => line.product.id == meal.id && line.userId == 2,
      ),
      -1,
    );
    controller.changeQuantity(
      controller.selections.firstWhere(
        (line) => line.product.id == bulk.id && line.portion?.id == large.id,
      ),
      20,
    );
    await tester.pump();
    expect(find.textContaining('Après le lot : 0 unités'), findsOneWidget);
    expect(find.textContaining('Après le lot : -4.25 litres'), findsOneWidget);
    expect(find.text('Stock insuffisant pour ce lot'), findsOneWidget);
    expect(find.textContaining('Prévision :'), findsNothing);
    tester.view.physicalSize = const Size(375, 812);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Produits et portions'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    controller.pending.value = {'preview': <dynamic>[]};
    await tester.pump();
    expect(
      find.textContaining('Prévision indisponible : demande en attente.'),
      findsNWidgets(2),
    );
    expect(find.text('Stock insuffisant pour ce lot'), findsNothing);
    expect(
      find.textContaining('Actuellement : 1 unité(s) complète(s)'),
      findsOneWidget,
    );
    expect(find.textContaining('Prévision :'), findsNothing);
  });

  testWidgets('prévoit les unités ouvertes selon la quantité servie', (
    tester,
  ) async {
    final controller = Get.put<BatchBillingController>(
      TestBatchBillingController(),
    );
    final now = DateTime(2026);
    final bulk = Product(
      id: 1,
      name: 'Fût',
      price: 0,
      categoryId: 1,
      isBulkProduct: true,
      trackStock: true,
      stockQuantity: 3,
      bulkTotalQuantity: 6,
      currentUnitRemaining: 2,
      bulkUnit: 'litres',
      createdAt: now,
      updatedAt: now,
    );
    final portion = ProductPortion(
      id: 1,
      productId: 1,
      name: '1 litre',
      quantity: 1,
      price: 1,
      createdAt: now,
      updatedAt: now,
    );
    controller.products.add(bulk);
    controller.selections.add(BillingSelection(1, bulk, portion, 1));
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GetMaterialApp(home: BatchBillingView()));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        'Prévision : 3 unité(s) complète(s), unité entamée : 1 / 6 litres',
      ),
      findsOneWidget,
    );
    for (final (quantity, expected) in [
      (2, 'Prévision : 3 unité(s) complète(s), unité entamée : 0 / 6 litres'),
      (3, 'Prévision : 2 unité(s) complète(s), unité entamée : 5 / 6 litres'),
      (14, 'Prévision : 1 unité(s) complète(s), unité entamée : 0 / 6 litres'),
      (20, 'Prévision : 0 unité(s) complète(s), unité entamée : 0 / 6 litres'),
    ]) {
      controller.selections[0] = BillingSelection(1, bulk, portion, quantity);
      await tester.pump();
      expect(find.textContaining(expected), findsOneWidget);
    }
    controller.selections.clear();
    await tester.pump();
    expect(
      find.textContaining(
        'Prévision : 3 unité(s) complète(s), unité entamée : 2 / 6 litres',
      ),
      findsOneWidget,
    );
  });

  testWidgets('filtre indépendamment les membres et les produits', (
    tester,
  ) async {
    final controller = Get.put<BatchBillingController>(
      TestBatchBillingController(),
    );
    final now = DateTime(2026);
    User member(int id, String name) => User(
      id: id,
      email: '$id@example.invalid',
      passwordHash: '',
      role: UserRole.user,
      pin: '',
      firstName: name,
      lastName: 'Test',
      createdAt: now,
      updatedAt: now,
    );
    Product product(int id, String name, int categoryId) => Product(
      id: id,
      name: name,
      price: 5,
      categoryId: categoryId,
      createdAt: now,
      updatedAt: now,
    );
    controller.users.assignAll([member(1, 'Alice'), member(2, 'Bob')]);
    controller.products.assignAll([
      product(1, 'Repas', 1),
      product(2, 'Café', 2),
    ]);
    controller.categories.assignAll([
      ProductCategory(id: 1, name: 'Cuisine', createdAt: now, updatedAt: now),
      ProductCategory(id: 2, name: 'Boissons', createdAt: now, updatedAt: now),
    ]);
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GetMaterialApp(home: BatchBillingView()));
    await tester.pumpAndSettle();

    final memberSearch = find.widgetWithText(TextField, 'Rechercher un membre');
    final productSearch = find.widgetWithText(
      TextField,
      'Rechercher un produit',
    );
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Alice Test'));
    await tester.pump();
    await tester.enterText(memberSearch, 'BO');
    await tester.pump();
    expect(find.widgetWithText(CheckboxListTile, 'Alice Test'), findsNothing);
    expect(find.widgetWithText(CheckboxListTile, 'Bob Test'), findsOneWidget);
    expect(controller.selected, contains(1));

    await tester.enterText(productSearch, 'CAF');
    await tester.pump();
    expect(find.widgetWithText(ListTile, 'Repas'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Café'), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Bob Test'), findsOneWidget);
    await tester.enterText(productSearch, 'absent');
    await tester.pump();
    expect(find.text('Aucun produit trouvé'), findsOneWidget);
    await tester.enterText(memberSearch, 'absent');
    await tester.pump();
    expect(find.text('Aucun membre trouvé'), findsOneWidget);
    await tester.enterText(memberSearch, '');
    await tester.enterText(productSearch, '');
    await tester.pump();
    expect(find.widgetWithText(CheckboxListTile, 'Alice Test'), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Bob Test'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Repas'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Café'), findsOneWidget);
    expect(controller.selected, contains(1));
    controller.selections.add(
      BillingSelection(1, controller.products.first, null, 1),
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Boissons'));
    await tester.pump();
    expect(find.widgetWithText(ListTile, 'Repas'), findsNothing);
    expect(find.widgetWithText(ListTile, 'Café'), findsOneWidget);
    expect(controller.selections, hasLength(1));
    await tester.enterText(productSearch, 'rep');
    await tester.pump();
    expect(find.text('Aucun produit trouvé'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Tous'));
    await tester.pump();
    expect(find.widgetWithText(ListTile, 'Repas'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Café'), findsNothing);
    await tester.enterText(productSearch, '');
    await tester.pump();
    expect(find.widgetWithText(ListTile, 'Café'), findsOneWidget);
    tester.view.physicalSize = const Size(375, 812);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Cuisine'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Cuisine'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Repas'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Café'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('affecte un produit au groupe puis ajuste chaque membre', (
    tester,
  ) async {
    final controller = Get.put(TestBatchBillingController());
    Get.put<BatchBillingController>(controller);
    final now = DateTime(2026);
    User member(int id, String firstName) => User(
      id: id,
      email: '$id@example.invalid',
      passwordHash: '',
      role: UserRole.user,
      pin: '',
      firstName: firstName,
      lastName: 'Test',
      balance: 1,
      createdAt: now,
      updatedAt: now,
    );
    controller.users.assignAll([member(1, 'Alice'), member(2, 'Bob')]);
    controller.products.add(
      Product(
        id: 1,
        name: 'Repas',
        price: 5,
        categoryId: 1,
        createdAt: now,
        updatedAt: now,
      ),
    );
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GetMaterialApp(home: BatchBillingView()));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Repas'));
    await tester.pumpAndSettle();
    expect(find.text('Sélection requise'), findsOneWidget);
    expect(find.text('Confirmer les membres'), findsNothing);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Alice Test'));
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Bob Test'));
    await tester.pump();
    await tester.ensureVisible(find.text('Vérifier et facturer'));
    await tester.tap(find.text('Vérifier et facturer'));
    await tester.pump();
    expect(find.text('Sélection incomplète'), findsOneWidget);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(ListTile, 'Repas'));
    await tester.tap(find.widgetWithText(ListTile, 'Repas'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmer les membres'), findsOneWidget);
    await tester.tap(find.text('Modifier les membres'));
    await tester.pumpAndSettle();
    expect(controller.selections, isEmpty);
    expect(controller.membersLocked.value, isFalse);
    await tester.tap(find.widgetWithText(ListTile, 'Repas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, continuer'));
    await tester.pumpAndSettle();
    expect(controller.membersLocked.value, isTrue);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'Alice Test'),
          )
          .onChanged,
      isNull,
    );
    controller.toggleUser(1, false);
    expect(controller.selected, contains(1));
    expect(controller.selections.length, 2);
    expect(controller.userTotal(1), 5);
    expect(controller.userTotal(2), 5);
    expect(find.textContaining('solde estimé -4.00 €'), findsNWidgets(2));
    await tester.tap(find.widgetWithText(ListTile, 'Repas'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmer les membres'), findsNothing);
    expect(controller.userTotal(1), 10);
    expect(controller.userTotal(2), 10);
    controller.changeQuantity(controller.selections.first, -1);
    controller.changeQuantity(controller.selections.last, -1);
    controller.changeQuantity(controller.selections.first, 1);
    await tester.pump();
    expect(controller.userTotal(1), 10);
    expect(controller.userTotal(2), 5);
    expect(find.text('Total estimé : 15.00 €'), findsOneWidget);
    await tester.ensureVisible(find.text('Réinitialiser les sélections'));
    await tester.tap(find.text('Réinitialiser les sélections'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(controller.selections, hasLength(2));
    await tester.tap(find.text('Réinitialiser les sélections'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Réinitialiser'));
    await tester.pumpAndSettle();
    expect(controller.selected, isEmpty);
    expect(controller.selections, isEmpty);
    expect(controller.membersLocked.value, isFalse);
    await tester.ensureVisible(
      find.widgetWithText(CheckboxListTile, 'Alice Test'),
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'Alice Test'),
          )
          .onChanged,
      isNotNull,
    );
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Alice Test'));
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(ListTile, 'Repas'));
    await tester.tap(find.widgetWithText(ListTile, 'Repas'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmer les membres'), findsOneWidget);
    await tester.tap(find.text('Modifier les membres'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(375, 812);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Produits et portions'), findsOneWidget);
  });

  testWidgets('confirme également les membres avant une portion', (
    tester,
  ) async {
    final controller = Get.put<BatchBillingController>(
      TestBatchBillingController(),
    );
    final now = DateTime(2026);
    final bulk = Product(
      id: 1,
      name: 'Bière',
      price: 0,
      categoryId: 1,
      isBulkProduct: true,
      bulkTotalQuantity: 6,
      createdAt: now,
      updatedAt: now,
    );
    final portion = ProductPortion(
      id: 2,
      productId: 1,
      name: '50 cl',
      quantity: 0.5,
      price: 2,
      createdAt: now,
      updatedAt: now,
    );
    controller.products.add(bulk);
    controller.portions[1] = [portion];
    controller.toggleUser(1, true);
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const GetMaterialApp(home: BatchBillingView()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bière'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50 cl'));
    await tester.pumpAndSettle();
    expect(find.text('Confirmer les membres'), findsOneWidget);
    await tester.tap(find.text('Oui, continuer'));
    await tester.pumpAndSettle();
    expect(controller.membersLocked.value, isTrue);
    expect(controller.selections.single.portion?.id, 2);
  });

  testWidgets('reprend la même demande après redémarrage', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026);
    final admin = User(
      id: 1,
      email: 'admin@example.invalid',
      passwordHash: '',
      role: UserRole.admin,
      pin: '',
      firstName: 'Admin',
      lastName: 'Test',
      createdAt: now,
      updatedAt: now,
    );
    final member = User(
      id: 2,
      email: 'member@example.invalid',
      passwordHash: '',
      role: UserRole.user,
      pin: '',
      firstName: 'Membre',
      lastName: 'Test',
      createdAt: now,
      updatedAt: now,
    );
    final product = Product(
      id: 1,
      name: 'Repas',
      price: 5,
      categoryId: 1,
      createdAt: now,
      updatedAt: now,
    );
    Get.put<StorageService>(FakeStorage());
    Get.put<UserRepository>(FakeUsers([admin, member]));
    Get.put<ProductRepository>(FakeProducts([product]));
    final categories = FakeCategories([
      ProductCategory(id: 1, name: 'Repas', createdAt: now, updatedAt: now),
    ]);
    Get.put<CategoryRepository>(categories);
    Get.put<AuthService>(FakeAuth()..currentUser.value = admin);
    Get.put<ServerConfigService>(FakeServer());
    final repository =
        Get.put<TransactionRepository>(FakeTransactions()) as FakeTransactions;
    var controller = Get.put<BatchBillingController>(BatchBillingController());
    await tester.pumpWidget(const GetMaterialApp(home: BatchBillingView()));
    await tester.pumpAndSettle();
    expect(categories.refreshes, [true]);
    expect(controller.categories.single.name, 'Repas');
    controller.toggleUser(2, true);
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(ListTile, 'Repas'));
    await tester.tap(find.widgetWithText(ListTile, 'Repas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, continuer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Vérifier et facturer'));
    await tester.tap(find.text('Vérifier et facturer'));
    await tester.pumpAndSettle();
    final pinField = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(pinField).obscureText, isTrue);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Confirmer'))
          .onPressed,
      isNull,
    );
    await tester.enterText(pinField, '12ab');
    await tester.pump();
    expect(tester.testTextInput.editingState!['text'], '12');
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Confirmer'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('Afficher'));
    await tester.pump();
    expect(tester.widget<TextField>(pinField).obscureText, isFalse);
    await tester.tap(find.byTooltip('Masquer'));
    await tester.enterText(pinField, '12345');
    await tester.pump();
    expect(tester.widget<TextField>(pinField).obscureText, isTrue);
    expect(tester.testTextInput.editingState!['text'], '1234');
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Confirmer'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(controller.pending.value, isNotNull);
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString('pending_batch_billing_v1');
    expect(stored, isNotNull);
    expect(stored, isNot(contains('"adminPin"')));

    await tester.pumpWidget(const SizedBox());
    Get.delete<BatchBillingController>(force: true);
    controller = Get.put<BatchBillingController>(BatchBillingController());
    await tester.pumpWidget(const GetMaterialApp(home: BatchBillingView()));
    await tester.pumpAndSettle();
    expect(controller.pending.value, isNotNull);
    expect(find.text('Membre Test — Repas'), findsOneWidget);
    await tester.ensureVisible(find.text('Reprendre la demande'));
    await tester.tap(find.text('Reprendre la demande'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.pump();
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(repository.keys, hasLength(2));
    expect(repository.keys.first, repository.keys.last);
    expect(prefs.getString('pending_batch_billing_v1'), isNull);
    expect(controller.result.single.totalAmount, 5);
    expect(controller.membersLocked.value, isFalse);
    controller.selectedCategoryId.value = 1;
    categories.items.clear();
    await controller.load();
    await tester.pumpAndSettle();
    expect(controller.selectedCategoryId.value, isNull);
    expect(categories.refreshes.every((refresh) => refresh), isTrue);

    repository.failNext = true;
    controller.toggleUser(2, true);
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(ListTile, 'Repas'));
    await tester.tap(find.widgetWithText(ListTile, 'Repas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, continuer'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Vérifier et facturer'));
    await tester.tap(find.text('Vérifier et facturer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.pump();
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(controller.pending.value, isNotNull);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Réinitialiser les sélections'),
          )
          .onPressed,
      isNull,
    );
    await controller.resetSelections();
    expect(controller.selections, hasLength(1));
    await tester.ensureVisible(find.text('Annuler la demande en attente'));
    await tester.tap(find.text('Annuler la demande en attente'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '1234');
    await tester.pump();
    await tester.tap(find.text('Confirmer'));
    await tester.pumpAndSettle();
    expect(repository.cancellations, [repository.keys.last]);
    expect(prefs.getString('pending_batch_billing_v1'), isNull);
    expect(controller.selections, hasLength(1));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
