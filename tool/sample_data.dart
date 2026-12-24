// Fills an empty install with sample data covering every feature, for trying
// the app on a phone (#126), then opens it:
//
//   fvm flutter run -t tool/sample_data.dart
//
// Nothing in lib/ knows about it, so it is never in a released app. An app
// that already holds something is opened as it is; if a run fails halfway,
// uninstall and run it again. A normal build installed
// over it keeps the data.
import 'dart:io';

import 'package:drift/drift.dart' show Table, TableInfo, Value;
import 'package:flutter/widgets.dart' hide Table;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qirsh/core/app_lock.dart';
import 'package:qirsh/core/backup_crypto.dart';
import 'package:qirsh/core/device_secrets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/backup_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart' show builtInCategories, stableId;
import 'package:qirsh/data/trips_repository.dart';
import 'package:qirsh/domain/budget.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/goal.dart';
import 'package:qirsh/domain/exchange_rate_snapshot.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/local_time.dart';
import 'package:qirsh/domain/merge.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/backup/backup_providers.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';
import 'package:qirsh/main.dart' as app;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final secrets = await loadDeviceSecrets();
  final dir = await getApplicationSupportDirectory();
  final file = File('${dir.path}/qirsh.db');
  if (!await file.exists()) {
    // What the app does on a new install. It won't see this one as new: an
    // iPhone's Keychain may still hold a deleted app's PIN and Passphrase.
    await const SecureBackupStore().clear();
    await loadAppLock(const SecureAppLockStore(), hasData: false);
  }
  final db = AppDatabase.encrypted(
    key: secrets.databaseKey,
    file: file,
    hlcNode: secrets.hlcNode,
  );
  final c = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      hlcNodeProvider.overrideWithValue(secrets.hlcNode),
    ],
  );
  try {
    final added = await addSampleData(c);
    debugPrint(
      added ? 'Sample data added.' : 'Not empty: no sample data added.',
    );
  } finally {
    c.dispose();
    await db.close();
  }
  await app.main();
}

Money _egp(int pounds) => Money(pounds * 100, 'EGP');

/// Typed rates into EGP, so nothing here waits for the network.
DayRate _egpRate(String rate) =>
    DayRate(Rate.tryParse(rate)!, 'EGP', RateKind.manual);
final _usd = _egpRate('49.30'),
    _vnd = _egpRate('0.0019'),
    _turkishLira = _egpRate('1.15');

String _category(String key) => stableId('category/$key');

