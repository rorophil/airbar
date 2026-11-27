import 'package:airbar/app/data/repositories/user_repository.dart';
import 'package:airbar/app/core/constants/app_constants.dart';
import 'package:airbar/app/modules/admin/users/controllers/user_credit_controller.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../../../test_support.dart';

class TestAuthService extends AuthService {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class TestUserCreditController extends UserCreditController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class FakeUserRepository extends UserRepository {
  final adjustments = <({int userId, double amount, String? notes})>[];
  User? refreshedUser;
  int refreshCount = 0;
  bool refreshFails = false;
  bool shouldFail = false;

  @override
  Future<dynamic> creditAccount({
    required int userId,
    required double amount,
    String? notes,
  }) async {
    adjustments.add((userId: userId, amount: amount, notes: notes));
    if (shouldFail) throw Exception('Erreur de crédit');
  }

  @override
  Future<User?> getUserById(int userId) async {
    refreshCount++;
    if (refreshFails) throw Exception('Erreur de chargement');
    return refreshedUser;
  }
}

void main() {
  final now = DateTime(2026);
  late FakeUserRepository repository;
  late TestUserCreditController controller;
  late TestAuthService auth;

  setUpAll(() async {
    await configureStoragePlugin();
    await GetStorage.init();
  });

  setUp(() {
    Get.testMode = true;
    repository = FakeUserRepository();
    Get.put<UserRepository>(repository);
    auth = TestAuthService();
    Get.put<AuthService>(auth);
    controller = Get.put(TestUserCreditController());
    controller.user = User(
      id: 21,
      email: 'member@example.invalid',
      passwordHash: '',
      role: UserRole.user,
      pin: '',
      firstName: 'Alex',
      lastName: 'Membre',
      createdAt: now,
      updatedAt: now,
    );
  });

  tearDown(() {
    Get.reset();
    Get.testMode = false;
  });

  testWidgets('enregistre les crédits et débits avec les notes nettoyées', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));

    controller
      ..amountController.text = '25.50'
      ..notesController.text = '  Permanence  ';
    await controller.creditAccount();
    Get.closeAllSnackbars();
    await tester.pump();

    controller
      ..amountController.text = '-5'
      ..notesController.text = '  ';
    await controller.creditAccount();

    expect(repository.adjustments, [
      (userId: 21, amount: 25.5, notes: 'Permanence'),
      (userId: 21, amount: -5, notes: null),
    ]);
    expect(controller.isLoading.value, isFalse);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
  });

  testWidgets('refuse un montant nul sans appeler le repository', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    controller.amountController.text = '0';

    await controller.creditAccount();

    expect(repository.adjustments, isEmpty);
    expect(controller.isLoading.value, isFalse);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
  });

  testWidgets('actualise le solde connecté depuis le serveur', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    auth.setUser(controller.user!.copyWith(balance: 1));
    repository.refreshedUser = controller.user!.copyWith(balance: 27.5);
    controller.amountController.text = '5';

    await controller.creditAccount();

    expect(auth.currentUser.value!.balance, 27.5);
    expect(repository.refreshCount, 1);
    expect(
      GetStorage().read<Map<String, dynamic>>(
        AppConstants.storageKeyUser,
      )?['balance'],
      27.5,
    );
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
  });

  testWidgets('ne modifie pas le solde connecté pour un autre membre', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    auth.setUser(controller.user!.copyWith(id: 22, balance: 12));
    controller.amountController.text = '5';

    await controller.creditAccount();

    expect(auth.currentUser.value!.balance, 12);
    expect(repository.refreshCount, 0);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
  });

  testWidgets('signale un compte introuvable sans inventer de solde', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    auth.setUser(controller.user!.copyWith(balance: 12));
    controller.amountController.text = '5';

    await controller.creditAccount();
    await tester.pump();

    expect(auth.currentUser.value!.balance, 12);
    expect(find.textContaining('Nouveau solde indisponible'), findsOneWidget);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
  });

  testWidgets('signale un échec de rafraîchissement après le crédit', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    auth.setUser(controller.user!.copyWith(balance: 12));
    repository.refreshFails = true;
    controller.amountController.text = '5';

    await controller.creditAccount();
    await tester.pump();

    expect(repository.adjustments.length, 1);
    expect(auth.currentUser.value!.balance, 12);
    expect(find.textContaining('Nouveau solde indisponible'), findsOneWidget);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
  });

  testWidgets('ne modifie pas le solde connecté si le crédit échoue', (
    tester,
  ) async {
    await tester.pumpWidget(const GetMaterialApp(home: SizedBox()));
    auth.setUser(controller.user!.copyWith(balance: 12));
    repository.shouldFail = true;
    controller.amountController.text = '5';

    await controller.creditAccount();

    expect(auth.currentUser.value!.balance, 12);
    expect(repository.refreshCount, 0);
    Get.closeAllSnackbars();
    await tester.pumpAndSettle();
  });
}
