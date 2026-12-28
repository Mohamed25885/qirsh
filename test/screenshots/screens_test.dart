// Screenshots of every screen, for checking them by eye against the design.
// Not part of the normal run: it needs a phase, and writes PNGs outside git.
//
//   fvm flutter test --tags screenshots --dart-define=SHOTS=before
//
// writes build/screenshots/before/<screen>_<dark|light>_<en|ar>.png.
@Tags(['screenshots'])
library;

import 'dart:io';
import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/model_downloader.dart';
import 'package:qirsh/core/phone_room.dart';
import 'package:qirsh/data/model_store.dart';
import 'package:qirsh/features/models/model_controller.dart';
import 'package:qirsh/features/models/models_screen.dart';
import 'package:qirsh/app.dart';
import 'package:qirsh/core/widgets/currency_sheet.dart';
import 'package:qirsh/core/widgets/delete_button.dart';
import 'package:qirsh/core/widgets/segmented_control.dart';
import 'package:qirsh/core/widgets/snackbars.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/core/widgets/tag_chip.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/goals_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/budget.dart';
import 'package:qirsh/data/tables.dart' show stableId;
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/local_time.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/merge.dart';
import 'package:qirsh/core/time_zones.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/accounts/account_form_screen.dart';
import 'package:qirsh/features/accounts/account_type_screen.dart';
import 'package:qirsh/features/accounts/cash_wallet_sheet.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';
import 'package:qirsh/features/budgets/budgets_screen.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';
import 'package:qirsh/features/entries/debit_card_chips.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/recently_deleted_screen.dart';
import 'package:qirsh/features/goals/goal_form_screen.dart';
import 'package:qirsh/features/goals/goal_screen.dart';
import 'package:qirsh/features/goals/goals_providers.dart';
import 'package:qirsh/features/goals/goals_screen.dart';
import 'package:qirsh/features/goals/past_goals_screen.dart';
import 'package:qirsh/core/sms.dart';
import 'package:qirsh/features/inbox/bank_messages.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/inbox/inbox_screen.dart';
import 'package:qirsh/features/reading/receipt_reader.dart';
import 'package:qirsh/domain/language_model.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/domain/quick_entry_parser.dart';
import 'package:qirsh/domain/receipt_rules.dart';
import 'package:qirsh/features/settings/bank_messages_screen.dart';
import 'package:qirsh/features/settings/iphone_bank_setup_screen.dart';
import 'package:qirsh/features/installments/installment_plan_screen.dart';
import 'package:qirsh/features/installments/new_installment_screen.dart';
import 'package:qirsh/features/manage/edit_category_screen.dart';
import 'package:qirsh/features/manage/edit_tag_screen.dart';
import 'package:qirsh/features/manage/manage_tags_screen.dart';
import 'package:qirsh/features/recurring/recurring_rule_form.dart';
import 'package:qirsh/features/recurring/recurring_rules_screen.dart';
import 'package:qirsh/features/app_lock/pin_flow_screen.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/secret_field.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/backup/conflicts_screen.dart';
import 'package:qirsh/features/backup/import_sheet.dart';
import 'package:qirsh/features/backup/opened_backup_sheet.dart';
import 'package:qirsh/features/backup/passphrase_screen.dart';
import 'package:qirsh/features/backup/recovery_code_screen.dart';
import 'package:qirsh/features/settings/security_screen.dart';
import 'package:qirsh/data/merge_repository.dart';
import 'package:qirsh/data/phone_sync.dart';
import 'package:qirsh/features/sync/sync_phone.dart';
import 'package:qirsh/features/sync/sync_screen.dart';
import 'package:qirsh/features/sync/sync_start_screen.dart';
import 'package:qirsh/features/splash/splash_screen.dart';
import 'package:qirsh/features/trips/end_trip_screen.dart';
import 'package:qirsh/features/trips/trip_form_screen.dart';
import 'package:qirsh/features/trips/trip_screen.dart';
import 'package:qirsh/features/trips/trips_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;

import 'package:flutter_riverpod/misc.dart' show Override;

import '../helpers.dart';
import '../model_helpers.dart';
import '../sync_helpers.dart';
import '../widget_helpers.dart';

const _phase = String.fromEnvironment('SHOTS');
final _shot = GlobalKey();

Money egp(int pounds) => Money(pounds * 100, 'EGP');

/// Real fonts instead of the test font: every family the app bundles,
/// Material's icons included.
Future<void> _loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// EGP 7,850 spent this month across days and Accounts, a Credit Card that
/// owes, a Pending Entry and a Recurring Rule.
Future<void> _seed(ProviderContainer c, FakeClock clock) async {
  final today = clock.now;
  // An Entry deleted a week ago, for Recently deleted ("in 23 days"): made
  // first, so no later stamp pulls its delete marker forward.
  clock.now = today.subtract(const Duration(days: 7));
  await c
      .read(settingsRepositoryProvider)
      .completeOnboarding(defaultCurrency: 'EGP');
  final accounts = c.read(accountsRepositoryProvider);
  final entries = c.read(entriesRepositoryProvider);
  await accounts.ensureCashWallet('EGP');
  // A second EGP wallet and a USD wallet, for the Cash Wallets screens.
  await accounts.createCashWallet(
    currency: 'EGP',
    title: 'Travel cash',
    openingBalance: egp(1200),
  );
  await accounts.createCashWallet(
    currency: 'USD',
    openingBalance: Money(12000, 'USD'),
  );
  final wallet = AccountsRepository.cashWalletId('EGP');
  final food = (await latest(
    c,
    categoriesProvider.future,
  )).firstWhere((x) => x.builtIn == 'food').id;
  await entries.delete(
    await entries.logExpense(
      title: 'Old gym pass',
      accountId: wallet,
      amount: egp(300),
      categoryId: food,
      paidDate: CalendarDay(2026, 12, 6),
    ),
  );
  clock.now = today;
  final cib = await accounts.createBankAccount(
    name: 'CIB',
    currency: 'EGP',
    openingBalance: egp(18000),
  );
  final visa = await accounts.createCreditCard(
    name: 'Visa',
    terms: CreditCardTerms(
      limit: egp(50000),
      statementDay: 5,
      dueDay: 20,
      last4: '4521',
    ),
  );
  // Cached rates into EGP for the CurrencySheet: EUR from today, AED from an
  // earlier day, and none for AFN.
  final db = c.read(databaseProvider);
  for (final (base, day, rate) in [
    ('EUR', '2026-12-13', '56.8'),
    ('AED', '2026-12-01', '13.42'),
  ]) {
    await db
        .into(db.cachedRates)
        .insert(
          CachedRatesCompanion.insert(
            base: base,
            quote: 'EGP',
            day: day,
            rate: rate,
          ),
        );
  }
  final debit = await accounts.addDebitCard(cib, name: 'Debit', last4: '7730');
  await accounts.addDebitCard(cib, name: 'Travel', last4: '2048');
  // A EUR Account: Default writes its amounts the European way (1.250,50).
  await accounts.createBankAccount(name: 'Euro account', currency: 'EUR');
  final cats = {
    for (final x in await latest(c, categoriesProvider.future)) x.builtIn: x.id,
  };
  CalendarDay d(int day) => CalendarDay(2026, 12, day);
  // An Account at zero with two Entries, for the delete ConfirmDialog shot.
  final old = await accounts.createBankAccount(
    name: 'Old savings',
    currency: 'EGP',
    openingBalance: egp(3000),
  );
  for (final pounds in [1000, 2000]) {
    await entries.logExpense(
      title: 'Withdrawal',
      accountId: old,
      amount: egp(pounds),
      categoryId: cats['food']!,
      // Last month, so this month's spend stays as the budget boards show it.
      paidDate: CalendarDay(2026, 11, 4),
    );
  }
  await entries.logIncome(
    title: 'Salary',
    description: 'December, paid early',
    accountId: cib,
    amount: egp(25000),
    paidDate: d(1),
  );
  await entries.logTransfer(
    title: 'Cash for the week',
    fromAccountId: cib,
    toAccountId: wallet,
    amount: egp(2000),
    paidDate: d(2),
  );
  for (final (acc, pounds, cat, day, title) in [
    (visa, 3200, 'shopping', 3, 'New running shoes'),
    (cib, 1460, 'health', 8, 'Dentist check-up'),
    (visa, 1105, 'entertainment', 10, 'Cinema with friends'),
    (cib, 640, 'bills_utilities', 11, 'Internet bill'),
    (wallet, 1240, 'groceries', 12, 'Weekly groceries'),
    (wallet, 120, 'transport', 13, 'Taxi to the airport'),
    (wallet, 85, 'food', 13, 'Coffee and a croissant'),
  ]) {
    await entries.logExpense(
      title: title,
      description: title == 'Weekly groceries'
          ? 'Bought at the market on the corner'
          : null,
      accountId: acc,
      amount: egp(pounds),
      categoryId: cats[cat]!,
      paidDate: d(day),
      debitCardId: title == 'Internet bill' ? debit : null,
    );
  }
  await c.read(settingsRepositoryProvider).setDisplayCurrency('USD');
  await entries.logPendingExpense(
    title: 'Electricity',
    accountId: cib,
    amount: egp(240),
    categoryId: cats['bills_utilities']!,
    paidDate: d(13),
  );
  // User Categories and Tags for the manage screens: Gym with its dumbbell,
  // and "work" twice, as after two phones each added it.
  final categoriesRepo = c.read(categoriesRepositoryProvider);
  final gym = await categoriesRepo.add(
    'Gym',
    colour: 0xFF4DB6AC,
    icon: 'dumbbell',
  );
  await categoriesRepo.add("Kids' school", colour: 0xFFFFB74D, icon: 'school');
  final tagsRepo = c.read(tagsRepositoryProvider);
  final work = await tagsRepo.add('work', colour: 0xFF2F80ED);
  final reimbursable = await tagsRepo.add('reimbursable', colour: 0xFF00897B);
  final family = await tagsRepo.add('family', colour: 0xFFFFB74D);
  final subs = await tagsRepo.add('subscriptions', colour: 0xFF90A4AE);
  await c
      .read(databaseProvider)
      .into(c.read(databaseProvider).tags)
      .insert(
        TagsCompanion.insert(
          id: 'tag/work',
          hlc: '2026-12-01T09:00:00.000Z-0000-seed',
          name: 'work',
          colour: const Value(0xFF2F80ED),
          sortOrder: const Value(9),
        ),
      );
  for (final (title, category, pounds, tags) in [
    ('Gym membership', gym, 450, {subs}),
    ('Team lunch', cats['food']!, 210, {work, reimbursable}),
    ('Birthday dinner', cats['food']!, 380, {family}),
  ]) {
    await entries.logExpense(
      title: title,
      accountId: wallet,
      amount: egp(pounds),
      categoryId: category,
      paidDate: d(9),
      tagIds: tags,
    );
  }
  await c
      .read(recurringRepositoryProvider)
      .add(
        RecurringRule.draft(
          kind: EntryType.expense,
          name: 'Rent',
          accountId: cib,
          amount: egp(4000),
          categoryId: cats['bills_utilities']!,
          recurrence: const Recurrence(RecurrenceUnit.months),
          start: d(25),
        ),
      );
  // The Monthly Budget and Limits (#15): EGP 12,000 budget, five Category
  // Limits (Shopping over) and a Tag Limit, against the seed's spending.
  final budgets = c.read(budgetsRepositoryProvider);
  await budgets.setMonthlyBudget(month: '2026-12', amount: egp(12000));
  for (final (cat, pounds) in [
    ('groceries', 1500),
    ('bills_utilities', 2000),
    ('food', 2000),
    ('transport', 1200),
    ('shopping', 3000),
  ]) {
    await budgets.setLimit(
      kind: LimitKind.category,
      targetId: cats[cat]!,
      amount: egp(pounds),
    );
  }
  await budgets.setLimit(kind: LimitKind.tag, targetId: subs, amount: egp(800));
  // The canvas Installment Plan (#11): Laptop · Valu, EGP 36,000 at 18% flat
  // over 12 months, charged to Visa, first due 25 Sep. September and October
  // are paid, November is paid in part from CIB, December is Pending, so
  // EGP 33,400 is still owed and 10 of 12 are left, as the canvas shows.
  final installments = c.read(installmentsRepositoryProvider);
  final planId = await installments.addPlan(
    name: 'Laptop · Valu',
    principal: egp(36000),
    rateBp: 1800,
    method: FinancingMethod.flat,
    months: 12,
    firstDue: CalendarDay(2026, 9, 25),
    accountId: visa,
  );
  await installments.generateDue(CalendarDay(2026, 12, 13));
  final planPending = await c
      .read(entriesRepositoryProvider)
      .watchPending()
      .first;
  for (final e in planPending.where(
    (e) => e.installmentPlanId == planId && (e.installmentIndex ?? 99) < 2,
  )) {
    await entries.confirm(e.id);
  }
  await installments.payInstallment(
    planId: planId,
    index: 2,
    amount: egp(2000),
    accountId: cib,
    paidDate: CalendarDay(2026, 11, 25),
  );
}