/// Adds the sample data, with days counted from today. False, adding nothing,
/// when the user has made anything beyond the setup steps: those create one
/// wallet and the settings, which are kept. It is written in EGP, so another
/// Default Currency is refused too.
Future<bool> addSampleData(ProviderContainer c) async {
  final db = c.read(databaseProvider);
  Future<int> count(TableInfo<Table, Object?> table) async =>
      (await db
              .customSelect(
                'SELECT COUNT(*) AS n FROM ${table.actualTableName}',
              )
              .getSingle())
          .read<int>('n');
  final saved = await db.select(db.appSettings).getSingleOrNull();
  if (saved != null && saved.defaultCurrency != 'EGP' ||
      await count(db.accounts) > 1 ||
      await count(db.categories) > builtInCategories.length) {
    return false;
  }
  for (final table in <TableInfo<Table, Object?>>[
    db.entries,
    db.tags,
    db.trips,
    db.monthlyBudgets,
    db.limits,
    db.recurringRules,
    db.installmentPlans,
    db.debitCards,
    db.categoryRules,
  ]) {
    if (await count(table) > 0) return false;
  }
  final today = CalendarDay.of(c.read(clockProvider)());
  CalendarDay ago(int days) => today.plusDays(-days);
  final accounts = c.read(accountsRepositoryProvider);
  final entries = c.read(entriesRepositoryProvider);
  final settings = c.read(settingsRepositoryProvider);
  if (saved == null) await settings.completeOnboarding(defaultCurrency: 'EGP');
  if (saved?.displayCurrency == null) await settings.setDisplayCurrency('USD');

  // Accounts of every kind.
  final cash = AccountsRepository.cashWalletId('EGP');
  await accounts.createCashWallet(
    currency: 'EGP',
    title: 'Travel cash',
    openingBalance: _egp(1200),
  );
  final dollars = await accounts.createCashWallet(
    currency: 'USD',
    openingBalance: Money(40000, 'USD'),
  );
  final cib = await accounts.createBankAccount(
    name: 'CIB',
    currency: 'EGP',
    openingBalance: _egp(80000),
  );
  final debit = await accounts.addDebitCard(cib, name: 'Debit', last4: '7730');
  await accounts.addDebitCard(cib, name: 'Travel', last4: '2048');
  await accounts.createBankAccount(
    name: 'Euro savings',
    currency: 'EUR',
    openingBalance: Money(125050, 'EUR'),
  );
  final visa = await accounts.createCreditCard(
    name: 'Visa',
    terms: CreditCardTerms(
      limit: _egp(50000),
      statementDay: 5,
      dueDay: 20,
      last4: '4521',
    ),
  );

  // Two user Categories, and Tags with a duplicate to merge.
  final categories = c.read(categoriesRepositoryProvider);
  final gym = await categories.add('Gym', colour: 0xFF4DB6AC, icon: 'dumbbell');
  await categories.add("Kids' school", colour: 0xFFFFB74D, icon: 'school');
  final tags = c.read(tagsRepositoryProvider);
  final work = await tags.add('work', colour: 0xFF2F80ED);
  final family = await tags.add('family', colour: 0xFFFFB74D);
  final takeaway = await tags.add('takeaway', colour: 0xFF00897B);

  Future<String> spend(
    String title,
    int pounds,
    String category,
    CalendarDay day, {
    String? from,
    Set<String> tagIds = const {},
    Coverage? coverage,
    String? debitCardId,
    String? description,
  }) => entries.logExpense(
    title: title,
    description: description,
    accountId: from ?? cib,
    amount: _egp(pounds),
    categoryId: category,
    paidDate: day,
    tagIds: tagIds,
    coverage: coverage,
    debitCardId: debitCardId,
    trip: const Value(null),
  );

  // Five full months behind this one, each a little different.
  for (var back = 5; back >= 1; back--) {
    final month = DateTime(today.year, today.month - back);
    CalendarDay on(int day) =>
        CalendarDay.clamped(month.year, month.month, day);
    await entries.logIncome(
      title: 'Salary',
      accountId: cib,
      amount: _egp(25000),
      paidDate: on(1),
    );
    await entries.logTransfer(
      title: 'Cash for the month',
      fromAccountId: cib,
      toAccountId: cash,
      amount: _egp(5000),
      paidDate: on(2),
    );
    for (final (title, pounds, category, day, from) in [
      ('Rent', 6000, 'bills_utilities', 3, cib),
      ('Weekly groceries', 950 + back * 60, 'groceries', 5, cash),
      ('Metro card', 300, 'transport', 6, cash),
      ('Dinner with friends', 420 + back * 35, 'food', 9, visa),
      ('Weekly groceries', 1100 - back * 40, 'groceries', 13, cash),
      ('New clothes', 600 + back * 250, 'shopping', 17, visa),
      ('Pharmacy', 180 + back * 20, 'health', 21, cash),
      ('Cinema', 250, 'entertainment', 25, visa),
      ('Internet bill', 640, 'bills_utilities', 28, cib),
    ]) {
      await spend(title, pounds, _category(category), on(day), from: from);
    }
    await entries.logCardPayment(
      title: 'Visa payment',
      cardId: visa,
      fromAccountId: cib,
      amount: _egp(1000 + back * 200),
      paidDate: on(20),
    );
  }

  // The last few days, with every kind of Entry.
  await spend('Gym membership', 450, gym, ago(12), tagIds: {family});
  await spend(
    'Team lunch',
    380,
    _category('food'),
    ago(9),
    tagIds: {work, takeaway},
    description: 'To be paid back by the office',
  );
  await spend(
    'Supermarket',
    1240,
    _category('groceries'),
    ago(8),
    debitCardId: debit,
  );
  final shoes = await spend(
    'Running shoes',
    3200,
    _category('shopping'),
    ago(7),
    from: visa,
  );
  await entries.logRefund(
    title: 'Shoes, part refund',
    accountId: visa,
    amount: _egp(400),
    paidDate: ago(5),
    refundOfEntryId: shoes,
    trip: const Value(null),
  );
  // Paid a month back, covering the days around today.
  await spend(
    'Car insurance',
    1800,
    _category('bills_utilities'),
    ago(30),
    coverage: Coverage(ago(30), today.plusDays(29), CoverageUnit.days),
  );
  await entries.logExchange(
    title: 'Dollars for the trip',
    fromAccountId: cib,
    toAccountId: dollars,
    sent: Money(493000, 'EGP'),
    received: Money(10000, 'USD'),
    paidDate: ago(10),
  );
  await entries.logIncome(
    title: 'Freelance job',
    accountId: cib,
    amount: _egp(4500),
    paidDate: ago(13),
    trip: const Value(null),
  );
  await entries.logTransfer(
    title: 'From my sister',
    fromAccountId: null,
    toAccountId: cib,
    amount: _egp(1500),
    paidDate: ago(11),
  );
  // USD on an EGP card, with the bank's fee.
  await entries.logExpense(
    title: 'App subscription',
    accountId: visa,
    amount: Money(2000, 'USD'),
    categoryId: _category('entertainment'),
    paidDate: ago(6),
    conversion: _usd,
    fee: Money(2964, 'EGP'),
    feeTitle: 'Foreign transaction fee',
    trip: const Value(null),
  );
  await entries.delete(
    await spend('Coffee, twice by mistake', 85, _category('food'), ago(4)),
  );
  await entries.logPendingExpense(
    title: 'Electricity',
    accountId: cib,
    amount: _egp(240),
    categoryId: _category('bills_utilities'),
    paidDate: ago(1),
  );

  // Rules: one due already (in the Inbox), two still to come.
  final rules = c.read(recurringRepositoryProvider);
  for (final rule in [
    RecurringRule.draft(
      kind: EntryType.expense,
      name: 'Rent',
      accountId: cib,
      amount: _egp(6000),
      categoryId: _category('bills_utilities'),
      recurrence: const Recurrence(RecurrenceUnit.months),
      start: ago(5),
    ),
    RecurringRule.draft(
      kind: EntryType.income,
      name: 'Salary',
      accountId: cib,
      amount: _egp(25000),
      estimated: true,
      recurrence: const Recurrence(RecurrenceUnit.months),
      start: today.plusDays(9),
    ),
    RecurringRule.draft(
      kind: EntryType.expense,
      name: 'Football pitch',
      accountId: cash,
      amount: _egp(150),
      categoryId: _category('entertainment'),
      recurrence: const Recurrence(RecurrenceUnit.weeks),
      start: today.plusDays(2),
    ),
  ]) {
    await rules.add(rule);
  }

  await _addPlans(c, visa: visa, cib: cib, today: today);
  await _addTrips(c, today: today, cib: cib, dollars: dollars);
  await _addGoals(c, today: today, cib: cib);
  // Pending Entries of what came round, as opening the app does.
  await c.read(catchUpProvider)();

  // A Monthly Budget and Limits: Shopping is over its own.
  final budgets = c.read(budgetsRepositoryProvider);
  await budgets.setMonthlyBudget(month: monthKey(today), amount: _egp(30000));
  for (final (key, pounds) in [
    ('groceries', 2500),
    ('food', 2000),
    ('shopping', 1500),
    ('bills_utilities', 8000),
  ]) {
    await budgets.setLimit(
      kind: LimitKind.category,
      targetId: _category(key),
      amount: _egp(pounds),
    );
  }
  await budgets.setLimit(
    kind: LimitKind.tag,
    targetId: takeaway,
    amount: _egp(800),
  );
  await spend('Winter jacket', 1900, _category('shopping'), today, from: visa);

  await _addConflicts(c, visa: visa, today: today);
  return true;
}

