import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../core/backup_crypto.dart';
import '../core/device_secrets.dart';
import '../domain/hlc.dart';
import '../domain/merge.dart';
import 'database.dart';
import 'merge_repository.dart';
import 'tables.dart';

/// Far above any Backup: 10,000 Entries take about 5 MB.
const maxBackupBytes = 256 * 1024 * 1024;

/// When a Backup was made, and how many records it holds.
typedef BackupSummary = ({DateTime made, int records});

/// Makes Backups of the whole database and restores them (ADR 0007, 0043).
///
/// A Backup's contents are a copy of the database file, itself a SQLCipher
/// file under a key of its own that travels inside the sealed contents. So
/// nothing readable ever touches the disk, and an older Backup is brought up
/// to date by the database's own migrations.
class BackupRepository {
  BackupRepository(
    this._db,
    this._crypto,
    this._now, {
    required this._merge,
    required this._hlc,
    required this._tempDir,
  });

  final AppDatabase _db;
  final BackupCrypto _crypto;
  final DateTime Function() _now;
  final MergeRepository _merge;
  final HlcClock _hlc;
  final Future<Directory> Function() _tempDir;

  static const _keyBytes = 32;

  /// How many records this phone holds, deleted ones aside.
  Future<int> countRecords() async {
    final counts = [
      for (final t in _db.allTables)
        if (t is SyncRecord)
          'SELECT count(*) AS n FROM ${t.actualTableName} WHERE deleted = 0',
    ].join(' UNION ALL ');
    final row = await _db
        .customSelect('SELECT sum(n) AS n FROM ($counts)')
        .getSingle();
    return row.read<int>('n');
  }

  /// A Backup of everything, Delete Markers included.
  Future<({Uint8List file, BackupSummary summary})> export(
    BackupKeys keys,
  ) async {
    final summary = (made: _now(), records: await countRecords());
    // Taken before the copy, so it never claims a change the copy missed.
    final seen = _hlc.stamp();
    final contents = await _withTempFile((file, key) async {
      await _attach(file, key);
      try {
        await _db.customSelect("SELECT sqlcipher_export('backup')").get();
        await _db.customStatement(
          'PRAGMA backup.user_version = ${_db.schemaVersion}',
        );
        // Receipts still being read stay on this phone (ADR 0061). Vacuumed,
        // so the photos leave the file and don't only become free space in it.
        // Neither does a Bank Message that waits for the model (ADR 0063).
        final left =
            await _db.customUpdate('DELETE FROM backup.reading_jobs') +
            await _db.customUpdate(
              'UPDATE backup.review_items SET message = NULL '
              'WHERE message IS NOT NULL',
            );
        if (left > 0) await _db.customStatement('VACUUM backup');
        // It has every change made here until then, for the phone that merges it.
        await _db.customStatement(
          'INSERT OR REPLACE INTO backup.merge_seen (node, hlc) VALUES (?, ?)',
          [_hlc.node, seen],
        );
      } finally {
        await _db.customStatement('DETACH DATABASE backup');
      }
      return (BytesBuilder(copy: false)
            ..add(key)
            ..add(await file.readAsBytes()))
          .takeBytes();
    });
    return (
      file: await _crypto.seal(
        contents,
        keys: keys,
        schema: _db.schemaVersion,
        made: summary.made,
        records: summary.records,
      ),
      summary: summary,
    );
  }

  /// What [file] says about itself. Throws a [BackupException] when it is not
  /// a Backup this app can read.
  BackupHeader readHeader(Uint8List file) =>
      _crypto.header(file, schemaVersion: _db.schemaVersion);

  /// Wipes this phone's data and restores [file], all or nothing: a wrong
  /// [secret] or a damaged file throws a [BackupException] with nothing
  /// changed.
  Future<void> replaceWith(Uint8List file, BackupSecret secret) =>
      _withBackup(file, secret, (backup, key) async {
        await _attach(backup, key);
        try {
          await _db.transaction(() async {
            await _db.customStatement('PRAGMA defer_foreign_keys = ON');
            for (final t in _db.allTables) {
              final name = t.actualTableName;
              final columns = t.$columns.map((c) => c.$name).join(', ');
              await _db.customStatement('DELETE FROM main.$name');
              await _db.customStatement(
                'INSERT INTO main.$name ($columns) '
                'SELECT $columns FROM backup.$name',
              );
            }
          });
        } finally {
          await _db.customStatement('DETACH DATABASE backup');
        }
        await _merge.observeNewest();
        _db.notifyAll();
      });

