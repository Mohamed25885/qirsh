import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/data/backup_repository.dart';
import 'package:qirsh/data/merge_repository.dart';
import 'package:qirsh/data/phone_sync.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/sync_link.dart';
import 'package:qirsh/domain/merge.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sodium/sodium_sumo.dart';

import 'merge_test.dart' show Phone;

const _passphrase = 'four calm words here';

/// Passes bytes between two phones, and can cut the line or change a message.
/// The first thing the scanning phone sends is its public key; after that
/// every message is a length and its bytes.
class Wire {
  Wire._(
    this._server,
    this._port,
    this.cutHost,
    this.cutGuest,
    this.damage,
    this.slow,
  );

  static Future<Wire> to(
    int port, {
    int? cutHost,
    int? cutGuest,
    int? damage,
    Duration? slow,
  }) async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final wire = Wire._(server, port, cutHost, cutGuest, damage, slow);
    server.listen(wire._join);
    addTearDown(server.close);
    return wire;
  }

  final ServerSocket _server;
  final int _port;

  /// Cuts both ways instead of passing on this message of that phone.
  final int? cutHost, cutGuest;

  /// Changes a byte of this message of the scanning phone.
  final int? damage;

  /// How long each message takes.
  final Duration? slow;

  int fromHost = 0, fromGuest = 0;
  final seen = BytesBuilder();
  int get port => _server.port;

  Future<void> _join(Socket guest) async {
    final host = await Socket.connect(InternetAddress.loopbackIPv4, _port);
    void cut() {
      guest.destroy();
      host.destroy();
    }

    for (final s in [guest, host]) {
      s.done.ignore();
    }
    unawaited(_pass(guest, host, 32, () => fromGuest++ == cutGuest, cut));
    unawaited(_pass(host, guest, 0, () => fromHost++ == cutHost, cut));
  }

  Future<void> _pass(
    Socket from,
    Socket to,
    int first,
    bool Function() cutsHere,
    void Function() cut,
  ) async {
    var waiting = Uint8List(0);
    var opening = first;
    try {
      await for (final part in from) {
        seen.add(part);
        waiting = Uint8List.fromList([...waiting, ...part]);
        while (true) {
          final int length;
          if (opening > 0) {
            length = opening;
          } else {
            if (waiting.length < 4) break;
            length = 4 + ByteData.sublistView(waiting).getUint32(0);
          }
          if (waiting.length < length) break;
          if (opening == 0 && cutsHere()) return cut();
          final message = waiting.sublist(0, length);
          if (opening == 0 && first > 0 && fromGuest - 1 == damage) {
            message[length - 1] ^= 1;
          }
          if (slow case final wait?) await Future<void>.delayed(wait);
          to.add(message);
          waiting = waiting.sublist(length);
          opening = 0;
        }
      }
      await to.close();
    } on Object {
      cut();
    }
  }
}

typedef Asked = List<int?>;