/// Four Goals: one on track and one behind, both kept in CIB, one with a
/// target in USD for a Trip to come, and a weekly one. And a Past Goal.
Future<void> _addGoals(
  ProviderContainer c, {
  required CalendarDay today,
  required String cib,
}) async {
  CalendarDay month(int by, int day) {
    final m = DateTime(today.year, today.month + by);
    return CalendarDay.clamped(m.year, m.month, day);
  }

  final goals = c.read(goalsRepositoryProvider);
  for (final (name, target, int? months, affordable, parent, moves) in [
    ('Rainy day', _egp(500), null, null, null, [(-1, 500), (0, 300)]),
    ('Laptop', _egp(12000), 3, null, cib, [(-2, 3000), (-1, 3000), (0, 1500)]),
    ('House', _egp(60000), 11, _egp(2000), cib, [(-1, 5000)]),
    ('Japan', Money(150000, 'USD'), 8, null, null, [(-1, 4000)]),
    ('Camera', _egp(4000), 1, null, cib, [(-2, 2500), (-1, 1500)]),
  ]) {
    final id = await goals.create(
      name: name,
      target: target,
      date: months == null ? null : month(months, 20),
      every: months == null ? GoalEvery.week : null,
      started: months == null ? month(-1, 5) : null,
      affordable: affordable,
      keptIn: 'EGP',
      parentId: parent,
    );
    final goal = (await goals.watchAll(today).first).firstWhere(
      (g) => g.goal.id == id,
    );
    for (final (back, pounds) in moves) {
      await c
          .read(entriesRepositoryProvider)
          .logTransfer(
            title: name,
            fromAccountId: cib,
            toAccountId: goal.goal.accountId,
            amount: _egp(pounds),
            paidDate: back == 0 ? today : month(back, 5),
            trip: const Value(null),
          );
    }
    if (name == 'Japan') await goals.link(id, (tripId: null));
    if (name == 'Camera') {
      await c
          .read(entriesRepositoryProvider)
          .moveAllAndDelete(
            title: name,
            fromId: goal.goal.accountId,
            toAccountId: cib,
            paidDate: today,
            reached: true,
          );
    }
  }
}

