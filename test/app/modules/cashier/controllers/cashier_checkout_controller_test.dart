import 'package:airbar/app/modules/cashier/controllers/cashier_checkout_controller.dart';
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

class TestCashierCheckoutController extends CashierCheckoutController {
  @override
  // ignore: must_call_super
  void onInit() {
    cart = [];
    total = 0;
  }
}

void main() {
  late CashierCheckoutController controller;

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    Get.put<AuthService>(TestAuthService());
    controller = Get.put(TestCashierCheckoutController());
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  test('n’autorise la vente qu’avec un PIN numérique et un paiement', () {
    expect(controller.canProceed, isFalse);

    controller.updatePin('1234');
    expect(controller.canProceed, isFalse);

    controller.selectPaymentMethod(PaymentMethod.cash);
    expect(controller.canProceed, isTrue);

    controller.updatePin('123');
    expect(controller.canProceed, isFalse);

    controller.updatePin('12ab');
    expect(controller.canProceed, isFalse);

    controller.updatePin('1234');
    expect(controller.canProceed, isTrue);
  });

  test('bascule la visibilité du PIN', () {
    expect(controller.showPin.value, isFalse);
    controller.togglePinVisibility();
    expect(controller.showPin.value, isTrue);
    controller.togglePinVisibility();
    expect(controller.showPin.value, isFalse);
  });
}
