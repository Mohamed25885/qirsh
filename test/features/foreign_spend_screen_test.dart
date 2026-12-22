import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/features/installments/new_installment_screen.dart';
import 'package:qirsh/core/widgets/day_field.dart';
import 'package:qirsh/core/widgets/money_text.dart';
import 'package:qirsh/core/widgets/qirsh_sheet.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_fee.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/obligation.dart';
import 'package:qirsh/features/entries/edit_entry_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/foreign_spend.dart';
import 'package:qirsh/features/installments/installment_plan_screen.dart';

import 'package:qirsh/features/inbox/inbox_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
Money usd(int minor) => Money(minor, 'USD');

/// The ForeignSpendCard wherever an amount and its Account differ in currency
/// (ADR 0025): Add and Edit Expense, quick entry, and both pay sheets.
void main() {
  final fees = stableId('category/fees');
  late FakeRateSource rates;
  setUp(() => rates = FakeRateSource()..rates['USD>EGP'] = '49.4');

  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
    Future<void> Function(ProviderContainer c, String visa)? seed,
  }) async {
    final c = makeContainer(rates: rates);
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final visa = await c
          .read(accountsRepositoryProvider)
          .createCreditCard(
            name: 'Visa',
            terms: CreditCardTerms(
              limit: egp(5000000),
              statementDay: 5,
              dueDay: 20,
              last4: '4521',
            ),
          );
      await seed?.call(c, visa);
    });
    if (arabic) {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await pumpQirsh(
      tester,
      c,
      textScale: arabic ? 1.3 : 1,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    return c;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    // A focused field would scroll itself back into view.
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        80,
        scrollable: find
            .descendant(
              of: find.byType(QirshSheet),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await Scrollable.ensureVisible(
      tester.element(finder),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> pickAccount(
    WidgetTester tester,
    String field,
    String name,
  ) async {
    await tap(
      tester,
      find.descendant(
        of: find.byKey(Key(field)),
        matching: find.byType(InkWell),
      ),
    );
    await tap(tester, find.textContaining(name).last);
  }

  Future<void> pickCurrency(WidgetTester tester, String code) async {
    await tap(tester, find.byKey(const Key('currencyPill')));
    await tester.enterText(find.byType(TextField).last, code);
    await settle(tester);
    await tap(tester, find.byKey(Key('currency.$code')));
  }

  Future<List<EntryItem>> entries(WidgetTester tester, ProviderContainer c) =>
      tester
          .runAsync(() => latest(c, entryItemsProvider.future))
          .then((items) => items!);

  Money charged(WidgetTester tester) => tester
      .widget<MoneyText>(
        find.descendant(
          of: find.byType(ForeignSpendCard),
          matching: find.byType(MoneyText),
        ),
      )
      .money;

  for (final arabic in [false, true]) {
    testWidgets('Add Expense converts a foreign amount and saves the fee '
        'beside it (${arabic ? 'Arabic' : 'English'})', (tester) async {
      final c = await start(tester, arabic: arabic);
      await openAddExpense(tester);
      await tester.enterText(find.byKey(const Key('amount')), '20');
      await tester.enterText(find.byKey(const Key('title')), 'Taxi');
      await pickAccount(tester, 'accountField', 'Visa');
      expect(find.byType(ForeignSpendCard), findsNothing);
      await pickCurrency(tester, 'USD');
      // The card stays: it is charged in its own currency.
      expect(find.byType(ForeignSpendCard), findsOneWidget);
      expect(charged(tester), egp(98800));
      await tester.enterText(find.byKey(const Key('foreignFee')), '29.64');
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.textContaining(arabic ? '+ الرسوم' : '+ fee'),
        findsOneWidget,
      );
      await tester.tap(find.textContaining(arabic ? '+ الرسوم' : '+ fee'));
      await settle(tester);
      final saved = await entries(tester, c);
      expect(saved, hasLength(2));
      final fee = saved.singleWhere((e) => e.categoryId == fees);
      final taxi = saved.singleWhere((e) => e.categoryId != fees);
      expect(taxi.amount, egp(98800));
      expect(taxi.original, usd(2000));
      expect(fee.amount, egp(2964));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('with no rate to hand, one must be typed before saving', (
    tester,
  ) async {
    rates.offline = true;
    final c = await start(tester);
    await openAddExpense(tester);
    await tester.enterText(find.byKey(const Key('amount')), '20');
    await tester.enterText(find.byKey(const Key('title')), 'Taxi');
    await pickAccount(tester, 'accountField', 'Visa');
    await pickCurrency(tester, 'USD');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(await entries(tester, c), isEmpty);
    await tap(tester, find.byKey(const Key('foreignRate')));
    await tester.enterText(find.byKey(const Key('rateField')), '50');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(charged(tester), egp(100000));
    await tester.tap(find.textContaining('Save ·'));
    await settle(tester);
    expect((await entries(tester, c)).single.amount, egp(100000));
  });

  testWidgets('a pay sheet asks for every rate it needs, offline too', (
    tester,
  ) async {
    late String planId;
    final c = await start(
      tester,
      seed: (c, _) async {
        final accounts = c.read(accountsRepositoryProvider);
        final bank = await accounts.createBankAccount(
          name: 'USD Bank',
          currency: 'USD',
        );
        await accounts.createBankAccount(name: 'Euro Bank', currency: 'EUR');
        planId = await c
            .read(installmentsRepositoryProvider)
            .addPlan(
              name: 'Laptop',
              principal: usd(120000),
              rateBp: 0,
              method: FinancingMethod.flat,
              months: 12,
              firstDue: CalendarDay(2026, 12, 1),
              accountId: bank,
            );
        rates.offline = true;
      },
    );
    Navigator.of(tester.element(find.byType(Scaffold).first)).push(
      MaterialPageRoute<void>(
        builder: (_) => InstallmentPlanScreen(planId: planId),
      ),
    );
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('installment.0')),
      100,
      scrollable: find
          .descendant(
            of: find.byType(InstallmentPlanScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(tester, find.byKey(const Key('installment.0')));
    await pickAccount(tester, 'payAccount', 'Euro Bank');
    for (final (row, rate) in [('foreignRate', '0.9'), ('dayRate', '57')]) {
      await tap(tester, find.byKey(Key(row)));
      await tester.enterText(find.byKey(const Key('rateField')), rate);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
    }
    await tap(tester, find.byKey(const Key('payInstallment')));
    final paid = (await entries(tester, c)).single;
    expect(paid.amount, Money(9000, 'EUR'));
    expect(paid.shownIn('EGP').amount, egp(513000));
  });

  testWidgets('the Inbox asks for the fee of a converted import', (
    tester,
  ) async {
    final c = await start(
      tester,
      seed: (c, visa) => c
          .read(entriesRepositoryProvider)
          .logPendingExpense(
            title: 'Taxi',
            accountId: visa,
            amount: usd(2000),
            categoryId: stableId('category/transport'),
            paidDate: CalendarDay(2026, 12, 12),
          ),
    );
    Navigator.of(tester.element(find.byType(Scaffold).first)).push(
      MaterialPageRoute<void>(builder: (_) => const InboxScreen()),
    );
    await settle(tester);
    await tester.enterText(find.byKey(const Key('foreignFee')), '29.64');
    await tap(tester, find.byKey(const Key('confirmPending')));
    expect(
      {for (final e in await entries(tester, c)) e.amount},
      {egp(98800), egp(2964)},
    );
  });

  testWidgets('a currency picked for Income is not kept for an Expense', (
    tester,
  ) async {
    await start(tester);
    await openAddExpense(tester);
    await pickAccount(tester, 'accountField', 'Visa');
    await pickCurrency(tester, 'USD');
    await tap(tester, find.text('Income'));
    await pickCurrency(tester, 'EUR');
    await tap(tester, find.text('Expense'));
    expect(find.byType(ForeignSpendCard), findsNothing);
  });

  testWidgets('back to the Account\'s own currency, nothing is converted', (
    tester,
  ) async {
    final c = await start(tester);
    await openAddExpense(tester);
    await tester.enterText(find.byKey(const Key('amount')), '20');
    await tester.enterText(find.byKey(const Key('title')), 'Taxi');
    await pickAccount(tester, 'accountField', 'Visa');
    await pickCurrency(tester, 'USD');
    await tester.enterText(find.byKey(const Key('foreignFee')), '5');
    await pickCurrency(tester, 'EGP');
    expect(find.byType(ForeignSpendCard), findsNothing);
    await tester.tap(find.text('Save'));
    await settle(tester);
    final saved = (await entries(tester, c)).single;
    expect(saved.amount, egp(2000));
    expect(saved.original, isNull);
  });

  testWidgets('Edit shows what was paid, and a new amount is converted at '
      'the kept rate', (tester) async {
    late String id;
    final c = await start(
      tester,
      seed: (c, visa) async => id = await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Taxi',
            accountId: visa,
            amount: usd(2000),
            categoryId: stableId('category/transport'),
            paidDate: CalendarDay(2026, 12, 12),
          ),
    );
    rates.rates['USD>EGP'] = '60';
    final item = (await entries(tester, c)).single;
    Navigator.of(tester.element(find.byType(Scaffold).first)).push(
      MaterialPageRoute<void>(builder: (_) => EditEntryScreen(entry: item)),
    );
    await settle(tester);
    expect(charged(tester), egp(98800));
    expect(find.byKey(const Key('foreignFee')), findsNothing);
    await tester.enterText(find.byKey(const Key('amount')), '10');
    await settle(tester);
    expect(charged(tester), egp(49400));
    await tester.tap(find.text('Save'));
    await settle(tester);
    final saved = (await entries(tester, c)).singleWhere((e) => e.id == id);
    expect(saved.amount, egp(49400));
    expect(saved.original, usd(1000));
  });

  for (final arabic in [false, true]) {
    testWidgets('an Installment and a plan fee paid from another currency\'s '
        'Account follow the same rule (${arabic ? 'Arabic' : 'English'})', (
      tester,
    ) async {
      late String planId, bank;
      final c = await start(
        tester,
        arabic: arabic,
        seed: (c, visa) async {
          bank = await c
              .read(accountsRepositoryProvider)
              .createBankAccount(name: 'USD Bank', currency: 'USD');
          final repo = c.read(installmentsRepositoryProvider);
          planId = await repo.addPlan(
            name: 'Laptop',
            principal: usd(120000),
            rateBp: 0,
            method: FinancingMethod.flat,
            months: 12,
            firstDue: CalendarDay(2026, 12, 1),
            accountId: bank,
          );
          await repo.addFee(
            planId: planId,
            kind: FeeKind.processing,
            label: 'processing',
            amount: usd(1000),
            timing: PaymentTiming.upfront,
          );
        },
      );
      Navigator.of(tester.element(find.byType(Scaffold).first)).push(
        MaterialPageRoute<void>(
          builder: (_) => InstallmentPlanScreen(planId: planId),
        ),
      );
      await settle(tester);

      Future<void> pay(String row, String field, String button) async {
        await tester.scrollUntilVisible(
          find.byKey(Key(row)),
          100,
          scrollable: find
              .descendant(
                of: find.byType(InstallmentPlanScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tap(tester, find.byKey(Key(row)));
        expect(find.byType(ForeignSpendCard), findsNothing);
        await pickAccount(tester, field, 'Visa');
        expect(find.byType(ForeignSpendCard), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.enterText(find.byKey(const Key('foreignFee')), '5');
        await settle(tester);
        await tap(tester, find.byKey(Key(button)));
        expect(tester.takeException(), isNull);
      }

      await pay('installment.0', 'payAccount', 'payInstallment');
      await pay('feeObligation.0', 'payFeeAccount', 'payFee');
      final saved = [
        for (final e in await entries(tester, c))
          if (e.legs.single.accountId != bank) e,
      ];
      expect(
        {for (final e in saved) (e.amount, e.original)},
        {
          (egp(494000), usd(10000)),
          (egp(49400), usd(1000)),
          (egp(500), null),
        },
      );
      expect(saved, hasLength(4)); // each with its own fee
    });
  }

  testWidgets('a new plan takes its rate and its fee on the day it started '
      '(#132)', (tester) async {
    rates.rates['EGP>USD'] = '0.02';
    final c = await start(
      tester,
      seed: (c, _) => c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'Dollars', currency: 'USD'),
    );
    Navigator.of(tester.element(find.byType(Scaffold).first)).push(
      MaterialPageRoute<void>(builder: (_) => const NewInstallmentScreen()),
    );
    await settle(tester);
    await tester.enterText(find.byKey(const Key('installmentName')), 'Phone');
    await tester.enterText(
      find.byKey(const Key('installmentPrincipal')),
      '50000',
    );
    await tester.enterText(find.byKey(const Key('installmentRate')), '0');
    await pickAccount(tester, 'chargedToField', 'Dollars');
    tester
        .widget<DayField>(find.byKey(const Key('installmentStart')))
        .onPicked(CalendarDay(2026, 12, 5));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('foreignFee')));
    await tester.enterText(find.byKey(const Key('foreignFee')), '5');
    await settle(tester);
    await tap(tester, find.byKey(const Key('saveInstallmentPlan')));

    expect(rates.calls, contains('EGP>USD@2026-12-05'));
    final plan = (await tester.runAsync(
      () => c.read(installmentsRepositoryProvider).watchPlans().first,
    ))!.single;
    expect(plan.principal, usd(100000));
    expect(plan.purchaseDate, CalendarDay(2026, 12, 5));
    expect(plan.exchangeRate!.effectiveDate, CalendarDay(2026, 12, 5));
    expect(plan.exchangeRate!.recordedDate, CalendarDay(2026, 12, 12));
    final fee = (await tester.runAsync(
      () => c.read(entriesRepositoryProvider).watchPending().first,
    ))!.single;
    expect((fee.amount, fee.paidDate), (usd(500), CalendarDay(2026, 12, 5)));
  });
}
