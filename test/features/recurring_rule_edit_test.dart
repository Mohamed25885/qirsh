import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/dialogs.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/recurring/recurring_rule_form.dart';

import '../helpers.dart';
import '../widget_helpers.dart';
import 'manage_screens_test.dart' show drain;

void main() {
  late ProviderContainer c;

  /// A monthly "Rent" rule of EGP 5,000 (or a daily one from 10 December,
  /// with its three Pending Entries), then the Recurring Rules list.
  Future<void> start(
    WidgetTester tester, {
    bool arabic = false,
    bool daily = false,
  }) async {
    c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
      final bills = (await latest(
        c,
        categoriesProvider.future,
      )).firstWhere((x) => x.builtIn == 'bills_utilities').id;
      await c
          .read(recurringRepositoryProvider)
          .add(
            RecurringRule.draft(
              kind: EntryType.expense,
              name: 'Rent',
              accountId: AccountsRepository.cashWalletId('EGP'),
              amount: Money(500000, 'EGP'),
              categoryId: bills,
              recurrence: Recurrence(
                daily ? RecurrenceUnit.days : RecurrenceUnit.months,
              ),
              start: CalendarDay(2026, 12, daily ? 10 : 1),
            ),
          );
      // The fake clock's today.
      await c
          .read(recurringRepositoryProvider)
          .generateDue(CalendarDay(2026, 12, 12));
    });
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    await tester.tap(find.byKey(const Key('openSettings')));
    await drain(tester);
    final rules = find.byKey(const Key('settingsRecurring'));
    await tester.scrollUntilVisible(rules, 150);
    await tester.ensureVisible(rules);
    await tester.pumpAndSettle();
    await tester.tap(rules);
    await drain(tester);
  }

  Future<List<RecurringRule>> saved(WidgetTester tester) => tester
      .runAsync(() => latest(c, recurringRulesProvider.future))
      .then((v) => v!);

  String fieldText(WidgetTester tester, String key) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(EditableText),
        ),
      )
      .controller
      .text;

  for (final arabic in [false, true]) {
    final lang = arabic ? 'Arabic' : 'English';

    testWidgets('$lang: a rule opens prefilled from the list, and an edit is '
        'saved to it', (tester) async {
      await start(tester, arabic: arabic);
      await tester.tap(find.textContaining('Rent'));
      await drain(tester);
      expect(find.byType(RecurringRuleForm), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(RecurringRuleForm))),
        arabic ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(fieldText(tester, 'ruleName'), 'Rent');
      expect(fieldText(tester, 'amount'), '5,000.00');
      expect(fieldText(tester, 'every'), '1');
      // Nothing is focused: the keyboard stays down until a field is tapped.
      expect(
        FocusManager.instance.primaryFocus?.context?.widget,
        isNot(isA<EditableText>()),
      );

      await tester.enterText(find.byKey(const Key('ruleName')), 'Flat');
      await tester.enterText(find.byKey(const Key('amount')), '6000');
      await tester.scrollUntilVisible(
        find.byKey(const Key('unit.weeks')),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('unit.weeks')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('saveRule')));
      await drain(tester);
      expect(find.byType(RecurringRuleForm), findsNothing);
      final rule = (await saved(tester)).single;
      expect(rule.name, 'Flat');
      expect(rule.amount, Money(600000, 'EGP'));
      expect(rule.recurrence.unit, RecurrenceUnit.weeks);
    });

    testWidgets('$lang: the bin on the edit form asks, then deletes the '
        'rule', (tester) async {
      await start(tester, arabic: arabic);
      await tester.tap(find.textContaining('Rent'));
      await drain(tester);
      await tester.tap(find.byIcon(Icons.delete_outline));
      await drain(tester);
      expect(find.byType(QirshDialog), findsOneWidget);
      await tester.tap(find.byType(DialogAction).last);
      await drain(tester);
      expect(find.byType(RecurringRuleForm), findsNothing);
      expect(await saved(tester), isEmpty);
    });

    testWidgets('$lang: an edit that discards Pending Entries says so', (
      tester,
    ) async {
      await start(tester, arabic: arabic, daily: true);
      await tester.tap(find.textContaining('Rent'));
      await drain(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('unit.weeks')),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('unit.weeks')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('saveRule')));
      await drain(tester);
      // 10 December keeps this week's place; the 11th and 12th go.
      expect(find.byType(SnackBar), findsOneWidget);
      if (!arabic) {
        expect(
          find.text('2 Pending Entries discarded · in Recently deleted'),
          findsOneWidget,
        );
      }
    });
  }
}
