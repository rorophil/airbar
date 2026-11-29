import 'package:airbar/app/core/constants/app_constants.dart';
import 'package:airbar/app/services/auth_service.dart';
import 'package:airbar_backend_client/airbar_backend_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import '../test_support.dart';

void main() {
  late GetStorage storage;

  setUpAll(() async {
    await configureStoragePlugin();
    await GetStorage.init();
  });

  setUp(() async {
    storage = GetStorage();
    await storage.erase();
  });

  tearDown(() async {
    await storage.erase();
  });

  User createUser(UserRole role) => User(
    id: 1,
    email: 'member@example.invalid',
    passwordHash: '',
    role: role,
    pin: '',
    firstName: 'Alex',
    lastName: 'Membre',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  test('efface la session persistée à l’initialisation', () {
    storage.write(AppConstants.storageKeyUser, {'id': 42});
    storage.write(AppConstants.storageKeyToken, 'old-token');

    final service = AuthService()..onInit();

    expect(storage.read(AppConstants.storageKeyUser), isNull);
    expect(storage.read(AppConstants.storageKeyToken), isNull);
    expect(service.currentUser.value, isNull);
    expect(service.isAuthenticated.value, isFalse);
  });

  test('met à jour le rôle et persiste l’utilisateur courant', () {
    final service = AuthService();

    service.setUser(createUser(UserRole.admin));

    expect(service.isAuthenticated.value, isTrue);
    expect(service.isAdmin, isTrue);
    expect(service.isRegularUser, isFalse);
    expect(
      storage.read<Map<String, dynamic>>(AppConstants.storageKeyUser),
      isNotNull,
    );

    service.setUser(createUser(UserRole.user));

    expect(service.isAdmin, isFalse);
    expect(service.isRegularUser, isTrue);
  });

  test('la déconnexion supprime utilisateur et token', () {
    final service = AuthService();
    service.setUser(createUser(UserRole.user));
    storage.write(AppConstants.storageKeyToken, 'session-token');

    service.clearUser();

    expect(service.currentUser.value, isNull);
    expect(service.isAuthenticated.value, isFalse);
    expect(storage.read(AppConstants.storageKeyUser), isNull);
    expect(storage.read(AppConstants.storageKeyToken), isNull);
  });
}
