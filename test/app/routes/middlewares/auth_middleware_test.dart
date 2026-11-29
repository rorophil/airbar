import 'package:airbar/app/routes/app_routes.dart';
import 'package:airbar/app/routes/middlewares/admin_middleware.dart';
import 'package:airbar/app/routes/middlewares/auth_middleware.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../test_support.dart';

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  final now = DateTime(2026);
  late TestAuthService auth;

  setUpAll(configureStoragePlugin);

  setUp(() {
    Get.testMode = true;
    auth = TestAuthService();
    Get.put<AuthService>(auth);
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  User user(UserRole role) => User(
    id: 1,
    email: 'member@example.invalid',
    passwordHash: '',
    role: role,
    pin: '',
    firstName: 'Alex',
    lastName: 'Membre',
    createdAt: now,
    updatedAt: now,
  );

  testWidgets('redirige selon l’authentification et le rôle', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));

    expect(AuthMiddleware().redirect('/shop')?.name, AppRoutes.LOGIN);
    expect(AdminMiddleware().redirect('/admin')?.name, AppRoutes.LOGIN);

    auth
      ..currentUser.value = user(UserRole.user)
      ..isAuthenticated.value = true;
    expect(AuthMiddleware().redirect('/shop'), isNull);
    expect(AdminMiddleware().redirect('/admin')?.name, AppRoutes.USER_SHOP);

    auth.currentUser.value = user(UserRole.admin);
    expect(AdminMiddleware().redirect('/admin'), isNull);

    Get.closeAllSnackbars();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
