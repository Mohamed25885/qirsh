import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:sodium/sodium_sumo.dart';

import 'device_secrets.dart';

/// What this phone keeps about App Lock (ADR 0042): never the PIN, only its
/// hash. There is one only while App Lock is on.
final class AppLock {
  const AppLock({
    required this.pinHash,
    required this.pinLength,
    this.fingerprint = false,
    this.failures = 0,
    this.lastFailure,
  });

  factory AppLock.fromJson(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    final last = m['lastFailure'] as int?;
    return AppLock(
      pinHash: m['pinHash'] as String,
      pinLength: m['pinLength'] as int,
      fingerprint: m['fingerprint'] as bool,
      failures: m['failures'] as int,
      lastFailure: last == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(last),
    );
  }

  /// The PIN's Argon2id hash, its salt and costs included.
  final String pinHash;

  /// How many digits the PIN has: as many dots as the lock screen shows.
  final int pinLength;

  /// Whether a fingerprint (or face) opens it too.
  final bool fingerprint;

  /// Wrong PINs in a row, and when the last one was.
  final int failures;
  final DateTime? lastFailure;

  /// How many wrong PINs are free before each next one has to wait.
  static const freeTries = 5;

  /// How long until the next try: nothing for the first [freeTries], then
  /// 30 seconds, doubling up to 16 minutes.
  Duration wait(DateTime now) {
    final last = lastFailure;
    if (failures < freeTries || last == null) return Duration.zero;
    final full = Duration(seconds: 30 << min(failures - freeTries, 5));
    final left = last.add(full).difference(now);
    return left > Duration.zero ? left : Duration.zero;
  }

  AppLock copyWith({bool? fingerprint, int? failures, DateTime? lastFailure}) =>
      AppLock(
        pinHash: pinHash,
        pinLength: pinLength,
        fingerprint: fingerprint ?? this.fingerprint,
        failures: failures ?? this.failures,
        lastFailure: lastFailure ?? this.lastFailure,
      );

  String toJson() => jsonEncode({
    'pinHash': pinHash,
    'pinLength': pinLength,
    'fingerprint': fingerprint,
    'failures': failures,
    'lastFailure': lastFailure?.millisecondsSinceEpoch,
  });
}

/// Where App Lock is kept: the Keystore or Keychain, on this phone only.
abstract interface class AppLockStore {
  Future<String?> read();

  /// Null removes it.
  Future<void> write(String? json);
}

/// App Lock as this phone keeps it; null is off. An iPhone keeps its Keychain
/// when the app is deleted, so without any data here ([hasData]) it is a new
/// install: the old PIN guards nothing, and may be why it was reinstalled.
Future<AppLock?> loadAppLock(
  AppLockStore store, {
  required bool hasData,
}) async {
  if (!hasData) {
    await store.write(null);
    return null;
  }
  final json = await store.read();
  return json == null ? null : AppLock.fromJson(json);
}

class SecureAppLockStore implements AppLockStore {
  const SecureAppLockStore();

  static const _key = 'app_lock';
  static const FlutterSecureStorage _storage = deviceStorage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? json) => json == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: json);
}

/// Turns a PIN into a hash, and checks one against it.
abstract interface class PinHasher {
  Future<String> hash(String pin);
  Future<bool> matches(String pin, String hash);
}

/// Argon2id from libsodium, away from the UI's thread.
class Argon2PinHasher implements PinHasher {
  const Argon2PinHasher();

  @override
  Future<String> hash(String pin) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final pwhash = sodium.crypto.pwhash;
      return pwhash.str(
        password: pin,
        opsLimit: pwhash.opsLimitInteractive,
        memLimit: pwhash.memLimitInteractive,
      );
    });
  }

  @override
  Future<bool> matches(String pin, String hash) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated(
      (_, _) =>
          sodium.crypto.pwhash.strVerify(passwordHash: hash, password: pin),
    );
  }
}

/// The words of Android's fingerprint dialog, which it doesn't translate.
typedef FingerprintWords = ({String title, String reason, String cancel});

/// The phone's own fingerprint or face check.
abstract interface class Biometrics {
  /// Whether the user has a fingerprint or face set up on this phone.
  Future<bool> available();

  /// Whether it is an iPhone's Face ID, which is then named.
  Future<bool> isFaceId();

  /// Asks for it. False when it fails, is cancelled or can't be asked.
  Future<bool> authenticate(FingerprintWords words);
}

class LocalAuthBiometrics implements Biometrics {
  LocalAuthBiometrics();

  final _auth = LocalAuthentication();

  @override
  Future<bool> available() async {
    try {
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } on LocalAuthException {
      return false;
    }
  }

  @override
  Future<bool> isFaceId() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      // The plugin only names it while it can be used, not when it is locked
      // out or not set up yet.
      return await const MethodChannel('qirsh/phone').invokeMethod('faceId') ??
          false;
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> authenticate(FingerprintWords words) async {
    try {
      return await _auth.authenticate(
        localizedReason: words.reason,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: words.title,
            cancelButton: words.cancel,
            signInHint: '',
          ),
        ],
        biometricOnly: true,
      );
    } on LocalAuthException {
      // Cancelled, locked out or not set up any more: the PIN is there.
      return false;
    }
  }
}
