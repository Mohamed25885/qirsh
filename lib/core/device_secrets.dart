import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Per-device values kept in the Android Keystore or iOS Keychain (ADR 0008).
typedef DeviceSecrets = ({String databaseKey, String hlcNode});

/// This phone's Keystore or Keychain, as every secret here is kept.
const deviceStorage = FlutterSecureStorage(
  // Never wipe the store on a read error: that would lose the database key.
  aOptions: AndroidOptions(resetOnError: false),
  // Readable after the first unlock (so the app can start), and never copied
  // to another device by an iCloud or device restore.
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
);

/// Reads this device's secrets, creating them on first launch.
Future<DeviceSecrets> loadDeviceSecrets() async => (
  databaseKey: await _readOrCreate('database_key', _randomHexKey),
  hlcNode: await _readOrCreate('hlc_node', const Uuid().v4),
);

Future<String> _readOrCreate(String name, String Function() create) async {
  final existing = await deviceStorage.read(key: name);
  if (existing != null) return existing;
  final value = create();
  await deviceStorage.write(key: name, value: value);
  return value;
}

String _randomHexKey() {
  final random = Random.secure();
  return List.generate(
    32,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
