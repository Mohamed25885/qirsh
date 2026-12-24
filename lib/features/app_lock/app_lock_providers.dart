import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_lock.dart';
import '../../data/providers.dart';

final appLockStoreProvider = Provider<AppLockStore>(
  (ref) => const SecureAppLockStore(),
);

final pinHasherProvider = Provider<PinHasher>((ref) => const Argon2PinHasher());

final biometricsProvider = Provider<Biometrics>((ref) => LocalAuthBiometrics());

/// What was stored when the app started, read in `main` before the first
/// frame, so nothing shows before the lock does. Null: App Lock is off.
final initialAppLockProvider = Provider<AppLock?>(
  (ref) => throw UnimplementedError('initialAppLockProvider is set in main'),
);

/// Whether the phone's own check is Face ID.
final faceIdProvider = FutureProvider<bool>(
  (ref) => ref.watch(biometricsProvider).isFaceId(),
);

/// How the phone's own check is named and drawn: Face ID on an iPhone that has
/// it, a fingerprint anywhere else.
extension BiometricWords on WidgetRef {
  bool get _face => watch(faceIdProvider).value ?? false;
  String biometric(BuildContext context, String key) =>
      context.tr(_face ? 'faceId.$key' : key);
  IconData get biometricIcon => _face ? Icons.face : Icons.fingerprint;
}

/// Whether the user has a fingerprint or face to offer.
final fingerprintAvailableProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(biometricsProvider).available(),
);

/// App Lock as the app sees it: on when there is a [lock], and [locked] until
/// the PIN or fingerprint opens it.
final class AppLockState {
  const AppLockState({this.lock, this.locked = false});

  final AppLock? lock;
  final bool locked;

  bool get isOn => lock != null;
}

final appLockProvider = NotifierProvider<AppLockNotifier, AppLockState>(
  AppLockNotifier.new,
);

class AppLockNotifier extends Notifier<AppLockState> {
  static final _pin = RegExp(r'^[0-9]{4,6}$');

  @override
  AppLockState build() {
    final lock = ref.read(initialAppLockProvider);
    return AppLockState(lock: lock, locked: lock != null);
  }

  DateTime get _now => ref.read(clockProvider)();

  Future<void> _save(AppLock lock) async {
    await ref.read(appLockStoreProvider).write(lock.toJson());
    state = AppLockState(lock: lock, locked: state.locked);
  }

  /// How many times the app has been left.
  int _left = 0;

  /// Locks the app, when App Lock is on.
  void lockNow() {
    _left++;
    if (state.isOn) state = AppLockState(lock: state.lock, locked: true);
  }

  void _open() => state = AppLockState(lock: state.lock);

  /// How long until another PIN can be tried. A clock moved back since the
  /// last wrong PIN starts the wait again, so it always ends.
  Duration wait() {
    final lock = state.lock;
    if (lock == null) return Duration.zero;
    final now = _now;
    if (lock.lastFailure?.isAfter(now) ?? false) {
      final rebased = lock.copyWith(lastFailure: now);
      state = AppLockState(lock: rebased, locked: state.locked);
      return rebased.wait(now);
    }
    return lock.wait(now);
  }

  /// Whether [pin] is the PIN. Counts a wrong one, and refuses any while it
  /// has to [wait].
  Future<bool> check(String pin) async {
    if (state.lock == null || wait() > Duration.zero) return false;
    final lock = state.lock!;
    // Counted before it is checked, so closing the app can't undo a try.
    await _save(lock.copyWith(failures: lock.failures + 1, lastFailure: _now));
    final right = await ref.read(pinHasherProvider).matches(pin, lock.pinHash);
    if (right) await _save(state.lock!.copyWith(failures: 0));
    return right;
  }

  /// Opens the app with [pin], unless it was left while the PIN was checked.
  Future<bool> unlock(String pin) async {
    final left = _left;
    final right = await check(pin);
    if (right && left == _left) _open();
    return right;
  }

  /// Opens the app with the fingerprint, when it is turned on.
  Future<bool> unlockWithFingerprint(FingerprintWords words) async {
    if (!(state.lock?.fingerprint ?? false)) return false;
    final passed = await ref.read(biometricsProvider).authenticate(words);
    if (passed) _open();
    return passed;
  }

  /// Turns App Lock on with [pin], or changes the PIN. The caller has checked
  /// the current one first.
  Future<void> setPin(String pin) async {
    if (!_pin.hasMatch(pin)) throw ArgumentError('A PIN is 4 to 6 digits');
    await _save(
      AppLock(
        pinHash: await ref.read(pinHasherProvider).hash(pin),
        pinLength: pin.length,
        fingerprint: state.lock?.fingerprint ?? false,
      ),
    );
  }

  /// Turns App Lock off, and forgets the PIN, when [pin] is right.
  Future<bool> turnOff(String pin) async {
    if (!await check(pin)) return false;
    await ref.read(appLockStoreProvider).write(null);
    state = const AppLockState();
    return true;
  }

  /// Lets a fingerprint open the app too, or stops it. Turning it on asks for
  /// the fingerprint once. Returns whether it is now as asked.
  Future<bool> setFingerprint(
    bool on, {
    required FingerprintWords words,
  }) async {
    if (state.lock == null) return false;
    if (on && !await ref.read(biometricsProvider).authenticate(words)) {
      return false;
    }
    await _save(state.lock!.copyWith(fingerprint: on));
    return true;
  }
}
