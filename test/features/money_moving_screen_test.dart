import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');

void main() {
  final wallet = AccountsRepository.cashWalletId('EGP');

  /// Onboards in EGP with a Bank Account and a Credit Card, and returns their
  /// ids and an Expense's.
  Future<({String bank, String card, String expense})> setUpAccounts(
    ProviderContainer c,
    WidgetTester tester, {
    String bankName = 'CIB',
    String cardName = 'Visa',
  }) => tester
      .runAsync(() async {
        await c
            .read(settingsRepositoryProvider)
            .completeOnboarding(defaultCurrency: 'EGP');
        final accounts = c.read(accountsRepositoryProvider);
        final bank = await accounts.createBankAccount(
          name: bankName,
          currency: 'EGP',
        );
        final card = await accounts.createCreditCard(
          name: cardName,
          terms: CreditCardTerms(
            limit: egp(5000000),
            statementDay: 1,
            dueDay: 20,
          ),
        );
        final food =
            (await c.read(categoriesRepositoryProvider).watchAll().first)
                .first
                .id;
        final expense = await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Test',
              accountId: wallet,
              amount: egp(8500),
              categoryId: food,
              paidDate: CalendarDay.of(DateTime.now()),
            );
        return (bank: bank, card: card, expense: expense);
      })
      .then((v) => v!);

  Future<Money> balanceOf(
    ProviderContainer c,
    WidgetTester tester,
    String id,
  ) async =>
      (await tester.runAsync(() => latest(c, balancesProvider.future)))!
          .firstWhere((b) => b.account.id == id)
          .balance;

  Future<List<EntryType>> entryTypes(
    ProviderContainer c,
    WidgetTester tester,
  ) async {
    final db = c.read(databaseProvider);
    final rows = await tester.runAsync(() => db.select(db.entries).get());
    return [for (final e in rows!) e.type];
  }

  Future<void> openForm(WidgetTester tester, String tooltip) async {
    await tester.tap(find.byTooltip(tooltip));
    await settle(tester);
  }

  /// Taps [finder] after scrolling its chip row to it.
  Future<void> tapChip(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settle(tester);
  }

  /// Opens the AccountSheet from the field [fieldKey] and picks [id] (or
  /// External when [id] is null).
  Future<void> pickAccount(
    WidgetTester tester,
    String fieldKey,
    String? id,
  ) async {
    final field = find.byKey(Key(fieldKey));
    await tester.ensureVisible(field);
    await tester.tap(
      find.descendant(of: field, matching: find.byType(InkWell)),
    );
    await settle(tester);
    final row = find.byKey(
      Key(id == null ? 'account.external' : 'account.$id'),
    );
    await tester.ensureVisible(row);
    await tester.tap(row);
    await settle(tester);
  }

  Future<void> tapKind(WidgetTester tester, String kind) async {
    // The types scroll sideways on a small phone.
    await tester.ensureVisible(find.byKey(Key('kind.$kind')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('kind.$kind')));
    await settle(tester);
  }

  testWidgets('Income logged on the form raises the chosen Account', (
    tester,
  ) async {
    final c = makeContainer();
    final ids = await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    await tapKind(tester, 'income');
    // No Category grid on Income.
    expect(find.byType(CategoryGrid), findsNothing);
    await tester.enterText(find.byKey(const Key('amount')), '25000');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await pickAccount(tester, 'accountField', ids.bank);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(await balanceOf(c, tester, ids.bank), egp(2500000));
  });

  testWidgets('a Transfer into a Credit Card is a Card Payment from External', (
    tester,
  ) async {
    final c = makeContainer();
    final ids = await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    await tapKind(tester, 'transfer');
    // From External, to the card: External can't be on both sides.
    await pickAccount(tester, 'fromAccountField', null);
    expect(
      find.descendant(
        of: find.byKey(const Key('fromAccountField')),
        matching: find.text('External'),
      ),
      findsOneWidget,
    );
    await pickAccount(tester, 'toAccountField', ids.card);
    await tester.enterText(find.byKey(const Key('amount')), '500');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(await balanceOf(c, tester, ids.card), egp(50000));
    expect(await balanceOf(c, tester, wallet), egp(-8500));
    expect(await entryTypes(c, tester), contains(EntryType.cardPayment));
  });

  testWidgets('a Transfer from an Account to a Credit Card is a Card Payment', (
    tester,
  ) async {
    final c = makeContainer();
    final ids = await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    await tapKind(tester, 'transfer');
    await pickAccount(tester, 'toAccountField', ids.card);
    await tester.enterText(find.byKey(const Key('amount')), '20');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(
      await entryTypes(c, tester),
      containsAll([EntryType.expense, EntryType.cardPayment]),
    );
  });

  testWidgets('a Refund with no Expense and no Category is blocked, plainly', (
    tester,
  ) async {
    final c = makeContainer(
      overrides: [
        categoriesProvider.overrideWith((ref) => Stream.value(<Category>[])),
      ],
    );
    await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    await tapKind(tester, 'refund');
    await tester.enterText(find.byKey(const Key('amount')), '30');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Choose a Category'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(await balanceOf(c, tester, wallet), egp(-8500));
  });

  testWidgets('the screen title follows the chosen kind', (tester) async {
    final c = makeContainer();
    await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    for (final kind in ['Expense', 'Income', 'Refund', 'Transfer']) {
      await tapKind(tester, kind.toLowerCase());
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Add $kind'),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('a Transfer moves money between two Accounts', (tester) async {
    final c = makeContainer();
    final ids = await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    await tapKind(tester, 'transfer');
    await pickAccount(tester, 'toAccountField', ids.bank);
    await tester.enterText(find.byKey(const Key('amount')), '20');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(await balanceOf(c, tester, wallet), egp(-10500));
    expect(await balanceOf(c, tester, ids.bank), egp(2000));
  });

  testWidgets('a Refund linked to an Expense raises the Account', (
    tester,
  ) async {
    final c = makeContainer();
    await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    await tapKind(tester, 'refund');
    expect(find.byType(CategoryGrid), findsOneWidget);
    await tapChip(tester, find.text('Refund of'));
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.textContaining('Food'),
      ),
    );
    await settle(tester);
    // Linked: the Category comes from the Expense.
    expect(find.byType(CategoryGrid), findsNothing);
    await tester.enterText(find.byKey(const Key('amount')), '30');
    await tester.enterText(find.byKey(const Key('title')), 'Test');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(await balanceOf(c, tester, wallet), egp(-5500));
  });

  testWidgets('every kind of Entry fits Arabic, right-to-left, at 1.3x', (
    tester,
  ) async {
    final c = makeContainer();
    await setUpAccounts(
      c,
      tester,
      bankName: 'حساب بنكي طويل الاسم جدًا',
      cardName: 'بطاقة ائتمان طويلة الاسم',
    );
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'ar'});
    await openForm(tester, 'تسجيل مصروف');
    expectRtl(tester, AddEntryScreen);
    for (final kind in ['expense', 'income', 'refund', 'transfer']) {
      await tapKind(tester, kind);
      expect(tester.takeException(), isNull, reason: kind);
    }
    // The Expense picker of a Refund, with an Expense in it.
    await tapKind(tester, 'refund');
    await tapChip(tester, find.text('استرداد عن'));
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
    // The External chips of a Transfer scroll into view without overflow.
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await settle(tester);
    await tapKind(tester, 'transfer');
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('fromAccountField')),
        matching: find.byType(InkWell),
      ),
    );
    await settle(tester);
    expect(find.text('خارجي'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
  });

  testWidgets('Home in Arabic shows the three cash flow lines at 1.3x', (
    tester,
  ) async {
    final c = makeContainer();
    await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'ar'});
    await tester.scrollUntilVisible(
      find.text('من خارجي'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('الداخل'), findsOneWidget);
    expect(find.text('الخارج'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Transfer and Exchange sheets dim ineligible Accounts, and '
      'External appears only where a side allows it', (tester) async {
    final c = makeContainer();
    await setUpAccounts(c, tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await openForm(tester, 'Log Expense');
    await tapKind(tester, 'transfer');

    // To: the From Account is dimmed with a reason, never hidden.
    final toField = find.descendant(
      of: find.byKey(const Key('toAccountField')),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(toField);
    await tester.tap(toField);
    await settle(tester);
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(find.text('Already the From side'), findsOneWidget);
    expect(find.byKey(const Key('account.external')), findsOneWidget);
    // Picking the dimmed From Account does nothing.
    await tester.tap(find.byKey(Key('account.$wallet')));
    await settle(tester);
    expect(find.byType(AccountSheet), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);

    // An Exchange has no External side.
    await tapKind(tester, 'exchange');
    final fromField = find.descendant(
      of: find.byKey(const Key('fromAccountField')),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(fromField);
    await tester.tap(fromField);
    await settle(tester);
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(find.byKey(const Key('account.external')), findsNothing);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
    // The To field of an Exchange lists the same-currency Accounts dimmed.
    final exchangeTo = find.descendant(
      of: find.byKey(const Key('toAccountField')),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(exchangeTo);
    await tester.tap(exchangeTo);
    await settle(tester);
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(find.text('Already the From side'), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await settle(tester);
  });
}
