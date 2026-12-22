import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/core/widgets/dialogs.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/core/widgets/rows.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/accounts/account_form_screen.dart';
import 'package:qirsh/features/accounts/accounts_screen.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/home/home_screen.dart';
import 'package:qirsh/features/recurring/upcoming_section.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<ProviderContainer> _onboarded(WidgetTester tester) async {
  final c = makeContainer();
  await tester.runAsync(
    () => c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP'),
  );
  return c;
}

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(
    find.byTooltip(
      tester.any(find.byTooltip('Accounts')) ? 'Accounts' : 'الحسابات',
    ),
  );
  await settle(tester);
}

/// Opens the form for [type] ("Bank Account", "Credit Card") through the
/// chooser on the Accounts tab.
Future<void> _openForm(
  WidgetTester tester,
  String type, {
  String add = 'Add Account',
}) async {
  await _reveal(tester, find.text(add));
  await tester.tap(find.text(add));
  await settle(tester);
  await tester.ensureVisible(find.text(type));
  await tester.tap(find.text(type));
  await settle(tester);
}

/// Scrolls [finder] to the middle of its list, whether it was built yet or not.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await settle(tester);
}

/// Opens the Account field's sheet on a form and picks [name].
Future<void> _pickAccount(WidgetTester tester, String name) async {
  final field = find.descendant(
    of: find.byKey(const Key('accountField')),
    matching: find.byType(InkWell),
  );
  await _reveal(tester, field);
  await tester.tap(field);
  await settle(tester);
  await tester.tap(
    find.descendant(
      of: find.byType(AccountSheet),
      matching: find.text(name),
    ),
  );
  await settle(tester);
}

