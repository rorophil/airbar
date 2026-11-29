import 'package:airbar/app/routes/app_routes.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar/app/services/inactivity_service.dart';
import 'package:airbar/app/services/server_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../test_support.dart';

class TestAuthService extends AuthService {
  int clearCount = 0;

  @override
  // ignore: must_call_super
  void onInit() {}

  @override
  void clearUser() {
    clearCount++;
    currentUser.value = null;
    isAuthenticated.value = false;
  }
}

class TestServerConfigService extends ServerConfigService {
  @override
  // ignore: must_call_super
  Future<void> onInit() async {}

  @override
  int get inactivityTimeoutMinutes => timeoutMinutes;

  int timeoutMinutes = 1;
}

void main() {
  late TestAuthService auth;
  late TestServerConfigService config;
  late InactivityService service;

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    auth = TestAuthService()..isAuthenticated.value = true;
    config = TestServerConfigService();
    Get.put<AuthService>(auth);
    Get.put<ServerConfigService>(config);
    service = Get.put(InactivityService());
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  testWidgets('repousse la déconnexion après une nouvelle activité', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        getPages: [
          GetPage(name: AppRoutes.LOGIN, page: () => const SizedBox()),
        ],
        home: const SizedBox(),
      ),
    );

    service.resetTimer();
    await tester.pump(const Duration(seconds: 30));
    service.resetTimer();
    await tester.pump(const Duration(seconds: 30));

    expect(auth.clearCount, 0);

    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();

    expect(auth.clearCount, 1);
    expect(auth.isAuthenticated.value, isFalse);
    expect(Get.currentRoute, AppRoutes.LOGIN);

    Get.closeAllSnackbars();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('ne déconnecte pas si le délai est désactivé', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    config.timeoutMinutes = 0;

    service.resetTimer();
    await tester.pump(const Duration(minutes: 2));

    expect(auth.clearCount, 0);
    expect(auth.isAuthenticated.value, isTrue);
  });
}