/// Three Installment Plans: one part paid, one with no interest, and one
/// bought in USD.
Future<void> _addPlans(
  ProviderContainer c, {
  required String visa,
  required String cib,
  required CalendarDay today,
}) async {
  final plans = c.read(installmentsRepositoryProvider);
  final entries = c.read(entriesRepositoryProvider);
  final then = DateTime(today.year, today.month - 3);
  final laptop = await plans.addPlan(
    name: 'Laptop · Valu',
    principal: _egp(36000),
    rateBp: 1800,
    method: FinancingMethod.flat,
    months: 12,
    firstDue: CalendarDay.clamped(then.year, then.month, 1),
    accountId: visa,
  );
  await plans.generateDue(today);
  for (final e in await entries.watchPending().first) {
    if (e.installmentPlanId == laptop && e.installmentIndex! < 2) {
      await entries.confirm(e.id);
    }
  }
  await plans.payInstallment(
    planId: laptop,
    index: 2,
    amount: _egp(2000),
    accountId: cib,
    paidDate: today,
  );
  await plans.addPlan(
    name: 'Phone, no interest',
    principal: _egp(18000),
    rateBp: 0,
    method: FinancingMethod.flat,
    months: 6,
    firstDue: today.plusDays(10),
    accountId: cib,
  );
  final bought = today.plusDays(-15);
  final snapshot = ExchangeRateSnapshot(
    rate: _usd.rate,
    kind: _usd.kind,
    effectiveDate: bought,
    recordedDate: bought,
  );
  final price = Money(30000, 'USD');
  await plans.addPlan(
    name: 'Online course',
    principal: snapshot.convert(price, 'EGP'),
    purchase: price,
    purchaseDate: bought,
    exchangeRate: snapshot,
    rateBp: 2400,
    method: FinancingMethod.reducing,
    months: 6,
    firstDue: today.plusDays(15),
    accountId: visa,
  );
}