  /// Merge Import: combines [file] with this phone's data, all or nothing,
  /// record by record (ADR 0007, 0044).
  Future<MergeResult> mergeWith(
    Uint8List file,
    BackupSecret secret,
    ConflictPolicy policy,
  ) => _withBackup(file, secret, (backup, key) async {
    await _attach(backup, key);
    try {
      return await _merge.merge('backup', policy);
    } finally {
      await _db.customStatement('DETACH DATABASE backup');
    }
  });

  /// Opens [file] and changes nothing. Throws a [BackupException] when it can't
  /// be merged.
  Future<void> check(Uint8List file, BackupSecret secret) =>
      _withBackup(file, secret, (_, _) async {});

  /// Opens [file] into a temporary database at this app's schema version, and
  /// gives [use] that database's file and key.
  Future<T> _withBackup<T>(
    Uint8List file,
    BackupSecret secret,
    Future<T> Function(File file, Uint8List key) use,
  ) async {
    final contents = await _crypto.open(file, readHeader(file), secret);
    return _withTempFile((temp, _) async {
      final key = Uint8List.sublistView(contents, 0, _keyBytes);
      await temp.writeAsBytes(
        Uint8List.sublistView(contents, _keyBytes),
        flush: true,
      );
      final backup = AppDatabase.encrypted(
        key: _hex(key),
        file: temp,
        hlcNode: _hlc.node,
      );
      try {
        // Opens it, which runs the migrations an older Backup needs.
        await backup.customSelect('SELECT 1').get();
      } finally {
        await backup.close();
      }
      return use(temp, key);
    });
  }

  /// Runs [use] with a new file name and a random key, and leaves no file.
  Future<T> _withTempFile<T>(
    Future<T> Function(File file, Uint8List key) use,
  ) async {
    final random = Random.secure();
    final key = Uint8List.fromList([
      for (var i = 0; i < _keyBytes; i++) random.nextInt(256),
    ]);
    final dir = await (await _tempDir()).createTemp('backup');
    try {
      return await use(File('${dir.path}/b.db'), key);
    } finally {
      await dir.delete(recursive: true);
    }
  }

  Future<void> _attach(File file, Uint8List key) async {
    try {
      await _db.customStatement(
        "ATTACH DATABASE ? AS backup KEY \"x'${_hex(key)}'\"",
        [file.path],
      );
    } on Object {
      // The error quotes the statement, key and all: it must not be logged.
      throw StateError('Could not attach the Backup database');
    }
  }

  static String _hex(Uint8List bytes) =>
      [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
}

/// What this phone keeps about its Backups: the keys, set with the first one,
/// and the last export. In the Keystore or Keychain, never in the database.
abstract interface class BackupStore {
  Future<BackupKeys?> keys();
  Future<void> saveKeys(BackupKeys keys);
  Future<BackupSummary?> lastExport();
  Future<void> saveLastExport(BackupSummary summary);

  /// Forgets everything: a new install starts with no keys.
  Future<void> clear();
}

class SecureBackupStore implements BackupStore {
  const SecureBackupStore();

  static const _keys = 'backup_keys';
  static const _last = 'backup_last_export';

  @override
  Future<BackupKeys?> keys() async {
    final json = await deviceStorage.read(key: _keys);
    return json == null
        ? null
        : BackupKeys.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  @override
  Future<void> saveKeys(BackupKeys keys) =>
      deviceStorage.write(key: _keys, value: jsonEncode(keys.toJson()));

  @override
  Future<BackupSummary?> lastExport() async {
    final json = await deviceStorage.read(key: _last);
    if (json == null) return null;
    final j = jsonDecode(json) as Map<String, dynamic>;
    return (
      made: DateTime.parse(j['made'] as String),
      records: j['records'] as int,
    );
  }

  @override
  Future<void> clear() async {
    await deviceStorage.delete(key: _keys);
    await deviceStorage.delete(key: _last);
  }

  @override
  Future<void> saveLastExport(BackupSummary summary) => deviceStorage.write(
    key: _last,
    value: jsonEncode({
      'made': summary.made.toUtc().toIso8601String(),
      'records': summary.records,
    }),
  );
}
