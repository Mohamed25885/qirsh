import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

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
            accountId: AccountsRepository.cashWalletId('EGP'),
            amount: Money(785000, 'EGP'),
            categoryId: food,
            paidDate: CalendarDay.of(DateTime.now()),
          );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.text('SPENT THIS MONTH'), findsOneWidget);
    expect(find.text('CASH WALLET'), findsNothing);
    // The hero: the code, then 7,850 on its own, then the cents.
    expect(find.textContaining('7,850', findRichText: true), findsWidgets);
    expect(find.byType(AccountChip), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.byKey(const Key('displayCurrency')), findsNothing);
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
      final day = CalendarDay.of(DateTime.now());
      final food = (await c.read(categoriesRepositoryProvider).watchAll().first)
          .first
          .id;
      await repo.logIncome(
        accountId: wallet,
        amount: Money(2500000, 'EGP'),
        paidDate: day,
      );
      await repo.logExpense(
        accountId: wallet,
        amount: Money(30000, 'EGP'),
        categoryId: food,
        paidDate: day,
      );
      await repo.logTransfer(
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
      final day = CalendarDay.of(DateTime.now());
      final food = (await c.read(categoriesRepositoryProvider).watchAll().first)
          .first
          .id;
      // So the Cash Wallet's balance is not also EGP 20.00.
      await repo.logIncome(
        accountId: wallet,
        amount: Money(100000, 'EGP'),
        paidDate: day,
      );
      await repo.logExpense(
        accountId: wallet,
        amount: Money(1000, 'EGP'),
        categoryId: food,
        paidDate: day,
      );
      await repo.logRefund(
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
}