Future<void> _drain(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await settle(tester);
}

/// Reads for ever, so a shot can show it.
class _NeverDone implements ReceiptReader {
  @override
  Future<ReceiptDraft?> read(
    Uint8List photo,
    QuickEntryContext known, {
    required void Function(ReadingStep step) onStep,
    LanguageModel? model,
  }) {
    onStep(ReadingStep.readingTotal);
    return Completer<ReceiptDraft?>().future;
  }
}

void main() {
  // Without a phase this file has nothing to do, so the normal run skips it.
  if (_phase.isEmpty) return;
  autoUpdateGoldenFiles = true;

  for (final dark in [true, false]) {
    for (final arabic in [false, true]) {
      final variant = '${dark ? 'dark' : 'light'}_${arabic ? 'ar' : 'en'}';

      Future<ProviderContainer> start(
        WidgetTester tester, {
        bool seeded = true,
        bool splash = false,
        FakeAppLockStore? appLock,
        FakeBackupStore? backupStore,
        FakeBiometrics? biometrics,
        FakeLocationSource? location,
        Future<void> Function(ProviderContainer)? prepare,
        SmsInbox? sms,
        FakeNotifications? notifications,
        List<Override> overrides = const [],
      }) async {
        tester.view.physicalSize = const Size(780, 1688);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        SharedPreferences.setMockInitialValues({
          'locale': arabic ? 'ar' : 'en',
        });
        rootBundle.clear();
        await tester.runAsync(() async {
          await _loadFonts();
          await EasyLocalization.ensureInitialized();
        });
        DateFormat.useNativeDigitsByDefaultFor('ar', false);
        final clock = FakeClock()..now = DateTime(2026, 12, 13, 9);
        final c = makeContainer(
          clock: clock,
          rates: FakeRateSource()
            ..rates['EGP>USD'] = '0.0203'
            ..rates['USD>EGP'] = '49.3'
            ..rates['VND>EGP'] = '0.0019',
          splash: splash,
          appLockStore: appLock,
          backupStore: backupStore,
          biometrics: biometrics,
          location: location,
          sms: sms,
          notifications: notifications,
          // The splash holds on its finished frame, for the shot.
          overrides: [
            if (splash) appReadyProvider.overrideWithValue(false),
            receiptReaderProvider.overrideWithValue(_NeverDone()),
            ...overrides,
          ],
        );
        if (seeded) await tester.runAsync(() => _seed(c, clock));
        if (prepare != null) await tester.runAsync(() => prepare(c));
        await tester.pumpWidget(
          RepaintBoundary(
            key: _shot,
            child: UncontrolledProviderScope(
              container: c,
              child: const QirshApp(),
            ),
          ),
        );
        await _drain(tester);
        return c;
      }

      Future<void> shoot(WidgetTester tester, String screen) async {
        await _drain(tester);
        await expectLater(
          find.byKey(_shot),
          matchesGoldenFile(
            '../../build/screenshots/$_phase/${screen}_$variant.png',
          ),
        );
      }

      NavigatorState nav(WidgetTester tester) =>
          tester.state<NavigatorState>(find.byType(Navigator).last);

      Future<void> open(WidgetTester tester, Widget screen) async {
        nav(tester).push(MaterialPageRoute<void>(builder: (_) => screen));
        await _drain(tester);
      }

      Future<void> back(WidgetTester tester) async {
        nav(tester).pop();
        await _drain(tester);
      }

      Future<void> tab(WidgetTester tester, int i) async {
        await tester.tap(
          find
              .descendant(
                of: find.byType(FloatingNavBar),
                matching: find.byType(InkWell),
              )
              .at(i),
        );
        await _drain(tester);
      }

      testWidgets('splash $variant', (tester) async {
        await start(tester, seeded: false, splash: true);
        await shoot(tester, '00_splash');
      });

      testWidgets('onboarding $variant', (tester) async {
        await start(tester, seeded: false);
        await shoot(tester, '01_onboarding_1_welcome');
        await tester.tap(find.text(arabic ? 'متابعة' : 'Continue'));
        await _drain(tester);
        await shoot(tester, '01_onboarding_2_currency');
        await tester.tap(find.text(arabic ? 'متابعة' : 'Continue'));
        await _drain(tester);
        await shoot(tester, '01_onboarding_3_lock');
      });

      testWidgets('backup $variant', (tester) async {
        final keys = (await tester.runAsync(
          () => const BackupCrypto().newKeys(
            now: DateTime.utc(2026, 12),
            passphrase: 'ful with a lot of tahini',
            recoveryCode: 'K7QM2XRT9BHDWP4NVJ6CE8FS',
          ),
        ))!;
        final store = FakeBackupStore()
          ..savedKeys = keys
          ..last = (made: DateTime(2026, 12, 6), records: 2418);
        final c = await start(tester, backupStore: store);
        await open(tester, const SecurityScreen());
        await shoot(tester, '28_security_backup');
        await open(tester, RecoveryCodeScreen(code: keys.recoveryCode));
        await shoot(tester, '28_recovery_code');
        await back(tester);

        Future<void> type(String key, String text) async {
          await tester.enterText(find.byKey(Key(key)), text);
          await _drain(tester);
        }

        await open(tester, const PassphraseScreen());
        await type('passphrase', 'koshary with crispy onions');
        await type('repeatPassphrase', 'koshary with crispy onions');
        await shoot(tester, '28_passphrase_set');
        await back(tester);
        await open(tester, PassphraseScreen(current: keys));
        await type('currentPassphrase', 'ful with a lot of tahini');
        await type('passphrase', 'koshary and rice');
        await type('repeatPassphrase', 'koshary and ri');
        await shoot(tester, '28_passphrase_change');
        await back(tester);

        final repo = c.read(backupRepositoryProvider);
        final file = (await tester.runAsync(() => repo.export(keys)))!.file;
        final sheets = tester.element(find.byType(SecurityScreen));
        unawaited(showOpenedBackupSheet(sheets, repo.readHeader(file)));
        await _drain(tester);
        await shoot(tester, '28_opened_backup');
        await tester.tap(find.byKey(const Key('replaceImport')).last);
        await _drain(tester);
        await shoot(tester, '28_opened_backup_replace');
        await tester.tap(find.byType(PillButton).last);
        await _drain(tester);
        unawaited(
          showImportSheet(
            sheets,
            replace: true,
            header: repo.readHeader(file),
            recordsHere: 1204,
            import: (secret) =>
                c.read(backupProvider.notifier).replaceWith(file, secret),
          ),
        );
        await _drain(tester);
        await tester.enterText(find.byType(SecretField), 'wrong one');
        await _drain(tester);
        await shoot(tester, '28_replace_import');
        await tester.ensureVisible(find.byType(PillButton).first);
        await tester.tap(find.byType(PillButton).first);
        for (var i = 0; i < 40; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pump(const Duration(milliseconds: 50));
        }
        await shoot(tester, '28_passphrase_wrong');
      });

      testWidgets('sync $variant', (tester) async {
        final keys = (await tester.runAsync(
          () => const BackupCrypto().newKeys(
            now: DateTime.utc(2026, 12),
            passphrase: 'ful with a lot of tahini',
            recoveryCode: 'K7QM2XRT9BHDWP4NVJ6CE8FS',
          ),
        ))!;
        final sync = FakePhoneSync();
        final phone = FakeSyncPhone();
        await start(
          tester,
          backupStore: FakeBackupStore()
            ..savedKeys = keys
            ..last = (made: DateTime(2026, 12, 20), records: 2418),
          overrides: [
            phoneSyncProvider.overrideWithValue(sync),
            syncPhoneProvider.overrideWithValue(phone),
          ],
        );
        Future<void> shot(String board) => shoot(tester, '30_$board');
        Future<void> type(Finder field, String text) async {
          await tester.enterText(field, text);
          await _drain(tester);
        }

        Future<FakeTalk> begin({
          bool scans = false,
          bool oneWay = false,
        }) async {
          await open(tester, SyncScreen(scans: scans, oneWay: oneWay));
          if (!scans) return sync.talk;
          phone.onCode!(syncInvite.toString());
          await _drain(tester);
          return sync.talk;
        }

        await open(tester, const SyncStartScreen());
        await shot('SyncStart');

        // The phone that shows the code.
        var talk = await begin();
        await shot('SyncCode');
        talk.step(SyncStep.connected);
        await shot('SyncConnected');
        unawaited(talk.ask());
        await _drain(tester);
        await type(find.byType(SecretField), 'four words12');
        await shot('SyncSecret');
        await tester.tap(find.byType(PillButton).first);
        await _drain(tester);
        unawaited(talk.ask(triesLeft: 4));
        await _drain(tester);
        await shot('SyncSecretWrong');
        await tester.tap(find.byType(PillButton).last);
        await _drain(tester);
        await type(find.byType(SecretField), '7KQ2-M9XF-PL4C-WD8R-');
        await shot('SyncSecretCode');
        for (final (step, board) in [
          (SyncStep.copying, 'SyncProgress'),
          (SyncStep.saving, 'SyncSaving'),
        ]) {
          talk.step(step);
          await shot(board);
        }
        talk.end.complete((changed: 34, conflicts: 0));
        await shot('SyncDone');
        await back(tester);
        for (final (MergeResult? result, board) in [
          ((changed: 34, conflicts: 3), 'SyncDoneConflicts'),
          ((changed: 0, conflicts: 0), 'SyncDoneNothing'),
          (null, 'SyncDoneOther'),
        ]) {
          talk = await begin(oneWay: result == null);
          talk.end.complete(result);
          await shot(board);
          await back(tester);
        }

        // The phone that scans.
        await open(tester, const SyncScreen(scans: true, oneWay: false));
        await shot('SyncScan');
        phone.onCode!('not ours');
        await shot('SyncScanWrong');
        phone.onNoCamera!();
        await shot('SyncCameraOff');
        await back(tester);
        for (final oneWay in [false, true]) {
          talk = await begin(scans: true);
          unawaited(talk.start(oneWay: oneWay));
          await shot(oneWay ? 'SyncConfirmOne' : 'SyncConfirm');
          await back(tester);
        }

        for (final (scans, problem, board) in [
          (false, SyncProblem.noPassphrase, 'SyncNoPassphrase'),
          (true, SyncProblem.noPassphrase, 'SyncNoPassphraseOther'),
          (true, SyncProblem.updateThisPhone, 'SyncUpdateHere'),
          (true, SyncProblem.updateOtherPhone, 'SyncUpdateThere'),
          (true, SyncProblem.cannotConnect, 'SyncCantReach'),
          (true, SyncProblem.lost, 'SyncLost'),
          (true, SyncProblem.lostLate, 'SyncLostLate'),
          (true, SyncProblem.wrongSecret, 'SyncTooMany'),
          (true, SyncProblem.damaged, 'SyncDamaged'),
        ]) {
          talk = await begin(scans: scans);
          talk.fails(problem);
          await shot(board);
          await back(tester);
        }

        await open(tester, const SecurityScreen());
        await shot('SecuritySync');
        await open(tester, const PassphraseScreen(forSync: true));
        await type(find.byKey(const Key('passphrase')), 'koshary with it');
        await type(
          find.byKey(const Key('repeatPassphrase')),
          'koshary with it',
        );
        await shot('SyncPassphraseNew');
        await back(tester);
        await open(tester, PassphraseScreen(current: keys));
        await type(
          find.byKey(const Key('currentPassphrase')),
          'ful and tahini',
        );
        for (final key in ['passphrase', 'repeatPassphrase']) {
          await type(find.byKey(Key(key)), 'koshary with crispy onions');
        }
        await tester.tap(find.byKey(const Key('lostPhone')));
        await shot('PassphraseLostPhone');
        await back(tester);
        await open(
          tester,
          RecoveryCodeScreen(code: keys.recoveryCode, replaces: true),
        );
        await shot('RecoveryCodeNew');
      });

      testWidgets('new phone $variant', (tester) async {
        final sync = FakePhoneSync();
        final phone = FakeSyncPhone();
        final c = await start(
          tester,
          seeded: false,
          overrides: [
            phoneSyncProvider.overrideWithValue(sync),
            syncPhoneProvider.overrideWithValue(phone),
          ],
        );
        Future<void> tapLast() async {
          await tester.tap(find.byType(PillButton).last);
          await _drain(tester);
        }

        Future<void> scan() async {
          await tapLast();
          await tapLast();
          phone.onCode!(syncInvite.toString());
          await _drain(tester);
        }

        await shoot(tester, '33_WelcomeOther');
        await tapLast();
        await shoot(tester, '33_NewPhoneSteps');
        await back(tester);
        await scan();
        sync.talk.fails(SyncProblem.lost);
        await shoot(tester, '33_NewPhoneStopped');
        await tapLast();
        await scan();
        unawaited(sync.talk.start(oneWay: false));
        await shoot(tester, '33_NewPhoneConfirm');
        await tester.runAsync(
          () => c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP'),
        );
        sync.talk.end.complete((changed: 2418, conflicts: 0));
        await shoot(tester, '33_NewPhoneDone');
      });

      testWidgets('conflicts $variant', (tester) async {
        const passphrase = 'ful with a lot of tahini';
        final c = await start(
          tester,
          prepare: (c) async {
            final file = await conflictingBackup(c, passphrase);
            await c
                .read(backupRepositoryProvider)
                .mergeWith(
                  file,
                  const PassphraseSecret(passphrase),
                  ConflictPolicy.askMe,
                );
          },
        );
        await open(tester, const SecurityScreen());
        await shoot(tester, '29_security_import');
        await open(tester, const ConflictsScreen());
        await shoot(tester, '29_conflicts');
        expect(c.read(conflictsProvider).value, hasLength(3));
      });

      testWidgets('foreign spending $variant', (tester) async {
        late String planId;
        final c = await start(
          tester,
          prepare: (c) async {
            final bank = await c
                .read(accountsRepositoryProvider)
                .createBankAccount(name: 'USD Bank', currency: 'USD');
            planId = await c
                .read(installmentsRepositoryProvider)
                .addPlan(
                  name: 'Laptop',
                  principal: Money(120000, 'USD'),
                  rateBp: 0,
                  method: FinancingMethod.flat,
                  months: 12,
                  firstDue: CalendarDay(2026, 12, 1),
                  accountId: bank,
                );
            await c
                .read(ratesRepositoryProvider)
                .dayRate('USD', 'EGP', CalendarDay.of(c.read(clockProvider)()));
          },
        );
        Future<void> pickVisa(String field) async {
          await tester.ensureVisible(find.byKey(Key(field)));
          await _drain(tester);
          await tester.tap(find.byKey(Key(field)));
          await _drain(tester);
          final visa = find.descendant(
            of: find.byKey(const Key('accountSheet')),
            matching: find.textContaining('Visa'),
          );
          await tester.scrollUntilVisible(
            visa,
            80,
            scrollable: find.descendant(
              of: find.byKey(const Key('accountSheet')),
              matching: find.byType(Scrollable),
            ),
          );
          await tester.tap(visa);
          await _drain(tester);
        }

        final visa = c
            .read(balancesProvider)
            .requireValue
            .firstWhere((b) => b.account.type == AccountType.creditCard)
            .account;
        await open(tester, AddEntryScreen(account: visa));
        await tester.ensureVisible(find.byKey(const Key('currencyPill')));
        await tester.tap(find.byKey(const Key('currencyPill')));
        await _drain(tester);
        await tester.tap(find.byKey(const Key('currency.USD')).first);
        await _drain(tester);
        await tester.enterText(find.byKey(const Key('amount')), '20');
        await tester.enterText(find.byKey(const Key('foreignFee')), '29.64');
        await _drain(tester);
        await tester.ensureVisible(find.byKey(const Key('amount')));
        await shoot(tester, '30_foreign_spend');
        await tester.ensureVisible(find.byKey(const Key('paidDate')));
        await _drain(tester);
        await shoot(tester, '31_local_time_row');
        await tester.tap(find.byKey(const Key('paidDate')));
        await _drain(tester);
        await shoot(tester, '31_local_time_sheet');
        await tester.tap(find.byKey(const Key('pickZone')));
        await _drain(tester);
        await shoot(tester, '31_time_zones');
        await back(tester);
        await back(tester);
        await back(tester);
        await open(tester, InstallmentPlanScreen(planId: planId));
        await tester.ensureVisible(find.byKey(const Key('installment.0')));
        await tester.tap(find.byKey(const Key('installment.0')));
        await _drain(tester);
        await pickVisa('payAccount');
        await shoot(tester, '30_foreign_installment');
      });

      // In Vietnam (#21): Add Expense starts in VND.
      testWidgets('away $variant', (tester) async {
        await start(
          tester,
          location: FakeLocationSource('Asia/Ho_Chi_Minh', 'VN'),
        );
        await tester.tap(find.byKey(const Key('quickEntryAdd')));
        await _drain(tester);
        await tester.tap(find.byKey(const Key('addMenu.expense')));
        await _drain(tester);
        await shoot(tester, '33_away');
      }, timeout: const Timeout(Duration(seconds: 60)));

      // Trips (#12): today is Day 4 of one, or the next is planned.
      for (final active in [true, false]) {
        final shot = active ? 'trip' : 'trip_next';
        testWidgets('$shot $variant', (tester) async {
          final c = await start(
            tester,
            prepare: (c) async {
              final repo = c.read(entriesRepositoryProvider);
              final trips = c.read(tripsRepositoryProvider);
              final all = await latest(c, entryItemsProvider.future);
              final start = CalendarDay(2026, 12, active ? 10 : 16);
              final id = await trips.save(
                name: arabic ? 'فيتنام' : 'Vietnam',
                start: start,
                end: start.plusDays(24),
                budget: Money(150000, 'USD'),
                currencies: const ['VND', 'USD'],
                add: {
                  ...all
                      .where(
                        (e) =>
                            e.type == EntryType.expense && e.paidDate < start,
                      )
                      .take(2)
                      .map((e) => e.id),
                },
              );
              for (final e in all) {
                if (e.paidDate >= start) {
                  await repo.update(e.id, trip: Value(id));
                }
              }
              final trip = (await trips.watchAll().first).single;
              // Their rates are cached, so the screens show them at once.
              await trips.watchTotals(trip, 'USD').first;
            },
          );
          final trip = c.read(tripsProvider).value!.single;
          await shoot(tester, '32_home_$shot');
          await open(tester, TripFormScreen(trip: trip));
          await shoot(tester, '32_form_$shot');
          await back(tester);
          await open(tester, TripScreen(tripId: trip.id));
          await shoot(tester, '32_$shot');
        }, timeout: const Timeout(Duration(seconds: 60)));
      }

      // Trip Mode (#13), under and over the Daily Budget.
      for (final over in [false, true]) {
        final shot = over ? 'trip_mode_over' : 'trip_mode';
        testWidgets('$shot $variant', (tester) async {
          await start(
            tester,
            prepare: (c) async {
              final repo = c.read(entriesRepositoryProvider);
              final trips = c.read(tripsRepositoryProvider);
              final dong = await c
                  .read(accountsRepositoryProvider)
                  .createCashWallet(
                    currency: 'VND',
                    openingBalance: Money(3500000, 'VND'),
                  );
              final start = CalendarDay(2026, 12, 10);
              final id = await trips.save(
                name: arabic ? 'فيتنام' : 'Vietnam',
                start: start,
                end: start.plusDays(24),
                budget: Money(102500, 'USD'),
                currencies: const ['VND', 'USD'],
              );
              Future<void> spend(
                String title,
                int dongs,
                int day,
                String category, {
                String? time,
                Coverage? coverage,
              }) => repo.logExpense(
                title: title,
                accountId: dong,
                amount: Money(dongs, 'VND'),
                categoryId: stableId('category/$category'),
                paidDate: start.plusDays(day - 1),
                localTime: time == null
                    ? null
                    : LocalTime.tryParse(time, 'Asia/Ho_Chi_Minh'),
                coverage: coverage,
                trip: Value(id),
              );
              await spend(
                arabic ? 'النُّزل' : 'Hostel',
                1200000,
                1,
                'lodging',
                coverage: Coverage(
                  start,
                  start.plusDays(4),
                  CoverageUnit.nights,
                ),
              );
              await spend(arabic ? 'عشاء' : 'Dinner', 600000, 1, 'food');
              await spend(arabic ? 'جولة' : 'Tour', 900000, 2, 'food');
              await spend(arabic ? 'سوق' : 'Market', 500000, 3, 'food');
              await spend(
                arabic ? 'فو ثين' : 'Phở Thìn',
                60000,
                4,
                'food',
                time: '08:10',
              );
              await spend(
                arabic ? 'جراب إلى الحي القديم' : 'Grab to Old Quarter',
                104000,
                4,
                'transport',
                time: '11:35',
              );
              if (over) {
                await spend(
                  arabic ? 'عرض الدمى المائية' : 'Water puppet show',
                  2354000,
                  4,
                  'food',
                  time: '19:00',
                );
              }
              final trip = (await trips.watchAll().first).single;
              await trips.watchTotals(trip, 'USD').first;
              await trips.watchTotals(trip, 'EGP').first;
            },
          );
          await shoot(tester, '34_$shot');
          await tester.drag(
            find.byType(ListView).first,
            const Offset(0, -3000),
          );
          await _drain(tester);
          await shoot(tester, '34_${shot}_end');
        }, timeout: const Timeout(Duration(seconds: 60)));
      }

      // Ending a Trip on Day 24 of 25, and its summary after (#14).
      testWidgets('end_trip $variant', (tester) async {
        late String id;
        final c = await start(
          tester,
          prepare: (c) async {
            final repo = c.read(entriesRepositoryProvider);
            final trips = c.read(tripsRepositoryProvider);
            final dong = await c
                .read(accountsRepositoryProvider)
                .createCashWallet(
                  currency: 'VND',
                  openingBalance: Money(26000000, 'VND'),
                );
            final start = CalendarDay(2026, 11, 20);
            id = await trips.save(
              name: arabic ? 'فيتنام' : 'Vietnam',
              start: start,
              end: start.plusDays(24),
              budget: Money(102500, 'USD'),
              currencies: const ['VND'],
            );
            const kinds = [
              'food',
              'transport',
              'lodging',
              'travel_activities',
              'shopping',
            ];
            for (var i = 0; i < 24; i++) {
              await repo.logExpense(
                title: 'Thing',
                accountId: dong,
                amount: Money(500000 + (i * 7 % 11) * 110000, 'VND'),
                categoryId: stableId('category/${kinds[i * i % 5]}'),
                paidDate: start.plusDays(i),
                localTime: LocalTime.tryParse(
                  '12:00',
                  i < 20 ? 'Asia/Ho_Chi_Minh' : 'Asia/Phnom_Penh',
                ),
                trip: Value(id),
              );
            }
            final trip = (await trips.watchAll().first).single;
            await trips.watchTotals(trip, 'USD').first;
            await trips.watchTotals(trip, 'EGP').first;
          },
        );
        await open(tester, EndTripScreen(tripId: id));
        await shoot(tester, '35_end_trip');
        await back(tester);
        await tester.runAsync(
          () => c
              .read(tripsRepositoryProvider)
              .end(id, day: CalendarDay(2026, 12, 13)),
        );
        await _drain(tester);
        await open(tester, TripScreen(tripId: id));
        await shoot(tester, '35_past_trip');
        await tester.drag(
          find.byType(CustomScrollView).last,
          const Offset(0, -640),
        );
        await _drain(tester);
        await shoot(tester, '35_past_trip_end');
      }, timeout: const Timeout(Duration(seconds: 60)));

      // The canvas's December (#16).
      testWidgets('reports $variant', (tester) async {
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final repo = c.read(entriesRepositoryProvider);
            final accounts = c.read(accountsRepositoryProvider);
            Money egp(int pounds) => Money(pounds * 100, 'EGP');
            final bank = await accounts.createBankAccount(
              name: 'CIB',
              currency: 'EGP',
              openingBalance: egp(4000),
            );
            final visa = await accounts.createCreditCard(
              name: 'Visa',
              terms: CreditCardTerms(
                limit: egp(50000),
                statementDay: 1,
                dueDay: 25,
                last4: '4521',
              ),
            );
            for (final (key, spent, limit) in [
              ('groceries', 2180, 3000),
              ('bills_utilities', 1640, 2000),
              ('food', 1240, 1500),
              ('shopping', 1105, 1000),
              ('transport', 920, 1200),
              ('health', 450, 800),
              ('entertainment', 315, 600),
            ]) {
              await repo.logExpense(
                title: 'Thing',
                accountId: spent > 2000 || spent < 1000 ? bank : visa,
                amount: egp(spent),
                categoryId: stableId('category/$key'),
                paidDate: CalendarDay(2026, 12, 5),
              );
              await c
                  .read(budgetsRepositoryProvider)
                  .setLimit(
                    kind: LimitKind.category,
                    targetId: stableId('category/$key'),
                    amount: egp(limit),
                  );
            }
            for (final (i, out) in [9500, 11000, 10400, 12800, 10100].indexed) {
              await repo.logExpense(
                title: 'Thing',
                accountId: bank,
                amount: egp(out),
                categoryId: stableId('category/bills_utilities'),
                paidDate: CalendarDay(2026, 7 + i, 9),
              );
            }
            for (var m = 7; m <= 12; m++) {
              await repo.logIncome(
                title: 'Salary',
                accountId: bank,
                amount: egp(m == 10 ? 13500 : 12500),
                paidDate: CalendarDay(2026, m, 1),
              );
            }
            await repo.logTransfer(
              title: 'Savings',
              fromAccountId: null,
              toAccountId: bank,
              amount: egp(4000),
              paidDate: CalendarDay(2026, 10, 3),
            );
            await c
                .read(installmentsRepositoryProvider)
                .addPlan(
                  name: arabic ? 'أقساط اللابتوب' : 'Laptop installments',
                  principal: egp(36000),
                  rateBp: 0,
                  method: FinancingMethod.flat,
                  months: 12,
                  firstDue: CalendarDay(2026, 12, 25),
                  accountId: visa,
                );
            final goals = c.read(goalsRepositoryProvider);
            for (final (name, amount) in [
              (arabic ? 'اليابان' : 'Japan', 7395),
              (arabic ? 'البيت' : 'House', 3000),
              (arabic ? 'فيتنام' : 'Vietnam', 2000),
              (arabic ? 'وقت الحاجة' : 'Rainy day', 1300),
            ]) {
              final id = await goals.create(
                name: name,
                target: egp(20000),
                date: CalendarDay(2027, 3, 22),
                keptIn: 'EGP',
              );
              await repo.logTransfer(
                title: name,
                fromAccountId: bank,
                toAccountId: (await latest(
                  c,
                  goalsProvider.future,
                )).firstWhere((g) => g.goal.id == id).goal.accountId,
                amount: egp(amount),
                paidDate: CalendarDay(2026, 12, 5),
              );
            }
          },
        );
        await tester.tap(find.byIcon(Icons.bar_chart));
        await _drain(tester);
        await shoot(tester, '36_reports');
        await tester.drag(find.byType(ListView).first, const Offset(0, -620));
        await _drain(tester);
        await shoot(tester, '36_reports_middle');
        await tester.scrollUntilVisible(
          find.byKey(const Key('reportGoalsTotal')),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.drag(find.byType(ListView).first, const Offset(0, -350));
        await _drain(tester);
        await shoot(tester, '36_reports_goals');
        await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
        await _drain(tester);
        await shoot(tester, '36_reports_end');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('split $variant', (tester) async {
        final names = arabic
            ? ['عمر', 'سارة', 'منى', 'كريم', 'نور']
            : ['Omar', 'Sara', 'Mona', 'Karim', 'Nour'];
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final people = [
              for (final name in names)
                await c.read(peopleRepositoryProvider).named(name),
            ];
            final [omar, sara, mona, ...] = people;
            await c
                .read(billDraftRepositoryProvider)
                .save(
                  BillSplit.start(
                    currency: 'EGP',
                    day: CalendarDay(2026, 12, 12),
                  ).copyWith(
                    title: arabic ? 'أبو طارق' : 'Abou Tarek',
                    people: [omar, sara, mona],
                    dishes: [
                      SplitDish(
                        name: arabic ? 'كشري كبير' : 'Koshary, large',
                        price: 18000,
                        quantity: 2,
                        eaters: [splitMe, omar.id],
                      ),
                      SplitDish(
                        name: arabic ? 'فطير مشلتت' : 'Feteer meshaltet',
                        price: 16000,
                        eaters: [splitMe, omar.id, sara.id, mona.id],
                      ),
                      SplitDish(
                        name: arabic ? 'أرز باللبن' : 'Rice pudding',
                        price: 13500,
                        quantity: 3,
                        eaters: [sara.id, mona.id],
                        percents: {sara.id: 60, mona.id: 40},
                      ),
                    ],
                    tip: 4000,
                    delivery: 3000,
                    deliveredTo: () => {splitMe, omar.id},
                    deposit: 10000,
                    depositBy: () => omar.id,
                  ),
                );
          },
        );
        Future<void> tapKey(String key) async {
          await tester.ensureVisible(find.byKey(Key(key)));
          await _drain(tester);
          await tester.tap(find.byKey(Key(key)));
          await _drain(tester);
        }

        await tapKey('quickEntryAdd');
        await tapKey('addMenu.split');
        await shoot(tester, '43_split_unfinished');
        await tapKey('continueSplit');
        await shoot(tester, '43_split_people');
        await tapKey('splitNext');
        await shoot(tester, '43_split_dishes');
        await tapKey('editDish.0');
        await shoot(tester, '43_split_dish');
        await tapKey('saveDish');
        await tapKey('partial.2');
        await shoot(tester, '43_split_partial');
        await tapKey('partialDone');
        await tapKey('splitNext');
        await shoot(tester, '43_split_extras');
        await tester.ensureVisible(find.byKey(const Key('extra.deposit')));
        await tester.drag(
          find.byKey(const Key('extra.deposit')),
          const Offset(0, -300),
        );
        await _drain(tester);
        await shoot(tester, '43_split_extras_end');
        await tapKey('splitNext');
        await shoot(tester, '43_split_who_paid');
        await tapKey('splitNext');
        await shoot(tester, '43_split_share');
        await tester.ensureVisible(find.byKey(const Key('messagePreview')));
        await _drain(tester);
        await shoot(tester, '43_split_message');
        await tapKey('splitNext');
        await tester.tap(find.byType(InboxBanner));
        await _drain(tester);
        await shoot(tester, '43_split_paybacks');
        await tester.tap(find.byKey(const Key('confirmPending')).first);
        await _drain(tester);
        await tester.binding.handlePopRoute();
        await _drain(tester);
        await tapKey('openSettings');
        await tester.scrollUntilVisible(
          find.byKey(const Key('settingsPeople')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await _drain(tester);
        await shoot(tester, '43_settings_people');
        await tapKey('settingsPeople');
        await shoot(tester, '43_people');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('saved answers $variant', (tester) async {
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final answers = c.read(savedAnswersRepositoryProvider);
            // Invented shops.
            for (final (shop, times) in [
              (arabic ? 'مشويات النيل' : 'Nile Grill', 3),
              (arabic ? 'كافيه الدلتا' : 'Delta Cafe', 1),
            ]) {
              for (var i = 0; i < times; i++) {
                await answers.rememberLayout(
                  shop,
                  const LineAnswer(shape: '<>>', total: 0, quantity: 2),
                );
              }
            }
            await answers.rememberWording('a', MessageKind.expense);
            await answers.rememberWording('b', null);
          },
        );
        await tester.tap(find.byKey(const Key('openSettings')));
        await _drain(tester);
        final row = find.byKey(const Key('settingsSavedAnswers'));
        await tester.scrollUntilVisible(
          row,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(row);
        await _drain(tester);
        await tester.tap(row);
        await _drain(tester);
        await shoot(tester, '50_saved_answers');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('unclear receipt lines $variant', (tester) async {
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final omar = await c
                .read(peopleRepositoryProvider)
                .named(arabic ? 'عمر' : 'Omar');
            await c
                .read(billDraftRepositoryProvider)
                .save(
                  formSplit(
                    BillSplit.start(
                      currency: 'EGP',
                      day: CalendarDay(2026, 12, 12),
                    ).copyWith(
                      step: SplitStep.dishes,
                      people: [omar],
                      // Invented, as every receipt here is.
                      description: arabic
                          ? '40 كفتة 12 2\n45 أرز 14 3\n9 سلطة 8 1.5'
                          : '40 Kofta 12 2\n45 Rice 14 3\n9 Salad 8 1.5',
                    ),
                    0,
                    name: 'Bill',
                    rest: 'Rest',
                  ),
                );
          },
        );
        Future<void> tapKey(String key) async {
          await tester.ensureVisible(find.byKey(Key(key)));
          await _drain(tester);
          await tester.tap(find.byKey(Key(key)));
          await _drain(tester);
        }

        await tapKey('quickEntryAdd');
        await tapKey('addMenu.split');
        await tapKey('continueSplit');
        await shoot(tester, '49_unclear_lines');
        await tapKey('sortLines');
        await shoot(tester, '49_which_total');
        await tapKey('lineNumber.0');
        await shoot(tester, '49_which_quantity');
        await tapKey('lineNumber.2');
        await shoot(tester, '49_is_this_right');
        await tapKey('useAnswer');
        await tester.ensureVisible(find.byKey(const Key('checkDish.2')));
        await _drain(tester);
        await shoot(tester, '49_check_dish');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('receipts being read $variant', (tester) async {
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final jobs = c.read(readingJobsRepositoryProvider);
            for (final (i, state) in ReadingState.values.indexed) {
              if (state == ReadingState.done) continue;
              final id = await jobs.add(
                Uint8List(1),
                DateTime(2026, 12, 13, i),
              );
              if (state != ReadingState.waiting) {
                await jobs.finish(
                  id,
                  state,
                  const ReceiptDraft(
                    title: 'Blue Cup',
                    description: 'Latte 70.00\nCheesecake 95.50',
                  ),
                );
              }
            }
          },
        );
        await _drain(tester);
        await shoot(tester, '46_home_reading');
        await open(tester, const InboxScreen());
        await shoot(tester, '46_inbox_reading');
        await tester.tap(find.byKey(const Key('fillReading')));
        await _drain(tester);
        await shoot(tester, '47_receipt_partial');
      });

      testWidgets('the model read it otherwise $variant', (tester) async {
        final day = CalendarDay(2026, 12, 13);
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final jobs = c.read(readingJobsRepositoryProvider);
            await jobs.finish(
              await jobs.add(Uint8List(1), DateTime(2026, 12, 13)),
              ReadingState.partial,
              ReceiptDraft(
                title: 'Blue Cup',
                description: 'Latte 70.00\nCheesecake 95.50',
                amount: Money(16550, 'EGP'),
                other: ReceiptDraft(amount: Money(18867, 'EGP'), day: day),
              ),
            );
            final items = c.read(reviewItemsRepositoryProvider);
            await items.add(
              UnclearMessage(reason: ReviewReason.kind, day: day),
              LocalMoment(day, null),
              text: '-',
            );
            await items.settle((await items.takeMessage())!.id, (
              kind: MessageKind.expense,
              amount: Money(64000, 'EGP'),
              title: 'Green Market',
            ));
          },
        );
        await _drain(tester);
        await open(tester, const InboxScreen());
        await shoot(tester, '49_inbox_model');
        await tester.tap(find.byKey(const Key('fillReading')));
        await _drain(tester);
        await shoot(tester, '49_receipt_differs');
      });

      testWidgets('scan a receipt $variant', (tester) async {
        await start(
          tester,
          seeded: false,
          prepare: (c) => c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP'),
        );
        await _drain(tester);
        await tester.tap(find.byKey(const Key('quickEntryScan')));
        await settle(tester);
        await shoot(tester, '47_scan_sheet');
      });

      testWidgets('on-device model $variant', (tester) async {
        final phone = Directory.systemTemp.createTempSync('qirsh_shots');
        addTearDown(() => phone.deleteSync(recursive: true));
        final downloads = FakeModelDownloader();
        final c = await start(
          tester,
          seeded: false,
          overrides: [
            modelDownloaderProvider.overrideWithValue(downloads),
            modelStoreProvider.overrideWithValue(ModelStore(() async => phone)),
            phoneRoomProvider.overrideWith((_) async => roomyPhone),
          ],
          prepare: (c) => c
              .read(settingsRepositoryProvider)
              .completeOnboarding(defaultCurrency: 'EGP'),
        );
        await tester.runAsync(
          () => c.read(modelBetaProvider.notifier).set(true),
        );
        await open(tester, const ModelsScreen());
        await shoot(tester, '48_model_offer');
        downloads.tell(TransferStep.running, 0.42);
        await shoot(tester, '48_model_downloading');
        downloads.tell(TransferStep.failed);
        await shoot(tester, '48_model_failed');
      });

      testWidgets('bank messages $variant', (tester) async {
        final sms = FakeSms();
        final phone = FakeNotifications()
          ..granted = true
          ..installed = [
            (package: 'cib', name: 'CIB Mobile Banking', banking: true),
            (package: 'instapay', name: 'InstaPay', banking: true),
          ];
        final c = await start(
          tester,
          seeded: false,
          sms: sms,
          notifications: phone,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final card = await c
                .read(accountsRepositoryProvider)
                .createCreditCard(
                  name: 'Visa',
                  terms: CreditCardTerms(
                    limit: egp(40000),
                    statementDay: 1,
                    dueDay: 20,
                    last4: '4521',
                  ),
                );
            await c
                .read(entriesRepositoryProvider)
                .logExpense(
                  title: arabic ? 'كارفور' : 'Carrefour',
                  accountId: card,
                  amount: egp(250),
                  categoryId: stableId('category/groceries'),
                  paidDate: CalendarDay(2026, 12, 11),
                );
            for (final text in [
              'Card 4521 was charged EGP 640 at Carrefour',
              'Payment of EGP 700 failed but the amount was debited from card 4521',
              'Purchase of EGP 250 with card 4521 was reversed',
              'A transaction was made on your card 9999',
            ]) {
              await c
                  .read(textImporterProvider)
                  .importMessage(text, (key) => key);
            }
          },
        );
        await shoot(tester, '44_home_to_check');
        await open(tester, const InboxScreen());
        await shoot(tester, '44_inbox_to_check');
        await back(tester);
        for (final (sender, count) in [
          ('CIB', 12),
          ('NBE', 5),
          ('BanqueMisr', 2),
        ]) {
          for (var i = 0; i < count; i++) {
            sms.messages.add(
              Sms(sender: sender, text: '', at: DateTime(2026, 12, 12)),
            );
          }
        }
        await tester.runAsync(() async {
          await c.read(bankMessagesProvider).turnOn();
          await c.read(bankMessagesProvider).turnOnNotifications();
          await c.read(watchedSendersProvider.notifier).set({'CIB', 'NBE'});
        });
        await open(tester, const BankMessagesScreen());
        await shoot(tester, '44_bank_messages');
        await tester.tap(find.byKey(const Key('watchedSenders')));
        await _drain(tester);
        await shoot(tester, '44_watched_senders');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('iPhone bank setup $variant', (tester) async {
        await start(tester, seeded: false);
        await open(tester, const IphoneBankSetupScreen());
        await shoot(tester, '50_iphone_bank_setup');
      });

      testWidgets('possible duplicate $variant', (tester) async {
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            await c
                .read(accountsRepositoryProvider)
                .createCreditCard(
                  name: 'Visa',
                  terms: CreditCardTerms(
                    limit: egp(40000),
                    statementDay: 1,
                    dueDay: 20,
                    last4: '4521',
                  ),
                );
            for (final (minute, text) in [
              (40, 'Card 4521 was charged EGP 640 at Carrefour'),
              (41, 'Purchase of EGP 640 with card 4521 at Carrefour Maadi'),
              (12, 'Card 4521 was charged EGP 140 at Uber'),
            ]) {
              await c
                  .read(textImporterProvider)
                  .importMessage(
                    text,
                    (key) => key,
                    at: DateTime(2026, 12, 13, 8, minute),
                  );
            }
          },
        );
        await open(tester, const InboxScreen());
        await shoot(tester, '45_inbox_duplicate');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('goals $variant', (tester) async {
        final byName = <String, GoalFacts>{};
        final name = arabic
            ? (
                vietnam: 'فيتنام',
                house: 'البيت',
                japan: 'اليابان',
                laptop: 'لابتوب',
              )
            : (
                vietnam: 'Vietnam',
                house: 'House',
                japan: 'Japan',
                laptop: 'Laptop',
              );
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final cib = await c
                .read(accountsRepositoryProvider)
                .createBankAccount(
                  name: 'CIB',
                  currency: 'EGP',
                  openingBalance: egp(64990),
                );
            final repo = c.read(goalsRepositoryProvider);
            for (final (name, target, date, affordable, parent, moves) in [
              (
                name.vietnam,
                egp(20000),
                CalendarDay(2027, 3, 22),
                null,
                cib,
                [(10, 8000), (11, 4000), (12, 2000)],
              ),
              (
                name.house,
                egp(24000),
                CalendarDay(2027, 6, 30),
                egp(1500),
                cib,
                [(12, 500)],
              ),
              (
                name.laptop,
                egp(5000),
                CalendarDay(2026, 12, 1),
                null,
                cib,
                [(10, 4200)],
              ),
              (
                name.japan,
                Money(150000, 'USD'),
                CalendarDay(2027, 8, 31),
                null,
                null,
                [(11, 17255), (12, 7395)],
              ),
            ]) {
              final id = await repo.create(
                name: name,
                target: target,
                date: date,
                affordable: affordable,
                keptIn: 'EGP',
                parentId: parent,
              );
              final all = await repo.watchAll(CalendarDay(2026, 12, 13)).first;
              final facts = byName[name] = all.firstWhere(
                (g) => g.goal.id == id,
              );
              for (final (month, pounds) in moves) {
                await c
                    .read(entriesRepositoryProvider)
                    .logTransfer(
                      title: name,
                      fromAccountId: cib,
                      toAccountId: facts.goal.accountId,
                      amount: egp(pounds),
                      paidDate: CalendarDay(2026, month, 5),
                    );
              }
            }
          },
        );
        await shoot(tester, '38_home_goals');
        await tab(tester, 3);
        await shoot(tester, '38_accounts');
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -900),
        );
        await shoot(tester, '38_accounts_end');
        await open(tester, const GoalsScreen());
        await shoot(tester, '38_goals');
        await open(tester, const GoalFormScreen());
        await tester.enterText(find.byType(EditableText).at(0), name.house);
        await tester.enterText(find.byType(EditableText).at(1), '24000');
        await shoot(tester, '38_new_goal');
        await back(tester);
        for (final (shot, own) in [
          ('on_track', name.vietnam),
          ('behind', name.house),
          ('late', name.laptop),
          ('foreign', name.japan),
        ]) {
          await open(tester, GoalScreen(goalId: byName[own]!.goal.id));
          await shoot(tester, '38_goal_$shot');
          if (shot == 'behind') {
            await tester.tap(find.byKey(const Key('putMoneyIn')));
            await shoot(tester, '38_put_in');
            await back(tester);
          }
          if (shot == 'on_track') {
            await tester.tap(find.byKey(const Key('takeMoneyOut')));
            await _drain(tester);
            await tester.enterText(find.byType(EditableText).first, '3000');
            await shoot(tester, '38_take_out');
            await back(tester);
          }
          await back(tester);
        }
        await open(tester, GoalFormScreen(goal: byName[name.house]!.goal));
        await shoot(tester, '38_edit_goal');
        await tester.tap(find.byKey(const Key('saveGoal')));
        await shoot(tester, '38_plan_warning');
      }, timeout: const Timeout(Duration(seconds: 90)));

      testWidgets('weekly goals $variant', (tester) async {
        final ids = <String>[];
        final names = arabic ? ['وقت الحاجة', 'البيت'] : ['Rainy day', 'House'];
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final cib = await c
                .read(accountsRepositoryProvider)
                .createBankAccount(
                  name: 'CIB',
                  currency: 'EGP',
                  openingBalance: egp(27440),
                );
            final repo = c.read(goalsRepositoryProvider);
            final today = CalendarDay(2026, 12, 13);
            for (final (i, every, amount, parent, moves) in [
              (
                0,
                GoalEvery.week,
                egp(500),
                null,
                [(11, 22, 5500), (12, 1, 500), (12, 13, 300)],
              ),
              (
                1,
                GoalEvery.month,
                egp(3000),
                cib,
                [(10, 5, 3000), (11, 5, 3000), (12, 5, 3000)],
              ),
            ]) {
              final id = await repo.create(
                name: names[i],
                target: amount,
                every: every,
                started: CalendarDay(2026, 11, 22),
                keptIn: 'EGP',
                parentId: parent,
              );
              ids.add(id);
              final facts = (await repo.watchAll(today).first).firstWhere(
                (g) => g.goal.id == id,
              );
              for (final (month, day, pounds) in moves) {
                await c
                    .read(entriesRepositoryProvider)
                    .logTransfer(
                      title: names[i],
                      fromAccountId: cib,
                      toAccountId: facts.goal.accountId,
                      amount: egp(pounds),
                      paidDate: CalendarDay(2026, month, day),
                    );
              }
            }
          },
        );
        await shoot(tester, '39_home_weekly');
        await open(tester, const GoalFormScreen());
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('goalKind')),
            matching: find.text(arabic ? 'أسبوعي' : 'Weekly'),
          ),
        );
        await _drain(tester);
        await tester.enterText(find.byType(EditableText).at(0), names[0]);
        await tester.enterText(find.byType(EditableText).at(1), '500');
        await shoot(tester, '39_new_weekly');
        await back(tester);
        await open(tester, GoalScreen(goalId: ids[1]));
        await shoot(tester, '39_monthly');
        await back(tester);
        await open(tester, GoalScreen(goalId: ids[0]));
        await shoot(tester, '39_weekly');
        await tester.scrollUntilVisible(
          find.byKey(const Key('stopGoal')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.byKey(const Key('stopGoal')));
        await shoot(tester, '39_stop');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('use goals $variant', (tester) async {
        final names = arabic
            ? ['فيتنام', 'عمرة', 'النادي']
            : ['Vietnam', 'Umrah', 'Gym'];
        final ids = <String>[];
        late ProviderContainer phone;
        await start(
          tester,
          seeded: false,
          prepare: (c) async {
            phone = c;
            await c
                .read(settingsRepositoryProvider)
                .completeOnboarding(defaultCurrency: 'EGP');
            final cib = await c
                .read(accountsRepositoryProvider)
                .createBankAccount(
                  name: 'CIB',
                  currency: 'EGP',
                  openingBalance: egp(61640),
                );
            final repo = c.read(goalsRepositoryProvider);
            final entries = c.read(entriesRepositoryProvider);
            for (final (i, amount) in [20000, 35000, 4500].indexed) {
              final id = await repo.create(
                name: names[i],
                target: egp(amount),
                date: i == 2 ? null : CalendarDay(2027, 3, 22),
                every: i == 2 ? GoalEvery.month : null,
                started: i == 2 ? CalendarDay(2026, 8, 1) : null,
                keptIn: 'EGP',
                parentId: cib,
                trip: i == 0 ? (tripId: null) : null,
              );
              ids.add(id);
              final facts =
                  (await repo.watchAll(CalendarDay(2026, 12, 13)).first)
                      .firstWhere((g) => g.goal.id == id);
              await entries.logTransfer(
                title: names[i],
                fromAccountId: cib,
                toAccountId: facts.goal.accountId,
                amount: egp(amount),
                paidDate: CalendarDay(2026, 8, 5),
              );
              if (i > 0) {
                await entries.moveAllAndDelete(
                  title: names[i],
                  fromId: facts.goal.accountId,
                  toAccountId: cib,
                  paidDate: CalendarDay(2026, 9 - (i - 1), 2),
                  reached: i == 1,
                );
              }
            }
          },
        );
        await open(tester, const GoalsScreen());
        await shoot(tester, '40_goals_past_row');
        await back(tester);
        await open(tester, const PastGoalsScreen());
        await shoot(tester, '40_past_goals');
        await back(tester);
        await open(tester, const TripFormScreen());
        await shoot(tester, '40_trip_from_goal');
        await back(tester);
        await open(tester, GoalScreen(goalId: ids[0]));
        await shoot(tester, '40_reached');
        await tester.tap(find.byKey(const Key('useGoal')));
        await shoot(tester, '40_use');
        await back(tester);
        await tester.tap(find.byKey(const Key('keepSaving')));
        await _drain(tester);
        await tester.enterText(find.byKey(const Key('newTarget')), '30000');
        await shoot(tester, '40_keep_saving');
        await back(tester);
        await back(tester);
        // The Trip starts.
        await tester.runAsync(
          () => phone
              .read(tripsRepositoryProvider)
              .save(
                name: names[0],
                start: CalendarDay(2026, 12, 13),
                end: CalendarDay(2026, 12, 27),
                budget: egp(20000),
                currencies: const [],
                goalId: ids[0],
              ),
        );
        await _drain(tester);
        await shoot(tester, '40_trip_starts');
      }, timeout: const Timeout(Duration(seconds: 60)));

      testWidgets('app lock $variant', (tester) async {
        Future<void> type(String pin) async {
          for (final d in pin.split('')) {
            await tester.tap(find.byKey(Key('pinKey.$d')));
            await tester.pump();
          }
          await _drain(tester);
        }

        Future<void> flow(PinFlow flow) =>
            open(tester, PinFlowScreen(flow: flow));

        await start(tester, appLock: FakeAppLockStore.on(fingerprint: true));
        await open(tester, const SecurityScreen());
        await shoot(tester, '27_security');
        await flow(PinFlow.change);
        await type('1');
        await shoot(tester, '27_pin_change');
        await back(tester);
        await flow(PinFlow.set);
        await type('12');
        await shoot(tester, '27_pin_set');
        await type('34');
        await tester.tap(find.byKey(const Key('pinKey.corner')));
        await _drain(tester);
        await type('1111');
        await shoot(tester, '27_pin_mismatch');
        await type('1234');
        await tester.tap(find.byKey(const Key('pinKey.corner')));
        await _drain(tester);
        await type('1234');
        await shoot(tester, '27_pin_fingerprint');
      });

      testWidgets('locked $variant', (tester) async {
        await start(
          tester,
          seeded: false,
          appLock: FakeAppLockStore.on(fingerprint: true),
          biometrics: FakeBiometrics()..passes = false,
        );
        await tester.tap(find.byKey(const Key('pinKey.1')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('pinKey.2')));
        await shoot(tester, '27_app_lock');
      });

      testWidgets('entries views $variant', (tester) async {
        await start(tester);
        await tab(tester, 1);
        for (final i in [1, 2]) {
          final segment = find.byType(SegmentedControl<EntriesView>);
          final box = tester.getRect(segment);
          final at = arabic ? 2 - i : i;
          await tester.tapAt(
            Offset(box.left + box.width * (at + 0.5) / 3, box.center.dy),
          );
          await _drain(tester);
          await shoot(tester, i == 1 ? '37_calendar' : '37_monthly');
        }
      });

      testWidgets('every screen $variant', (tester) async {
        final c = await start(tester);
        await shoot(tester, '02_home');
        // The "+" Add menu.
        await tester.tap(find.byKey(const Key('quickEntryAdd')));
        await _drain(tester);
        await shoot(tester, '02_add_menu');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);

        final balances = await tester.runAsync(
          () => c.read(accountsRepositoryProvider).watchBalances().first,
        );
        Account named(String? name, AccountType type) => balances!
            .firstWhere((b) => b.account.type == type && b.account.name == name)
            .account;
        final wallet = named(null, AccountType.cashWallet);

        await open(tester, AddEntryScreen(account: wallet));
        await shoot(tester, '03_add_entry');
        // A typed amount is grouped as it is typed.
        await tester.enterText(find.byKey(const Key('amount')), '12500');
        await shoot(tester, '03_add_entry_amount');
        await tester.enterText(find.byKey(const Key('amount')), '');
        await back(tester);
        // A EUR amount under Default: 1.250,50, not 1,250.50.
        await open(
          tester,
          AddEntryScreen(
            account: named('Euro account', AccountType.bankAccount),
          ),
        );
        await tester.enterText(find.byKey(const Key('amount')), '1250,5');
        await shoot(tester, '03_add_entry_amount_eur');
        await tester.enterText(find.byKey(const Key('amount')), '');
        await back(tester);
        // A Bank Account with Debit Cards: its chips, one picked.
        await open(
          tester,
          AddEntryScreen(account: named('CIB', AccountType.bankAccount)),
        );
        final cards = find.byType(DebitCardChips);
        await tester.ensureVisible(cards);
        await tester.tap(
          find.descendant(of: cards, matching: find.byType(ChoiceChip)).first,
        );
        await _drain(tester);
        await shoot(tester, '03_add_entry_debit_card');
        await back(tester);
        // The AccountSheet, opened from the Account field.
        await open(
          tester,
          AddEntryScreen(account: named('CIB', AccountType.bankAccount)),
        );
        final accountField = find.descendant(
          of: find.byKey(const Key('accountField')),
          matching: find.byType(InkWell),
        );
        await tester.ensureVisible(accountField);
        await tester.tap(accountField);
        await _drain(tester);
        await shoot(tester, '20_account_sheet');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await back(tester);
        // A Transfer: From and To Account fields, and the sheet with External.
        await open(
          tester,
          AddEntryScreen(account: wallet, startAsTransfer: true),
        );
        final toField = find.descendant(
          of: find.byKey(const Key('toAccountField')),
          matching: find.byType(InkWell),
        );
        await tester.ensureVisible(toField);
        await _drain(tester);
        await shoot(tester, '21_transfer_account');
        await tester.tap(toField);
        await _drain(tester);
        await shoot(tester, '21_account_sheet_external');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        // Transfer from External.
        final transferFrom = find.descendant(
          of: find.byKey(const Key('fromAccountField')),
          matching: find.byType(InkWell),
        );
        await tester.ensureVisible(transferFrom);
        await tester.tap(transferFrom);
        await _drain(tester);
        await tester.tap(find.byKey(const Key('account.external')));
        await _drain(tester);
        await shoot(tester, '21_transfer_external');
        await back(tester);
        // Exchange: From and To Account fields.
        await open(tester, AddEntryScreen(account: wallet));
        await tester.ensureVisible(find.byKey(const Key('kind.exchange')));
        await tester.tap(find.byKey(const Key('kind.exchange')));
        await _drain(tester);
        final exchangeTo = find.descendant(
          of: find.byKey(const Key('toAccountField')),
          matching: find.byType(InkWell),
        );
        await tester.ensureVisible(exchangeTo);
        await _drain(tester);
        await shoot(tester, '21_exchange_account');
        await back(tester);
        // The CurrencySheet: a fresh rate, an older one, and none.
        showCurrencySheet(nav(tester).context);
        await _drain(tester);
        await shoot(tester, '03_currency_sheet');
        nav(tester).pop();
        await _drain(tester);
        await open(tester, AddEntryScreen(account: wallet));
        // The TAGS section with one Tag picked from the suggestions, then its
        // sheet.
        await tester.ensureVisible(find.widgetWithText(TagChip, 'work'));
        await tester.tap(find.widgetWithText(TagChip, 'work'));
        await _drain(tester);
        await tester.ensureVisible(find.byKey(const Key('addTag')));
        await _drain(tester);
        await shoot(tester, '03_add_entry_tags');
        await tester.tap(find.byKey(const Key('addTag')));
        await _drain(tester);
        await tester.enterText(find.byKey(const Key('tagSearch')), 'reimb');
        await _drain(tester);
        await shoot(tester, '03_tag_sheet');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await back(tester);

        await tester.enterText(
          find.byKey(const Key('quickEntryField')),
          '85 coffee cash',
        );
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await _drain(tester);
        await shoot(tester, '04_quick_confirm');
        await back(tester);

        await open(tester, const InboxScreen());
        await shoot(tester, '09_inbox');
        await back(tester);

        await open(tester, const RecurringRulesScreen());
        await shoot(tester, '10_recurring_rules');
        await open(tester, const RecurringRuleForm());
        await shoot(tester, '11_recurring_form');
        await back(tester);
        await tester.tap(find.textContaining('Rent').last);
        await _drain(tester);
        await shoot(tester, '11_recurring_edit');
        // The lower half: Account, Every N, Remind me and the First date.
        await tester.scrollUntilVisible(
          find.byKey(const Key('unit.years')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
        await _drain(tester);
        await shoot(tester, '11_recurring_edit_end');
        await back(tester);
        await back(tester);

        await tab(tester, 1);
        await shoot(tester, '05_entries');
        // An Entry paid with a Debit Card: its row ends with ••7730.
        await tester.dragUntilVisible(
          find.text('Internet bill'),
          find.byType(CustomScrollView),
          const Offset(0, -150),
        );
        await _drain(tester);
        await shoot(tester, '05_entries_debit_card');
        await tester.dragUntilVisible(
          find.byKey(const Key('filter.category')),
          find.byType(CustomScrollView),
          const Offset(0, 300),
        );
        await _drain(tester);
        final items = await tester.runAsync(
          () => latest(c, entryItemsProvider.future),
        );
        await open(
          tester,
          EditEntryScreen(
            entry: items!.firstWhere((e) => e.title == 'Weekly groceries'),
          ),
        );
        await shoot(tester, '06_edit_entry');
        await back(tester);

        // The ActionSheet (a long-press on a row) and a PickerSheet (a filter).
        await tester.longPress(find.text('Weekly groceries'));
        await _drain(tester);
        await shoot(tester, '19_action_sheet');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await tester.tap(find.byKey(const Key('filter.category')));
        await _drain(tester);
        await shoot(tester, '20_picker_sheet');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);

        await tab(tester, 3);
        await shoot(tester, '07_accounts');
        // Installment Plans (#11): the plan, its pay sheet, and the New form
        // in its three states (filled, 0%, invalid rate).
        final planId = (await tester.runAsync(
          () => c.read(installmentsRepositoryProvider).watchPlans().first,
        ))!.single.id;
        final planRow = find.byKey(Key('planRow.$planId'));
        await tester.scrollUntilVisible(
          planRow,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await _drain(tester);
        await shoot(tester, '23_accounts_plans');
        await tester.tap(planRow);
        await _drain(tester);
        expect(find.byType(InstallmentPlanScreen), findsOneWidget);
        await shoot(tester, '23_installment_plan');
        await tester.scrollUntilVisible(
          find.byKey(const Key('payRest.2')),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.byKey(const Key('payRest.2')));
        await _drain(tester);
        await tester.tap(find.byKey(const Key('payRest.2')));
        await _drain(tester);
        await shoot(tester, '23_installment_pay');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await back(tester);
        await open(tester, const NewInstallmentScreen());
        await tester.enterText(
          find.byKey(const Key('installmentName')),
          'Laptop · Valu',
        );
        await tester.enterText(
          find.byKey(const Key('installmentPrincipal')),
          '36000',
        );
        await tester.enterText(find.byKey(const Key('installmentRate')), '18');
        await _drain(tester);
        // The canvas shows 12 months.
        final year = find.byKey(const Key('period.12'));
        await tester.ensureVisible(year);
        await _drain(tester);
        await tester.tap(year);
        await _drain(tester);
        // The live preview card is below the fold.
        await tester.scrollUntilVisible(
          find.byKey(const Key('installmentPreview')),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await _drain(tester);
        await shoot(tester, '23_new_installment');
        await tester.enterText(find.byKey(const Key('installmentRate')), '0');
        await _drain(tester);
        await shoot(tester, '23_new_installment_zero');
        await tester.enterText(find.byKey(const Key('installmentRate')), '500');
        await _drain(tester);
        await tester.scrollUntilVisible(
          find.byKey(const Key('installmentRate')),
          -150,
          scrollable: find.byType(Scrollable).first,
        );
        await _drain(tester);
        await shoot(tester, '23_new_installment_bad');
        await back(tester);
        // Cash Wallets: edit, delete with carry, the rate state, and New.
        final walletsNow = (await tester.runAsync(
          () => c.read(accountsRepositoryProvider).watchBalances().first,
        ))!;
        final travelCash = walletsNow
            .firstWhere((b) => b.account.name == 'Travel cash')
            .account;
        final usdCash = walletsNow
            .firstWhere(
              (b) =>
                  b.account.type == AccountType.cashWallet &&
                  b.account.currency == 'USD',
            )
            .account;
        showCashWalletSheet(nav(tester).context, wallet: travelCash);
        await _drain(tester);
        await shoot(tester, '22_edit_cash_wallet');
        await tester.ensureVisible(find.byKey(const Key('deleteWallet')));
        await tester.tap(find.byKey(const Key('deleteWallet')));
        await _drain(tester);
        await shoot(tester, '22_delete_cash_wallet');
        await tester.tap(find.byKey(Key('walletDest.${usdCash.id}')));
        await _drain(tester);
        await shoot(tester, '22_delete_cash_wallet_rate');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        showCashWalletSheet(nav(tester).context);
        await _drain(tester);
        await shoot(tester, '22_new_cash_wallet_title');
        await tester.enterText(
          find.byKey(const Key('walletTitle')),
          'Travel cash',
        );
        await _drain(tester);
        await shoot(tester, '22_new_cash_wallet');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await open(
          tester,
          AccountFormScreen(
            type: AccountType.creditCard,
            account: named('Visa', AccountType.creditCard),
          ),
        );
        await shoot(tester, '08_account_form');
        await back(tester);
        await open(
          tester,
          AccountFormScreen(
            type: AccountType.bankAccount,
            account: named('CIB', AccountType.bankAccount),
          ),
        );
        await shoot(tester, '08_account_form_bank');
        await back(tester);
        await open(tester, const AccountTypeScreen());
        await shoot(tester, '08_account_type');
        await back(tester);
        // The new forms, filled in as the canvas shows them (typing only).
        await open(
          tester,
          const AccountFormScreen(type: AccountType.creditCard),
        );
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'Visa');
        await tester.enterText(fields.at(1), '4521');
        await tester.enterText(fields.at(2), '50000');
        await pickDay(tester, 0, arabic ? '5' : '5th');
        await pickDay(tester, 1, arabic ? '20' : '20th');
        await _drain(tester);
        await shoot(tester, '08_new_credit_card');
        // A day sheet opens at half height, with an x.
        await tester.tap(find.byIcon(Icons.calendar_today_outlined).first);
        await _drain(tester);
        await shoot(tester, '08_day_sheet');
        await tester.tap(find.byKey(const Key('sheetClose')));
        await _drain(tester);
        await back(tester);
        await open(
          tester,
          const AccountFormScreen(type: AccountType.bankAccount),
        );
        await tester.enterText(find.byType(TextFormField).at(0), 'CIB');
        await tester.enterText(find.byType(TextFormField).at(1), '38900');
        // Left, as a person would: the amount is grouped when not edited.
        FocusManager.instance.primaryFocus?.unfocus();
        await _drain(tester);
        await shoot(tester, '08_new_bank_account');
        await back(tester);
        await open(
          tester,
          AccountFormScreen(
            type: AccountType.creditCard,
            account: named('Visa', AccountType.creditCard),
          ),
        );
        await tester.ensureVisible(find.byType(DeletePillButton));
        await tester.tap(find.byType(DeletePillButton));
        await _drain(tester);
        await shoot(tester, '08_delete_account_dialog');
        // The scrim closes it.
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await back(tester);

        // Settings (#39), then Categories from its Manage group.
        await tab(tester, 0);
        await tester.tap(find.byKey(const Key('openSettings')));
        await _drain(tester);
        await shoot(tester, '11_settings');
        // Budgets (#15): the Monthly Budget and Limits, a Limit sheet, and
        // the empty state (shot at the end, once nothing is left to show).
        await tester.tap(find.byKey(const Key('settingsBudgets')));
        await _drain(tester);
        await shoot(tester, '15_budgets_set');
        final foodRow = arabic ? 'طعام' : 'Food';
        await tester.scrollUntilVisible(
          find.text(foodRow),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text(foodRow));
        await tester.tap(find.text(foodRow));
        await _drain(tester);
        await shoot(tester, '15_limit_edit');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await back(tester);
        // Number format: "." swaps the marks, then back to Default.
        final numberFormat = find.byKey(const Key('settingsNumberFormat'));
        await tester.scrollUntilVisible(numberFormat, 200);
        await Scrollable.ensureVisible(
          tester.element(numberFormat),
          alignment: 0.5,
        );
        await _drain(tester);
        await shoot(tester, '11_settings_number_format_default');
        await tester.tap(
          find.descendant(
            of: numberFormat,
            matching: find.textContaining('1.000,50'),
          ),
        );
        await _drain(tester);
        await shoot(tester, '11_settings_number_format');
        await tester.tap(
          find.descendant(
            of: numberFormat,
            matching: find.text(arabic ? 'افتراضي' : 'Default'),
          ),
        );
        await _drain(tester);
        await tester.scrollUntilVisible(
          find.byKey(const Key('settingsAbout')),
          200,
        );
        await _drain(tester);
        await shoot(tester, '11_settings_end');
        await tester.scrollUntilVisible(
          find.byKey(const Key('settingsCategories')),
          -200,
        );
        await Scrollable.ensureVisible(
          tester.element(find.byKey(const Key('settingsCategories'))),
          alignment: 0.5,
        );
        await _drain(tester);
        await tester.tap(find.byKey(const Key('settingsCategories')));
        await _drain(tester);
        await shoot(tester, '12_categories');
        final categories = await tester.runAsync(
          () => latest(c, categoriesProvider.future),
        );
        final gym = categories!.firstWhere((x) => x.name == 'Gym');
        await open(tester, EditCategoryScreen(category: gym));
        await shoot(tester, '13_edit_category');
        await tester.tap(find.byKey(const Key('deleteCategory')));
        await _drain(tester);
        await shoot(tester, '14_delete_category');
        await tester.tap(find.text(arabic ? 'إلغاء' : 'Cancel'));
        await _drain(tester);
        await back(tester);
        await back(tester);

        await open(tester, const ManageTagsScreen());
        await shoot(tester, '15_tags');
        final tags = await tester.runAsync(
          () => latest(c, tagsProvider.future),
        );
        await open(
          tester,
          EditTagScreen(tag: tags!.firstWhere((t) => t.name == 'reimbursable')),
        );
        await shoot(tester, '16_edit_tag');
        await back(tester);
        await back(tester);

        // The ConfirmDialog: an Account at zero with two Entries (seeded).
        await open(
          tester,
          AccountFormScreen(
            type: AccountType.bankAccount,
            account: named('Old savings', AccountType.bankAccount),
          ),
        );
        await tester.ensureVisible(find.byType(DeletePillButton));
        await tester.tap(find.byType(DeletePillButton));
        await _drain(tester);
        await shoot(tester, '17_delete_account_confirm');
        await tester.tapAt(const Offset(2, 2));
        await _drain(tester);
        await back(tester);

        // Recently deleted, with the days left on each row.
        await open(tester, const RecentlyDeletedScreen());
        await shoot(tester, '19_recently_deleted');
        await back(tester);

        // The Undo snackbar.
        final home = tester.element(find.byType(Scaffold).first);
        showUndoSnackbar(
          ScaffoldMessenger.of(home),
          message: home.tr('entryDeleted'),
          undoLabel: home.tr('undo'),
          onUndo: () {},
        );
        await tester.pump(const Duration(milliseconds: 600));
        await shoot(tester, '18_undo_snackbar');
        // Close it so no snackbar timer outlives the test.
        ScaffoldMessenger.of(home).removeCurrentSnackBar();
        await tester.pump();

        // Budgets, none set (#15).
        final budgetsRepo = c.read(budgetsRepositoryProvider);
        await budgetsRepo.removeMonthlyBudget('2026-12');
        for (final limit in (await tester.runAsync(
          () => latest(c, limitsProvider.future),
        ))!) {
          await budgetsRepo.removeLimit(limit.kind, limit.targetId);
        }
        await open(tester, const BudgetsScreen());
        await shoot(tester, '15_budgets_empty');
        await back(tester);
      });
    }
  }
}
