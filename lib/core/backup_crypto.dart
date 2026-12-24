import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:sodium/sodium_sumo.dart';

/// Why a file can't be opened as a Backup.
enum BackupProblem {
  /// Not a Qirsh Backup, or cut short.
  notABackup,

  /// Made by a newer Qirsh, which this one can't read.
  tooNew,

  /// The Passphrase or Recovery Code is not the Backup's.
  wrongSecret,

  /// The right secret, but the contents were changed or damaged.
  damaged,
}

class BackupException implements Exception {
  const BackupException(this.problem);

  final BackupProblem problem;

  @override
  String toString() => 'BackupException(${problem.name})';
}

/// The data key locked with a key made from a Passphrase or a Recovery Code.
typedef WrappedKey = ({Uint8List nonce, Uint8List box});

/// How a Passphrase becomes a key: Argon2id's salt and cost.
typedef PassphraseCost = ({Uint8List salt, int ops, int mem});

/// The data key locked twice, with the Passphrase and with the Recovery Code.
/// It travels in every Backup: nothing in it opens anything without one of
/// them.
final class BackupLocks implements Comparable<BackupLocks> {
  const BackupLocks({
    required this.cost,
    required this.byPassphrase,
    required this.byRecoveryCode,
    required this.setAt,
  });

  factory BackupLocks.fromJson(Map<String, dynamic> j) => BackupLocks(
    cost: _costFrom(j['cost'] as Map),
    byPassphrase: _wrapFrom(j['byPassphrase'] as Map),
    byRecoveryCode: _wrapFrom(j['byRecoveryCode'] as Map),
    // Not recorded before v3: those count as the oldest.
    setAt: j['setAt'] as int? ?? 0,
  );

  final PassphraseCost cost;
  final WrappedKey byPassphrase;
  final WrappedKey byRecoveryCode;

  /// When the user chose the Passphrase, in milliseconds since 1970 (UTC).
  final int setAt;

  Map<String, Object> toJson() => {
    'cost': {'salt': base64Encode(cost.salt), 'ops': cost.ops, 'mem': cost.mem},
    'byPassphrase': _wrapToJson(byPassphrase),
    'byRecoveryCode': _wrapToJson(byRecoveryCode),
    'setAt': setAt,
  };

  KeysMark get mark => (setAt: setAt, box: base64Encode(byPassphrase.box));

  @override
  int compareTo(BackupLocks other) => compareKeys(mark, other.mark);
}

/// Enough of a phone's keys to say which are newer, and no more: nobody can
/// try Passphrases on it.
typedef KeysMark = ({int setAt, String box});

/// Zero for the same keys, else which of two phones' keys are newer and win
/// (ADR 0064). At the same time the box decides, so that both phones agree.
int compareKeys(KeysMark a, KeysMark b) {
  if (a.box == b.box) return 0;
  final time = a.setAt.compareTo(b.setAt);
  return time != 0 ? time : a.box.compareTo(b.box);
}

/// What locks this phone's Backups (ADR 0043): one data key, and its locks.
/// The Passphrase itself is never kept.
final class BackupKeys {
  const BackupKeys({
    required this.dataKey,
    required this.recoveryCode,
    required this.locks,
  });

  factory BackupKeys.fromJson(Map<String, dynamic> j) => BackupKeys(
    dataKey: base64Decode(j['dataKey'] as String),
    recoveryCode: j['recoveryCode'] as String,
    locks: BackupLocks.fromJson(j),
  );

  final Uint8List dataKey;

  /// 24 characters, without the dashes it is shown with.
  final String recoveryCode;
  final BackupLocks locks;

  Map<String, Object> toJson() => {
    'dataKey': base64Encode(dataKey),
    'recoveryCode': recoveryCode,
    ...locks.toJson(),
  };
}

/// A phone's keys on their way to another of the user's phones, which opens
/// them with the Passphrase or the Recovery Code (ADR 0064).
///
/// Never part of a Backup: with an old one and its old Passphrase, it would
/// give away the Recovery Code, which opens later Backups too.
final class SharedKeys {
  const SharedKeys({required this.locks, required this.code});

