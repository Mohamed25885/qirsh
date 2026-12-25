import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';

import '../core/backup_crypto.dart';
import 'backup_repository.dart';
import 'merge_repository.dart';
import 'sync_link.dart';

export 'sync_link.dart' show Invite, SyncException, SyncProblem;

/// Asks the user for the other phone's Passphrase or Recovery Code. Null when
/// they give up. [triesLeft] is null the first time.
typedef AskSecret = Future<BackupSecret?> Function({int? triesLeft});

/// How far a Sync is. From [saving] on it is too late to stop it.
enum SyncStep { connected, copying, checking, saving }

/// After this many wrong ones the user has to scan again.
const maxSecretTries = 5;

/// How long a phone waits where the other user may be reading or typing, or a
/// slow line may still be delivering a file.
const _longer = Duration(minutes: 5);

/// The Sync (ADR 0064): two phones on one network swap sealed copies of their
/// data and each merges the other's. The scanning phone always speaks first.
class PhoneSync {
  const PhoneSync({
    required this._crypto,
    required this._backups,
    required this._schema,
    required this._keys,
    required this._saveKeys,
    required this._merge,
  });

  final BackupCrypto _crypto;
  final BackupRepository _backups;

  /// This phone's database version.
  final int _schema;
  final Future<BackupKeys?> Function() _keys;
  final Future<void> Function(BackupKeys keys) _saveKeys;
  final Future<MergeResult> Function(Uint8List file, BackupSecret secret)
  _merge;

  /// Opens the code this phone shows. [oneWay]: only the other phone is
  /// updated. The rest is for tests.
  Future<ShownSync> show({
    required bool oneWay,
    List<String>? addresses,
    InternetAddress? bind,
    Duration patience = syncPatience,
  }) async => ShownSync._(
    this,
    await SyncListener.open(
      await SodiumSumoInit.init(),
      addresses: addresses,
      bind: bind,
      patience: patience,
    ),
    oneWay: oneWay,
  );

  /// Syncs with the phone that shows [invite]. [start] tells the user which
  /// way it goes, and nothing is sent when they say no. When [stop] completes
  /// the user gave up; too late from [SyncStep.saving] on.
  Future<MergeResult> join(
    Invite invite, {
    required Future<bool> Function({required bool oneWay}) start,
    required AskSecret askSecret,
    Future<void>? stop,
    void Function(SyncStep step)? onStep,
  }) async {
    final link = await SyncLink.connect(await SodiumSumoInit.init(), invite);
    unawaited(stop?.then((_) => link.cancel()));
    onStep?.call(SyncStep.connected);
    final result = await _closing(link, () async {
      final mine = await _keys();
      link.send(_hello(mine));
      final hello = await link.message();
      final oneWay = hello['oneWay'] as bool;
      final order = _compare(mine, hello);
      if (!await start(oneWay: oneWay)) {
        throw const SyncException(SyncProblem.cancelled);
      }
      final keys = switch (order) {
        0 => mine!,
        > 0 => await _handOver(link, mine!),
        _ => await _typeHere(link, hello, askSecret),
      };
      await _prove(link, keys);
      onStep?.call(SyncStep.copying);
      if (!oneWay) link.sendFile((await _backups.export(keys)).file);
      final file = await _receive(link, keys, onStep);
      link.send({'ready': true}, last: true);
      onStep?.call(SyncStep.saving);
      try {
        if ((await link.message(patience: _longer))['go'] != true) {
          throw const FormatException();
        }
      } on Object {
        throw const SyncException(SyncProblem.lostLate);
      }
      return () => _apply(file, keys, newKeys: order < 0);
    });
    return result!;
  }

