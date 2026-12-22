import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/data/trips_repository.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/domain/trip.dart';

import '../helpers.dart';

Money egp(int pounds) => Money(pounds * 100, 'EGP');
Money usd(int dollars) => Money(dollars * 100, 'USD');
CalendarDay dec(int day) => CalendarDay(2026, 12, day);

/// Trips: one at a time, what joins them, and what they cost (ADR 0045).
void main() {
  late ProviderContainer c;
  late FakeRateSource rates;
  final wallet = AccountsRepository.cashWalletId('EGP');
  final food = stableId('category/food');

  setUp(() async {
    rates = FakeRateSource()
      ..rates['EGP>USD'] = '0.02'
      ..rates['USD>EGP'] = '50'
      ..rates['VND>EGP'] = '0.002';
    c = makeContainer(rates: rates);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
  });

  TripsRepository trips() => c.read(tripsRepositoryProvider);
  EntriesRepository entries() => c.read(entriesRepositoryProvider);
  Future<List<EntryItem>> live() => entries().watchEntries().first;
  Future<EntryItem> entry(String id) async =>
      (await live()).firstWhere((e) => e.id == id);

  Future<String> vietnam({
    int from = 10,
    int to = 20,
    Set<String> add = const {},
    Set<String> remove = const {},
    String? id,
  }) => trips().save(
    id: id,
    name: 'Vietnam',
    start: dec(from),
    end: dec(to),
    budget: usd(1500),
    currencies: ['VND', 'USD'],
    add: add,
    remove: remove,
  );

  Future<String> spend(
    Money amount, {
    int on = 12,
    Value<String?> trip = const Value.absent(),
    bool oneOff = false,
    String? account,
  }) => entries().logExpense(
    title: 'Thing',
    accountId: account ?? wallet,
    amount: amount,
    categoryId: food,
    paidDate: dec(on),
    trip: trip,
    oneOff: oneOff,
  );

  Future<TripTotals> totals(String id, String currency) async {
    final trip = (await trips().watchAll().first).firstWhere((t) => t.id == id);
    return trips().watchTotals(trip, currency).first;
  }

  test('a Trip that shares a day with another is refused', () async {
    final id = await vietnam();
    for (final (from, to) in [(5, 10), (12, 14), (20, 25), (1, 31)]) {
      await expectLater(
        vietnam(from: from, to: to),
        throwsA(
          isA<TripOverlapException>().having((e) => e.other.id, 'other', id),
        ),
      );
    }
    await vietnam(from: 21, to: 25);
    await vietnam(from: 1, to: 9);
    // It doesn't overlap itself.
    await vietnam(id: id, from: 11, to: 19);
    expect((await trips().watchAll().first).map((t) => t.start), [
      dec(1),
      dec(11),
      dec(21),
    ]);
  });

  test('a Trip needs a name, a budget and an end after its start', () async {
    Future<String> save({String name = 'X', int to = 20, int budget = 1}) =>
        trips().save(
          name: name,
          start: dec(10),
          end: dec(to),
          budget: usd(budget),
          currencies: const [],
        );
    await expectLater(save(name: ' '), throwsArgumentError);
    await expectLater(save(to: 9), throwsArgumentError);
    await expectLater(save(budget: 0), throwsArgumentError);
    expect(await trips().watchAll().first, isEmpty);
  });

  test('an open Trip is saved with its Daily Budget, and holds its days until '
      'it is ended (#130)', () async {
    final id = await trips().save(
      name: 'Open',
      start: dec(10),
      dailyBudget: usd(40),
      currencies: const [],
    );
    var saved = (await trips().watchAll().first).single;
    expect((saved.end, saved.budget), (null, null));
    expect(saved.dailyBudget, usd(40));
    expect((await entry(await spend(usd(5), on: 25))).tripId, id);
    await expectLater(
      vietnam(from: 20, to: 25),
      throwsA(isA<TripOverlapException>()),
    );
    await trips().end(id, day: dec(15));
    await vietnam(from: 20, to: 25);
    // It can't go on now that another Trip has some of its days.
    await expectLater(
      trips().resume(id),
      throwsA(isA<TripOverlapException>()),
    );
    // Given an end, an edit keeps the rest.
    await trips().save(
      id: id,
      name: 'Open',
      start: dec(10),
      end: dec(18),
      budget: usd(300),
      dailyBudget: usd(40),
      currencies: const [],
    );
    await trips().resume(id);
    saved = (await trips().watchAll().first).firstWhere((t) => t.id == id);
    expect(saved.endedOn, isNull);
    expect((saved.end, saved.budget), (dec(18), usd(300)));
  });

  test('a Daily Budget of nothing is refused (#130)', () => expectLater(
    trips().save(
      name: 'X',
      start: dec(10),
      dailyBudget: usd(0),
      currencies: const [],
    ),
    throwsArgumentError,
  ));

  group('what joins an active Trip', () {
    test(
      'every kind of Entry added by hand on its days, and no other day',
      () async {
        final id = await vietnam();
        final usdWallet = await c
            .read(accountsRepositoryProvider)
            .createCashWallet(currency: 'USD');
        await spend(egp(10));
        await entries().logIncome(
          title: 'Gift',
          accountId: wallet,
          amount: egp(5),
          paidDate: dec(10),
        );
        await entries().logRefund(
          title: 'Back',
          accountId: wallet,
          amount: egp(1),
          paidDate: dec(20),
          categoryId: food,
        );
        await entries().logTransfer(
          title: 'Out',
          fromAccountId: wallet,
          toAccountId: null,
          amount: egp(1),
          paidDate: dec(12),
        );
        await entries().logExchange(
          title: 'Booth',
          fromAccountId: wallet,
          toAccountId: usdWallet,
          sent: egp(100),
          received: usd(2),
          paidDate: dec(12),
          fee: egp(3),
        );
        final all = await live();
        expect(all, hasLength(6)); // the Fee too
        expect({for (final e in all) e.tripId}, {id});

        expect((await entry(await spend(egp(1), on: 9))).tripId, isNull);
        expect((await entry(await spend(egp(1), on: 21))).tripId, isNull);
        expect(
          (await entry(await spend(egp(1), trip: const Value(null)))).tripId,
          isNull,
        );
      },
    );

    test('an import does, and stays on it when confirmed', () async {
      final trip = await vietnam();
      final id = await entries().logPendingExpense(
        title: 'Taxi',
        accountId: wallet,
        amount: egp(10),
        categoryId: food,
        paidDate: dec(12),
      );
      expect((await totals(trip, 'EGP')).spends, isEmpty);
      await entries().confirm(id);
      expect((await entry(id)).tripId, trip);
    });

    test('a Recurring Rule\'s Entries never do', () async {
      await vietnam();
      final rules = c.read(recurringRepositoryProvider);
      for (final (kind, name) in [
        (EntryType.expense, 'Netflix'),
        (EntryType.income, 'Salary'),
      ]) {
        await rules.add(
          RecurringRule.draft(
            kind: kind,
            name: name,
            accountId: wallet,
            amount: egp(300),
            recurrence: Recurrence(RecurrenceUnit.months, 1),
            start: dec(12),
            categoryId: kind == EntryType.expense ? food : null,
          ),
        );
      }
      await rules.generateDue(dec(12));
      for (final e in await entries().watchPending().first) {
        expect(e.tripId, isNull);
        await entries().confirm(e.id);
      }
      expect({for (final e in await live()) e.tripId}, {null});
      expect(await live(), hasLength(2));
    });

    test('nor does an Installment payment, or its foreign fee', () async {
      await vietnam();
      final bank = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(
            name: 'Dollars',
            currency: 'USD',
            openingBalance: usd(1000),
          );
      final plans = c.read(installmentsRepositoryProvider);
      final plan = await plans.addPlan(
        name: 'Laptop',
        principal: egp(12000),
        rateBp: 0,
        method: FinancingMethod.flat,
        months: 12,
        firstDue: dec(12),
        accountId: wallet,
      );
      await plans.payInstallment(
        planId: plan,
        index: 0,
        amount: egp(1000),
        accountId: bank,
        paidDate: dec(12),
        today: dec(12),
        conversion: DayRate(Rate.tryParse('0.02')!, 'USD', RateKind.manual),
        fee: usd(1),
      );
      expect(await live(), hasLength(2));
      expect({for (final e in await live()) e.tripId}, {null});
    });
  });

  test(
    'an Entry moves onto a Trip and off it, and off it is no One-off',
    () async {
      final id = await vietnam();
      final flight = await spend(egp(5000), on: 1);
      await entries().update(flight, trip: Value(id), oneOff: true);
      expect((await entry(flight)).oneOff, isTrue);
      // Another edit leaves both alone.
      await entries().update(flight, title: 'Flight');
      expect((await entry(flight)).tripId, id);
      expect((await entry(flight)).oneOff, isTrue);
      await entries().update(flight, trip: const Value(null));
      expect((await entry(flight)).tripId, isNull);
      expect((await entry(flight)).oneOff, isFalse);
      await expectLater(
        entries().update(flight, oneOff: true),
        throwsArgumentError,
      );
      await expectLater(
        entries().update(flight, trip: const Value('nope')),
        throwsArgumentError,
      );
    },
  );

  test(
    'the total has Pre-trip Expenses and One-offs, in both currencies',
    () async {
      final flight = await spend(egp(5000), on: 1);
      final other = await spend(egp(700), on: 2);
      expect(
        (await trips().watchPreTripChoices(dec(10)).first).map((e) => e.id),
        [other, flight],
      );
      final id = await vietnam(add: {flight});
      final vnd = await c
          .read(accountsRepositoryProvider)
          .createCashWallet(currency: 'VND');
      final meal = await spend(Money(500000, 'VND'), account: vnd); // EGP 1,000
      final cruise = await spend(egp(2000), oneOff: true, trip: Value(id));
      await entries().logRefund(
        title: 'Part back',
        accountId: wallet,
        amount: egp(500),
        paidDate: dec(14),
        refundOfEntryId: cruise,
      );
      final inEgp = await totals(id, 'EGP');
      expect(inEgp.of(TripPart.preTrip), egp(5000));
      expect(inEgp.of(TripPart.oneOff), egp(1500));
      expect(inEgp.of(TripPart.daily), egp(1000));
      expect(inEgp.total, egp(7500));
      final inUsd = await totals(id, 'USD');
      expect(inUsd.total, usd(150));
      expect(inUsd.approximate, isFalse);
      expect(inUsd.uncounted, 0);

      // Unticking it on the form takes it off.
      await vietnam(id: id, remove: {flight});
      expect((await entry(flight)).tripId, isNull);
      expect((await entry(meal)).tripId, id);
      expect((await totals(id, 'EGP')).total, egp(2500));
    },
  );

  test(
    'an amount paid in the Trip Budget\'s currency counts exactly',
    () async {
      final id = await vietnam();
      await entries().logExpense(
        title: 'Visa',
        accountId: wallet,
        amount: usd(25),
        categoryId: food,
        paidDate: dec(12),
        conversion: DayRate(Rate.tryParse('49.37')!, 'EGP', RateKind.manual),
      );
      expect((await totals(id, 'USD')).total, usd(25));
      expect((await totals(id, 'EGP')).total, Money(123425, 'EGP'));
    },
  );

  test('with no rate to hand an Entry is said to be left out', () async {
    rates.offline = true;
    final id = await vietnam();
    await spend(egp(10));
    final t = await totals(id, 'USD');
    expect((t.uncounted, t.total), (1, usd(0)));
    expect((await totals(id, 'EGP')).uncounted, 0);
  });

  test(
    'a linked Refund goes where its Expense went, whatever its date',
    () async {
      final jacket = await spend(egp(2000), on: 1);
      final id = await vietnam();
      final hotel = await spend(egp(3000));
      Future<String> refund(String of, int on) => entries().logRefund(
        title: 'Back',
        accountId: wallet,
        amount: egp(1000),
        paidDate: dec(on),
        refundOfEntryId: of,
      );
      final home = await refund(jacket, 12);
      final after = await refund(hotel, 28);
      expect((await entry(home)).tripId, isNull);
      expect((await entry(after)).tripId, id);
      expect((await totals(id, 'EGP')).total, egp(2000));
      // Moving the Expense takes its Refund along.
      await entries().update(hotel, trip: const Value(null));
      expect((await entry(after)).tripId, isNull);
      // Also when it was deleted at the time.
      await entries().delete(after);
      await entries().update(hotel, trip: Value(id));
      await entries().restore(after);
      expect((await entry(after)).tripId, id);
    },
  );

  test('a linked Refund is taken from the day its Expense was paid', () async {
    final id = await vietnam();
    final coat = await spend(egp(100), on: 11);
    await entries().logRefund(
      title: 'Back',
      accountId: wallet,
      amount: egp(100),
      paidDate: dec(14),
      refundOfEntryId: coat,
    );
    final spends = (await totals(id, 'EGP')).spends;
    expect(spends.map((s) => s.day), everyElement(dec(11)));
  });

  test(
    'a Trip deleted before an import is confirmed doesn\'t block it',
    () async {
      final id = await vietnam();
      final taxi = await entries().logPendingExpense(
        title: 'Taxi',
        accountId: wallet,
        amount: egp(10),
        categoryId: food,
        paidDate: dec(12),
      );
      await trips().delete(id);
      await entries().confirm(taxi);
      expect((await entry(taxi)).tripId, isNull);
      await entries().update(taxi, title: 'Grab');
    },
  );

  test('deleting a Trip keeps its Entries, on none', () async {
    final id = await vietnam();
    final meal = await spend(egp(10));
    await trips().delete(id);
    expect(await trips().watchAll().first, isEmpty);
    expect((await entry(meal)).tripId, isNull);
    // Its days are free again.
    await vietnam();
  });

  test('a One-off edited while its Trip is deleted stays one', () async {
    final id = await vietnam();
    final tour = await spend(egp(10), oneOff: true);
    await trips().delete(id);
    await entries().update(tour, title: 'Tour');
    final db = c.read(databaseProvider);
    await (db.update(db.trips)..where((t) => t.id.equals(id))).write(
      const TripsCompanion(deleted: Value(false)),
    );
    expect((await entry(tour)).oneOff, isTrue);
  });

  group('ending a Trip', () {
    late String dong;
    late String id;

    setUp(() async {
      dong = await c
          .read(accountsRepositoryProvider)
          .createCashWallet(
            currency: 'VND',
            openingBalance: Money(1000000, 'VND'),
          );
      id = await vietnam();
    });

    Future<Money> balance(String account) =>
        c.read(accountsRepositoryProvider).balanceOf(account);

    test('Write-off empties the wallet and counts in the total at the '
        'Day\'s Rate', () async {
      await spend(egp(100));
      await trips().end(
        id,
        day: dec(18),
        leftovers: [WriteOff(dong, 'Write-off', categoryId: food)],
      );
      expect((await balance(dong)).minorUnits, 0);
      // 1,000,000 at 0.002 is EGP 2,000.
      final total = await totals(id, 'EGP');
      expect(total.total, egp(2100));
      expect(total.of(TripPart.oneOff), egp(2000));
      final trip = (await trips().watchAll().first).single;
      expect(trip.endedOn, dec(18));
      expect(trip.isPast(dec(18)), isTrue);
    });

    test('Convert records an Exchange, which is no spending', () async {
      await trips().end(
        id,
        day: dec(18),
        leftovers: [
          ConvertBack(
            dong,
            'Exchange',
            toAccountId: wallet,
            received: egp(1900),
          ),
        ],
      );
      expect((await balance(dong)).minorUnits, 0);
      expect(await balance(wallet), egp(1900));
      expect((await totals(id, 'EGP')).total, egp(0));
      final e = (await live()).single;
      expect(e.type, EntryType.exchange);
      expect(e.tripId, id);
    });

    test('keep leaves the wallet as it is', () async {
      await trips().end(id, day: dec(18));
      expect(await balance(dong), Money(1000000, 'VND'));
      expect(await live(), isEmpty);
    });

    test('is all or nothing', () async {
      await expectLater(
        trips().end(
          id,
          day: dec(18),
          leftovers: [
            WriteOff(dong, 'Write-off', categoryId: food),
            // Nothing received: no Exchange.
            ConvertBack(dong, 'X', toAccountId: wallet, received: egp(0)),
          ],
        ),
        throwsA(anything),
      );
      expect(await live(), isEmpty);
      expect(await balance(dong), Money(1000000, 'VND'));
      expect((await trips().watchAll().first).single.endedOn, isNull);
    });

    test('from that day on nothing joins it, until it is resumed', () async {
      await trips().end(id, day: dec(18));
      expect((await entry(await spend(egp(1), on: 18))).tripId, isNull);
      expect((await entry(await spend(egp(1), on: 17))).tripId, id);
      await trips().resume(id);
      expect((await entry(await spend(egp(1), on: 18))).tripId, id);
    });

    test('its last days are free for another Trip, and then it can\'t be '
        'resumed', () async {
      await trips().end(id, day: dec(18));
      await vietnam(from: 18, to: 30);
      await expectLater(
        trips().resume(id),
        throwsA(isA<TripOverlapException>()),
      );
    });

    test('an edit keeps it ended, unless it moves to later days', () async {
      await trips().end(id, day: dec(18));
      await vietnam(id: id, to: 19);
      expect((await trips().watchAll().first).single.endedOn, dec(18));
      await vietnam(id: id, from: 24, to: 28);
      expect((await trips().watchAll().first).single.endedOn, isNull);
    });
  });

  test('ending a Trip empties each wallet of what it held, whatever comes in '
      'from another', () async {
    final id = await vietnam();
    final accounts = c.read(accountsRepositoryProvider);
    final dong = await accounts.createCashWallet(
      currency: 'VND',
      openingBalance: Money(1000000, 'VND'),
    );
    final dollars = await accounts.createCashWallet(
      currency: 'USD',
      openingBalance: usd(40),
    );
    await trips().end(
      id,
      day: dec(18),
      leftovers: [
        ConvertBack(
          dong,
          'Exchange',
          toAccountId: dollars,
          received: usd(10),
        ),
        WriteOff(
          dollars,
          'Write-off',
          categoryId: stableId('category/other'),
        ),
      ],
    );
    expect(await accounts.balanceOf(dong), Money(0, 'VND'));
    expect(await accounts.balanceOf(dollars), usd(10));
    expect((await live()).firstWhere((e) => e.oneOff).paid, usd(40));
  });
}
