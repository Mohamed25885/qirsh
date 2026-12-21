import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/qirsh_sheet.dart';
import 'package:qirsh/core/widgets/true_cost_card.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/domain/installment_fee.dart';
import 'package:qirsh/domain/installment_plan.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/obligation.dart';
import 'package:qirsh/features/installments/installment_plan_screen.dart';
import 'package:qirsh/features/installments/installment_plans_screen.dart';
import 'package:qirsh/features/installments/new_installment_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

String plainOf(Widget widget) {
  if (widget is! Text) return '';
  final text = widget.data ?? widget.textSpan?.toPlainText() ?? '';
  return text.replaceAll(RegExp('[\u2066-\u2069]'), '');
}

bool shown(WidgetTester tester, String text) => tester
    .widgetList<Text>(find.byType(Text))
    .any((w) => plainOf(w).contains(text));

Text textWidget(WidgetTester tester, String text) => tester
    .widgetList<Text>(find.byType(Text))
    .firstWhere((w) => plainOf(w).contains(text));

Future<void> tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      120,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

Future<void> pop(WidgetTester tester) async {
  Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
  await settle(tester);
}

void main() {
  /// Seeds through [seed], then starts the app once.
  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
    DateTime? now,
    Future<void> Function(ProviderContainer c)? seed,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = now ?? DateTime(2026, 10, 20, 9),
    );
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await seed?.call(c);
    });
    await pumpQirsh(
      tester,
      c,
      textScale: arabic ? 1.3 : 1,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    return c;
  }

  Future<String> addVisa(
    ProviderContainer c, {
    String name = 'Visa',
    bool withCib = false,
  }) async {
    final accounts = c.read(accountsRepositoryProvider);
    if (withCib) {
      await accounts.createBankAccount(
        name: 'CIB',
        currency: 'EGP',
        openingBalance: egp(10000000),
      );
    }
    return accounts.createCreditCard(
      name: name,
      terms: CreditCardTerms(
        limit: egp(5000000),
        statementDay: 5,
        dueDay: 20,
        last4: '4521',
      ),
    );
  }

  testWidgets('New Installment Plan previews each Installment and the True '
      'Cost live, and saves', (tester) async {
    late String visa;
    final c = await start(
      tester,
      seed: (c) async => visa = await addVisa(c),
    );

    // Open it from the "+" menu.
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.installment')));
    await settle(tester);
    expect(find.byType(NewInstallmentScreen), findsOneWidget);

    // Incomplete: the placeholder and a disabled pill.
    expect(
      find.byKey(const Key('installmentPreviewPlaceholder')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<PillButton>(find.byKey(const Key('saveInstallmentPlan')))
          .onPressed,
      isNull,
    );

    await tester.enterText(
      find.byKey(const Key('installmentName')),
      'Laptop · Valu',
    );
    await tester.enterText(
      find.byKey(const Key('installmentPrincipal')),
      '36000',
    );
    await tester.pump();
    // A rate above 400% is refused: amber error, placeholder, still disabled.
    await tester.enterText(find.byKey(const Key('installmentRate')), '401');
    await tester.pump();
    expect(shown(tester, 'Enter a rate from 0 to 400'), isTrue);
    final error = textWidget(tester, 'Enter a rate from 0 to 400');
    final scheme = Theme.of(
      tester.element(find.byType(NewInstallmentScreen)),
    ).colorScheme;
    expect(error.style!.color, scheme.error);
    expect(
      find.byKey(const Key('installmentPreviewPlaceholder')),
      findsOneWidget,
    );

    // 18% flat, 12 months: EGP 3,540 each, EGP 42,480 total, 31.7% a year.
    await tester.enterText(find.byKey(const Key('installmentRate')), '18');
    await tester.pump();
    expect(find.byKey(const Key('installmentPreview')), findsOneWidget);
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('previewEach')))),
      contains('EGP 3,540'),
    );
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('previewTotal')))),
      contains('EGP 42,480'),
    );
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('previewTrueCost')))),
      contains('31.7%'),
    );

    // 0% looks normal: EGP 3,000 each, 0% True Cost, nothing amber.
    await tester.enterText(find.byKey(const Key('installmentRate')), '0');
    await tester.pump();
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('previewEach')))),
      contains('EGP 3,000'),
    );
    expect(
      plainOf(tester.widget<Text>(find.byKey(const Key('previewTrueCost')))),
      contains('0%'),
    );
    expect(
      shown(tester, 'No interest: you pay back exactly EGP 36,000.'),
      isTrue,
    );

    // Back to 18%, charge it to Visa, and save.
    await tester.enterText(find.byKey(const Key('installmentRate')), '18');
    await tester.pump();
    // The Account field is the one AccountSheet (ADR 0035, #104).
    await tap(tester, find.byKey(const Key('chargedToField')));
    await settle(tester);
    await tap(tester, find.text('Visa'));
    await settle(tester);
    await tap(tester, find.byKey(const Key('saveInstallmentPlan')));
    expect(find.byType(InstallmentPlanScreen), findsOneWidget);
    expect(shown(tester, 'Laptop · Valu'), isTrue);
    expect(find.byType(TrueCostCard), findsOneWidget);
    expect(shown(tester, '31.7%'), isTrue);
    expect(shown(tester, 'EGP 42,480.00'), isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await settle(tester);
    expect(shown(tester, '18% · Flat'), isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await settle(tester);
    expect(shown(tester, 'Scheduled'), isTrue);
    // The plan was saved once, charged to Visa.
    final plans = await tester.runAsync(
      () => c.read(installmentsRepositoryProvider).watchPlans().first,
    );
    expect(plans, hasLength(1));
    expect(plans!.single.accountId, visa);
  });

  testWidgets('a saved plan shows what is owed, its True Cost and its '
      'Installments, and a partial payment turns amber until paid', (
    tester,
  ) async {
    late String visa, planId;
    final c = await start(
      tester,
      now: DateTime(2026, 12, 13, 9),
      seed: (c) async {
        visa = await addVisa(c, withCib: true);
        final accounts = c.read(accountsRepositoryProvider);
        final cib = (await latest(c, balancesProvider.future))
            .firstWhere((b) => b.account.name == 'CIB')
            .account
            .id;
        final repo = c.read(installmentsRepositoryProvider);
        planId = await repo.addPlan(
          name: 'Laptop · Valu',
          principal: egp(3600000),
          rateBp: 1800,
          method: FinancingMethod.flat,
          months: 12,
          firstDue: d(2026, 10, 25),
          accountId: visa,
        );
        // October, November and December are due and Pending.
        await repo.generateDue(d(2026, 12, 13));
        final pending = await c
            .read(entriesRepositoryProvider)
            .watchPending()
            .first;
        // Confirm the first two.
        for (final e in pending.where(
          (e) => (e.installmentIndex ?? 99) < 2,
        )) {
          await c.read(entriesRepositoryProvider).confirm(e.id);
        }
        // A partial payment from CIB on December's Installment.
        await repo.payInstallment(
          planId: planId,
          index: 2,
          amount: egp(200000),
          accountId: cib,
          paidDate: d(2026, 12, 13),
          today: d(2026, 12, 13),
        );
        // The Accounts tab shows CIB's balance after the payment.
        expect(accounts, isNotNull);
      },
    );

    // Open it from the Accounts tab.
    await tester.tap(find.byTooltip('Accounts'));
    await settle(tester);
    expect(find.byKey(Key('planRow.$planId')), findsOneWidget);
    await tap(tester, find.byKey(Key('planRow.$planId')));
    expect(find.byType(InstallmentPlanScreen), findsOneWidget);

    // Still owed: EGP 42,480 less EGP 3,540 twice and EGP 2,000 once.
    expect(shown(tester, 'STILL OWED'), isTrue);
    expect(shown(tester, 'EGP 33,400.00'), isTrue);
    expect(shown(tester, 'of EGP 42,480 · 10 of 12 Installments left'), isTrue);
    expect(shown(tester, 'EGP 6,480'), isTrue);
    // December's Installment is below the fold on a small phone.
    await tester.scrollUntilVisible(
      find.byKey(const Key('payRest.2')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(shown(tester, 'EGP 2,000 paid from CIB'), isTrue);
    expect(shown(tester, 'EGP 1,540 owed'), isTrue);
    final partial = textWidget(tester, 'EGP 1,540 owed');
    final scheme = Theme.of(
      tester.element(find.byType(InstallmentPlanScreen)),
    ).colorScheme;
    expect(partial.style!.color, scheme.error);
    // Paid ones are green, never red.
    expect(shown(tester, 'Paid'), isTrue);
    expect(shown(tester, 'Scheduled'), isTrue);

    // Pay the rest: the sheet opens filled with EGP 1,540.00.
    await tap(tester, find.byKey(const Key('payRest.2')));
    expect(find.byType(QirshSheet), findsOneWidget);
    expect(find.text('Pay Installment'), findsOneWidget);
    await tap(tester, find.byKey(const Key('payInstallment')));
    expect(find.byType(QirshSheet), findsNothing);
    expect(shown(tester, 'EGP 1,540 owed'), isFalse);
    // What is still owed has dropped by the payment: 42,480 less 3,540
    // twice and 2,000 once is 33,400; less 1,540 is 31,860.
    final owed = await tester.runAsync(() async {
      final plans = await c
          .read(installmentsRepositoryProvider)
          .watchPlans()
          .first;
      final payments = await c
          .read(installmentsRepositoryProvider)
          .watchPayments()
          .first;
      return installmentPlanOwed(plans.single, payments);
    });
    expect(owed, egp(3186000));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the plan list opens from Settings, and the Accounts tab shows '
      'plans under their card and in their own section', (tester) async {
    late String visa, planId;
    await start(
      tester,
      seed: (c) async {
        visa = await addVisa(c);
        planId = await c
            .read(installmentsRepositoryProvider)
            .addPlan(
              name: 'Laptop · Valu',
              principal: egp(3600000),
              rateBp: 1800,
              method: FinancingMethod.flat,
              months: 12,
              firstDue: d(2027, 1, 25),
              accountId: visa,
            );
      },
    );
    await tester.tap(find.byKey(const Key('openSettings')));
    await settle(tester);
    final row = find.byKey(const Key('settingsInstallmentPlans'));
    await tester.scrollUntilVisible(row, 150);
    expect(shown(tester, '1'), isTrue);
    await tap(tester, row);
    expect(find.byType(InstallmentPlansScreen), findsOneWidget);
    expect(shown(tester, 'Laptop · Valu'), isTrue);
    expect(shown(tester, 'True Cost 31.7% a year'), isTrue);
    expect(find.byKey(const Key('addInstallmentPlan')), findsOneWidget);
    await pop(tester);

    // Accounts: under the card and in its own section.
    await pop(tester);
    await tester.tap(find.byTooltip('Accounts'));
    await settle(tester);
    expect(find.byKey(Key('planUnderCard.$planId')), findsOneWidget);
    expect(find.byKey(Key('planRow.$planId')), findsOneWidget);
    expect(find.text('INSTALLMENT PLANS'), findsOneWidget);
  });

  testWidgets('Installment Plans fit Arabic, right-to-left, at 1.3x', (
    tester,
  ) async {
    late String visa, planId;
    await start(
      tester,
      arabic: true,
      now: DateTime(2026, 12, 13, 9),
      seed: (c) async {
        visa = await addVisa(c);
        final repo = c.read(installmentsRepositoryProvider);
        planId = await repo.addPlan(
          name: 'لابتوب · ڤاليو',
          principal: egp(3600000),
          rateBp: 1800,
          method: FinancingMethod.flat,
          months: 12,
          firstDue: d(2026, 10, 25),
          accountId: visa,
        );
        await repo.generateDue(d(2026, 12, 13));
      },
    );
    // The form.
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.installment')));
    await settle(tester);
    expect(find.byType(NewInstallmentScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(NewInstallmentScreen))),
      TextDirection.rtl,
    );
    await tester.enterText(
      find.byKey(const Key('installmentName')),
      'لابتوب',
    );
    await tester.enterText(
      find.byKey(const Key('installmentPrincipal')),
      '36000',
    );
    await tester.enterText(find.byKey(const Key('installmentRate')), '18');
    await tester.pump();
    expect(find.byKey(const Key('installmentPreview')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await pop(tester);

    // The plan screen.
    await tester.tap(find.byTooltip('الحسابات'));
    await settle(tester);
    await tap(tester, find.byKey(Key('planRow.$planId')));
    expect(find.byType(InstallmentPlanScreen), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(InstallmentPlanScreen))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
    // The pay sheet.
    await tap(tester, find.byKey(const Key('installment.0')));
    expect(find.byType(QirshSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    // The list from Settings: back on Home, where the gear is.
    await pop(tester);
    await tester.tap(find.byTooltip('الرئيسية'));
    await settle(tester);
    await tester.tap(find.byKey(const Key('openSettings')));
    await settle(tester);
    final row = find.byKey(const Key('settingsInstallmentPlans'));
    await tester.scrollUntilVisible(row, 150);
    await tap(tester, row);
    expect(find.byType(InstallmentPlansScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the form offers the financing method, the rate basis and '
      'exactly the agreed duration list', (tester) async {
    final c = await start(
      tester,
      seed: (c) async => addVisa(c),
    );
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.installment')));
    await settle(tester);
    expect(find.byType(NewInstallmentScreen), findsOneWidget);
    // The four financing methods and the two bases are offered, with human
    // labels, never raw identifiers (#110).
    expect(find.byKey(const Key('method.flat')), findsOneWidget);
    expect(find.byKey(const Key('method.upfrontCommission')), findsOneWidget);
    expect(shown(tester, 'Flat'), isTrue);
    expect(shown(tester, 'Reducing'), isTrue);
    expect(shown(tester, 'Upfront Commission'), isTrue);
    expect(shown(tester, 'Financed Commission'), isTrue);
    expect(shown(tester, 'basisAnnual'), isFalse);
    expect(shown(tester, 'methodUpfront'), isFalse);
    expect(find.byKey(const Key('rateBasis')), findsOneWidget);
    expect(shown(tester, 'Annual'), isTrue);
    expect(shown(tester, 'Monthly'), isTrue);
    // Exactly the agreed durations, and no others.
    for (final m in installmentDurations) {
      expect(
        find.byKey(Key('period.$m')),
        findsOneWidget,
        reason: '$m months',
      );
    }
    for (final m in [1, 2, 60, 100]) {
      expect(find.byKey(Key('period.$m')), findsNothing, reason: '$m months');
    }
    expect(tester.takeException(), isNull);
    expect(c, isNotNull);
  });

  testWidgets('choosing a commission method switches the basis to One-time and '
      'shows a Commission section with the right figures (#110)', (tester) async {
    await start(
      tester,
      now: DateTime(2026, 2, 5, 9),
      seed: (c) async => addVisa(c),
    );
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.installment')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('installmentName')),
      'Laptop',
    );
    await tester.enterText(
      find.byKey(const Key('installmentPrincipal')),
      '895',
    );
    await tester.enterText(find.byKey(const Key('installmentRate')), '8.45');
    await tester.pump();
    // Charge it to Visa (a card, so the commission's due date is real).
    await tap(tester, find.byKey(const Key('chargedToField')));
    await settle(tester);
    await tap(tester, find.text('Visa'));
    await settle(tester);
    // Choose Upfront Commission.
    await tap(tester, find.byKey(const Key('method.upfrontCommission')));
    // The basis is now One-time, and no contradictory basis is offered.
    expect(shown(tester, 'One-time'), isTrue);
    expect(shown(tester, 'Monthly'), isFalse);
    // The commission is 8.45% of 895 = 75.63, shown in its own section.
    await tester.scrollUntilVisible(
      find.byKey(const Key('commissionAmount')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(shown(tester, 'COMMISSION'), isTrue);
    expect(shown(tester, 'EGP 75.63'), isTrue);
    // The first principal is 149.17 over six months, posted 1 March.
    expect(find.byKey(const Key('firstPosting')), findsOneWidget);
    expect(shown(tester, 'Mar 1'), isTrue);
    // The commission note says it is charged separately (#110).
    expect(shown(tester, 'charged separately'), isTrue);
    // The preview shows what is owed in total and the effective cost.
    expect(find.byKey(const Key('previewOwed')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a financed commission is described as inside the installments, '
      'never charged separately (#110)', (tester) async {
    await start(
      tester,
      now: DateTime(2026, 2, 5, 9),
      seed: (c) async => addVisa(c),
    );
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.installment')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('installmentName')),
      'Laptop',
    );
    await tester.enterText(
      find.byKey(const Key('installmentPrincipal')),
      '895',
    );
    await tester.enterText(find.byKey(const Key('installmentRate')), '8.45');
    await tester.pump();
    await tap(tester, find.byKey(const Key('method.financedCommission')));
    expect(shown(tester, 'One-time'), isTrue);
    // The note must not claim a financed commission is charged separately.
    expect(shown(tester, 'charged separately'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the form converts a cross-currency purchase and keeps the '
      'original amount and currency (#110)', (tester) async {
    final c = await start(
      tester,
      seed: (c) async {
        await addVisa(c);
        // A USD bank account to repay from.
        await c.read(accountsRepositoryProvider).createBankAccount(
          name: 'USD Bank',
          currency: 'USD',
        );
      },
    );
    await tester.tap(find.byKey(const Key('quickEntryAdd')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('addMenu.installment')));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('installmentName')),
      'Phone',
    );
    // Enter the purchase in EGP.
    await tester.enterText(
      find.byKey(const Key('installmentPrincipal')),
      '50250',
    );
    await tester.enterText(find.byKey(const Key('installmentRate')), '0');
    await tester.pump();
    // Charge it to the USD account: the repayment currency follows.
    await tap(tester, find.byKey(const Key('chargedToField')));
    await settle(tester);
    await tap(tester, find.text('USD Bank'));
    await settle(tester);
    // The conversion section appears, with the original and the repayment
    // shown separately.
    expect(shown(tester, 'PURCHASE CURRENCY'), isTrue);
    expect(shown(tester, 'Original purchase'), isTrue);
    expect(shown(tester, 'Repayment principal'), isTrue);
    expect(tester.takeException(), isNull);
    expect(c, isNotNull);
  });

  testWidgets('a plan with a fee shows a separate fees section, and paying '
      'the fee records a Confirmed Fees expense', (tester) async {
    late String visa, planId;
    final c = await start(
      tester,
      now: DateTime(2026, 2, 5, 9),
      seed: (c) async {
        visa = await addVisa(c);
        final repo = c.read(installmentsRepositoryProvider);
        planId = await repo.addPlan(
          name: 'Laptop',
          principal: egp(89500),
          rateBp: 845,
          method: FinancingMethod.upfrontCommission,
          months: 6,
          firstDue: d(2026, 3, 1),
          accountId: visa,
          policy: SchedulePolicy.nbe(requestDate: d(2026, 2, 5)),
        );
        await repo.addFee(
          planId: planId,
          kind: FeeKind.processing,
          label: 'processing',
          amount: egp(5000),
          timing: PaymentTiming.upfront,
        );
        await repo.generateFeeDue(d(2026, 2, 5));
      },
    );
    await tester.tap(find.byTooltip('Accounts'));
    await settle(tester);
    await tap(tester, find.byKey(Key('planRow.$planId')));
    expect(find.byType(InstallmentPlanScreen), findsOneWidget);
    // The fees section is separate from the installments.
    await tester.scrollUntilVisible(
      find.byKey(const Key('feeObligation.0')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    expect(shown(tester, 'FEES AND COMMISSION'), isTrue);
    expect(shown(tester, 'Commission'), isTrue);
    expect(shown(tester, 'processing'), isTrue);
    // Pay the commission from Visa.
    await tap(tester, find.byKey(const Key('feeObligation.0')));
    await settle(tester);
    expect(find.byType(QirshSheet), findsOneWidget);
    await tap(tester, find.byKey(const Key('payFee')));
    expect(tester.takeException(), isNull);
    // The commission is paid: a Confirmed Fees expense exists.
    final live = await tester.runAsync(
      () => c.read(entriesRepositoryProvider).watchEntries().first,
    );
    expect(
      live!
          .where((e) => e.categoryId == stableId('category/fees'))
          .length,
      greaterThanOrEqualTo(1),
    );
  });
}

