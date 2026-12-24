import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/backup_crypto.dart';
import '../../data/backup_repository.dart';
import '../../core/device_preferences.dart';
import '../../data/database.dart';
import '../../data/merge_repository.dart';
import '../../data/phone_sync.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/merge.dart';

/// The phone's own save and open dialogs. Tests use a fake.
abstract interface class PhoneFiles {
  /// Lets the user save [bytes] where they like. False when they cancel.
  Future<bool> save(String name, Uint8List bytes, String mimeType);

  /// The contents of a file the user picks, or null.
  Future<Uint8List?> pick();
}

class PickerPhoneFiles implements PhoneFiles {
  const PickerPhoneFiles();

  @override
  Future<bool> save(String name, Uint8List bytes, String mimeType) async =>
      await FilePicker.saveFile(
        fileName: name,
        bytes: bytes,
        mimeType: mimeType,
      ) !=
      null;

  // Any file: phones don't know the .qirsh type, so the Backup's own first
  // bytes decide.
  @override
  Future<Uint8List?> pick() async {
    final file = await FilePicker.pickFile();
    // A video picked by mistake must not fill the memory first.
    if ((await file?.length() ?? 0) > maxBackupBytes) {
      throw const BackupException(BackupProblem.notABackup);
    }
    return file?.readAsBytes();
  }
}

final phoneFilesProvider = Provider<PhoneFiles>(
  (ref) => const PickerPhoneFiles(),
);

/// Where a Backup's copy of the database is for a moment, encrypted.
final tempDirProvider = Provider<Future<Directory> Function()>(
  (ref) => getTemporaryDirectory,
);

final backupCryptoProvider = Provider((ref) => const BackupCrypto());

final backupStoreProvider = Provider<BackupStore>(
  (ref) => const SecureBackupStore(),
);

final backupRepositoryProvider = Provider(
  (ref) => BackupRepository(
    ref.watch(databaseProvider),
    ref.watch(backupCryptoProvider),
    ref.watch(clockProvider),
    merge: ref.watch(mergeRepositoryProvider),
    hlc: ref.watch(hlcClockProvider),
    tempDir: ref.watch(tempDirProvider),
  ),
);

/// What the Security screen shows: the keys once the first Backup set them,
/// and the last export.
typedef BackupState = ({BackupKeys? keys, BackupSummary? last});

final backupProvider = AsyncNotifierProvider<BackupNotifier, BackupState>(
  BackupNotifier.new,
);

class BackupNotifier extends AsyncNotifier<BackupState> {
  BackupStore get _store => ref.read(backupStoreProvider);
  BackupRepository get _repo => ref.read(backupRepositoryProvider);

  @override
  Future<BackupState> build() async =>
      (keys: await _store.keys(), last: await _store.lastExport());

  Future<void> saveKeys(BackupKeys keys) async {
    await _store.saveKeys(keys);
    state = AsyncData((keys: keys, last: state.value?.last));
  }

  /// Locks later Backups with [passphrase]. A new data key too, so whoever
  /// knows the old Passphrase can't open them. The Recovery Code stays, unless
  /// a lost phone has it and the user wants a [newRecoveryCode].
  Future<void> changePassphrase(
    String passphrase, {
    bool newRecoveryCode = false,
  }) async {
    final keys = (await future).keys!;
    await saveKeys(
      await ref
          .read(backupCryptoProvider)
          .newKeys(
            passphrase: passphrase,
            recoveryCode: newRecoveryCode
                ? BackupCrypto.newRecoveryCode()
                : keys.recoveryCode,
            now: ref.read(clockProvider)(),
            replacing: keys,
          ),
    );
  }

  /// Makes a Backup and lets the user save it. False when they cancel.
  Future<bool> export() async {
    final (:keys, last: _) = await future;
    final (:file, :summary) = await _repo.export(keys!);
    final name = 'qirsh-${CalendarDay.of(summary.made)}.qirsh';
    if (!await ref
        .read(phoneFilesProvider)
        .save(name, file, 'application/octet-stream')) {
      return false;
    }
    await _store.saveLastExport(summary);
    state = AsyncData((keys: keys, last: summary));
    return true;
  }

  /// Merge Import: combines [file] with this phone's data.
  Future<MergeResult> mergeWith(Uint8List file, BackupSecret secret) async {
    final policy = await ref.read(conflictPolicyProvider.future);
    final result = await _repo.mergeWith(file, secret, policy);
    await ref.read(catchUpProvider)();
    return result;
  }

  /// Replace Import: wipes this phone's data and restores [file].
  Future<void> replaceWith(Uint8List file, BackupSecret secret) async {
    await _repo.replaceWith(file, secret);
    // What came due since the Backup was made.
    await ref.read(catchUpProvider)();
  }
}

final phoneSyncProvider = Provider((ref) {
  final backup = ref.watch(backupProvider.notifier);
  return PhoneSync(
    crypto: ref.watch(backupCryptoProvider),
    backups: ref.watch(backupRepositoryProvider),
    schema: ref.watch(databaseProvider).schemaVersion,
    keys: ref.watch(backupStoreProvider).keys,
    saveKeys: backup.saveKeys,
    merge: backup.mergeWith,
  );
});

/// What a Merge does when both sides changed a record. A Device preference:
/// it says how this phone imports, and a Merge must not change it
/// (ADR 0044).
final conflictPolicyProvider =
    AsyncNotifierProvider<PhonePreference<ConflictPolicy>, ConflictPolicy>(
      () => PhonePreference(
        'conflictPolicy',
        ConflictPolicy.newerWins,
        decode: (saved) =>
            ConflictPolicy.values.where((p) => p.name == saved).firstOrNull,
        encode: (policy) => policy.name,
      ),
    );

/// The Conflicts to review, updating live.
final conflictsProvider = StreamProvider<List<RecordConflict>>(
  (ref) => ref.watch(mergeRepositoryProvider).watchConflicts(),
);

/// Every Account, Category and Tag by id, deleted ones too: a version in a
/// Conflict may still name one.
final conflictNamesProvider =
    FutureProvider.autoDispose<
      ({
        Map<String, Account> accounts,
        Map<String, Category> categories,
        Map<String, Tag> tags,
      })
    >((ref) async {
      ref.watch(conflictsProvider);
      final db = ref.watch(databaseProvider);
      return (
        accounts: {for (final a in await db.select(db.accounts).get()) a.id: a},
        categories: {
          for (final c in await db.select(db.categories).get()) c.id: c,
        },
        tags: {for (final t in await db.select(db.tags).get()) t.id: t},
      );
    });
