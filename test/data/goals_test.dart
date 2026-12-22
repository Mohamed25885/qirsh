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