/// A Past Trip, one on its fourth day, and one still to come.
Future<void> _addTrips(
  ProviderContainer c, {
  required CalendarDay today,
  required String cib,
  required String dollars,
}) async {
  final trips = c.read(tripsRepositoryProvider);
  final entries = c.read(entriesRepositoryProvider);
  final accounts = c.read(accountsRepositoryProvider);

  Future<void> spend(
    String trip,
    String title,
    Money amount,
    String category,
    CalendarDay day,
    String from,
    DayRate? rate, {
    String? time,
    String? zone,
    Coverage? coverage,
    bool oneOff = false,
  }) => entries.logExpense(
    title: title,
    accountId: from,
    amount: amount,
    categoryId: _category(category),
    paidDate: day,
    localTime: LocalTime.tryParse(time, zone),
    timeNow: false,
    dayRate: rate,
    coverage: coverage,
    trip: Value(trip),
    oneOff: oneOff,
  );

  // Istanbul: five days, ended with some cash written off.
  final before = today.plusDays(-70);
  final lira = await accounts.createCashWallet(
    currency: 'TRY',
    openingBalance: Money(1200000, 'TRY'),
  );
  final istanbul = await trips.save(
    name: 'Istanbul',
    start: before,
    end: before.plusDays(4),
    budget: Money(50000, 'USD'),
    currencies: const ['TRY', 'USD'],
  );
  Money tl(int whole) => Money(whole * 100, 'TRY');
  const turkey = 'Europe/Istanbul';
  await spend(
    istanbul,
    'Hotel in Galata',
    tl(5200),
    'lodging',
    before,
    lira,
    _turkishLira,
    time: '14:20',
    zone: turkey,
    coverage: Coverage(before, before.plusDays(4), CoverageUnit.nights),
  );
  for (final (title, whole, category, day) in [
    ('Kebab', 640, 'food', 0),
    ('Museum pass', 1500, 'travel_activities', 1),
    ('Bosphorus ferry', 450, 'transport', 2),
    ('Grand Bazaar', 1900, 'shopping', 3),
    ('Breakfast', 380, 'food', 4),
  ]) {
    await spend(
      istanbul,
      title,
      tl(whole),
      category,
      before.plusDays(day),
      lira,
      _turkishLira,
      time: '1$day:30',
      zone: turkey,
    );
  }
  await trips.end(
    istanbul,
    day: before.plusDays(4),
    leftovers: [
      WriteOff(
        lira,
        'Write-off',
        categoryId: _category('other'),
        dayRate: _turkishLira,
      ),
    ],
  );

  // Vietnam: Day 4 of 25, so the app opens in Trip Mode.
  final start = today.plusDays(-3);
  final dong = await accounts.createCashWallet(
    currency: 'VND',
    openingBalance: Money(9500000, 'VND'),
  );
  final vietnam = await trips.save(
    name: 'Vietnam',
    start: start,
    end: start.plusDays(24),
    budget: Money(150000, 'USD'),
    currencies: const ['VND', 'USD'],
  );
  await spend(
    vietnam,
    'Flight to Hanoi',
    _egp(9800),
    'travel_activities',
    today.plusDays(-20),
    cib,
    null,
  );
  await spend(
    vietnam,
    'Travel insurance',
    Money(4500, 'USD'),
    'other',
    today.plusDays(-14),
    dollars,
    _usd,
  );
  const hanoi = 'Asia/Ho_Chi_Minh';
  for (final (title, amount, category, day, time) in [
    ('Dinner', 600000, 'food', 0, '19:40'),
    ('Old Quarter tour', 900000, 'travel_activities', 1, '09:15'),
    ('Night market', 500000, 'shopping', 2, '20:05'),
    ('Phở Thìn', 60000, 'food', 3, '08:10'),
    ('Grab to Old Quarter', 104000, 'transport', 3, '11:35'),
  ]) {
    await spend(
      vietnam,
      title,
      Money(amount, 'VND'),
      category,
      start.plusDays(day),
      dong,
      _vnd,
      time: time,
      zone: hanoi,
    );
  }
  await spend(
    vietnam,
    'Hostel',
    Money(1200000, 'VND'),
    'lodging',
    start,
    dong,
    _vnd,
    time: '13:00',
    zone: hanoi,
    coverage: Coverage(start, start.plusDays(4), CoverageUnit.nights),
  );
  await spend(
    vietnam,
    'Ha Long Bay cruise',
    Money(12000, 'USD'),
    'travel_activities',
    start.plusDays(2),
    dollars,
    _usd,
    time: '07:30',
    zone: hanoi,
    oneOff: true,
  );

  await trips.save(
    name: 'Athens',
    start: today.plusDays(40),
    // Open: no end date, and a Daily Budget of its own.
    dailyBudget: Money(9000, 'EUR'),
    currencies: const ['EUR'],
  );
}