void main() {
  const crypto = BackupCrypto();
  late SodiumSumo sodium;
  late BackupKeys keys, newer;
  late Phone a, b;

  setUpAll(() async {
    sodium = await SodiumSumoInit.init();
    keys = await crypto.newKeys(
      passphrase: _passphrase,
      recoveryCode: BackupCrypto.newRecoveryCode(),
      now: DateTime.utc(2026, 11),
    );
    newer = await crypto.newKeys(
      passphrase: 'the newer passphrase',
      recoveryCode: BackupCrypto.newRecoveryCode(),
      now: DateTime.utc(2026, 12),
    );
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  PhoneSync sync(Phone p) => p.c.read(phoneSyncProvider);
  Future<BackupKeys?> keysOf(Phone p) => p.c.read(backupStoreProvider).keys();
  Future<void> give(Phone p, BackupKeys? k) async {
    if (k != null) await p.c.read(backupStoreProvider).saveKeys(k);
  }

  // The phones of a test share one set of preferences: the other one reads its
  // own first.
  Future<void> asks(Phone p, Phone other) async {
    await other.c.read(conflictPolicyProvider.future);
    await p.c.read(conflictPolicyProvider.notifier).set(ConflictPolicy.askMe);
  }

  /// Two phones that were in step, and each then got an Entry of its own.
  Future<String> phones({BackupKeys? hostKeys, BackupKeys? guestKeys}) async {
    a = Phone('a');
    b = Phone('b');
    await a.c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    await a.c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
    final shared = await a.spend('Shared', 10);
    final file = await a.c.read(backupRepositoryProvider).export(keys);
    await b.c
        .read(backupRepositoryProvider)
        .mergeWith(
          file.file,
          RecoveryCodeSecret(keys.recoveryCode),
          Phone.wins,
        );
    a.at(10);
    b.at(20);
    await a.spend('From a', 1);
    await b.spend('From b', 2);
    await give(a, hostKeys ?? keys);
    await give(b, guestKeys ?? keys);
    return shared;
  }

  Future<BackupSecret?> neverAsked({int? triesLeft}) =>
      fail('No secret is needed');
  Future<BackupSecret?> Function({int? triesLeft}) types(
    List<BackupSecret?> secrets, [
    Asked? asked,
  ]) => ({triesLeft}) async {
    asked?.add(triesLeft);
    return secrets.removeAt(0);
  };

  /// Runs one Sync, a showing the code and b scanning it. Each result is a
  /// [MergeResult], null, or the error.
  Future<(Object?, Object?)> run({
    bool oneWay = false,
    AskSecret? hostAsk,
    AskSecret? guestAsk,
    Future<bool> Function({required bool oneWay})? start,
    Future<Wire> Function(int port)? through,
    void Function(ShownSync host)? shown,
    Future<void>? stop,
    void Function(SyncStep)? hostStep,
    void Function(SyncStep)? guestStep,
  }) async {
    final host = await sync(a).show(
      oneWay: oneWay,
      addresses: ['127.0.0.1'],
      bind: InternetAddress.loopbackIPv4,
    );
    shown?.call(host);
    final wire = await through?.call(host.invite.port);
    final invite = Invite.parse(
      Invite(
        host.invite.addresses,
        wire?.port ?? host.invite.port,
        host.invite.key,
      ).toString(),
    );
    Future<Object?> settle(Future<Object?> f) =>
        f.then<Object?>((r) => r, onError: (Object e) => e);
    final showing = settle(
      host.sync(askSecret: hostAsk ?? neverAsked, onStep: hostStep),
    );
    final results = await Future.wait([
      showing,
      settle(
        sync(b).join(
          invite,
          start: start ?? ({required oneWay}) async => true,
          askSecret: guestAsk ?? neverAsked,
          stop: stop,
          onStep: guestStep,
        ),
      ).whenComplete(() async {
        // A phone that never got through leaves the code on screen, until the
        // user closes it.
        await showing.timeout(
          const Duration(seconds: 1),
          onTimeout: host.close,
        );
      }),
    ]).timeout(const Duration(seconds: 25));
    return (results[0], results[1]);
  }

  Matcher problem(SyncProblem p) =>
      isA<SyncException>().having((e) => e.problem, 'problem', p);

  group('two phones with the same keys', () {
    test('end up the same, and a second Sync changes nothing', () async {
      final shared = await phones();
      await a.edit(shared, 11);
      b.at(30);
      await b.edit(shared, 12);
      final (host, guest) = await run();
      expect(host, (changed: 2, conflicts: 0));
      expect(guest, (changed: 1, conflicts: 0));
      expect(await a.data(), await b.data());
      expect(await a.amount(shared), 12);

      final before = await a.data();
      expect(await run(), (
        (changed: 0, conflicts: 0),
        (changed: 0, conflicts: 0),
      ));
      expect(await a.data(), before);
      expect(await b.data(), before);
    });

    test('one way leaves the sending phone as it was', () async {
      await phones();
      final before = await a.data();
      bool? shown;
      final (host, guest) = await run(
        oneWay: true,
        start: ({required oneWay}) async {
          shown = oneWay;
          return true;
        },
      );
      expect(host, isNull);
      expect(guest, (changed: 1, conflicts: 0));
      expect(shown, isTrue);
      expect(await a.data(), before);
      expect((await b.entries()).map((e) => e.title), contains('From a'));
    });

    test('Conflicts wait only on the phone that asks', () async {
      final shared = await phones();
      await a.edit(shared, 11);
      await b.edit(shared, 12);
      await asks(a, b);
      final (host, guest) = await run();
      expect((host! as MergeResult).conflicts, 1);
      expect((guest! as MergeResult).conflicts, 0);
      expect(await a.conflicts(), hasLength(1));
      expect(await b.conflicts(), isEmpty);
    });

    test('nothing starts when the scanning phone says no', () async {
      await phones();
      final (before, before2) = (await a.data(), await b.data());
      final (host, guest) = await run(
        start: ({required oneWay}) async => false,
      );
      expect(host, problem(SyncProblem.lost));
      expect(guest, problem(SyncProblem.cancelled));
      expect(await a.data(), before);
      expect(await b.data(), before2);
    });
  });

  group('a new phone', () {
    Future<String> phones() async {
      a = Phone('a');
      b = Phone('b');
      await a.c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await give(a, keys);
      return a.spend('Before', 10);
    }

    AskSecret typed() => types([const PassphraseSecret(_passphrase)]);

    for (final oneWay in [true, false]) {
      test('ends up as the other one, which does not change '
          '(${oneWay ? 'one way' : 'both ways'})', () async {
        final id = await phones();
        final before = await a.data();
        final (host, guest) = await run(oneWay: oneWay, guestAsk: typed());
        expect(host, oneWay ? isNull : (changed: 0, conflicts: 0));
        expect((guest! as MergeResult).conflicts, 0);
        expect(await a.data(), before);
        // The Default Currency, the one Cash Wallet, everything.
        expect(await b.data(), before);
        expect((await keysOf(b))!.toJson(), keys.toJson());

        // Later both change something, and the scan is enough.
        a.at(10);
        b.at(20);
        await a.edit(id, 11);
        await a.spend('From a', 1);
        await b.edit(id, 12);
        final own = await b.spend('From b', 2);
        expect(
          (await b.entries()).firstWhere((e) => e.id == own).hlc,
          endsWith('b'),
        );
        final (host2, guest2) = await run();
        expect((host2! as MergeResult).conflicts, 0);
        expect((guest2! as MergeResult).conflicts, 0);
        expect(await a.data(), await b.data());
        expect(await a.amount(id), 12);
        expect(await a.entries(), hasLength(3));
      });
    }

    test('keeps nothing of a Sync that did not work', () async {
      await phones();
      final empty = await b.data();
      final wrong = await run(
        guestAsk: ({triesLeft}) async => const PassphraseSecret('wrong'),
      );
      expect(wrong.$2, problem(SyncProblem.wrongSecret));
      final cut = await run(
        guestAsk: typed(),
        through: (port) => Wire.to(port, cutHost: 4),
      );
      expect(cut.$2, isA<SyncException>());
      final gaveUp = await run(guestAsk: types([null]));
      expect(gaveUp.$2, problem(SyncProblem.cancelled));
      expect(await b.data(), empty);
      expect(await keysOf(b), isNull);
    });
  });

  group('two phones with different keys', () {
    test('the older ones give way, typed on the scanning phone', () async {
      await phones(hostKeys: newer);
      final asked = <int?>[];
      final (host, guest) = await run(
        guestAsk: types([
          const PassphraseSecret('wrong'),
          const PassphraseSecret('the newer passphrase'),
        ], asked),
      );
      expect(host, (changed: 1, conflicts: 0));
      expect(guest, (changed: 1, conflicts: 0));
      expect(asked, [null, maxSecretTries - 1]);
      expect((await keysOf(b))!.toJson(), newer.toJson());
      expect((await keysOf(a))!.toJson(), newer.toJson());
      // From now on the scan is enough.
      expect((await run()).$1, (changed: 0, conflicts: 0));
    });

    test('or on the phone that shows the code, with the Recovery '
        'Code', () async {
      await phones(guestKeys: newer);
      final (host, guest) = await run(
        hostAsk: types([
          RecoveryCodeSecret(BackupCrypto.formatCode(newer.recoveryCode)),
        ]),
      );
      expect(host, (changed: 1, conflicts: 0));
      expect(guest, (changed: 1, conflicts: 0));
      expect((await keysOf(a))!.toJson(), newer.toJson());
    });

    test('a new phone gets everything, the keys too', () async {
      await phones();
      b = Phone('new');
      final (_, guest) = await run(
        guestAsk: types([const PassphraseSecret(_passphrase)]),
      );
      expect(guest, isNot(isA<Exception>()));
      expect(await b.data(), await a.data());
      expect((await keysOf(b))!.toJson(), keys.toJson());
    });

    for (final typing in ['scanning', 'showing']) {
      test('wrong secrets on the $typing phone end it, with nothing '
          'changed', () async {
        final scanning = typing == 'scanning';
        await phones(
          hostKeys: scanning ? newer : null,
          guestKeys: scanning ? null : newer,
        );
        final (before, before2) = (await a.data(), await b.data());
        final wrong = types([
          for (var i = 0; i < maxSecretTries; i++) const PassphraseSecret('no'),
        ]);
        final (host, guest) = await run(
          hostAsk: scanning ? null : wrong,
          guestAsk: scanning ? wrong : null,
        );
        expect(host, problem(SyncProblem.wrongSecret));
        expect(
          guest,
          problem(scanning ? SyncProblem.wrongSecret : SyncProblem.lost),
        );
        expect(await a.data(), before);
        expect(await b.data(), before2);
        expect((await keysOf(scanning ? b : a))!.toJson(), keys.toJson());
      });
    }

    test('without any keys there is nothing to share yet', () async {
      a = Phone('a');
      b = Phone('b');
      final (host, guest) = await run();
      expect(host, problem(SyncProblem.noPassphrase));
      expect(guest, problem(SyncProblem.noPassphrase));
    });
  });

  test('different database versions stop before any data, and say which phone '
      'to update', () async {
    await phones();
    final (before, before2) = (await a.data(), await b.data());
    final schema = b.c.read(databaseProvider).schemaVersion;
    for (final (theirs, expected) in [
      (schema + 1, SyncProblem.updateThisPhone),
      (schema - 1, SyncProblem.updateOtherPhone),
    ]) {
      final host = await sync(a).show(
        oneWay: false,
        addresses: ['127.0.0.1'],
        bind: InternetAddress.loopbackIPv4,
      );
      final showing = expectLater(
        host.sync(askSecret: neverAsked),
        throwsA(problem(expected)),
      );
      final link = await SyncLink.connect(sodium, host.invite);
      link.send({'schema': theirs, 'setAt': 0, 'box': ''});
      expect((await link.message())['schema'], schema);
      await showing;
      // Nothing but the greeting ever came.
      await expectLater(link.message(), throwsA(problem(SyncProblem.lost)));
      await link.close();

      // The same on the phone that scans.
      final listener = await SyncListener.open(
        sodium,
        addresses: ['127.0.0.1'],
        bind: InternetAddress.loopbackIPv4,
      );
      final accepted = listener.accept();
      final scanning = expectLater(
        sync(b).join(
          listener.invite,
          start: ({required oneWay}) => fail('It must not get this far'),
          askSecret: neverAsked,
        ),
        throwsA(problem(expected)),
      );
      final (other, _) = await accepted;
      other.send({'schema': theirs, 'setAt': 0, 'box': '', 'oneWay': false});
      await scanning;
      await expectLater(other.message(), throwsA(problem(SyncProblem.lost)));
      await other.close();
    }
    expect(await a.data(), before);
    expect(await b.data(), before2);
  });

  /// Which message of [p] is its ready or go. Before it come the encryption's
  /// header, the greeting, the proof, the size and the parts of the file.
  Future<int> lastWord(Phone p) async {
    final (:file, summary: _) = await p.c
        .read(backupRepositoryProvider)
        .export(keys);
    return 4 + (file.length / (64 * 1024)).ceil();
  }

  test('a line cut before both are ready changes nothing on either', () async {
    await phones();
    final (before, before2) = (await a.data(), await b.data());
    Future<void> cut({
      int? cutHost,
      int? cutGuest,
      SyncProblem ends = SyncProblem.lost,
    }) async {
      final why = 'host $cutHost, guest $cutGuest';
      final (host, guest) = await run(
        through: (port) => Wire.to(port, cutHost: cutHost, cutGuest: cutGuest),
      );
      expect(host, isA<SyncException>(), reason: why);
      // Once all of the other file is here, it may have said that it is ready.
      final mayBeLate = cutGuest != null && cutGuest > 2;
      expect(
        guest,
        anyOf(problem(ends), problem(mayBeLate ? SyncProblem.lostLate : ends)),
        reason: why,
      );
      expect(await a.data(), before, reason: why);
      expect(await b.data(), before2, reason: why);
    }

    final (go, ready) = (await lastWord(a), await lastWord(b));
    for (final i in [0, 1, 2, 3, 4, go - 1]) {
      await cut(cutHost: i);
    }
    for (final i in [0, 1, 2, 3, 4, ready - 1]) {
      await cut(cutGuest: i);
    }
    // The scanning phone can't know whether its last word arrived.
    await cut(cutGuest: ready, ends: SyncProblem.lostLate);
  });

  test('a line cut while the keys are handed over changes nothing, the keys '
      'included', () async {
    for (final hostWins in [true, false]) {
      await phones(
        hostKeys: hostWins ? newer : null,
        guestKeys: hostWins ? null : newer,
      );
      final (before, before2) = (await a.data(), await b.data());
      for (final (cutHost, cutGuest) in [
        (2, null),
        (3, null),
        (null, 2),
        (null, 3),
      ]) {
        final why = 'host wins $hostWins, host $cutHost, guest $cutGuest';
        AskSecret typed() =>
            types([const PassphraseSecret('the newer passphrase')]);
        final (host, guest) = await run(
          hostAsk: hostWins ? null : typed(),
          guestAsk: hostWins ? typed() : null,
          through: (port) =>
              Wire.to(port, cutHost: cutHost, cutGuest: cutGuest),
        );
        expect(host, isA<SyncException>(), reason: why);
        expect(guest, isA<SyncException>(), reason: why);
        expect(await a.data(), before, reason: why);
        expect(await b.data(), before2, reason: why);
        final older = hostWins ? b : a;
        expect((await keysOf(older))!.toJson(), keys.toJson(), reason: why);
      }
    }
  });

  group('stopping it', () {
    test('on the phone that shows the code', () async {
      await phones();
      final (before, before2) = (await a.data(), await b.data());
      late ShownSync showing;
      final (host, guest) = await run(
        shown: (s) => showing = s,
        start: ({required oneWay}) async {
          await showing.close();
          return true;
        },
      );
      expect(host, problem(SyncProblem.cancelled));
      expect(guest, problem(SyncProblem.lost));
      expect(await a.data(), before);
      expect(await b.data(), before2);
    });

    test('on the phone that scanned', () async {
      await phones();
      final (before, before2) = (await a.data(), await b.data());
      final stop = Completer<void>();
      final (host, guest) = await run(
        stop: stop.future,
        start: ({required oneWay}) async {
          stop.complete();
          return true;
        },
      );
      expect(host, problem(SyncProblem.lost));
      expect(guest, problem(SyncProblem.cancelled));
      expect(await a.data(), before);
      expect(await b.data(), before2);
    });
  });

  group('the steps', () {
    test('are told on both phones, in order', () async {
      await phones();
      final (host, guest) = (<SyncStep>[], <SyncStep>[]);
      await run(hostStep: host.add, guestStep: guest.add);
      expect(host, SyncStep.values);
      expect(guest, SyncStep.values);
    });

    test('leave out what a phone that only sends does not do', () async {
      await phones();
      final (host, guest) = (<SyncStep>[], <SyncStep>[]);
      await run(oneWay: true, hostStep: host.add, guestStep: guest.add);
      expect(host, [SyncStep.connected, SyncStep.copying, SyncStep.saving]);
      expect(guest, SyncStep.values);
    });

    test('are over when the user can no longer stop it', () async {
      for (final last in [SyncStep.checking, SyncStep.saving]) {
        await phones();
        final before = await b.data();
        final stop = Completer<void>();
        final (_, guest) = await run(
          stop: stop.future,
          guestStep: (step) => step == last ? stop.complete() : null,
        );
        if (last == SyncStep.checking) {
          expect(guest, problem(SyncProblem.cancelled));
          expect(await b.data(), before);
        } else {
          expect(guest, (changed: 1, conflicts: 0));
        }
      }
    });
  });

  test('a phone that can not be reached yet is tried again', () async {
    await phones();
    final free = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = free.port;
    await free.close();
    final listener = await SyncListener.open(
      sodium,
      addresses: ['127.0.0.1'],
      bind: InternetAddress.loopbackIPv4,
    );
    addTearDown(listener.close);
    final connecting = SyncLink.connect(
      sodium,
      Invite(['127.0.0.1'], port, listener.invite.key),
    );
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    final late = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    addTearDown(late.close);
    final link = await connecting;
    link.cancel();
    await link.close();
  });

  test('a Passphrase changed during the Sync is kept', () async {
    await phones(hostKeys: newer);
    final newest = await crypto.newKeys(
      passphrase: 'changed just now',
      recoveryCode: keys.recoveryCode,
      now: DateTime.utc(2027),
    );
    final (_, guest) = await run(
      guestAsk: ({triesLeft}) async {
        await give(b, newest);
        return const PassphraseSecret('the newer passphrase');
      },
    );
    expect(guest, (changed: 1, conflicts: 0));
    expect((await keysOf(b))!.toJson(), newest.toJson());
  });

  test('a slow line is not a silent phone', () async {
    final listener = await SyncListener.open(
      sodium,
      addresses: ['127.0.0.1'],
      bind: InternetAddress.loopbackIPv4,
      patience: const Duration(seconds: 1),
    );
    final wire = await Wire.to(
      listener.invite.port,
      slow: const Duration(milliseconds: 5),
    );
    final accepted = listener.accept();
    final guest = await SyncLink.connect(
      sodium,
      Invite(['127.0.0.1'], wire.port, listener.invite.key),
    );
    guest.send({'hello': true});
    final (host, _) = await accepted;
    final watch = Stopwatch()..start();
    host.sendFile(Uint8List(20 * 1024 * 1024));
    final ready = host.message();
    await guest.file(maxBytes: maxBackupBytes);
    expect(watch.elapsed, greaterThan(const Duration(milliseconds: 1500)));
    guest.send({'ready': true});
    expect(await ready, {'ready': true});
    await Future.wait([host.close(), guest.close()]);
  });

  test('one phone stopping after both were ready is evened out by the next '
      'Sync', () async {
    await phones();
    final before = await b.data();
    final go = await lastWord(a);
    final (host, guest) = await run(
      through: (port) => Wire.to(port, cutHost: go),
    );
    expect(host, (changed: 1, conflicts: 0));
    expect(guest, problem(SyncProblem.lostLate));
    expect(await b.data(), before);
    expect(await run(), (
      (changed: 0, conflicts: 0),
      (changed: 1, conflicts: 0),
    ));
    expect(await a.data(), await b.data());
  });

  group('what arrives is not trusted:', () {
    test('a message changed on the way', () async {
      await phones();
      final (before, before2) = (await a.data(), await b.data());
      for (final i in [2, 4]) {
        final (host, guest) = await run(
          through: (port) => Wire.to(port, damage: i),
        );
        expect(host, problem(SyncProblem.damaged), reason: '$i');
        // By the fourth message everything may have arrived there already, and
        // then it has said that it is ready.
        expect(
          guest,
          anyOf(
            problem(SyncProblem.lost),
            problem(i == 4 ? SyncProblem.lostLate : SyncProblem.lost),
          ),
          reason: '$i',
        );
      }
      expect(await a.data(), before);
      expect(await b.data(), before2);
    });

    test('a wrong public key gets no answer, and the code still '
        'works', () async {
      await phones();
      final host = await sync(a).show(
        oneWay: true,
        addresses: ['127.0.0.1'],
        bind: InternetAddress.loopbackIPv4,
      );
      final showing = host.sync(askSecret: neverAsked);
      final other = sodium.crypto.kx.keyPair();
      await expectLater(
        sync(b).join(
          Invite(host.invite.addresses, host.invite.port, other.publicKey),
          start: ({required oneWay}) async => true,
          askSecret: neverAsked,
        ),
        throwsA(isA<SyncException>()),
      );
      await sync(b).join(
        host.invite,
        start: ({required oneWay}) async => true,
        askSecret: neverAsked,
      );
      expect(await showing, isNull);
    });

    Future<(SyncLink, Future<void>)> stranger(SyncProblem ends) async {
      final host = await sync(a).show(
        oneWay: false,
        addresses: ['127.0.0.1'],
        bind: InternetAddress.loopbackIPv4,
      );
      final showing = expectLater(
        host.sync(askSecret: neverAsked),
        throwsA(problem(ends)),
      );
      return (await SyncLink.connect(sodium, host.invite), showing);
    }

    Map<String, Object> hello(BackupKeys k) => {
      'schema': a.c.read(databaseProvider).schemaVersion,
      'setAt': k.locks.setAt,
      'box': k.locks.mark.box,
    };

    test('a phone that claims the same keys and can not prove it', () async {
      await phones();
      final (link, showing) = await stranger(SyncProblem.damaged);
      link.send(hello(keys));
      await link.message();
      link.send({'proof': base64Encode(link.proof(newer.dataKey))});
      await showing;
      await link.close();
    });

    test('its own proof sent back to the phone', () async {
      await phones();
      final (link, showing) = await stranger(SyncProblem.damaged);
      link.send(hello(keys));
      await link.message();
      link.send(await link.message());
      await showing;
      await link.close();
    });

    test('a file above the cap', () async {
      await phones();
      final before = await a.data();
      final (link, showing) = await stranger(SyncProblem.damaged);
      link.send(hello(keys));
      await link.message();
      link.send({'proof': base64Encode(link.proof(keys.dataKey))});
      link.send({'size': maxBackupBytes + 1});
      await showing;
      await link.close();
      expect(await a.data(), before);
    });

    test('a message longer than any of ours', () async {
      await phones();
      final (link, showing) = await stranger(SyncProblem.damaged);
      link.send(hello(keys));
      await link.message();
      link.send({'proof': 'x' * 70000});
      await showing;
      await link.close();
    });

    test('a sealed file that is no database', () async {
      await phones();
      final before = await a.data();
      for (final length in [10, 5000]) {
        final (link, showing) = await stranger(SyncProblem.damaged);
        link.send(hello(keys));
        await link.message();
        link
          ..send({'proof': base64Encode(link.proof(keys.dataKey))})
          ..sendFile(
            await crypto.seal(
              Uint8List(length),
              keys: keys,
              schema: a.c.read(databaseProvider).schemaVersion,
              made: DateTime(2026),
              records: 1,
            ),
          );
        await showing;
        await link.close();
      }
      expect(await a.data(), before);
    });

    test('a file the shared keys do not open', () async {
      await phones();
      final before = await a.data();
      final (link, showing) = await stranger(SyncProblem.damaged);
      link.send(hello(keys));
      await link.message();
      link
        ..send({'proof': base64Encode(link.proof(keys.dataKey))})
        ..sendFile(Uint8List(100000));
      await showing;
      await link.close();
      expect(await a.data(), before);
    });

    test('a phone that goes silent', () async {
      await phones();
      final host = await sync(a).show(
        oneWay: false,
        addresses: ['127.0.0.1'],
        bind: InternetAddress.loopbackIPv4,
        patience: const Duration(milliseconds: 300),
      );
      final showing = expectLater(
        host.sync(askSecret: neverAsked),
        throwsA(problem(SyncProblem.lost)),
      );
      // One that never says a word is passed over.
      final mute = await Socket.connect('127.0.0.1', host.invite.port);
      mute.done.ignore();
      addTearDown(mute.destroy);
      final link = await SyncLink.connect(sodium, host.invite);
      link.send(hello(keys));
      await link.message();
      // Later than this no user is typing, so it needn't wait long.
      link.send({'proof': base64Encode(link.proof(keys.dataKey))});
      await showing;
      await link.close();
    });
  });

  test('a phone that speaks only after the code was closed is hung up '
      'on', () async {
    final listener = await SyncListener.open(
      sodium,
      addresses: ['127.0.0.1'],
      bind: InternetAddress.loopbackIPv4,
    );
    final ended = expectLater(
      listener.accept(),
      throwsA(problem(SyncProblem.cancelled)),
    );
    final late = await Socket.connect('127.0.0.1', listener.invite.port);
    late.done.ignore();
    final hungUp = late.drain<void>().then((_) {}, onError: (_) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await listener.close();
    await ended;
    // The one-time key is gone by now: using it would crash the app.
    late.add(sodium.crypto.kx.keyPair().publicKey);
    await hungUp;
    late.destroy();
  });

  Future<SyncListener> listen() => SyncListener.open(
    sodium,
    addresses: ['127.0.0.1'],
    bind: InternetAddress.loopbackIPv4,
  );

  test('idle connections do not keep the real phone out', () async {
    final listener = await listen();
    final accepted = listener.accept();
    for (var i = 0; i < 40; i++) {
      final idle = await Socket.connect('127.0.0.1', listener.invite.port);
      idle.done.ignore();
      addTearDown(idle.destroy);
    }
    final guest = await SyncLink.connect(sodium, listener.invite);
    guest.send({'hello': true});
    final (host, hello) = await accepted.timeout(const Duration(seconds: 5));
    expect(hello, {'hello': true});
    await Future.wait([host.close(), guest.close()]);
  });

  test('no Sync starts once the code was closed, however close the '
      'call', () async {
    for (var i = 0; i < 60; i++) {
      final listener = await listen();
      SyncLink? started;
      final ended = listener.accept().then<void>(
        (r) => started = r.$1,
        onError: (_) {},
      );
      final guest = await SyncLink.connect(sodium, listener.invite);
      guest.send({'hello': true});
      await Future<void>.delayed(Duration(microseconds: i * 100));
      await listener.cancel();
      await ended;
      expect(started?.cancelled ?? true, isTrue, reason: '$i');
      unawaited(guest.close());
    }
  });

  test('closing the code ends the wait', () async {
    a = Phone('a');
    final host = await sync(a).show(
      oneWay: false,
      addresses: ['127.0.0.1'],
      bind: InternetAddress.loopbackIPv4,
    );
    final showing = expectLater(
      host.sync(askSecret: neverAsked),
      throwsA(problem(SyncProblem.cancelled)),
    );
    await host.close();
    await showing;
  });

  test('no secret is ever logged or readable on the way', () async {
    await phones(hostKeys: newer);
    final logged = StringBuffer();
    final print = debugPrint;
    debugPrint = (m, {wrapWidth}) => logged.writeln(m);
    addTearDown(() => debugPrint = print);
    late Wire wire;
    await runZoned(
      () => run(
        guestAsk: types([const PassphraseSecret('the newer passphrase')]),
        through: (port) async => wire = await Wire.to(port),
      ),
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => logged.writeln(line),
      ),
    );
    final sent = latin1.decode(wire.seen.takeBytes());
    expect(sent.length, greaterThan(100000));
    for (final secret in [
      'the newer passphrase',
      newer.recoveryCode,
      base64Encode(newer.dataKey),
      latin1.decode(newer.dataKey),
      'setAt',
      'From a',
    ]) {
      expect(sent, isNot(contains(secret)));
      expect(logged.toString(), isNot(contains(secret)));
    }
  });

  group('the QR code', () {
    final key = Uint8List(32);
    test('comes back as it was', () {
      final invite = Invite(['192.168.43.1', '10.0.0.2'], 40123, key);
      final read = Invite.parse(invite.toString());
      expect(read.addresses, invite.addresses);
      expect(read.port, invite.port);
      expect(read.key, key);
    });

    test('of anything else is refused', () {
      final k = base64Url.encode(key);
      for (final text in [
        'https://example.com',
        '[]',
        '{}',
        '{"v":2,"a":["10.0.0.1"],"p":1,"k":"$k"}',
        '{"v":1,"a":[],"p":1,"k":"$k"}',
        // Never looks up a name from a code.
        '{"v":1,"a":["example.com"],"p":1,"k":"$k"}',
        '{"v":1,"a":["10.0.0.1"],"p":0,"k":"$k"}',
        '{"v":1,"a":["10.0.0.1"],"p":70000,"k":"$k"}',
        '{"v":1,"a":["10.0.0.1"],"p":1,"k":"AAAA"}',
      ]) {
        expect(
          () => Invite.parse(text),
          throwsA(problem(SyncProblem.notACode)),
          reason: text,
        );
      }
    });

    test('that leads nowhere says so', () async {
      final gone = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = gone.port;
      await gone.close();
      await expectLater(
        SyncLink.connect(
          sodium,
          Invite(['127.0.0.1'], port, key),
          reach: const Duration(seconds: 1),
        ),
        throwsA(problem(SyncProblem.cannotConnect)),
      );
    });
  });
}
