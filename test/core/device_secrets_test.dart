import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/device_secrets.dart';

void main() {
  test('first launch creates a 32-byte database key and keeps it', () async {
    FlutterSecureStorage.setMockInitialValues({});

    final first = await loadDeviceSecrets();
    final again = await loadDeviceSecrets();

    expect(first.databaseKey, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(again.databaseKey, first.databaseKey);
    expect(again.hlcNode, first.hlcNode);
  });

  test('each device gets its own key and HLC node', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final a = await loadDeviceSecrets();
    FlutterSecureStorage.setMockInitialValues({});
    final b = await loadDeviceSecrets();

    expect(b.databaseKey, isNot(a.databaseKey));
    expect(b.hlcNode, isNot(a.hlcNode));
  });
}