  /// Throws a [BackupException] when it isn't one.
  factory SharedKeys.fromJson(Map<String, dynamic> j) {
    try {
      final locks = BackupLocks.fromJson(j);
      BackupCrypto._checkCost(locks.cost);
      // Throws when it isn't a time: a huge one could never be outdone.
      DateTime.fromMillisecondsSinceEpoch(locks.setAt);
      if (locks.setAt < 0 ||
          // A locked data key, no more: a longer box could be built to open
          // with many Passphrases, and so test them all in one try.
          locks.byPassphrase.box.length != 48 ||
          locks.byRecoveryCode.box.length != 48) {
        throw const FormatException();
      }
      return SharedKeys(locks: locks, code: _wrapFrom(j['code'] as Map));
    } on Object {
      throw const BackupException(BackupProblem.notABackup);
    }
  }

  final BackupLocks locks;

  /// The Recovery Code, locked with the data key, which also vouches for
  /// [locks]: whoever passes them on can't change them.
  final WrappedKey code;

  Map<String, Object> toJson() => {
    ...locks.toJson(),
    'code': _wrapToJson(code),
  };
}

Map<String, String> _wrapToJson(WrappedKey w) => {
  'nonce': base64Encode(w.nonce),
  'box': base64Encode(w.box),
};

WrappedKey _wrapFrom(Map j) => (
  nonce: base64Decode(j['nonce'] as String),
  box: base64Decode(j['box'] as String),
);

PassphraseCost _costFrom(Map j) => (
  salt: base64Decode(j['salt'] as String),
  ops: j['ops'] as int,
  mem: j['mem'] as int,
);

/// What a Backup says about itself before it is opened. It can be read by
/// anyone who has the file, but not changed: opening checks it.
final class BackupHeader {
  const BackupHeader._({
    required this.schema,
    required this.made,
    required this.records,
    required this._locks,
    required this._nonce,
    required this._length,
  });

  /// The database schema version the Backup was made with.
  final int schema;
  final DateTime made;
  final int records;
  final BackupLocks _locks;
  final Uint8List _nonce;

  /// Bytes before the locked contents.
  final int _length;
}

/// What the user types to open a Backup.
sealed class BackupSecret {
  const BackupSecret(this.text);
  final String text;
}

final class PassphraseSecret extends BackupSecret {
  const PassphraseSecret(super.text);
}

final class RecoveryCodeSecret extends BackupSecret {
  const RecoveryCodeSecret(super.text);
}

/// Locks and opens Backups with libsodium (ADR 0043). A file is
/// `QIRSHBK1`, the header's length (4 bytes, big endian), the header as JSON,
/// then the contents under XChaCha20-Poly1305, which also seals everything
/// before them.
class BackupCrypto {
  const BackupCrypto();

  static final _magic = ascii.encode('QIRSHBK1');
  static const _maxHeader = 1 << 16;

  /// RFC 9106's second recommended cost, for phones: 3 passes over 64 MiB.
  static const _ops = 3;
  static const _mem = 64 * 1024 * 1024;

  /// The most a file may ask for, so a crafted one can't exhaust the phone.
  static const _maxOps = 10;
  static const _maxMem = 256 * 1024 * 1024;

  /// No I, O, 0 or 1, which are easy to misread: 32 characters, 5 bits each.
  static const codeAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const codeLength = 24;

  static String newRecoveryCode() {
    final random = Random.secure();
    return String.fromCharCodes([
      for (var i = 0; i < codeLength; i++)
        codeAlphabet.codeUnitAt(random.nextInt(codeAlphabet.length)),
    ]);
  }

  /// [code] as it is shown: `7KQ2-M9XF-PL4C-WD8R-3HTN-6VBJ`.
  static String formatCode(String code) =>
      RegExp('.{1,4}').allMatches(code).map((m) => m[0]).join('-');