void main() {
  testWidgets('adds a Bank Account, then a Debit Card, from the Accounts tab', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openAccounts(tester);

    await _openForm(tester, 'Bank Account');
    await tester.enterText(find.byType(TextFormField).at(0), 'CIB');
    await tester.enterText(find.byType(TextFormField).at(1), '5000');
    await tester.tap(find.text('Add Bank Account'));
    await settle(tester);

    expect(find.byType(AccountsScreen), findsOneWidget);
    expect(find.text('CIB'), findsOneWidget);
    expect(find.textContaining('5,000', findRichText: true), findsOneWidget);

    // The page is still at its end, where Add Account is.
    await _reveal(tester, find.text('CIB'));
    await tester.tap(find.text('CIB'));
    await settle(tester);
    await tester.ensureVisible(find.text('Add Debit Card'));
    await tester.tap(find.text('Add Debit Card'));
    await settle(tester);
    final dialogFields = find.descendant(
      of: find.byType(QirshDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogFields.at(0), 'Visa');
    await tester.enterText(dialogFields.at(1), '12');
    final save = find.descendant(
      of: find.byType(QirshDialog),
      matching: find.text('Save'),
    );
    await tester.tap(save);
    await settle(tester);
    expect(find.text('Enter exactly 4 digits'), findsOneWidget);
    await tester.enterText(dialogFields.at(1), '4242');
    await tester.tap(save);
    await settle(tester);
    expect(find.textContaining('4242'), findsOneWidget);
  });

  testWidgets('a Debit Card asks first, and its Delete comes last', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await tester.runAsync(() async {
      final bank = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'CIB', currency: 'EGP');
      await c
          .read(accountsRepositoryProvider)
          .addDebitCard(bank, name: 'Visa', last4: '4242');
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openAccounts(tester);
    await tester.tap(find.text('CIB'));
    await settle(tester);
    await tester.ensureVisible(find.text('Visa'));
    await tester.tap(find.text('Visa'));
    await settle(tester);
    // Cancel, Save, then the amber Delete, apart from the rest.
    final dialog = find.byType(QirshDialog);
    double x(String label) => tester
        .getCenter(find.descendant(of: dialog, matching: find.text(label)))
        .dx;
    expect(x('Cancel') < x('Save'), isTrue);
    expect(x('Save') < x('Delete'), isTrue);
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Delete')),
    );
    await settle(tester);
    expect(find.text('Delete \u2068Visa\u2069?'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await settle(tester);
    expect(
      await tester.runAsync(
        () => c.read(accountsRepositoryProvider).watchDebitCards().first,
      ),
      hasLength(1),
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Delete')),
    );
    await settle(tester);
    await tester.tap(find.text('Delete').last);
    await settle(tester);
    expect(
      await tester.runAsync(
        () => c.read(accountsRepositoryProvider).watchDebitCards().first,
      ),
      isEmpty,
    );
  });

  testWidgets('a Credit Card is created, and deleting it removes it', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openAccounts(tester);

    await _openForm(tester, 'Credit Card');
    // Left empty, it can't be saved.
    await tester.tap(find.text('Add Credit Card'));
    await settle(tester);
    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.text('Enter a day from 1 to 31'), findsNWidgets(2));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Platinum');
    await tester.enterText(fields.at(2), '50000');
    await pickDay(tester, 0, '25th');
    await pickDay(tester, 1, '12th');
    await tester.tap(find.text('Add Credit Card'));
    await settle(tester);
    expect(find.text('Platinum'), findsOneWidget);
    expect(find.textContaining('Statement Day 25'), findsOneWidget);

    await _reveal(tester, find.text('Platinum'));
    await tester.tap(find.text('Platinum'));
    await settle(tester);
    await tester.ensureVisible(find.text('Delete Account'));
    await tester.tap(find.text('Delete Account'));
    await settle(tester);
    expect(find.textContaining('Delete \u2068Platinum'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(find.text('Platinum'), findsNothing);
  });

  testWidgets('a Bank Account can start below zero, typed without a minus', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openAccounts(tester);
    Future<void> add(String name, String amount, {bool below = false}) async {
      await _openForm(tester, 'Bank Account');
      await tester.enterText(find.byType(TextFormField).at(0), name);
      await tester.enterText(find.byType(TextFormField).at(1), amount);
      if (below) {
        await tester.ensureVisible(find.byType(ToggleRow));
        await tester.tap(find.byType(ToggleRow));
      }
      await tester.tap(find.text('Add Bank Account'));
      await settle(tester);
    }

    await add('Overdrawn', '250', below: true);
    // The switch with an empty amount still means 0.
    await add('Empty', '', below: true);
    Future<Money> balance(String name) async =>
        (await tester.runAsync(() => latest(c, balancesProvider.future)))!
            .firstWhere((b) => b.account.name == name)
            .balance;
    expect(await balance('Overdrawn'), Money(-25000, 'EGP'));
    expect(await balance('Empty'), Money(0, 'EGP'));
    expect(find.textContaining('below zero', findRichText: true), findsWidgets);

    // Editing shows it again: the amount without a sign, the switch on.
    await _reveal(tester, find.text('Overdrawn'));
    await tester.tap(find.text('Overdrawn'));
    await settle(tester);
    expect(find.text('250.00'), findsOneWidget);
    expect(tester.widget<ToggleRow>(find.byType(ToggleRow)).value, isTrue);
  });

  testWidgets('deleting an Account says how many Entries stay, in the plural', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await tester.runAsync(() async {
      final id = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(
            name: 'CIB',
            currency: 'EGP',
            openingBalance: Money(10000, 'EGP'),
          );
      final food = (await latest(c, categoriesProvider.future)).first.id;
      for (final minor in [4000, 6000]) {
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Lunch',
              accountId: id,
              amount: Money(minor, 'EGP'),
              categoryId: food,
              paidDate: CalendarDay(2026, 12, 12),
            );
      }
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openAccounts(tester);
    await tester.tap(find.text('CIB'));
    await settle(tester);
    await tester.ensureVisible(find.text('Delete Account'));
    await tester.tap(find.text('Delete Account'));
    await settle(tester);
    expect(
      find.text(
        'Its 2 Entries stay in your history and keep their Account name. '
        "This can't be undone.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('the Settle dialog has the amber icon and says Entries stay', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await tester.runAsync(
      () => c
          .read(accountsRepositoryProvider)
          .createBankAccount(
            name: 'CIB',
            currency: 'EGP',
            openingBalance: Money(1000, 'EGP'),
          ),
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openAccounts(tester);
    await tester.tap(find.text('CIB'));
    await settle(tester);
    await tester.ensureVisible(find.text('Delete Account'));
    await tester.tap(find.text('Delete Account'));
    await settle(tester);
    expect(
      find.textContaining('Its Entries stay in your history.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  testWidgets('an Account with a balance cannot be deleted, and says why', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await tester.runAsync(
      () => c
          .read(accountsRepositoryProvider)
          .createBankAccount(
            name: 'CIB',
            currency: 'EGP',
            openingBalance: Money(1000, 'EGP'),
          ),
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openAccounts(tester);
    await tester.tap(find.text('CIB'));
    await settle(tester);
    await tester.ensureVisible(find.text('Delete Account'));
    await tester.tap(find.text('Delete Account'));
    await settle(tester);
    expect(find.textContaining('first'), findsOneWidget);
    expect(find.textContaining('still holds'), findsOneWidget);
    expect(find.textContaining('Delete \u2068CIB'), findsNothing);
    // The way out is there, and no Delete.
    expect(find.text('Move money'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.byType(AccountFormScreen), findsOneWidget);
    Navigator.of(tester.element(find.byType(AccountFormScreen))).pop();
    await settle(tester);
    expect(find.text('CIB'), findsOneWidget);

    // Move money opens a Transfer from that Account.
    await tester.tap(find.text('CIB'));
    await settle(tester);
    await tester.ensureVisible(find.text('Delete Account'));
    await tester.tap(find.text('Delete Account'));
    await settle(tester);
    await tester.tap(find.text('Move money'));
    await settle(tester);
    expect(find.text('Add Transfer'), findsWidgets);
    // From is already CIB (the Cash Wallet would be the default).
    expect(
      find.descendant(
        of: find.byKey(const Key('fromAccountField')),
        matching: find.text('CIB'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Home shows every Account balance, warns below zero, and an '
      'Expense paid with a Credit Card raises what it owes', (tester) async {
    final c = await _onboarded(tester);
    late String card;
    await tester.runAsync(() async {
      final accounts = c.read(accountsRepositoryProvider);
      await accounts.createBankAccount(
        name: 'CIB',
        currency: 'EGP',
        openingBalance: Money(1000, 'EGP'),
      );
      card = await accounts.createCreditCard(
        name: 'Platinum',
        terms: CreditCardTerms(
          limit: Money(5000000, 'EGP'),
          statementDay: 25,
          dueDay: 12,
        ),
      );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    expect(find.byType(AccountChip), findsNWidgets(3));
    expect(find.text('CIB'), findsOneWidget);
    expect(find.text('Platinum'), findsOneWidget);

    await openAddExpense(tester);
    await _pickAccount(tester, 'Platinum');
    await tester.enterText(find.byKey(const Key('amount')), '30');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    // Exactly one "owed" on the card's chip and one in its Due Day row under
    // Upcoming, which sits past the list's built range until it is scrolled to.
    await tester.scrollUntilVisible(
      find.byType(UpcomingSection),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    for (final type in [AccountChip, UpcomingSection]) {
      expect(
        find.descendant(
          of: find.byType(type, skipOffstage: false),
          matching: find.textContaining(
            'owed',
            findRichText: true,
            skipOffstage: false,
          ),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
    }
    expect(
      (await tester.runAsync(() => latest(c, balancesProvider.future)))!
          .firstWhere((b) => b.account.id == card)
          .balance,
      Money(-3000, 'EGP'),
    );
  });

  testWidgets('a negative balance shows a warning on the Accounts tab', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await tester.runAsync(
      () => c
          .read(accountsRepositoryProvider)
          .createBankAccount(
            name: 'CIB',
            currency: 'EGP',
            openingBalance: Money(1000, 'EGP'),
          ),
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openAddExpense(tester);
    await _pickAccount(tester, 'CIB');
    await tester.enterText(find.byKey(const Key('amount')), '50');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    await _openAccounts(tester);
    expect(find.text('Balance is below zero'), findsOneWidget);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('Accounts screens in Arabic are right-to-left without '
        'overflow (text scale $scale)', (tester) async {
      final c = await _onboarded(tester);
      await tester.runAsync(() async {
        final accounts = c.read(accountsRepositoryProvider);
        final bank = await accounts.createBankAccount(
          name: 'البنك الأهلي المصري',
          currency: 'EGP',
        );
        await accounts.addDebitCard(bank, name: 'فيزا', last4: '4242');
        await accounts.createCreditCard(
          name: 'بطاقة بلاتينيوم',
          terms: CreditCardTerms(
            limit: Money(500000000, 'EGP'),
            statementDay: 25,
            dueDay: 12,
          ),
        );
        await accounts.createBankAccount(
          name: 'Dollar',
          currency: 'USD',
          openingBalance: Money(123456789, 'USD'),
        );
      });
      await pumpQirsh(
        tester,
        c,
        textScale: scale,
        phoneStorage: {'locale': 'ar', 'arabicIndicDigits': scale == 1.3},
      );
      expectRtl(tester, HomeScreen);
      await _openAccounts(tester);
      expectRtl(tester, AccountsScreen);

      for (final label in ['حساب بنكي', 'بطاقة ائتمان']) {
        await _openForm(tester, label, add: 'إضافة حساب');
        expectRtl(tester, AccountFormScreen);
        Navigator.of(tester.element(find.byType(AccountFormScreen))).pop();
        await settle(tester);
      }
      await _reveal(tester, find.text('بطاقة بلاتينيوم'));
      await tester.tap(find.text('بطاقة بلاتينيوم'));
      await settle(tester);
      expectRtl(tester, AccountFormScreen);
      Navigator.of(tester.element(find.byType(AccountFormScreen))).pop();
      await settle(tester);

      await _reveal(tester, find.text('البنك الأهلي المصري'));
      await tester.tap(find.text('البنك الأهلي المصري'));
      await settle(tester);
      await tester.ensureVisible(find.text('إضافة بطاقة خصم'));
      await tester.tap(find.text('إضافة بطاقة خصم'));
      await settle(tester);
      expect(find.byType(QirshDialog), findsOneWidget);
    });
  }
}
