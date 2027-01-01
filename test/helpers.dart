import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/receipt_photos.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/merge.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/core/background_work.dart';
import 'package:qirsh/core/location_source.dart';
import 'package:qirsh/core/bank_notifications.dart';
import 'package:qirsh/core/quick_lines.dart';
import 'package:qirsh/core/sms.dart';
import 'package:qirsh/core/app_lock.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/data/backup_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/domain/reminders.dart';
import 'package:qirsh/features/app_lock/app_lock_providers.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/reminders/reminders_providers.dart';
import 'package:qirsh/features/inbox/incoming.dart';
import 'package:qirsh/features/splash/splash_screen.dart';

const testKey =
    '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';

/// A fake wall clock tests can move.
class FakeClock {
  DateTime now = DateTime.utc(2026, 12, 12, 9);
  DateTime call() => now;
}

/// A rate source that answers from a table, or is offline. Tests never touch
/// the network.
class FakeRateSource implements RateSource {
  /// `'USD>EGP': '54.2'`.
  final rates = <String, String>{};
  bool offline = false;
  final calls = <String>[];

  @override
  Future<Rate> fetch({
    required String base,
    required String quote,
    CalendarDay? day,
  }) async {
    calls.add('$base>$quote@${day ?? 'latest'}');
    final text = rates['$base>$quote'];
    if (offline || text == null) throw const RateUnavailableException();
    return Rate.tryParse(text)!;
  }

  /// `'EGP': {'USD': '0.02'}`, for [fetchAll]; its calls are in [allCalls].
  final all = <String, Map<String, String>>{};
  final allCalls = <String>[];

  @override
  Future<Map<String, Rate>> fetchAll(String base) async {
    allCalls.add(base);
    final rates = all[base];
    if (offline || rates == null) throw const RateUnavailableException();
    return rates.map((code, text) => MapEntry(code, Rate.tryParse(text)!));
  }
}

/// A phone in [zone], Cairo unless a test moves it.
class FakeLocationSource implements LocationSource {
  FakeLocationSource([this.zone = 'Africa/Cairo', this.place]);
  String? zone;

  /// The country of its SIM card, if it has one.
  String? home;

  /// The country it says it is in: unknown unless a test sets it, so amounts
  /// stay in the Default Currency.
  String? place;

  @override
  Future<String?> timeZone() async => zone;

  @override
  Future<String?> country() async => place;

  @override
  Future<String?> homeCountry() async => home;
}

/// Nothing is ever shared or linked: tests never touch the plugins.
class SilentIncoming implements IncomingSource {
  @override
  Stream<String> get sharedText => const Stream.empty();
  @override
  Stream<Uri> get links => const Stream.empty();
  @override
  Stream<Uint8List?> get openedFiles => const Stream.empty();
  @override
  Stream<Uint8List?> get sharedPhotos => const Stream.empty();
}

/// A phone without SMS, or without the permission.
class NoSms implements SmsInbox {
  @override
  Future<bool> allowed() async => false;
  @override
  Future<bool> ask() async => false;
  @override
  Future<List<Sms>> since(DateTime from) async => const [];
}

/// The phone's SMS, made up. [messages] is what it holds.
class FakeSms implements SmsInbox {
  bool granted = true;
  final messages = <Sms>[];

  @override
  Future<bool> allowed() async => granted;
  @override
  Future<bool> ask() async => granted;
  @override
  Future<List<Sms>> since(DateTime from) async => [
    for (final m in messages)
      if (!m.at.isBefore(from)) m,
  ];
}

/// The phone's notification listener, made up. [kept] is what waits.
class FakeNotifications implements BankNotifications {
  bool granted = false;
  bool opened = false;
  bool on = false;
  Set<String>? watched;
  final kept = <WaitingNotification>[];
  List<PhoneApp> installed = const [];

  @override
  Future<bool> allowed() async => granted;
  @override
  Future<bool> openSettings() async => opened = true;
  @override
  Future<void> watch({required bool on, Set<String>? apps}) async {
    this.on = on;
    watched = apps;
    if (!on) kept.clear();
  }

  @override
  Future<List<WaitingNotification>> waiting() async => [...kept];
  @override
  Future<void> remove(String id) async => kept.removeWhere((n) => n.id == id);
  @override
  Future<List<PhoneApp>> apps() async => installed;
}

/// The lines typed outside Qirsh, made up, and what the phone was told about
/// the Inbox Reminders.
class FakeQuickLines implements QuickLines {
  final kept = <QuickLine>[];
  List<String> times = const [];
  List<DateTime> planned = const [];
  void Function() typed = () {};
  void Function()? onRemove;

  @override
  void onTyped(void Function() read) => typed = read;
  @override
  Future<List<QuickLine>> waiting() async => [...kept];
  @override
  Future<void> remove(String id) async {
    kept.removeWhere((l) => l.id == id);
    onRemove?.call();
  }

