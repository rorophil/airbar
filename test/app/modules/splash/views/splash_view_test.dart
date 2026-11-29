import 'package:airbar/app/core/values/app_strings.dart';
import 'package:airbar/app/modules/splash/controllers/splash_controller.dart';
import 'package:airbar/app/modules/splash/views/splash_view.dart';
import 'package:airbar/app/services/auth_service.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import '../../../test_support.dart';

class TestSplashController extends SplashController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    Get.put<AuthService>(TestAuthService());
    Get.put<SplashController>(TestSplashController());
  });

  tearDown(() async {
    Get.reset();
    Get.testMode = false;
  });

  testWidgets('affiche l’identité de l’application et son chargement', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SplashView()));

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.appTagLine), findsOneWidget);
    expect(find.byIcon(Icons.local_bar), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
