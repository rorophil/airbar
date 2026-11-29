import 'package:airbar/app/modules/cashier/controllers/cashier_receipt_controller.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../../test_support.dart';

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestCashierReceiptController extends CashierReceiptController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  final now = DateTime(2026);
  late TestAuthService auth;
  late CashierReceiptController controller;

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    auth = TestAuthService();
    Get.put<AuthService>(auth);
    controller = Get.put(TestCashierReceiptController());
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  test('affiche le nom du vendeur connecté ou un libellé de repli', () {
    expect(controller.sellerName, 'Inconnu');

    auth.currentUser.value = User(
      id: 2,
      email: 'seller@example.invalid',
      passwordHash: '',
      role: UserRole.user,
      pin: '',
      firstName: 'Alex',
      lastName: 'Vendeur',
      createdAt: now,
      updatedAt: now,
    );

    expect(controller.sellerName, 'Alex Vendeur');
  });
}
