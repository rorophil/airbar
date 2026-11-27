import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:airbar/app/services/storage_service.dart';

Future<void> configureStoragePlugin() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'getApplicationDocumentsDirectory') {
          return '/tmp/airbar-get-storage-test';
        }
        return null;
      });
}

class MemoryStorageService extends StorageService {
  final Map<String, dynamic> values = {};

  @override
  // ignore: must_call_super
  Future<void> onInit() async {}

  @override
  T? read<T>(String key) {
    final value = values[key];
    return value is T ? value : null;
  }

  @override
  void write(String key, dynamic value) {
    values[key] = value;
  }

  @override
  void remove(String key) {
    values.remove(key);
  }
}
