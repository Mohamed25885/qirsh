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

/// What locks this phone's Backups (ADR 0043): one data key, and that key
/// locked twice, with the Passphrase and with the Recovery Code. The
/// Passphrase itself is never kept.
final class BackupKeys {
  const BackupKeys({
    required this.dataKey,
    required this.recoveryCode,
    required this.cost,
    required this.byPassphrase,
    required this.byRecoveryCode,
  });

  factory BackupKeys.fromJson(Map<String, dynamic> j) => BackupKeys(
    dataKey: base64Decode(j['dataKey'] as String),
    recoveryCode: j['recoveryCode'] as String,
    cost: _costFrom(j['cost'] as Map),
    byPassphrase: _wrapFrom(j['byPassphrase'] as Map),
    byRecoveryCode: _wrapFrom(j['byRecoveryCode'] as Map),
  );

  final Uint8List dataKey;

  /// 24 characters, without the dashes it is shown with.
  final String recoveryCode;
  final PassphraseCost cost;
  final WrappedKey byPassphrase;
  final WrappedKey byRecoveryCode;

  Map<String, Object> toJson() => {
    'dataKey': base64Encode(dataKey),
    'recoveryCode': recoveryCode,
    ...locksToJson(),
  };

  /// The part that travels in every Backup: nothing in it opens anything
  /// without the Passphrase or the Recovery Code.
  Map<String, Object> locksToJson() => {
    'cost': {'salt': base64Encode(cost.salt), 'ops': cost.ops, 'mem': cost.mem},
    'byPassphrase': _wrapToJson(byPassphrase),
    'byRecoveryCode': _wrapToJson(byRecoveryCode),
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
    required this._cost,
    required this._byPassphrase,
    required this._byRecoveryCode,
    required this._nonce,
    required this._length,
  });

  /// The database schema version the Backup was made with.
  final int schema;
  final DateTime made;
  final int records;
  final PassphraseCost _cost;
  final WrappedKey _byPassphrase, _byRecoveryCode;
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

  /// A new data key locked with [passphrase] and [recoveryCode].
  Future<BackupKeys> newKeys({
    required String passphrase,
    required String recoveryCode,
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
          cost: cost,
          byPassphrase: _lock(sodium, dataKey, byPassphrase),
          byRecoveryCode: _lock(sodium, dataKey, byCode),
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
      final key = _passphraseKey(sodium, passphrase, keys.cost);
      try {
        _unlock(sodium, keys.byPassphrase, key);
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
          ...keys.locksToJson(),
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
        cost: _costFrom(j['cost'] as Map),
        byPassphrase: _wrapFrom(j['byPassphrase'] as Map),
        byRecoveryCode: _wrapFrom(j['byRecoveryCode'] as Map),
        nonce: base64Decode(j['nonce'] as String),
        length: 12 + length,
      );
    } on Object {
      throw notABackup;
    }
    if (header.schema > schemaVersion) {
      throw const BackupException(BackupProblem.tooNew);
    }
    final cost = header._cost;
    if (cost.ops < 1 ||
        cost.ops > _maxOps ||
        cost.mem < 8192 ||
        cost.mem > _maxMem) {
      throw notABackup;
    }
    return header;
  }

  /// The contents of [file], opened with [secret].
  Future<Uint8List> open(
    Uint8List file,
    BackupHeader header,
    BackupSecret secret,
  ) async {
    final sodium = await SodiumSumoInit.init();
    return sodium.runIsolated((_, _) {
      final key = switch (secret) {
        PassphraseSecret(:final text) => _passphraseKey(
          sodium,
          text,
          header._cost,
        ),
        RecoveryCodeSecret(:final text) => _codeKey(
          sodium,
          normaliseCode(text),
        ),
      };
      final Uint8List dataKey;
      try {
        dataKey = _unlock(sodium, switch (secret) {
          PassphraseSecret() => header._byPassphrase,
          RecoveryCodeSecret() => header._byRecoveryCode,
        }, key);
      } on Object {
        throw const BackupException(BackupProblem.wrongSecret);
      } finally {
        key.dispose();
      }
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

  static WrappedKey _lock(SodiumSumo sodium, Uint8List data, SecureKey key) {
    final aead = sodium.crypto.aeadXChaCha20Poly1305IETF;
    final nonce = _own(sodium.randombytes.buf(aead.nonceBytes));
    return (
      nonce: nonce,
      box: _own(aead.encrypt(message: data, nonce: nonce, key: key)),
    );
  }

  static Uint8List _unlock(SodiumSumo sodium, WrappedKey w, SecureKey key) =>
      sodium.crypto.aeadXChaCha20Poly1305IETF.decrypt(
        cipherText: w.box,
        nonce: w.nonce,
        key: key,
      );
}