  @override
  Future<void> remindAt(List<String> times, List<DateTime> planned) async {
    this.times = times;
    this.planned = planned;
  }
}

/// Remembers whether it was asked to go on in the background.
class FakeBackgroundWork implements BackgroundWork {
  final calls = <String>[];

  @override
  Future<void> start(String notice, {required String channel}) async =>
      calls.add('start');
  @override
  Future<void> stop() async => calls.add('stop');
}

/// The phone's camera and gallery: the photo each one gives.
class FakeReceiptPhotos implements ReceiptPhotos {
  Uint8List? taken, picked, left;

  /// The camera is refused.
  bool refused = false;

  @override
  Future<Uint8List?> take() async =>
      refused ? throw StateError('refused') : taken;
  @override
  Future<Uint8List?> pick() async => picked;
  @override
  Future<Uint8List?> lost() async => left;
}

/// The real providers and repositories on an in-memory encrypted database.
/// [overrides] swap in extra fakes, such as a counting repository.
ProviderContainer makeContainer({
  FakeClock? clock,
  FakeRateSource? rates,
  FakeLocationSource? location,
  IncomingSource? incoming,
  SmsInbox? sms,
  FakeNotifications? notifications,
  QuickLines? quickLines,
  FakeAppLockStore? appLockStore,
  FakeBiometrics? biometrics,
  PinHasher? hasher,
  FakeReminderScheduler? reminders,
  FakeBackupStore? backupStore,
  FakePhoneFiles? phoneFiles,
  FakeReceiptPhotos? photos,
  String node = 'test-node',

  /// Tests skip the cold-start splash unless they are about it.
  bool splash = false,
  List<Override> overrides = const [],
}) {
  final db = AppDatabase.encrypted(key: testKey);
  final lockStore = appLockStore ?? FakeAppLockStore();
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue((clock ?? FakeClock()).call),
      hlcNodeProvider.overrideWithValue(node),
      rateSourceProvider.overrideWithValue(rates ?? FakeRateSource()),
      locationSourceProvider.overrideWithValue(
        location ?? FakeLocationSource(),
      ),
      incomingSourceProvider.overrideWithValue(incoming ?? SilentIncoming()),
      smsInboxProvider.overrideWithValue(sms ?? NoSms()),
      bankNotificationsProvider.overrideWithValue(
        notifications ?? FakeNotifications(),
      ),
      quickLinesProvider.overrideWithValue(quickLines ?? FakeQuickLines()),
      reminderSchedulerProvider.overrideWithValue(
        reminders ?? FakeReminderScheduler(),
      ),
      backgroundWorkProvider.overrideWithValue(FakeBackgroundWork()),
      receiptPhotosProvider.overrideWithValue(photos ?? FakeReceiptPhotos()),
      appLockStoreProvider.overrideWithValue(lockStore),
      initialAppLockProvider.overrideWithValue(
        lockStore.saved == null ? null : AppLock.fromJson(lockStore.saved!),
      ),
      pinHasherProvider.overrideWithValue(hasher ?? PlainPinHasher()),
      biometricsProvider.overrideWithValue(biometrics ?? FakeBiometrics()),
      backupStoreProvider.overrideWithValue(backupStore ?? FakeBackupStore()),
      phoneFilesProvider.overrideWithValue(phoneFiles ?? FakePhoneFiles()),
      tempDirProvider.overrideWithValue(() async => Directory.systemTemp),
      if (!splash) splashPendingProvider.overrideWith(SplashOff.new),
      ...overrides,
    ],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });
  return container;
}

/// The current value of a live provider, once pending database work settles.
///
/// Riverpod 3 pauses providers nobody listens to, so this listens while
/// reading, as a screen would.
Future<T> latest<T>(
  ProviderContainer c,
  ProviderListenable<Future<T>> future,
) async {
  final sub = c.listen(future, (_, _) {});
  addTearDown(sub.close);
  await pumpEventQueue();
  return sub.read();
}

/// A reminder scheduler that only remembers what it was asked. Tests never
/// touch the plugin.
class FakeReminderScheduler implements ReminderScheduler {
  /// What the phone answers when asked for permission.
  bool allowed = true;
  int permissionAsks = 0;

  /// The Reminders scheduled now: the last [replaceAll].
  List<Reminder> scheduled = [];
  int replaceCalls = 0;

  @override
  Future<bool> requestPermission() async {
    permissionAsks++;
    return allowed;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    replaceCalls++;
    scheduled = reminders;
  }

  /// Taps a Goal's notification.
  void Function(String goalId)? tapGoal;

  @override
  Future<void> onTapped({
    required void Function(String goalId) goal,
    required void Function(String jobId) reading,
  }) async {
    tapGoal = goal;
    tapReading = reading;
  }

  /// Taps the notification about a read.
  void Function(String jobId)? tapReading;

  /// What was told of reads, by job.
  final readings = <String, ({String title, String body})>{};

  @override
  Future<void> showReading(
    String jobId, {
    required String title,
    required String body,
  }) async => readings[jobId] = (title: title, body: body);
}

