import 'package:airbar/app/modules/login/controllers/login_controller.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../../test_support.dart';

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  late LoginController controller;

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    Get.put<AuthService>(TestAuthService());
    controller = Get.put(LoginController());
  });

  tearDown(() async {
    Get.reset();
    Get.testMode = false;
  });

  test('valide les adresses email et leurs cas limites', () {
    expect(controller.validateEmail(null), 'Veuillez entrer votre email');
    expect(controller.validateEmail(''), 'Veuillez entrer votre email');
    expect(controller.validateEmail('invalid'), 'Email invalide');
    expect(controller.validateEmail('member@example.invalid'), isNull);
  });

  test('valide un mot de passe non vide d’au moins six caractères', () {
    expect(
      controller.validatePassword(null),
      'Veuillez entrer votre mot de passe',
    );
    expect(
      controller.validatePassword('12345'),
      'Le mot de passe doit contenir au moins 6 caractères',
    );
    expect(controller.validatePassword('123456'), isNull);
  });

  test('bascule la visibilité du mot de passe', () {
    expect(controller.obscurePassword.value, isTrue);

    controller.togglePasswordVisibility();
    expect(controller.obscurePassword.value, isFalse);

    controller.togglePasswordVisibility();
    expect(controller.obscurePassword.value, isTrue);
  });
}
