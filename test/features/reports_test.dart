import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/domain/report.dart';
import 'package:qirsh/features/budgets/budgets_providers.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/goals/goals_providers.dart';
import 'package:qirsh/features/installments/installments_providers.dart';
import 'package:qirsh/features/reports/reports_providers.dart';

import '../helpers.dart';

/// The Reports tab's figures, at the provider level (#16). Today is 13 Dec
/// 2026 and the Default Currency is EGP.
void main() {
  late ProviderContainer c;
  late FakeRateSource rates;
  final cash = AccountsRepository.cashWalletId('EGP');
  Money egp(num pounds) => Money((pounds * 100).round(), 'EGP');
  CalendarDay d(int month, int day) => CalendarDay(2026, month, day);
  String category(String name) => stableId('category/$name');

  setUp(() async {
    rates = FakeRateSource()
      ..rates['USD>EGP'] = '50'
      ..rates['EGP>USD'] = '0.02';
    c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 13, 12),
      rates: rates,
    );
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
  });

  Future<String> spend(
    num pounds,
    CalendarDay on, {
    String kind = 'food',
    Coverage? coverage,
    String? account,
  }) => c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: 'Thing',
        accountId: account ?? cash,
        amount: egp(pounds),
        categoryId: category(kind),
        paidDate: on,
        coverage: coverage,
      );

  /// Everything the reports read, loaded.
  Future<void> load() async {
    for (final p in <ProviderListenable<Object?>>[
      settingsProvider,
      entryItemsProvider,
      balancesProvider,
      installmentPlansProvider,
      installmentPaymentsProvider,
      installmentFeesProvider,
      installmentFeePaymentsProvider,
      reportEntriesProvider,
      goalAccountNamesProvider,
      goalFlowsProvider,
      thisMonthCashFlowProvider,
      monthSpendProvider,
    ]) {
      c.listen(p, (_, _) {});
    }
    for (final p in <ProviderListenable<Object?>>[
      categoryReportProvider,
      monthFlowsProvider,
      cardsOwedProvider,
      goalsReportProvider,
    ]) {
      c.listen(p, (_, _) {});
    }
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
  }

  Map<String?, Money> byCategory() => {
    for (final r in c.read(categoryReportProvider)!.rows)
      r.kind.categoryId: r.amount,
  };

  void by(ReportGrouping grouping) =>
      c.read(reportGroupingProvider.notifier).set(grouping);

  test('Category totals add up to what Home says was spent', () async {
    final repo = c.read(entriesRepositoryProvider);
    final hotel = await spend(300, d(12, 2), kind: 'lodging');
    await spend(120.50, d(12, 5));
    await spend(79.50, d(12, 31), kind: 'shopping');
    await spend(999, d(11, 30));
    await repo.logRefund(
      title: 'Back',
      accountId: cash,
      amount: egp(100),
      paidDate: d(12, 10),
      refundOfEntryId: hotel,
    );
    // Neither is spending.
    await repo.logIncome(
      title: 'Salary',
      accountId: cash,
      amount: egp(5000),
      paidDate: d(12, 1),
    );
    await repo.logTransfer(
      title: 'Savings',
      fromAccountId: cash,
      toAccountId: null,
      amount: egp(50),
      paidDate: d(12, 1),
    );
    await load();
    expect(byCategory(), {
      category('lodging'): egp(200),
      category('food'): egp(120.50),
      category('shopping'): egp(79.50),
    });
    final report = c.read(categoryReportProvider)!;
    expect(report.total, egp(400));
    expect(report.total, c.read(thisMonthCashFlowProvider).value!.moneyOut);
    expect(report.percentOf(egp(200)), 50);
  });

  test(
    'a multi-day Expense: all of it by Paid Date, its share by Coverage',
    () async {
      // 10 nights from 27 Nov: 4 in November, 6 in December.
      await spend(
        1000,
        d(11, 20),
        kind: 'lodging',
        coverage: Coverage(d(11, 27), d(12, 7), CoverageUnit.nights),
      );
      await spend(40, d(12, 3));
      await load();
      expect(byCategory(), {category('food'): egp(40)});
      List<Money> out() => [
        for (final m in c.read(monthFlowsProvider)!.months.sublist(4)) m.out,
      ];
      expect(out(), [egp(1000), egp(40)]);
      by(ReportGrouping.coverage);
      expect(byCategory(), {
        category('lodging'): egp(600),
        category('food'): egp(40),
      });
      expect(out(), [egp(400), egp(640)]);
      c.read(reportMonthProvider.notifier).set(d(11, 1));
      expect(byCategory(), {category('lodging'): egp(400)});
      by(ReportGrouping.paidDate);
      expect(byCategory(), {category('lodging'): egp(1000)});
    },
  );

  test('a linked Refund: the month it came, or the days it was for', () async {
    final hotel = await spend(
      1000,
      d(11, 20),
      kind: 'lodging',
      coverage: Coverage(d(11, 27), d(12, 7), CoverageUnit.nights),
    );
    await c
        .read(entriesRepositoryProvider)
        .logRefund(
          title: 'Back',
          accountId: cash,
          amount: egp(500),
          paidDate: d(12, 9),
          refundOfEntryId: hotel,
        );
    await load();
    expect(byCategory(), {category('lodging'): egp(-500)});
    expect(c.read(categoryReportProvider)!.percentOf(egp(-500)), 0);
    by(ReportGrouping.coverage);
    expect(byCategory(), {category('lodging'): egp(300)});
  });

  test('Installments are a row of their own, in budgets too', () async {
    final id = await c
        .read(installmentsRepositoryProvider)
        .addPlan(
          name: 'Laptop',
          principal: egp(1200),
          rateBp: 0,
          method: FinancingMethod.flat,
          months: 12,
          firstDue: d(12, 10),
          accountId: cash,
        );
    await c
        .read(installmentsRepositoryProvider)
        .payInstallment(
          planId: id,
          index: 0,
          amount: egp(100),
          accountId: cash,
          paidDate: d(12, 10),
        );
    await spend(300, d(12, 11));
    await load();
    final report = c.read(categoryReportProvider)!;
    expect(
      [for (final r in report.rows) (r.kind.installments, r.amount)],
      [(false, egp(300)), (true, egp(100))],
    );
    expect(report.total, egp(400));
    expect(c.read(monthSpendProvider).value!.confirmedOut, 40000);
  });

  test(
    'External inflows are never Income, and each month has its own',
    () async {
      final repo = c.read(entriesRepositoryProvider);
      await repo.logIncome(
        title: 'Salary',
        accountId: cash,
        amount: egp(5000),
        paidDate: d(12, 1),
      );
      await repo.logTransfer(
        title: 'From savings',
        fromAccountId: null,
        toAccountId: cash,
        amount: egp(4000),
        paidDate: d(10, 4),
      );
      await spend(70, d(10, 31));
      await load();
      final flows = c.read(monthFlowsProvider)!.months;
      expect([for (final f in flows) f.month.month], [7, 8, 9, 10, 11, 12]);
      expect(
        [for (final f in flows) (f.income, f.out, f.externalIn)].sublist(3),
        [
          (egp(0), egp(70), egp(4000)),
          (egp(0), egp(0), egp(0)),
          (egp(5000), egp(0), egp(0)),
        ],
      );
    },
  );

  test(
    'a foreign Expense counts at its own rate; with none it is said',
    () async {
      final accounts = c.read(accountsRepositoryProvider);
      final usd = await accounts.createCashWallet(currency: 'USD');
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Book',
            accountId: usd,
            amount: Money(1000, 'USD'),
            categoryId: category('shopping'),
            paidDate: d(12, 4),
            coverage: Coverage(d(11, 30), d(12, 1), CoverageUnit.days),
            dayRate: DayRate(Rate.tryParse('48')!, 'EGP', RateKind.manual),
          );
      await load();
      expect(byCategory(), {category('shopping'): egp(480)});
      expect(c.read(categoryReportProvider)!.approximate, isFalse);

      // Another Default Currency: its rate leads to EGP, then today's to EUR.
      rates.rates['EGP>EUR'] = '0.02';
      // Never EGP amounts called EUR on the way.
      final seen = <Money>{};
      c.listen(
        categoryReportProvider,
        (_, r) => seen.add(r!.total),
        fireImmediately: true,
      );
      await c.read(settingsRepositoryProvider).setDefaultCurrency('EUR');
      await load();
      expect(seen, {egp(480), Money(960, 'EUR')});
      expect(c.read(monthFlowsProvider)!.approximate, isTrue);
      expect(byCategory(), {category('shopping'): Money(960, 'EUR')});
      expect(c.read(categoryReportProvider)!.approximate, isTrue);

      await c.read(settingsRepositoryProvider).setDefaultCurrency('GBP');
      await load();
      expect(c.read(categoryReportProvider)!.rows, isEmpty);
      expect(c.read(categoryReportProvider)!.uncounted, 1);
      // Once, though it is spread over two months.
      by(ReportGrouping.coverage);
      expect(c.read(monthFlowsProvider)!.uncounted, 1);
    },
  );

  group('Put into Goals', () {
    Future<String> goal(String name, String keptIn) async {
      final id = await c
          .read(goalsRepositoryProvider)
          .create(
            name: name,
            target: Money(2000000, keptIn),
            date: CalendarDay(2027, 3, 22),
            keptIn: keptIn,
          );
      return (await latest(
        c,
        goalsProvider.future,
      )).firstWhere((g) => g.goal.id == id).goal.accountId;
    }

    Future<void> move(String? from, String? to, Money amount) => c
        .read(entriesRepositoryProvider)
        .logTransfer(
          title: 'Move',
          fromAccountId: from,
          toAccountId: to,
          amount: amount,
          paidDate: d(12, 5),
        );

    Future<GoalsReport> report() async {
      await load();
      final report = c.read(goalsReportProvider);
      return report!;
    }

    Map<String, Money> rows(GoalsReport r) => {
      for (final row in r.rows) row.accountId: row.amount,
    };

    test('a move between Goals changes the rows, not the total', () async {
      final a = await goal('A', 'EGP'), b = await goal('B', 'EGP');
      await move(null, a, egp(500));
      await move(a, b, egp(500));
      final r = await report();
      // One that took in as much as it gave still moved.
      expect(rows(r), {b: egp(500), a: egp(0)});
      expect(r.total, egp(500));
      by(ReportGrouping.coverage);
      expect(rows(c.read(goalsReportProvider)!), {b: egp(500), a: egp(0)});
    });

    test('one kept in another currency is at the latest rate, and says so, '
        'or is left out once', () async {
      final a = await goal('A', 'USD'), b = await goal('B', 'USD');
      final usd = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'CIB', currency: 'USD');
      await move(usd, a, Money(1000, 'USD'));
      final r = await report();
      expect(rows(r), {a: egp(500)});
      expect((r.approximate, r.uncounted), (true, 0));

      rates.rates.clear();
      final db = c.read(databaseProvider);
      await db.delete(db.cachedRates).go();
      c.invalidate(goalFlowsProvider);
      await move(a, b, Money(1000, 'USD'));
      final none = await report();
      expect(none.rows, isEmpty);
      expect(none.uncounted, 2);
    });
  });

  test('an Account\'s balance at each month\'s end, and now', () async {
    final bank = await c
        .read(accountsRepositoryProvider)
        .createBankAccount(
          name: 'CIB',
          currency: 'EGP',
          openingBalance: egp(1000),
        );
    await spend(100, d(10, 31), account: bank);
    await spend(50, d(11, 1), account: bank);
    // Dated ahead: the Accounts tab counts it already.
    await spend(5, d(12, 30), account: bank);
    c.listen(accountBalancesOverTimeProvider(bank), (_, _) {});
    await load();
    expect(
      [
        for (final p in c.read(accountBalancesOverTimeProvider(bank)))
          p.balance,
      ],
      [egp(1000), egp(1000), egp(1000), egp(900), egp(850), egp(845)],
    );
  });

  test(
    'what is owed on Credit Cards, with the plans charged to them',
    () async {
      final accounts = c.read(accountsRepositoryProvider);
      Future<String> card(String name) => accounts.createCreditCard(
        name: name,
        terms: CreditCardTerms(limit: egp(50000), statementDay: 1, dueDay: 25),
      );
      final visa = await card('Visa');
      await card('Unused');
      await spend(3200, d(12, 5), account: visa);
      await c
          .read(installmentsRepositoryProvider)
          .addPlan(
            name: 'Laptop',
            principal: egp(1200),
            rateBp: 0,
            method: FinancingMethod.flat,
            months: 12,
            firstDue: d(12, 25),
            accountId: visa,
          );
      await load();
      final owed = c.read(cardsOwedProvider).single;
      expect(
        (owed.card.account.name, owed.owed, owed.due),
        ('Visa', egp(3200), d(12, 25)),
      );
      expect(owed.plans.single.owed, egp(1200));
    },
  );
}
