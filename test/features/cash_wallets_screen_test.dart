import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/confirm_sheet.dart';
import 'package:qirsh/core/widgets/currency_sheet.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/accounts/accounts_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

final _today = CalendarDay(2026, 12, 12);
Money _egp(int minor) => Money(minor, 'EGP');

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await settle(tester);
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      100,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await _tap(tester, finder);
}

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(
    find.byTooltip(
      tester.any(find.byTooltip('Accounts')) ? 'Accounts' : 'الحسابات',
    ),
  );
  await settle(tester);
}

void main() {
  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
    FakeRateSource? rates,
    Future<void> Function(ProviderContainer c)? seed,
  }) async {
    final c = makeContainer(
      clock: FakeClock()..now = DateTime(2026, 12, 12, 9),
      rates: rates,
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

  testWidgets('the Accounts tab tags the default wallet, and a wallet can be '
      'renamed', (tester) async {
    late String travel;
    final c = await start(
      tester,
      seed: (c) async {
        travel = await c
            .read(accountsRepositoryProvider)
            .createCashWallet(currency: 'EGP', title: 'Travel cash');
      },
    );
    await _openAccounts(tester);
    expect(find.text('Travel cash'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(find.textContaining('Each currency has one default wallet'), findsOneWidget);
    await _tap(tester, find.byKey(Key('accountRow.$travel')));
    expect(find.text('Edit Cash Wallet'), findsOneWidget);
    expect(find.text("Can't be changed"), findsOneWidget);
    await tester.enterText(find.byKey(const Key('walletTitle')), 'Trips');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('saveWallet')));
    expect(find.byType(AccountsScreen), findsOneWidget);
    expect(find.text('Trips'), findsOneWidget);
    final rows = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(
      rows.firstWhere((b) => b.account.id == travel).account.name,
      'Trips',
    );
  });

  testWidgets('a second wallet in a currency needs a title, and the first is '
      'locked as the default', (tester) async {
    final c = await start(tester);
    await _openAccounts(tester);
    final ctx = tester.element(find.byType(AccountsScreen));
    await _reveal(tester, find.text(ctx.tr('addAccount')));
    await _tap(tester, find.text(ctx.tr('cashWallet')));
    expect(find.text('New Cash Wallet'), findsOneWidget);
    expect(
      find.text('Give this wallet a title so you can tell them apart'),
      findsOneWidget,
    );
    expect(
      tester.widget<PillButton>(find.byKey(const Key('saveWallet'))).onPressed,
      isNull,
    );
    expect(find.textContaining('Cash stays the default'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('walletTitle')), 'Travel cash');
    await tester.pumpAndSettle();
    expect(
      find.text('Give this wallet a title so you can tell them apart'),
      findsNothing,
    );
    expect(
      tester.widget<PillButton>(find.byKey(const Key('saveWallet'))).onPressed,
      isNotNull,
    );
    await _tap(tester, find.byKey(const Key('saveWallet')));
    expect(find.byType(AccountsScreen), findsOneWidget);
    expect(find.text('Travel cash'), findsOneWidget);
    final rows = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    final egp = rows
        .where(
          (b) =>
              b.account.type == AccountType.cashWallet &&
              b.account.currency == 'EGP',
        )
        .toList();
    expect(egp, hasLength(2));
    expect(egp.singleWhere((b) => b.account.isDefault).account.name, isNull);
    expect(find.text('Default'), findsOneWidget);
  });

  testWidgets('the first wallet of a currency is its locked default', (
    tester,
  ) async {
    final c = await start(tester);
    await _openAccounts(tester);
    final ctx = tester.element(find.byType(AccountsScreen));
    await _reveal(tester, find.text(ctx.tr('addAccount')));
    await _tap(tester, find.text(ctx.tr('cashWallet')));
    await _tap(tester, find.byKey(const Key('walletCurrency')));
    await tester.enterText(
      find.descendant(
        of: find.byType(CurrencySheet),
        matching: find.byType(TextField),
      ),
      'USD',
    );
    await settle(tester);
    await _tap(tester, find.byKey(const Key('currency.USD')));
    expect(
      find.textContaining("It's your first USD wallet"),
      findsOneWidget,
    );
    final toggle = tester.widget<Switch>(find.byType(Switch));
    expect(toggle.value, isTrue);
    expect(toggle.onChanged, isNull);
    await _tap(tester, find.byKey(const Key('saveWallet')));
    final rows = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    final usd = rows.singleWhere(
      (b) =>
          b.account.type == AccountType.cashWallet &&
          b.account.currency == 'USD',
    );
    expect(usd.account.isDefault, isTrue);
    expect(usd.account.name, isNull);
  });

  testWidgets('editing a wallet can make it the default', (tester) async {
    late String travel;
    final c = await start(
      tester,
      seed: (c) async {
        travel = await c
            .read(accountsRepositoryProvider)
            .createCashWallet(currency: 'EGP', title: 'Travel cash');
      },
    );
    await _openAccounts(tester);
    await _tap(tester, find.byKey(Key('accountRow.$travel')));
    await _tap(tester, find.byKey(const Key('walletDefaultToggle')));
    await _tap(tester, find.byKey(const Key('saveWallet')));
    final rows = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(
      rows
          .where(
            (b) =>
                b.account.type == AccountType.cashWallet &&
                b.account.currency == 'EGP',
          )
          .singleWhere((b) => b.account.isDefault)
          .account
          .id,
      travel,
    );
    expect(find.text('Default'), findsOneWidget);
  });

  testWidgets('deleting an empty wallet asks with the amber ConfirmSheet', (
    tester,
  ) async {
    late String travel;
    final c = await start(
      tester,
      seed: (c) async {
        travel = await c
            .read(accountsRepositoryProvider)
            .createCashWallet(currency: 'EGP', title: 'Travel cash');
      },
    );
    await _openAccounts(tester);
    await _tap(tester, find.byKey(Key('accountRow.$travel')));
    await _tap(tester, find.byKey(const Key('deleteWallet')));
    expect(find.byType(ConfirmSheet), findsOneWidget);
    expect(find.text('Delete Travel cash?'), findsOneWidget);
    expect(
      find.text('This wallet is empty. Its Entries stay in your history.'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Delete'));
    expect(find.byType(AccountsScreen), findsOneWidget);
    expect(find.text('Travel cash'), findsNothing);
    final rows = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(rows.any((b) => b.account.id == travel), isFalse);
  });

  testWidgets('deleting a wallet with money moves it to another Account first', (
    tester,
  ) async {
    final stable = AccountsRepository.cashWalletId('EGP');
    late String travel;
    late String visa;
    final c = await start(
      tester,
      seed: (c) async {
        final accounts = c.read(accountsRepositoryProvider);
        travel = await accounts.createCashWallet(
          currency: 'EGP',
          title: 'Travel cash',
        );
        visa = await accounts.createCreditCard(
          name: 'Visa',
          terms: CreditCardTerms(
            limit: _egp(5000000),
            statementDay: 5,
            dueDay: 20,
          ),
        );
        await c
            .read(entriesRepositoryProvider)
            .logIncome(
              title: 'Cash',
              accountId: travel,
              amount: _egp(120000),
              paidDate: _today,
            );
      },
    );
    await _openAccounts(tester);
    await _tap(tester, find.byKey(Key('accountRow.$travel')));
    await _tap(tester, find.byKey(const Key('deleteWallet')));
    expect(find.text('Delete Travel cash?'), findsOneWidget);
    expect(find.text('In this wallet'), findsOneWidget);
    expect(find.byKey(Key('walletDest.$visa')), findsNothing);
    expect(find.byKey(Key('walletDest.$stable')), findsOneWidget);
    await _tap(tester, find.byKey(const Key('moveAndDelete')));
    expect(find.byType(AccountsScreen), findsOneWidget);
    expect(find.text('Travel cash'), findsNothing);
    final rows = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(
      rows.firstWhere((b) => b.account.id == stable).balance,
      _egp(120000),
    );
    expect(rows.any((b) => b.account.id == travel), isFalse);
    final entries = (await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    ))!;
    expect(entries.where((e) => e.type == EntryType.transfer), hasLength(1));
  });

  testWidgets('carrying to another currency shows the Day\'s Rate, arrival '
      'and optional fee', (tester) async {
    final stable = AccountsRepository.cashWalletId('EGP');
    final rates = FakeRateSource()..rates['USD>EGP'] = '49.30';
    final c = await start(
      tester,
      rates: rates,
      seed: (c) async {
        await c
            .read(accountsRepositoryProvider)
            .createCashWallet(currency: 'USD');
        await c
            .read(entriesRepositoryProvider)
            .logIncome(
              title: 'Cash',
              accountId: stable,
              amount: _egp(120000),
              paidDate: _today,
            );
      },
    );
    await _openAccounts(tester);
    await _tap(tester, find.byKey(Key('accountRow.$stable')));
    await _tap(tester, find.byKey(const Key('deleteWallet')));
    expect(find.text('Delete Cash?'), findsOneWidget);
    expect(
      find.textContaining('1 USD = EGP 49.30', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('USD 24.34', findRichText: true),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('walletFee')), '15');
    await settle(tester);
    expect(
      find.textContaining('USD 24.04', findRichText: true),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(const Key('moveAndDelete')));
    expect(find.byType(AccountsScreen), findsOneWidget);
    final rows = (await tester.runAsync(
      () => latest(c, balancesProvider.future),
    ))!;
    expect(rows.any((b) => b.account.id == stable), isFalse);
    final usd = rows.singleWhere(
      (b) =>
          b.account.type == AccountType.cashWallet &&
          b.account.currency == 'USD',
    );
    expect(usd.balance, Money(2404, 'USD'));
    final entries = (await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    ))!;
    expect(entries.where((e) => e.type == EntryType.exchange), hasLength(1));
  });

  testWidgets('no eligible Account blocks Delete with the InfoBanner', (
    tester,
  ) async {
    final stable = AccountsRepository.cashWalletId('EGP');
    await start(
      tester,
      seed: (c) async {
        final accounts = c.read(accountsRepositoryProvider);
        await accounts.createCreditCard(
          name: 'Visa',
          terms: CreditCardTerms(
            limit: _egp(5000000),
            statementDay: 5,
            dueDay: 20,
          ),
        );
        await c
            .read(entriesRepositoryProvider)
            .logIncome(
              title: 'Cash',
              accountId: stable,
              amount: _egp(120000),
              paidDate: _today,
            );
      },
    );
    await _openAccounts(tester);
    await _tap(tester, find.byKey(Key('accountRow.$stable')));
    await _tap(tester, find.byKey(const Key('deleteWallet')));
    expect(
      find.text(
        'Add a Bank Account or another Cash Wallet to move the money to.',
      ),
      findsOneWidget,
    );
    expect(find.text("Credit Cards can't take the money."), findsOneWidget);
    expect(find.text('Add an Account'), findsOneWidget);
    expect(
      tester
          .widget<PillButton>(find.byKey(const Key('moveAndDelete')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('the wallet sheets fit Arabic, right-to-left, at 1.3x', (
    tester,
  ) async {
    late String travel;
    await start(
      tester,
      arabic: true,
      seed: (c) async {
        travel = await c
            .read(accountsRepositoryProvider)
            .createCashWallet(currency: 'EGP', title: 'نقد السفر');
      },
    );
    await _openAccounts(tester);
    expect(tester.takeException(), isNull);
    final ctx = tester.element(find.byType(AccountsScreen));
    await _reveal(tester, find.text(ctx.tr('addAccount')));
    await _tap(tester, find.text(ctx.tr('cashWallet')));
    expect(find.text(ctx.tr('newCashWallet')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    // Back on the chooser; go back to the Accounts tab.
    await tester.tap(find.byType(CloseButton));
    await settle(tester);
    await _tap(tester, find.byKey(Key('accountRow.$travel')));
    expect(tester.takeException(), isNull);
    await _tap(tester, find.byKey(const Key('deleteWallet')));
    expect(find.byType(ConfirmSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
