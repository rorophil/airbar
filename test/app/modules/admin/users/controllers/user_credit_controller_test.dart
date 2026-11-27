import 'package:airbar/app/data/repositories/user_repository.dart';
import 'package:airbar/app/modules/admin/users/controllers/user_credit_controller.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

class TestUserCreditController extends UserCreditController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class FakeUserRepository extends UserRepository {
  final adjustments = <({int userId, double amount, String? notes})>[];

  @override
  Future<dynamic> creditAccount({
    required int userId,
    required double amount,
    String? notes,
  }) async {
    adjustments.add((userId: userId, amount: amount, notes: notes));
  }
}

void main() {
  final now = DateTime(2026);
  late FakeUserRepository repository;
  late TestUserCreditController controller;

  setUp(() {
    Get.testMode = true;
    repository = FakeUserRepository();
    Get.put<UserRepository>(repository);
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
}