  Future<MergeResult?> _host(
    SyncListener listener,
    AskSecret askSecret, {
    required bool oneWay,
    void Function(SyncStep step)? onStep,
  }) async {
    final (link, hello) = await listener.accept();
    onStep?.call(SyncStep.connected);
    return _closing(link, () async {
      final mine = await _keys();
      link.send({..._hello(mine), 'oneWay': oneWay});
      final order = _compare(mine, hello);
      final keys = switch (order) {
        0 => mine!,
        > 0 => await _checkTyped(link, mine!),
        _ => await _openHere(link, hello, askSecret),
      };
      await _prove(link, keys);
      onStep?.call(SyncStep.copying);
      link.sendFile((await _backups.export(keys)).file);
      final file = oneWay ? null : await _receive(link, keys, onStep);
      if ((await link.message(patience: _longer))['ready'] != true) {
        throw const FormatException();
      }
      // The last word: from here both merge. One phone is first by a moment,
      // which no protocol avoids (ADR 0064).
      link.send({'go': true}, last: true);
      onStep?.call(SyncStep.saving);
      return () => _apply(file, keys, newKeys: order < 0);
    });
  }

  /// Runs [talk] and hangs up, then what it returns: this phone's own work,
  /// for which the other needn't wait.
  static Future<MergeResult?> _closing(
    SyncLink link,
    Future<Future<MergeResult?> Function()> Function() talk,
  ) async {
    final Future<MergeResult?> Function() apply;
    try {
      apply = await talk();
    } on Object catch (e) {
      if (link.cancelled) throw const SyncException(SyncProblem.cancelled);
      // A TypeError is a message of the wrong shape.
      if (e is BackupException || e is FormatException || e is TypeError) {
        throw const SyncException(SyncProblem.damaged);
      }
      rethrow;
    } finally {
      await link.close();
    }
    return apply();
  }

  /// The keys come last: a failed Merge leaves everything as it was. A
  /// Passphrase changed here in the meantime stays.
  Future<MergeResult?> _apply(
    Uint8List? file,
    BackupKeys keys, {
    required bool newKeys,
  }) async {
    final result = file == null
        ? null
        : await _merge(file, RecoveryCodeSecret(keys.recoveryCode));
    if (newKeys) {
      final now = await _keys();
      if (now == null || now.locks.compareTo(keys.locks) < 0) {
        await _saveKeys(keys);
      }
    }
    return result;
  }

  /// What a phone may say before the other has proved anything. The box alone
  /// is no help in guessing a Passphrase: the salt stays here.
  Map<String, Object?> _hello(BackupKeys? keys) => {
    'schema': _schema,
    'setAt': keys?.locks.mark.setAt,
    'box': keys?.locks.mark.box,
  };

  static KeysMark? _markIn(Map<String, dynamic> hello) => hello['box'] == null
      ? null
      : (setAt: hello['setAt'] as int, box: hello['box'] as String);

  /// Zero when both phones have the same keys, positive when this one's win.
  int _compare(BackupKeys? mine, Map<String, dynamic> hello) {
    final schema = hello['schema'] as int;
    if (schema != _schema) {
      throw SyncException(
        schema > _schema
            ? SyncProblem.updateThisPhone
            : SyncProblem.updateOtherPhone,
      );
    }
    return switch ((mine?.locks.mark, _markIn(hello))) {
      (null, null) => throw const SyncException(SyncProblem.noPassphrase),
      (null, _) => -1,
      (_, null) => 1,
      (final KeysMark a, final KeysMark b) => compareKeys(a, b),
    };
  }

  // Which phone checks a secret depends on who showed the code. Only that phone
  // is known for sure, by the public key that was scanned. So a secret, or keys
  // that could be used to guess one, only ever go to it.

  /// The scanning phone's keys win: the other phone's user opens them there.
  Future<BackupKeys> _handOver(SyncLink link, BackupKeys mine) async {
    link.send({'keys': (await _crypto.share(mine)).toJson()});
    return mine;
  }

  Future<BackupKeys> _openHere(
    SyncLink link,
    Map<String, dynamic> hello,
    AskSecret ask,
  ) async {
    final shared = _sharedIn(await link.message(patience: _longer), hello);
    int? left;
    while (true) {
      final secret = await ask(triesLeft: left);
      if (secret == null) throw const SyncException(SyncProblem.cancelled);
      try {
        return await _crypto.take(shared, secret);
      } on BackupException catch (e) {
        if (e.problem != BackupProblem.wrongSecret) rethrow;
      }
      left = (left ?? maxSecretTries) - 1;
      if (left == 0) throw const SyncException(SyncProblem.wrongSecret);
    }
  }