/// Secure storage in memory.
class FakeAppLockStore implements AppLockStore {
  FakeAppLockStore([this.saved]);

  /// App Lock already on, with [pin], as [PlainPinHasher] stores it.
  FakeAppLockStore.on({String pin = '1234', bool fingerprint = false})
    : saved = AppLock(
        pinHash: 'plain:$pin',
        pinLength: pin.length,
        fingerprint: fingerprint,
      ).toJson();

  String? saved;

  @override
  Future<String?> read() async => saved;
  @override
  Future<void> write(String? json) async {
    if (fails) throw StateError('no Keystore');
    saved = json;
  }

  bool fails = false;
}

/// The Keystore's Backup keys, in memory.
class FakeBackupStore implements BackupStore {
  BackupKeys? savedKeys;
  BackupSummary? last;

  @override
  Future<BackupKeys?> keys() async => savedKeys;
  @override
  Future<void> saveKeys(BackupKeys keys) async => savedKeys = keys;
  @override
  Future<BackupSummary?> lastExport() async => last;
  @override
  Future<void> saveLastExport(BackupSummary summary) async => last = summary;
  @override
  Future<void> clear() async => savedKeys = last = null;
}

/// The phone's save and open dialogs: what was saved, and what will be picked.
class FakePhoneFiles implements PhoneFiles {
  final saved = <String, Uint8List>{};
  Uint8List? picks;
  bool cancels = false;

  /// The picker stays open until this completes.
  Completer<void>? picking;

  @override
  Future<bool> save(String name, Uint8List bytes, String mimeType) async {
    if (cancels) return false;
    saved[name] = bytes;
    return true;
  }

  @override
  Future<Uint8List?> pick() async {
    await picking?.future;
    return picks;
  }
}

/// No isolate, so widget tests can wait for it.
class PlainPinHasher implements PinHasher {
  @override
  Future<String> hash(String pin) async => 'plain:$pin';
  @override
  Future<bool> matches(String pin, String hash) async => hash == 'plain:$pin';
}

/// A fingerprint reader that answers as told.
class FakeBiometrics implements Biometrics {
  bool enrolled = true;
  bool passes = true;
  bool face = false;
  int asks = 0;

  @override
  Future<bool> available() async => enrolled;
  @override
  Future<bool> isFaceId() async => face;
  @override
  Future<bool> authenticate(FingerprintWords words) async {
    asks++;
    return passes;
  }
}

/// A splash that has already been (cold start over).
class SplashOff extends SplashPending {
  @override
  bool build() => false;
}

/// A Backup of another phone that started from [c]'s data, after both changed
/// "Dinner" (180 here, 210 there), "Uber" (deleted here, 95 there) and the
/// Visa's Due Day (21 here, 22 there).
Future<Uint8List> conflictingBackup(
  ProviderContainer c,
  String passphrase,
) async {
  final other = makeContainer(
    node: 'other',
    clock: FakeClock()..now = c.read(clockProvider)(),
  );
  final accounts = c.read(accountsRepositoryProvider);
  final entries = c.read(entriesRepositoryProvider);
  CreditCardTerms terms(int dueDay) => CreditCardTerms(
    limit: Money(5000000, 'EGP'),
    statementDay: 5,
    dueDay: dueDay,
  );
  await accounts.ensureCashWallet('EGP');
  final visa = await accounts.createCreditCard(name: 'Visa', terms: terms(20));
  Future<String> spend(String title) => entries.logExpense(
    title: title,
    accountId: AccountsRepository.cashWalletId('EGP'),
    amount: Money(10000, 'EGP'),
    categoryId: stableId('category/food'),
    paidDate: CalendarDay(2026, 12, 10),
    tagIds: const {},
  );
  final dinner = await spend('Dinner'), uber = await spend('Uber');
  final keys = await const BackupCrypto().newKeys(
    now: DateTime.utc(2026, 12),
    passphrase: passphrase,
    recoveryCode: BackupCrypto.newRecoveryCode(),
  );
  Future<Uint8List> backup(ProviderContainer c) async =>
      (await c.read(backupRepositoryProvider).export(keys)).file;
  await other
      .read(backupRepositoryProvider)
      .mergeWith(
        await backup(c),
        PassphraseSecret(passphrase),
        ConflictPolicy.newerWins,
      );
  Future<void> change(ProviderContainer c, int pounds, int dueDay) async {
    await c
        .read(entriesRepositoryProvider)
        .update(dinner, amount: Money(pounds * 100, 'EGP'));
    await c
        .read(accountsRepositoryProvider)
        .updateCreditCard(visa, name: 'Visa', terms: terms(dueDay));
  }

  await change(c, 180, 21);
  await entries.delete(uber);
  await change(other, 210, 22);
  await other
      .read(entriesRepositoryProvider)
      .update(uber, amount: Money(9500, 'EGP'));
  return backup(other);
}