  /// What the user typed or scanned, without dashes, spaces or case.
  static String normaliseCode(String typed) =>
      typed.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  /// A new data key locked with [passphrase] and [recoveryCode]. Newer than
  /// the keys it is [replacing], even when the clock went back.
  Future<BackupKeys> newKeys({
    required String passphrase,
    required String recoveryCode,
    required DateTime now,
    BackupKeys? replacing,
  }) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final salt = _own(sodium.randombytes.buf(sodium.crypto.pwhash.saltBytes));
      final cost = (salt: salt, ops: _ops, mem: _mem);
      final data = sodium.crypto.aeadXChaCha20Poly1305IETF.keygen();
      final byPassphrase = _passphraseKey(sodium, passphrase, cost);
      final byCode = _codeKey(sodium, recoveryCode);
      try {
        final dataKey = _own(data.extractBytes());
        return BackupKeys(
          dataKey: dataKey,
          recoveryCode: recoveryCode,
          locks: BackupLocks(
            cost: cost,
            byPassphrase: _lock(sodium, dataKey, byPassphrase),
            byRecoveryCode: _lock(sodium, dataKey, byCode),
            setAt: max(
              now.millisecondsSinceEpoch,
              (replacing?.locks.setAt ?? 0) + 1,
            ),
          ),
        );
      } finally {
        data.dispose();
        byPassphrase.dispose();
        byCode.dispose();
      }
    });
  }

  /// Whether [passphrase] is the one [keys] were made with.
  Future<bool> opens(BackupKeys keys, String passphrase) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final key = _passphraseKey(sodium, passphrase, keys.locks.cost);
      try {
        _unlock(sodium, keys.locks.byPassphrase, key);
        return true;
      } on SodiumException {
        return false;
      } finally {
        key.dispose();
      }
    });
  }

  /// A Backup file holding [contents].
  Future<Uint8List> seal(
    Uint8List contents, {
    required BackupKeys keys,
    required int schema,
    required DateTime made,
    required int records,
  }) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
      final nonce = sodium.randombytes.buf(aead.nonceBytes);
      final header = utf8.encode(
        jsonEncode({
          'schema': schema,
          'made': made.toUtc().toIso8601String(),
          'records': records,
          // The file needn't say when the Passphrase was set.
          ...keys.locks.toJson()..remove('setAt'),
          'nonce': base64Encode(nonce),
        }),
      );
      final front = BytesBuilder(copy: false)
        ..add(_magic)
        ..add((ByteData(4)..setUint32(0, header.length)).buffer.asUint8List())
        ..add(header);
      final ad = front.toBytes();
      final key = sodium.secureCopy(keys.dataKey);
      try {
        final box = aead.encrypt(
          message: contents,
          nonce: nonce,
          key: key,
          additionalData: ad,
        );
        return (BytesBuilder(copy: false)
              ..add(ad)
              ..add(box))
            .takeBytes();
      } finally {
        key.dispose();
      }
    });
  }

  /// Reads what [file] says about itself, refusing what this app can't open.
  BackupHeader header(Uint8List file, {required int schemaVersion}) {
    const notABackup = BackupException(BackupProblem.notABackup);
    if (file.length < 12) throw notABackup;
    for (var i = 0; i < _magic.length; i++) {
      if (file[i] != _magic[i]) throw notABackup;
    }
    final length = ByteData.sublistView(file, 8, 12).getUint32(0);
    if (length > _maxHeader || 12 + length > file.length) throw notABackup;
    final BackupHeader header;
    try {
      final j = jsonDecode(
        utf8.decode(Uint8List.sublistView(file, 12, 12 + length)),
      ) as Map<String, dynamic>;
      header = BackupHeader._(
        schema: j['schema'] as int,
        made: DateTime.parse(j['made'] as String),
        records: j['records'] as int,
        locks: BackupLocks.fromJson(j),
        nonce: base64Decode(j['nonce'] as String),
        length: 12 + length,
      );
    } on Object {
      throw notABackup;
    }
    if (header.schema > schemaVersion) {
      throw const BackupException(BackupProblem.tooNew);
    }
    _checkCost(header._locks.cost);
    return header;
  }

  static void _checkCost(PassphraseCost cost) {
    if (cost.salt.length != 16 ||
        cost.ops < 1 ||
        cost.ops > _maxOps ||
        cost.mem < 8192 ||
        cost.mem > _maxMem) {
      throw const BackupException(BackupProblem.notABackup);
    }
  }

  /// [keys] for another of the user's phones to [take].
  Future<SharedKeys> share(BackupKeys keys) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final data = sodium.secureCopy(keys.dataKey);
      try {
        return SharedKeys(
          locks: keys.locks,
          code: _lock(
            sodium,
            utf8.encode(keys.recoveryCode),
            data,
            _vouched(keys.locks),
          ),
        );
      } finally {
        data.dispose();
      }
    });
  }

  /// The keys another phone [share]d, opened with [secret]. Throws a
  /// [BackupException] when it is the wrong one.
  Future<BackupKeys> take(SharedKeys shared, BackupSecret secret) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final dataKey = _own(_dataKey(sodium, shared.locks, secret));
      SecureKey? data;
      try {
        data = sodium.secureCopy(dataKey);
        return BackupKeys(
          dataKey: dataKey,
          recoveryCode: utf8.decode(
            _unlock(sodium, shared.code, data, _vouched(shared.locks)),
          ),
          locks: shared.locks,
        );
      } on Object {
        throw const BackupException(BackupProblem.damaged);
      } finally {
        data?.dispose();
      }
    });
  }

  /// The contents of [file], opened with [secret].
  Future<Uint8List> open(
    Uint8List file,
    BackupHeader header,
    BackupSecret secret,
  ) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final dataKey = _dataKey(sodium, header._locks, secret);
      SecureKey? data;
      try {
        data = sodium.secureCopy(dataKey);
        return _own(
          sodium.crypto.aeadXChaCha20Poly1305IETF.decrypt(
            cipherText: Uint8List.sublistView(file, header._length),
            nonce: header._nonce,
            key: data,
            additionalData: Uint8List.sublistView(file, 0, header._length),
          ),
        );
      } on Object {
        throw const BackupException(BackupProblem.damaged);
      } finally {
        data?.dispose();
      }
    });
  }

  /// [bytes] in Dart's own memory. What sodium returns lives in memory that is
  /// freed with the isolate it was made in, so handing it out crashes the app.
  static Uint8List _own(Uint8List bytes) => Uint8List.fromList(bytes);

  /// The data key inside [locks], opened with [secret].
  static Uint8List _dataKey(
    SodiumSumo sodium,
    BackupLocks locks,
    BackupSecret secret,
  ) {
    final (key, box) = switch (secret) {
      PassphraseSecret(:final text) => (
        _passphraseKey(sodium, text, locks.cost),
        locks.byPassphrase,
      ),
      RecoveryCodeSecret(:final text) => (
        _codeKey(sodium, normaliseCode(text)),
        locks.byRecoveryCode,
      ),
    };
    try {
      return _unlock(sodium, box, key);
    } on Object {
      throw const BackupException(BackupProblem.wrongSecret);
    } finally {
      key.dispose();
    }
  }

  static SecureKey _passphraseKey(
    SodiumSumo sodium,
    String passphrase,
    PassphraseCost cost,
  ) => sodium.crypto.pwhash.callStr(
    outLen: sodium.crypto.aeadXChaCha20Poly1305IETF.keyBytes,
    password: passphrase,
    salt: cost.salt,
    opsLimit: cost.ops,
    memLimit: cost.mem,
    alg: CryptoPwhashAlgorithm.argon2id13,
  );

  /// 120 random bits need no slow hash: BLAKE2b is enough.
  static SecureKey _codeKey(SodiumSumo sodium, String code) =>
      sodium.secureCopy(
        sodium.crypto.genericHash(
          message: utf8.encode('qirsh recovery code 1:$code'),
          outLen: sodium.crypto.aeadXChaCha20Poly1305IETF.keyBytes,
        ),
      );

  static Uint8List _vouched(BackupLocks locks) =>
      utf8.encode(jsonEncode(locks.toJson()));

  static WrappedKey _lock(
    SodiumSumo sodium,
    Uint8List data,
    SecureKey key, [
    Uint8List? vouched,
  ]) {
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    final nonce = _own(sodium.randombytes.buf(aead.nonceBytes));
    return (
      nonce: nonce,
      box: _own(
        aead.encrypt(
          message: data,
          nonce: nonce,
          key: key,
          additionalData: vouched,
        ),
      ),
    );
  }

  static Uint8List _unlock(
    SodiumSumo sodium,
    WrappedKey w,
    SecureKey key, [
    Uint8List? vouched,
  ]) => sodium.crypto.aeadXChaCha20Poly1305IETF.decrypt(
    cipherText: w.box,
    nonce: w.nonce,
    key: key,
    additionalData: vouched,
  );
}
