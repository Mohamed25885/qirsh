import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/app_lock.dart';
import 'package:qirsh/features/app_lock/app_lock_providers.dart';

import '../helpers.dart';

const words = (title: 'Qirsh', reason: 'Unlock', cancel: 'Use PIN');

/// App Lock's rules (ADR 0042), with the real Argon2id hash.
void main() {
  late FakeClock clock;
  late FakeAppLockStore store;
  late FakeBiometrics biometrics;

  setUp(() {
    clock = FakeClock();
    store = FakeAppLockStore();
    biometrics = FakeBiometrics();
  });

  /// The app as it starts: whatever [store] holds is there from the first
  /// frame.
  ProviderContainer launch() => makeContainer(
    clock: clock,
    appLockStore: store,
    biometrics: biometrics,
    hasher: const Argon2PinHasher(),
  );

  AppLockState state(ProviderContainer c) => c.read(appLockProvider);
  AppLockNotifier lock(ProviderContainer c) => c.read(appLockProvider.notifier);

  test('without a PIN nothing is locked, at launch or on return', () {
    final c = launch();
    expect(state(c).isOn, isFalse);
    expect(state(c).locked, isFalse);
    lock(c).lockNow();
    expect(state(c).locked, isFalse);
  });

  test('setting a PIN turns App Lock on without locking the open app; the '
      'next launch and a return are locked', () async {
    final c = launch();
    await lock(c).setPin('1234');
    expect(state(c).isOn, isTrue);
    expect(state(c).locked, isFalse);
    lock(c).lockNow();
    expect(state(c).locked, isTrue);

    final again = launch();
    expect(state(again).locked, isTrue);
    expect(await lock(again).unlock('1234'), isTrue);
    expect(state(again).locked, isFalse);
  });

  test('only a salted Argon2id hash of the PIN is stored', () async {
    final c = launch();
    await lock(c).setPin('493817');
    expect(store.saved, isNot(contains('493817')));
    expect(store.saved, contains(r'$argon2id$'));
    final first = store.saved;
    await lock(c).setPin('493817');
    expect(store.saved, isNot(first), reason: 'a new salt each time');
  });

  test('a PIN is 4 to 6 digits', () async {
    final c = launch();
    for (final bad in ['', '123', '1234567', '12a4']) {
      await expectLater(lock(c).setPin(bad), throwsArgumentError);
    }
    expect(state(c).isOn, isFalse);
  });

  test('leaving while the PIN is being checked keeps it locked', () async {
    final c = launch();
    await lock(c).setPin('1234');
    lock(c).lockNow();
    final unlocking = lock(c).unlock('1234');
    lock(c).lockNow();
    expect(await unlocking, isTrue);
    expect(state(c).locked, isTrue);
    expect(await lock(c).unlock('1234'), isTrue);
    expect(state(c).locked, isFalse);
  });

  test('a new install forgets the lock an iPhone kept', () async {
    store.saved = FakeAppLockStore.on().saved;
    expect(await loadAppLock(store, hasData: true), isNotNull);
    expect(await loadAppLock(store, hasData: false), isNull);
    expect(store.saved, isNull);
    expect(await loadAppLock(store, hasData: true), isNull);
  });

  test('a wrong PIN stays locked', () async {
    await lock(launch()).setPin('1234');
    final c = launch();
    expect(await lock(c).unlock('1235'), isFalse);
    expect(state(c).locked, isTrue);
  });

  test('turning off needs the PIN, and wipes what was stored', () async {
    final c = launch();
    await lock(c).setPin('1234');
    expect(await lock(c).turnOff('0000'), isFalse);
    expect(state(c).isOn, isTrue);
    expect(await lock(c).turnOff('1234'), isTrue);
    expect(state(c).isOn, isFalse);
    expect(store.saved, isNull);
    expect(state(launch()).locked, isFalse);
  });

  test('after 5 wrong PINs it waits, longer each time, even across a '
      'restart; the right PIN is refused meanwhile', () async {
    await lock(launch()).setPin('1234');
    var c = launch();
    for (var i = 0; i < 5; i++) {
      expect(lock(c).wait(), Duration.zero);
      await lock(c).unlock('0000');
    }
    expect(lock(c).wait(), const Duration(seconds: 30));

    c = launch();
    expect(await lock(c).unlock('1234'), isFalse);
    expect(lock(c).wait(), const Duration(seconds: 30));

    clock.now = clock.now.add(const Duration(seconds: 30));
    expect(await lock(c).unlock('0000'), isFalse);
    expect(lock(c).wait(), const Duration(minutes: 1));

    clock.now = clock.now.add(const Duration(minutes: 1));
    expect(await lock(c).unlock('1234'), isTrue);
    lock(c).lockNow();
    expect(await lock(c).unlock('0000'), isFalse);
    expect(lock(c).wait(), Duration.zero);
  });

  test('a clock moved back never makes the wait longer than it was', () async {
    final c = launch();
    await lock(c).setPin('1234');
    for (var i = 0; i < 5; i++) {
      await lock(c).check('0000');
    }
    clock.now = clock.now.subtract(const Duration(days: 30));
    expect(lock(c).wait(), const Duration(seconds: 30));
    clock.now = clock.now.add(const Duration(seconds: 30));
    expect(await lock(c).check('1234'), isTrue);
  });

  test(
    'the fingerprint opens it only once turned on, and never turns it off',
    () async {
      final c = launch();
      await lock(c).setPin('1234');
      lock(c).lockNow();
      expect(await lock(c).unlockWithFingerprint(words), isFalse);
      expect(biometrics.asks, 0);

      await lock(c).unlock('1234');
      expect(await lock(c).setFingerprint(true, words: words), isTrue);
      expect(biometrics.asks, 1, reason: 'it must work before it is relied on');
      lock(c).lockNow();
      expect(await lock(c).unlockWithFingerprint(words), isTrue);
      expect(state(c).locked, isFalse);
      expect(state(launch()).lock!.fingerprint, isTrue);
    },
  );

  test(
    'a refused fingerprint leaves it locked, and is not turned on',
    () async {
      final c = launch();
      await lock(c).setPin('1234');
      biometrics.passes = false;
      expect(await lock(c).setFingerprint(true, words: words), isFalse);
      expect(state(c).lock!.fingerprint, isFalse);
    },
  );

  test('changing the PIN keeps the fingerprint choice', () async {
    final c = launch();
    await lock(c).setPin('1234');
    await lock(c).setFingerprint(true, words: words);
    await lock(c).setPin('56789');
    expect(state(c).lock!.fingerprint, isTrue);
    expect(state(c).lock!.pinLength, 5);
    expect(await lock(c).check('1234'), isFalse);
    expect(await lock(c).check('56789'), isTrue);
  });
}