/// Two records changed on this phone and on another, merged with "Ask me", so
/// Conflicts has something to choose between.
Future<void> _addConflicts(
  ProviderContainer c, {
  required String visa,
  required CalendarDay today,
}) async {
  final entries = c.read(entriesRepositoryProvider);
  final dinner = await entries.logExpense(
    title: 'Dinner, changed on two phones',
    accountId: AccountsRepository.cashWalletId('EGP'),
    amount: _egp(150),
    categoryId: _category('food'),
    paidDate: today.plusDays(-8),
    trip: const Value(null),
  );
  final otherDb = AppDatabase.encrypted(key: '0' * 64);
  final other = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(otherDb),
      hlcNodeProvider.overrideWithValue('sample-other-phone'),
      clockProvider.overrideWithValue(c.read(clockProvider)),
      tempDirProvider.overrideWithValue(c.read(tempDirProvider)),
      rateSourceProvider.overrideWithValue(c.read(rateSourceProvider)),
      locationSourceProvider.overrideWithValue(c.read(locationSourceProvider)),
    ],
  );
  try {
    const passphrase = 'sample data on two phones';
    final keys = await const BackupCrypto().newKeys(
      passphrase: passphrase,
      recoveryCode: BackupCrypto.newRecoveryCode(),
      now: c.read(clockProvider)(),
    );
    Future<void> copy(
      ProviderContainer from,
      ProviderContainer to,
      ConflictPolicy policy,
    ) async {
      final backup = await from.read(backupRepositoryProvider).export(keys);
      await to
          .read(backupRepositoryProvider)
          .mergeWith(backup.file, const PassphraseSecret(passphrase), policy);
    }

    await copy(c, other, ConflictPolicy.newerWins);
    Future<void> change(ProviderContainer on, int pounds, int dueDay) async {
      await on
          .read(entriesRepositoryProvider)
          .update(dinner, amount: _egp(pounds));
      await on
          .read(accountsRepositoryProvider)
          .updateCreditCard(
            visa,
            name: 'Visa',
            terms: CreditCardTerms(
              limit: _egp(50000),
              statementDay: 5,
              dueDay: dueDay,
              last4: '4521',
            ),
          );
    }

    await change(c, 180, 21);
    await change(other, 210, 22);
    await copy(other, c, ConflictPolicy.askMe);
  } finally {
    other.dispose();
    await otherDb.close();
  }
}