  /// The showing phone's keys win: the secret is typed on the scanning phone
  /// and checked here, so a photo of the code gives nothing to guess with.
  Future<BackupKeys> _checkTyped(SyncLink link, BackupKeys mine) async {
    final shared = await _crypto.share(mine);
    for (var left = maxSecretTries - 1; ; left--) {
      final secret = switch (await link.message(patience: _longer)) {
        {'passphrase': final String text} => PassphraseSecret(text),
        {'code': final String text} => RecoveryCodeSecret(text),
        _ => throw const FormatException(),
      };
      try {
        await _crypto.take(shared, secret);
        link.send({'keys': shared.toJson()});
        return mine;
      } on BackupException catch (e) {
        if (e.problem != BackupProblem.wrongSecret) rethrow;
      }
      link.send({'triesLeft': left});
      if (left == 0) throw const SyncException(SyncProblem.wrongSecret);
    }
  }

  Future<BackupKeys> _typeHere(
    SyncLink link,
    Map<String, dynamic> hello,
    AskSecret ask,
  ) async {
    int? left;
    while (true) {
      final secret = await ask(triesLeft: left);
      if (secret == null) throw const SyncException(SyncProblem.cancelled);
      link.send(switch (secret) {
        PassphraseSecret(:final text) => {'passphrase': text},
        RecoveryCodeSecret(:final text) => {'code': text},
      });
      final answer = await link.message();
      if (answer['triesLeft'] case final int tries) {
        if (tries <= 0) throw const SyncException(SyncProblem.wrongSecret);
        left = tries;
        continue;
      }
      return _crypto.take(_sharedIn(answer, hello), secret);
    }
  }

  /// The keys in [message], which must be the ones [hello] spoke of.
  static SharedKeys _sharedIn(
    Map<String, dynamic> message,
    Map<String, dynamic> hello,
  ) {
    final shared = SharedKeys.fromJson(message['keys'] as Map<String, dynamic>);
    if (shared.locks.mark != _markIn(hello)) throw const FormatException();
    return shared;
  }

  /// Both phones show that they hold the data key before either sends data.
  static Future<void> _prove(SyncLink link, BackupKeys keys) async {
    link.send({'proof': base64Encode(link.proof(keys.dataKey))});
    // The other user may still be typing.
    final theirs = await link.message(patience: _longer);
    if (!link.proves(base64Decode(theirs['proof'] as String), keys.dataKey)) {
      throw const SyncException(SyncProblem.damaged);
    }
  }

  Future<Uint8List> _receive(
    SyncLink link,
    BackupKeys keys,
    void Function(SyncStep step)? onStep,
  ) async {
    final file = await link.file(maxBytes: maxBackupBytes);
    onStep?.call(SyncStep.checking);
    try {
      await _backups.check(file, RecoveryCodeSecret(keys.recoveryCode));
    } on FileSystemException {
      // This phone's own trouble, such as no space left.
      rethrow;
    } on Object {
      throw const SyncException(SyncProblem.damaged);
    }
    return file;
  }
}

/// A Sync that waits for its code to be scanned.
class ShownSync {
  const ShownSync._(this._sync, this._listener, {required this._oneWay});

  final PhoneSync _sync;
  final SyncListener _listener;
  final bool _oneWay;

  /// What the QR code says.
  Invite get invite => _listener.invite;

  /// Waits for the scan and syncs. Null when only the other phone is updated.
  Future<MergeResult?> sync({
    required AskSecret askSecret,
    void Function(SyncStep step)? onStep,
  }) => _sync._host(_listener, askSecret, oneWay: _oneWay, onStep: onStep);

  /// The code no longer works, and a Sync that began with it stops, unless
  /// both phones are ready.
  Future<void> close() => _listener.cancel();
}
