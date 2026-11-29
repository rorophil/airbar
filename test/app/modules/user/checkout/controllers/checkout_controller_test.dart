import 'package:airbar/app/data/repositories/transaction_repository.dart';
import 'package:airbar/app/modules/user/checkout/controllers/checkout_controller.dart';
import 'package:airbar/app/routes/app_routes.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../../test_support.dart';

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  Future<void> refreshUser() async {}
}

class FakeTransactionRepository extends TransactionRepository {
  final checkouts = <({int userId, String pin})>[];

  @override
  Future<dynamic> checkout({required int userId, required String pin}) async {
    checkouts.add((userId: userId, pin: pin));
  }
}

void main() {
  final now = DateTime(2026);
  late FakeTransactionRepository transactions;
  late TestAuthService auth;
  late CheckoutController controller;

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    transactions = FakeTransactionRepository();
    auth = TestAuthService()
      ..currentUser.value = User(
        id: 4,
        email: 'member@example.invalid',
        passwordHash: '',
        role: UserRole.user,
        pin: '',
        firstName: 'Alex',
        lastName: 'Membre',
        createdAt: now,
        updatedAt: now,
      );
    Get.put<TransactionRepository>(transactions);
    Get.put<AuthService>(auth);
    controller = Get.put(CheckoutController());
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  testWidgets('transmet le PIN et l’utilisateur puis efface le PIN', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        getPages: [
          GetPage(name: AppRoutes.USER_SHOP, page: () => const SizedBox()),
        ],
        home: const SizedBox(),
      ),
    );
    controller
      ..pinController.text = '1234'
      ..updatePin('1234');

    await controller.processCheckout();
    await tester.pumpAndSettle();

    expect(transactions.checkouts, [(userId: 4, pin: '1234')]);
    expect(controller.pin.value, isEmpty);
    expect(controller.pinController.text, isEmpty);
    expect(controller.isProcessing.value, isFalse);
    expect(Get.currentRoute, AppRoutes.USER_SHOP);
    Get.closeAllSnackbars();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
