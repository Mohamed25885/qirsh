import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/goals_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  late ProviderContainer c;
  late String cib;

  Money egp(int pounds) => Money(pounds * 100, 'EGP');
  CalendarDay day(String text) => CalendarDay.parse(text);
  GoalsRepository goals() => c.read(goalsRepositoryProvider);
  AccountsRepository accounts() => c.read(accountsRepositoryProvider);

  /// The Goals as of December 2026.
  Future<List<GoalFacts>> all() => goals().watchAll(day('2026-12-22')).first;

  setUp(() async {
    c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    cib = await accounts().createBankAccount(
      name: 'CIB',
      currency: 'EGP',
      openingBalance: egp(50000),
    );
  });

  Future<Goal> vietnam({String? parent, String keptIn = 'EGP'}) async {
    final id = await goals().create(
      name: ' Vietnam ',
      target: egp(20000),
      date: day('2027-03-22'),
      affordable: egp(1500),
      keptIn: keptIn,
      parentId: parent,
    );
    return (await all()).singleWhere((f) => f.goal.id == id).goal;
  }

  Future<String> move(String from, String to, int pounds, String on) => c
      .read(entriesRepositoryProvider)
      .logTransfer(
        title: 'Transfer',
        fromAccountId: from,
        toAccountId: to,
        amount: egp(pounds),
        paidDate: day(on),
      );

  test('a Goal is saved with its own Goal Account', () async {
    final goal = await vietnam(parent: cib);
    expect(goal.name, 'Vietnam');
    expect(goal.target, egp(20000));
    expect(goal.date, day('2027-03-22'));
    expect(goal.affordable, egp(1500));
    expect(goal.parentId, cib);
    final facts = (await all()).single;
    expect(facts.balance, egp(0));
    final account = (await accounts().watchBalances(goals: true).first)
        .singleWhere((b) => b.account.id == goal.accountId)
        .account;
    expect(account.type, AccountType.goalAccount);
    expect((account.name, account.currency), ('Vietnam', 'EGP'));
  });

  test('its progress is the ledger: this month apart from before', () async {
    final goal = await vietnam();
    await move(cib, goal.accountId, 8000, '2026-10-05');
    await move(cib, goal.accountId, 4000, '2026-11-30');
    await move(cib, goal.accountId, 2000, '2026-12-01');
    final out = await move(goal.accountId, cib, 500, '2026-12-20');
    var facts = (await all()).single;
    expect(facts.start, egp(12000));
    expect(facts.arrived, egp(1500));
    expect(facts.balance, egp(13500));
    await c.read(entriesRepositoryProvider).delete(out);
    facts = (await all()).single;
    expect(facts.arrived, egp(2000));
    // Saving is neither spending nor Income.
    final flow = await c
        .read(entriesRepositoryProvider)
        .watchCashFlow('EGP', day('2026-10-01'), day('2027-01-01'))
        .first;
    expect((flow.moneyIn, flow.moneyOut), (egp(0), egp(0)));
  });

  test('its Goal Account is left out of the Accounts for spending', () async {
    final goal = await vietnam();
    final ids = [
      for (final b in await accounts().watchBalances().first) b.account.id,
    ];
    expect(ids, contains(cib));
    expect(ids, isNot(contains(goal.accountId)));
  });

  test('only Transfers and Exchanges touch a Goal Account', () async {
    final goal = await vietnam();
    final id = goal.accountId;
    final entries = c.read(entriesRepositoryProvider);
    final food = (await latest(c, categoriesProvider.future)).first.id;
    final on = day('2026-12-22');
    Matcher refused = throwsA(isA<ArgumentError>());
    await expectLater(
      entries.logExpense(
        title: 'Dinner',
        accountId: id,
        amount: egp(10),
        categoryId: food,
        paidDate: on,
        tagIds: const {},
      ),
      refused,
    );
    await expectLater(
      entries.logIncome(
        title: 'Salary',
        accountId: id,
        amount: egp(10),
        paidDate: on,
      ),
      refused,
    );
    await expectLater(
      entries.logRefund(
        title: 'Refund',
        accountId: id,
        amount: egp(10),
        paidDate: on,
        categoryId: food,
      ),
      refused,
    );
    final dinner = await entries.logExpense(
      title: 'Dinner',
      accountId: cib,
      amount: egp(10),
      categoryId: food,
      paidDate: on,
      tagIds: const {},
    );
    await expectLater(entries.update(dinner, accountId: id), refused);
    await expectLater(
      c
          .read(installmentsRepositoryProvider)
          .addPlan(
            name: 'Laptop',
            principal: egp(12000),
            rateBp: 0,
            method: FinancingMethod.flat,
            months: 12,
            firstDue: day('2027-01-01'),
            accountId: id,
          ),
      refused,
    );
    await expectLater(
      c
          .read(recurringRepositoryProvider)
          .add(
            RecurringRule.draft(
              kind: EntryType.expense,
              name: 'Gym',
              accountId: id,
              amount: egp(300),
              categoryId: food,
              recurrence: const Recurrence(RecurrenceUnit.months, 1),
              start: on,
            ),
          ),
      refused,
    );
    // A real purchase of another currency is an Exchange, without a Fee: that
    // would be an Expense.
    await entries.logExchange(
      title: 'Exchange',
      fromAccountId: cib,
      toAccountId: (await vietnam(keptIn: 'USD')).accountId,
      sent: egp(4930),
      received: Money(10000, 'USD'),
      paidDate: on,
    );
  });

  test('it can pay a Credit Card, which is a move of money', () async {
    final goal = await vietnam();
    await move(cib, goal.accountId, 100, '2026-12-01');
    final card = await accounts().createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(limit: egp(9000), statementDay: 5, dueDay: 20),
    );
    await move(goal.accountId, card, 40, '2026-12-02');
    expect((await all()).single.balance, egp(60));
  });

  test('an edit changes the plan and the name, never where the money '
      'is', () async {
    final goal = await vietnam(parent: cib);
    await goals().update(
      goal.id,
      name: 'Hanoi',
      target: Money(150000, 'USD'),
      date: day('2027-08-31'),
    );
    final edited = (await all()).single;
    expect(edited.goal.name, 'Hanoi');
    expect(edited.goal.target, Money(150000, 'USD'));
    expect(edited.goal.affordable, isNull);
    expect(edited.goal.parentId, cib);
    expect(edited.balance.currency, 'EGP');
  });

  test('what makes no sense is refused, and nothing is left behind', () async {
    final card = await accounts().createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(limit: egp(9000), statementDay: 5, dueDay: 20),
    );
    Future<void> make({
      String name = 'X',
      Money? target,
      Money? affordable,
      String keptIn = 'EGP',
      String? parentId,
    }) => goals().create(
      name: name,
      target: target ?? egp(100),
      date: day('2027-01-01'),
      affordable: affordable,
      keptIn: keptIn,
      parentId: parentId,
    );
    for (final wrong in [
      () => make(name: '  '),
      () => make(target: egp(0)),
      () => make(affordable: Money(5, 'USD')),
      () => make(affordable: egp(0)),
      () => make(keptIn: 'XXX'),
      () => make(parentId: 'nobody'),
      () => make(parentId: cib, keptIn: 'USD'),
      () => make(parentId: card),
    ]) {
      await expectLater(wrong(), throwsA(isA<ArgumentError>()));
    }
    expect(await all(), isEmpty);
    expect(await accounts().watchBalances(goals: true).first, hasLength(3));
  });

  Future<GoalFacts> rainyDay({String? parent, String keptIn = 'EGP'}) async {
    final id = await goals().create(
      name: 'Rainy day',
      target: egp(500),
      every: GoalEvery.week,
      started: day('2026-12-12'),
      keptIn: keptIn,
      parentId: parent,
    );
    return (await all()).singleWhere((f) => f.goal.id == id);
  }

  test('a Weekly Goal has no date, and its moves by day', () async {
    var facts = await rainyDay(parent: cib);
    expect((facts.goal.every, facts.goal.date), (GoalEvery.week, null));
    expect(facts.goal.started, day('2026-12-12'));
    expect(facts.moves, isEmpty);
    final id = facts.goal.accountId;
    await move(cib, id, 500, '2026-12-14');
    await move(id, cib, 200, '2026-12-20');
    facts = (await all()).single;
    expect(
      facts.moves,
      unorderedEquals([
        (day: day('2026-12-14'), amount: egp(500)),
        (day: day('2026-12-20'), amount: egp(-200)),
      ]),
    );
    // A Goal by a date comes first, and keeps no list.
    await vietnam();
    expect(
      [for (final f in await all()) f.goal.name],
      ['Vietnam', 'Rainy day'],
    );

    await goals().update(facts.goal.id, name: 'Storm', target: egp(700));
    facts = (await all()).last;
    expect((facts.goal.name, facts.goal.target), ('Storm', egp(700)));
    expect(facts.goal.started, day('2026-12-12'));
  });

  test('a Goal is by a date or repeats, never both or neither', () async {
    final weekly = (await rainyDay()).goal.id;
    final dated = (await vietnam()).id;
    final on = day('2027-01-01');
    Future<void> make({
      CalendarDay? date,
      GoalEvery? every,
      CalendarDay? started,
      Money? affordable,
    }) => goals().create(
      name: 'X',
      target: egp(100),
      date: date,
      every: every,
      started: started,
      affordable: affordable,
      keptIn: 'EGP',
    );
    for (final wrong in [
      () => make(),
      () => make(date: on, every: GoalEvery.week, started: on),
      () => make(every: GoalEvery.month),
      () => make(every: GoalEvery.month, started: on, affordable: egp(5)),
      () => goals().update(weekly, name: 'X', target: egp(5), date: on),
      () => goals().update(dated, name: 'X', target: egp(5)),
    ]) {
      await expectLater(wrong(), throwsA(isA<ArgumentError>()));
    }
    expect(await all(), hasLength(2));
  });

  test('stopping one moves all its money at once and closes it', () async {
    final entries = c.read(entriesRepositoryProvider);
    final on = day('2026-12-22');
    Future<int> cibHolds() async =>
        (await accounts().balanceOf(cib)).minorUnits ~/ 100;

    var id = (await rainyDay()).goal.accountId;
    await move(cib, id, 6300, '2026-12-14');
    await entries.moveAllAndDelete(
      title: 'Transfer',
      fromId: id,
      toAccountId: cib,
      paidDate: on,
    );
    expect(await all(), isEmpty);
    expect(await cibHolds(), 50000);
    final db = c.read(databaseProvider);
    expect((await db.select(db.goals).getSingle()).closedOn, '2026-12-22');

    // Outside: the money leaves, and still isn't spending.
    id = (await rainyDay()).goal.accountId;
    await move(cib, id, 100, '2026-12-14');
    await entries.moveAllAndDelete(
      title: 'Transfer',
      fromId: id,
      toAccountId: null,
      paidDate: on,
    );
    expect(await all(), isEmpty);
    expect(await cibHolds(), 49900);

    // Never onto a Credit Card, and an empty one has nothing to move.
    id = (await rainyDay()).goal.accountId;
    final card = await accounts().createCreditCard(
      name: 'Visa',
      terms: CreditCardTerms(limit: egp(9000), statementDay: 5, dueDay: 20),
    );
    for (final to in [card, cib]) {
      await expectLater(
        entries.moveAllAndDelete(
          title: 'Transfer',
          fromId: id,
          toAccountId: to,
          paidDate: on,
        ),
        throwsA(isA<ArgumentError>()),
      );
    }
    await goals().close(id, on);
    expect(await all(), isEmpty);
  });

  test('using one leaves it at zero with one Transfer, and it is a Past '
      'Goal', () async {
    final goal = await vietnam(parent: cib);
    await move(cib, goal.accountId, 20000, '2026-12-01');
    await c
        .read(entriesRepositoryProvider)
        .moveAllAndDelete(
          title: 'Transfer',
          fromId: goal.accountId,
          toAccountId: cib,
          paidDate: day('2026-12-22'),
          reached: true,
        );
    expect(await all(), isEmpty);
    final db = c.read(databaseProvider);
    final legs = await (db.select(
      db.legs,
    )..where((l) => l.accountId.equals(goal.accountId))).get();
    expect([for (final l in legs) l.amount], [2000000, -2000000]);
    expect(await accounts().entryCount(goal.accountId), 2);
    final past = (await goals().watchPast().first).single;
    expect((past.name, past.reached), ('Vietnam', true));
    expect(past.closed, day('2026-12-22'));
    expect((past.amount, past.toAccountId), (egp(20000), cib));

    // One that was stopped empty has no amount; a deleted one isn't there.
    final weekly = (await rainyDay()).goal;
    await goals().close(weekly.accountId, day('2026-12-23'));
    await goals().delete((await vietnam()).id);
    final both = await goals().watchPast().first;
    expect([for (final p in both) p.name], ['Rainy day', 'Vietnam']);
    expect((both.first.amount, both.first.reached), (null, false));
  });

  for (final (what, left) in [('deleted', 20000), ('lowered', 5000)]) {
    test('a used Goal comes back when the Transfer that emptied it is '
        '$what', () async {
      final entries = c.read(entriesRepositoryProvider);
      final goal = await vietnam(parent: cib);
      await move(cib, goal.accountId, 20000, '2026-12-01');
      await entries.moveAllAndDelete(
        title: 'Transfer',
        fromId: goal.accountId,
        toAccountId: cib,
        paidDate: day('2026-12-22'),
        reached: true,
      );
      final used = (await entries.watchEntries().first).firstWhere(
        (e) => e.paidDate == day('2026-12-22'),
      );
      if (what == 'deleted') {
        await entries.delete(used.id);
      } else {
        await entries.update(used.id, amount: egp(15000));
      }
      // Its money stays in the totals, and it is no Past Goal.
      final back = (await all()).single;
      expect((back.goal.id, back.balance), (goal.id, egp(left)));
      expect(
        (await accounts().balanceOf(cib)).minorUnits,
        egp(50000 - left).minorUnits,
      );
      expect(await goals().watchPast().first, isEmpty);

      // Put right again, it is there and empty, and can be deleted for good.
      if (what == 'deleted') {
        expect(await entries.restore(used.id), isTrue);
      } else {
        await entries.update(used.id, amount: egp(20000));
      }
      expect((await all()).single.balance, egp(0));
      await goals().delete(goal.id);
      expect(await all(), isEmpty);
      expect(await goals().watchPast().first, isEmpty);
    });
  }

  test('a Goal used through an Exchange comes back when that is '
      'deleted', () async {
    final entries = c.read(entriesRepositoryProvider);
    final goal = await vietnam();
    final dollars = await accounts().createBankAccount(
      name: 'Dollars',
      currency: 'USD',
    );
    await move(cib, goal.accountId, 5000, '2026-12-01');
    await entries.moveAllAndDelete(
      title: 'Exchange',
      fromId: goal.accountId,
      toAccountId: dollars,
      paidDate: day('2026-12-22'),
      rate: Rate.tryParse('50'),
    );
    final used = (await entries.watchEntries().first).firstWhere(
      (e) => e.type == EntryType.exchange,
    );
    await entries.delete(used.id);
    expect((await all()).single.balance, egp(5000));
    expect((await accounts().balanceOf(dollars)).minorUnits, 0);
  });

  test('a Goal can be for a Trip, before it exists too', () async {
    Future<Goal> read(String id) async =>
        (await all()).singleWhere((f) => f.goal.id == id).goal;
    final id = (await vietnam()).id;
    expect((await read(id)).trip, isNull);
    await goals().link(id, (tripId: null));
    expect((await read(id)).trip, (tripId: null));
    // Other changes leave it.
    await goals().update(
      id,
      name: 'Vietnam',
      target: egp(25000),
      date: day('2027-03-22'),
    );
    expect((await read(id)).trip, (tripId: null));

    final trip = await c
        .read(tripsRepositoryProvider)
        .save(
          name: 'Vietnam',
          start: day('2027-03-28'),
          end: day('2027-04-11'),
          budget: egp(25000),
          currencies: const [],
          goalId: id,
        );
    expect((await read(id)).trip, (tripId: trip));
    expect((await read(id)).askedTripId, isNull);
    await goals().tripAsked(id, trip);
    expect((await read(id)).askedTripId, trip);
    await goals().link(id, null);
    expect((await read(id)).trip, isNull);
  });

  test('its notes are on until they are turned off', () async {
    final id = (await vietnam()).id;
    expect((await all()).single.goal.notes, isTrue);
    await goals().setNotes(id, false);
    expect((await all()).single.goal.notes, isFalse);
  });

  test('it is deleted only when empty; its Entries stay', () async {
    final goal = await vietnam();
    await move(cib, goal.accountId, 100, '2026-12-01');
    await expectLater(
      goals().delete(goal.id),
      throwsA(isA<AccountNotSettledException>()),
    );
    await move(goal.accountId, cib, 100, '2026-12-02');
    await goals().delete(goal.id);
    expect(await all(), isEmpty);
    expect(await accounts().entryCount(goal.accountId), 2);
  });
}
