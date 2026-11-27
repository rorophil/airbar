import 'package:airbar/app/services/server_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('charge les valeurs par défaut et construit l’URL HTTP', () async {
    final service = ServerConfigService();
    await service.onInit();

    expect(service.serverHost, ServerConfigService.defaultHost);
    expect(service.serverPort, ServerConfigService.defaultPort);
    expect(service.useHttps, isFalse);
    expect(service.serverUrl, 'http://localhost:8080/');
    expect(service.isDefaultConfig, isTrue);
  });

  test(
    'persiste la configuration et la recharge au démarrage suivant',
    () async {
      final service = ServerConfigService();
      await service.onInit();
      await service.saveServerConfig(
        host: 'airbar.example',
        port: 8443,
        useHttps: true,
      );
      await service.saveInactivityTimeout(12);

      expect(service.serverUrl, 'https://airbar.example:8443/');
      expect(service.inactivityTimeoutMinutes, 12);
      expect(service.isDefaultConfig, isFalse);

      final reloadedService = ServerConfigService();
      await reloadedService.onInit();
      expect(reloadedService.serverHost, 'airbar.example');
      expect(reloadedService.serverPort, 8443);
      expect(reloadedService.useHttps, isTrue);
      expect(reloadedService.inactivityTimeoutMinutes, 12);
    },
  );

  test('réinitialise les paramètres serveur aux valeurs par défaut', () async {
    final service = ServerConfigService();
    await service.onInit();
    await service.saveServerConfig(
      host: 'airbar.example',
      port: 8443,
      useHttps: true,
    );

    await service.resetToDefault();

    expect(service.isDefaultConfig, isTrue);
    expect(service.serverUrl, 'http://localhost:8080/');
  });
}
