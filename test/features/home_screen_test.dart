import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/qirsh_mark.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The plain text of the hero figure.
String heroText(WidgetTester tester) => tester
    .widget<RichText>(
      find.descendant(
        of: find.byKey(const Key('hero')),
        matching: find.byType(RichText),
      ),
    )
    .text
    .toPlainText()
    .replaceAll(RegExp('[\u2066-\u2069]'), '');

void main() {
  testWidgets('the hero is this month\'s spending; the wallet is a Cash chip', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final food = (await c.read(categoriesRepositoryProvider).watchAll().first)
          .first
          .id;
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Test',
            accountId: AccountsRepository.cashWalletId('EGP'),
            amount: Money(785000, 'EGP'),
            categoryId: food,
            paidDate: CalendarDay.of(FakeClock().now),
          );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.text('SPENT THIS MONTH'), findsOneWidget);
    expect(find.text('CASH WALLET'), findsNothing);
    // The hero itself, not the Cash chip, shows the figure.
    expect(heroText(tester), 'EGP 7,850.00');
    expect(find.byType(AccountChip), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.byKey(const Key('displayCurrency')), findsNothing);
  });

  testWidgets('the chip reads "Cash · EGP 555.00" and the hero skips Pending', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final wallet = AccountsRepository.cashWalletId('EGP');
      final repo = c.read(entriesRepositoryProvider);
      final day = CalendarDay.of(FakeClock().now);
      final food = (await c.read(categoriesRepositoryProvider).watchAll().first)
          .first
          .id;
      await repo.logIncome(
        title: 'Test',
        accountId: wallet,
        amount: Money(60000, 'EGP'),
        paidDate: day,
      );
      await repo.logExpense(
        title: 'Test',
        accountId: wallet,
        amount: Money(4500, 'EGP'),
        categoryId: food,
        paidDate: day,
      );
      await repo.logPendingExpense(
        title: 'Test',
        accountId: wallet,
        amount: Money(99900, 'EGP'),
        categoryId: food,
        paidDate: day,
      );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(heroText(tester), 'EGP 45.00');
    final chip = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(AccountChip),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.textSpan?.toPlainText() ?? t.data)
        .join()
        .replaceAll(RegExp('[\u2066-\u2069]'), '');
    expect(chip, 'Cash · EGP 555.00');
  });

  testWidgets('a foreign Entry with no rate is noted under the hero', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await c
          .read(entriesRepositoryProvider)
          .logExpense(
            title: 'Test',
            accountId:
                (await c.read(accountsRepositoryProvider).cashWallet('USD')).id,
            amount: Money(1000, 'USD'),
            categoryId:
                (await c.read(categoriesRepositoryProvider).watchAll().first)
                    .first
                    .id,
            paidDate: CalendarDay.of(FakeClock().now),
            dayRate: DayRate(Rate.tryParse('0.9')!, 'EGP', RateKind.manual),
          );
      await c
          .read(databaseProvider)
          .customStatement("UPDATE entries SET day_rate_to = 'EUR'");
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    final note = find.text('Entries not counted, no rate yet: 1');
    expect(note, findsOneWidget);
    // Above the THIS MONTH rows, so under the hero.
    expect(
      tester.getTopLeft(note).dy,
      lessThan(tester.getTopLeft(find.text('THIS MONTH')).dy),
    );
  });

  testWidgets('with several Accounts, each chip is labelled by its currency', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await c.read(accountsRepositoryProvider).ensureCashWallet('USD');
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.byType(AccountChip), findsNWidgets(2));
    // "Cash · EGP 0.00": the balance names the currency, so it isn't repeated.
    expect(find.text('Cash'), findsNWidgets(2));
    expect(find.text('Cash Wallet · EGP'), findsNothing);
  });

  testWidgets('Home shows money in, money out and External inflows apart', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final wallet = AccountsRepository.cashWalletId('EGP');
      final repo = c.read(entriesRepositoryProvider);
      final day = CalendarDay.of(FakeClock().now);
      final food = (await c.read(categoriesRepositoryProvider).watchAll().first)
          .first
          .id;
      await repo.logIncome(
        title: 'Test',
        accountId: wallet,
        amount: Money(2500000, 'EGP'),
        paidDate: day,
      );
      await repo.logExpense(
        title: 'Test',
        accountId: wallet,
        amount: Money(30000, 'EGP'),
        categoryId: food,
        paidDate: day,
      );
      await repo.logTransfer(
        title: 'Test',
        fromAccountId: null,
        toAccountId: wallet,
        amount: Money(70000, 'EGP'),
        paidDate: day,
      );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.text('THIS MONTH'), findsOneWidget);
    for (final label in ['Money in', 'Money out', 'From External']) {
      expect(find.text(label), findsOneWidget);
    }
    // Each figure on its own line: money in is green and has a plus.
    expect(
      find.textContaining('+EGP 25,000', findRichText: true),
      findsOneWidget,
    );
    // In the hero and in Money out.
    expect(
      find.textContaining('EGP 300', findRichText: true),
      findsNWidgets(2),
    );
    expect(find.textContaining('EGP 700', findRichText: true), findsOneWidget);
  });

  testWidgets('Refunds above spending show money out as money back, in words', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final wallet = AccountsRepository.cashWalletId('EGP');
      final repo = c.read(entriesRepositoryProvider);
      final day = CalendarDay.of(FakeClock().now);
      final food = (await c.read(categoriesRepositoryProvider).watchAll().first)
          .first
          .id;
      // So the Cash Wallet's balance is not also EGP 20.00.
      await repo.logIncome(
        title: 'Test',
        accountId: wallet,
        amount: Money(100000, 'EGP'),
        paidDate: day,
      );
      await repo.logExpense(
        title: 'Test',
        accountId: wallet,
        amount: Money(1000, 'EGP'),
        categoryId: food,
        paidDate: day,
      );
      await repo.logRefund(
        title: 'Test',
        accountId: wallet,
        amount: Money(3000, 'EGP'),
        paidDate: day,
        categoryId: food,
      );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(
      find.textContaining('EGP 20.00', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('back'), findsOneWidget);
    // Refunds above spending leave the hero at zero, never negative.
    expect(heroText(tester), 'EGP 0.00');
    expect(find.textContaining('below zero', findRichText: true), findsNothing);
  });

  testWidgets('the last row scrolls fully clear of the fade above the bar', (
    tester,
  ) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      await c.read(accountsRepositoryProvider).ensureCashWallet('USD');
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    final list = find.byType(Scrollable).first;
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    final last = tester.getRect(find.text('From External'));
    final view = tester.getRect(list);
    expect(find.byType(BottomFade), findsOneWidget);
    expect(last.bottom, lessThanOrEqualTo(view.bottom - kBottomFade));
  });

  for (final language in ['en', 'ar']) {
    testWidgets('Home shows the 26 logo next to the title ($language, 1.3x)', (
      tester,
    ) async {
      final c = makeContainer();
      await tester.runAsync(
        () => c
            .read(settingsRepositoryProvider)
            .completeOnboarding(defaultCurrency: 'EGP'),
      );
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {'locale': language},
      );
      final logo = find.byKey(const Key('homeLogo'));
      expect(tester.getSize(logo), const Size(26, 26));
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(QirshMark),
        ),
        findsOneWidget,
      );
    });
  }
}
