import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/backup_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/core/time_zones.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

/// Backups with the real encryption and real databases (ADR 0043).
void main() {
  const crypto = BackupCrypto();
  const passphrase = 'four calm words here';
  late Directory temp;
  late BackupKeys keys;

  setUpAll(() async {
    keys = await crypto.newKeys(
      passphrase: passphrase,
      recoveryCode: BackupCrypto.newRecoveryCode(),
    );
  });
  setUp(() => temp = Directory.systemTemp.createTempSync('qirsh_backup_test'));
  tearDown(() {
    // Nothing is left behind, whatever happened.
    expect(temp.listSync(), isEmpty);
    temp.deleteSync();
  });

  BackupRepository backups(ProviderContainer c) => BackupRepository(
    c.read(databaseProvider),
    crypto,
    c.read(clockProvider),
    merge: c.read(mergeRepositoryProvider),
    hlc: c.read(hlcClockProvider),
    tempDir: () async => temp,
  );

  /// Every row of every table.
  Future<Map<String, List<Map<String, Object?>>>> dump(
    ProviderContainer c,
  ) async {
    final db = c.read(databaseProvider);
    return {
      for (final t in db.allTables)
        t.actualTableName: [
          for (final r
              in await db
                  .customSelect(
                    'SELECT * FROM ${t.actualTableName} ORDER BY 1, 2',
                  )
                  .get())
            r.data,
        ],
    };
  }

  /// A phone with a bit of everything, a purged Entry's marker included.
  Future<ProviderContainer> usedPhone() async {
    final clock = FakeClock()..now = DateTime.utc(2026, 10, 1, 9);
    final c = makeContainer(clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final accounts = c.read(accountsRepositoryProvider);
    final entries = c.read(entriesRepositoryProvider);
    await accounts.ensureCashWallet('EGP');
    final wallet = AccountsRepository.cashWalletId('EGP');
    final food = (await latest(c, categoriesProvider.future)).first.id;
    Future<String> spend(String title, int pounds) => entries.logExpense(
      title: title,
      accountId: wallet,
      amount: Money(pounds * 100, 'EGP'),
      categoryId: food,
      paidDate: CalendarDay.of(clock.now),
      tagIds: const {},
    );
    await entries.delete(await spend('Long gone', 10));
    clock.now = DateTime.utc(2026, 12, 12, 9);
    await entries.purgeExpired();
    final koshary = await spend('كشري · Koshary', 85);
    await entries.logRefund(
      title: 'Refund',
      accountId: wallet,
      amount: Money(1000, 'EGP'),
      paidDate: CalendarDay(2026, 12, 12),
      refundOfEntryId: koshary,
    );
    await entries.delete(await spend('Deleted', 5));
    await c
        .read(installmentsRepositoryProvider)
        .addPlan(
          name: 'Laptop',
          principal: Money(3600000, 'EGP'),
          rateBp: 1800,
          method: FinancingMethod.flat,
          months: 12,
          firstDue: CalendarDay(2026, 12, 1),
          accountId: wallet,
        );
    await c
        .read(goalsRepositoryProvider)
        .create(
          name: 'Vietnam',
          target: Money(2000000, 'EGP'),
          date: CalendarDay(2027, 3, 22),
          affordable: Money(150000, 'EGP'),
          keptIn: 'EGP',
          parentId: wallet,
        );
    await c.read(peopleRepositoryProvider).named('Omar');
    return c;
  }

  Matcher refuses(BackupProblem problem) => throwsA(
    isA<BackupException>().having((e) => e.problem, 'problem', problem),
  );

  test('a Backup restored into a fresh phone gives identical data, with the '
      'Passphrase or the Recovery Code', () async {
    final a = await usedPhone();
    final before = await dump(a);
    final (:file, :summary) = await backups(a).export(keys);
    expect(await dump(a), before, reason: 'exporting changes nothing');
    expect(before['delete_markers'], isNotEmpty);
    expect(before['goals'], isNotEmpty);
    expect(before['people'], isNotEmpty);

    for (final secret in [
      const PassphraseSecret(passphrase),
      RecoveryCodeSecret(
        BackupCrypto.formatCode(keys.recoveryCode).toLowerCase(),
      ),
    ]) {
      final b = makeContainer();
      await b
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'USD');
      final live = latest(b, settingsProvider.future);
      expect((await live)!.defaultCurrency, 'USD');
      final header = backups(b).readHeader(file);
      expect(header.records, summary.records);
      expect(header.made, summary.made);
      await backups(b).replaceWith(file, secret);
      expect(
        await dump(b)
          ..remove('merge_seen'),
        {...before}..remove('merge_seen'),
      );
      // Screens follow without a restart.
      expect(
        (await latest(b, settingsProvider.future))!.defaultCurrency,
        'EGP',
      );
      expect(await backups(b).countRecords(), summary.records);
    }
  });

  test('receipts being read stay on the phone, photos and all', () async {
    final a = await usedPhone();
    final small = (await backups(a).export(keys)).file.length;
    final jobs = a.read(readingJobsRepositoryProvider);
    await jobs.add(Uint8List(2000000), DateTime.utc(2026, 12, 12));
    final (:file, summary: _) = await backups(a).export(keys);
    // The photo isn't left behind in the file as free space either.
    expect(file.length, lessThan(small + 100000));
    expect(await jobs.watch().first, hasLength(1));

    final b = makeContainer();
    await b.read(readingJobsRepositoryProvider).add(Uint8List(1), DateTime(2026));
    await backups(b).replaceWith(file, const PassphraseSecret(passphrase));
    expect(await b.read(readingJobsRepositoryProvider).watch().first, isEmpty);
  });

  test('a Bank Message that waits for the model stays on the phone', () async {
    final a = await usedPhone();
    final items = a.read(reviewItemsRepositoryProvider);
    final day = CalendarDay(2026, 12, 12);
    await items.add(
      UnclearMessage(reason: ReviewReason.kind, day: day),
      LocalMoment(day, null),
      text: 'Secretword',
    );
    final (:file, summary: _) = await backups(a).export(keys);
    expect((await items.watch().first).single.message, 'Secretword');

    final b = makeContainer();
    await backups(b).replaceWith(file, const PassphraseSecret(passphrase));
    final item =
        (await b.read(reviewItemsRepositoryProvider).watch().first).single;
    expect(item.message, isNull);
  });

  test('a Backup from an older Qirsh is brought up to date', () async {
    // A database as version 22 had it.
    final file = File('${temp.path}/old.db');
    final db = AppDatabase.encrypted(key: 'ab' * 32, file: file);
    await db.customStatement(
      "INSERT INTO app_settings (id, hlc, default_currency) "
      "VALUES ('s', '2026-01-01T00:00:00.000Z-0000-old', 'JPY')",
    );
    await db.customStatement('DROP TABLE installment_fee_payments');
    await db.customStatement('DROP TABLE installment_fees');
    await db.customStatement('DROP TABLE merge_seen');
    await db.customStatement('DROP TABLE merge_conflicts');
    await db.customStatement('DROP TABLE trips');
    for (final column in [
      'original_amount',
      'original_currency',
      'original_rate',
      'original_rate_kind',
      'local_time',
      'time_zone',
      'trip_id',
      'one_off',
      'person_id',
      'bill_id',
    ]) {
      await db.customStatement('ALTER TABLE entries DROP COLUMN $column');
    }
    await db.customStatement('PRAGMA user_version = 22');
    await db.close();
    final sealed = await crypto.seal(
      Uint8List.fromList([...List.filled(32, 0xab), ...file.readAsBytesSync()]),
      keys: keys,
      schema: 22,
      made: DateTime.utc(2026),
      records: 1,
    );
    file.deleteSync();
    final b = makeContainer();
    await backups(b).replaceWith(sealed, const PassphraseSecret(passphrase));
    final all = await dump(b);
    expect(all['app_settings']!.single['default_currency'], 'JPY');
    expect(all['installment_fees'], isEmpty);
  });

  test('a wrong Passphrase or Recovery Code is refused, and nothing '
      'changes', () async {
    final a = await usedPhone();
    final (:file, summary: _) = await backups(a).export(keys);
    final b = makeContainer();
    await b
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'USD');
    final before = await dump(b);
    for (final wrong in [
      const PassphraseSecret('Four calm words here'),
      const PassphraseSecret(''),
      RecoveryCodeSecret(BackupCrypto.newRecoveryCode()),
      const RecoveryCodeSecret(passphrase),
    ]) {
      await expectLater(
        backups(b).replaceWith(file, wrong),
        refuses(BackupProblem.wrongSecret),
      );
    }
    expect(await dump(b), before);
  });

  test('a changed byte anywhere is refused, and nothing changes', () async {
    final a = await usedPhone();
    final (:file, summary: _) = await backups(a).export(keys);
    final before = await dump(a);
    // The record count inside the header, then the contents.
    final count = latin1.decode(file.sublist(0, 200)).indexOf('"records":');
    for (final at in [count + 10, file.length - 100]) {
      final bad = Uint8List.fromList(file);
      bad[at] = bad[at] == 0x31 ? 0x32 : 0x31;
      await expectLater(
        backups(a).replaceWith(bad, const PassphraseSecret(passphrase)),
        refuses(BackupProblem.damaged),
      );
    }
    await expectLater(
      backups(a).replaceWith(
        file.sublist(0, file.length ~/ 2),
        const PassphraseSecret(passphrase),
      ),
      refuses(BackupProblem.damaged),
    );
    expect(await dump(a), before);
  });

  test('a file that is not a Backup, or is from a newer Qirsh, says '
      'so', () async {
    final c = makeContainer();
    for (final bytes in [
      <int>[],
      utf8.encode('hello, this is not one'),
      [...ascii.encode('QIRSHBK1'), 0xff, 0xff, 0xff, 0xff, 1, 2],
      [...ascii.encode('QIRSHBK1'), 0, 0, 0, 2, ...ascii.encode('{}')],
    ]) {
      expect(
        () => backups(c).readHeader(Uint8List.fromList(bytes)),
        refuses(BackupProblem.notABackup),
      );
    }
    final newer = await crypto.seal(
      Uint8List(8),
      keys: keys,
      schema: c.read(databaseProvider).schemaVersion + 1,
      made: DateTime(2026),
      records: 1,
    );
    expect(() => backups(c).readHeader(newer), refuses(BackupProblem.tooNew));
  });

  test('nothing in the file can be read without a key', () async {
    final a = await usedPhone();
    final (:file, summary: _) = await backups(a).export(keys);
    final text = latin1.decode(file);
    for (final secret in ['Koshary', 'SQLite format 3', 'Laptop', 'CREATE']) {
      expect(text, isNot(contains(secret)));
    }
    expect(text, isNot(contains(keys.recoveryCode)));
  });

  test('a new Passphrase takes a new data key and keeps the Recovery '
      'Code', () async {
    final changed = await crypto.newKeys(
      passphrase: 'another one entirely',
      recoveryCode: keys.recoveryCode,
    );
    expect(changed.dataKey, isNot(keys.dataKey));
    expect(await crypto.opens(changed, 'another one entirely'), isTrue);
    expect(await crypto.opens(changed, passphrase), isFalse);
    final again = BackupKeys.fromJson(
      jsonDecode(jsonEncode(changed.toJson())) as Map<String, dynamic>,
    );
    expect(again.toJson(), changed.toJson());
  });

  test('a Recovery Code is 24 characters no one misreads', () {
    final code = BackupCrypto.newRecoveryCode();
    expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{24}$')));
    expect(BackupCrypto.formatCode(code), matches(RegExp(r'^(.{4}-){5}.{4}$')));
    expect(BackupCrypto.newRecoveryCode(), isNot(code));
  });
}
