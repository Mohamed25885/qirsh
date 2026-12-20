import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/card_preview.dart';
import 'package:qirsh/core/widgets/dialogs.dart';
import 'package:qirsh/core/widgets/info_banner.dart';
import 'package:qirsh/core/widgets/pill_button.dart';
import 'package:qirsh/core/widgets/rows.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/accounts/account_form_screen.dart';
import 'package:qirsh/features/accounts/account_type_screen.dart';
import 'package:qirsh/features/accounts/accounts_screen.dart';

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

Future<void> _openChooser(WidgetTester tester) async {
  await tester.tap(
    find.byTooltip(
      tester.any(find.byTooltip('Accounts')) ? 'Accounts' : 'الحسابات',
    ),
  );
  await settle(tester);
  await tester.scrollUntilVisible(
    find.byType(PillButton),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  // Past the floating nav bar, which covers the foot of the list.
  Scrollable.ensureVisible(
    tester.element(find.byType(PillButton)),
    alignment: 0.5,
  );
  await settle(tester);
  await tester.tap(find.byType(PillButton));
  await settle(tester);
  expect(find.byType(AccountTypeScreen), findsOneWidget);
}

/// Taps a card of the chooser, scrolled into view first: three cards and a
/// note are taller than a small phone.
Future<void> _pick(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await settle(tester);
}

Finder _inPreview(String text) =>
    find.descendant(of: find.byType(CardPreview), matching: find.text(text));

Future<List<AccountBalance>> _balances(
  WidgetTester tester,
  ProviderContainer c,
) async => (await tester.runAsync(() => latest(c, balancesProvider.future)))!;

void main() {
  testWidgets('the chooser opens the Credit Card and Bank Account forms, and '
      'its privacy note is there', (tester) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    expect(find.text('What are you adding?'), findsOneWidget);
    expect(find.byType(InfoBanner), findsOneWidget);
    expect(find.textContaining('never connects to your bank'), findsOneWidget);

    await _pick(tester, 'Credit Card');
    await settle(tester);
    expect(find.byType(AccountFormScreen), findsOneWidget);
    expect(find.text('New Credit Card'), findsOneWidget);
    // The chooser is replaced, so back goes to the Accounts tab.
    Navigator.of(tester.element(find.byType(AccountFormScreen))).pop();
    await settle(tester);
    expect(find.byType(AccountsScreen), findsOneWidget);

    await _openChooser(tester);
    await _pick(tester, 'Bank Account');
    await settle(tester);
    expect(find.text('New Bank Account'), findsOneWidget);
  });

  testWidgets('the Cash Wallet card opens the New Cash Wallet sheet', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Cash Wallet');
    await settle(tester);
    expect(find.text('New Cash Wallet'), findsOneWidget);
    // The currency is the sheet's own picker; JPY has no wallet yet.
    await tester.tap(find.byKey(const Key('walletCurrency')));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'JPY');
    await settle(tester);
    await tester.tap(find.byKey(const Key('currency.JPY')));
    await settle(tester);
    expect(find.textContaining("It's your first JPY wallet"), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('saveWallet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveWallet')));
    await settle(tester);
    expect(find.byType(AccountsScreen), findsOneWidget);
    final jpy = (await _balances(tester, c)).where(
      (b) =>
          b.account.type == AccountType.cashWallet &&
          b.account.currency == 'JPY',
    );
    expect(jpy, hasLength(1));
    expect(jpy.single.account.isDefault, isTrue);
  });

  testWidgets('the Credit Card preview and reminder note follow what is typed, '
      'and owing saves the amount as owed', (tester) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Credit Card');
    await settle(tester);

    // Empty: the type name, dots, no Due Day and so no note.
    expect(_inPreview('Credit Card'), findsOneWidget);
    expect(_inPreview('•••• •••• •••• ••••'), findsOneWidget);
    expect(find.byType(InfoBanner), findsNothing);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Visa');
    await tester.enterText(fields.at(1), '4521');
    await tester.enterText(fields.at(2), '50000');
    await pickDay(tester, 0, '5th');
    await pickDay(tester, 1, '20th');
    await tester.pump();
    expect(_inPreview('Visa'), findsOneWidget);
    expect(_inPreview('•••• •••• •••• 4521'), findsOneWidget);
    expect(_inPreview('Due on the 20th'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardPreview),
        matching: find.textContaining('50,000'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(InfoBanner),
        matching: find.text(
          'While it owes money, Qirsh reminds you 3 days before the 20th.',
        ),
      ),
      findsOneWidget,
    );
    await pickDay(tester, 1, '2nd');
    await tester.pump();
    expect(find.textContaining('3 days before the 2nd.'), findsOneWidget);
    await pickDay(tester, 1, '22nd');
    await tester.pump();
    expect(find.textContaining('before the 22nd.'), findsOneWidget);
    await pickDay(tester, 1, '12th');
    await tester.pump();
    expect(find.textContaining('before the 12th.'), findsOneWidget);

    // "I already owe on it" opens the amount.
    expect(find.text('What it owes today'), findsNothing);
    await tester.ensureVisible(find.text('I already owe on it'));
    await tester.tap(find.text('I already owe on it'));
    await settle(tester);
    await tester.enterText(fields.at(3), '1500');
    await tester.ensureVisible(find.text('Add Credit Card'));
    await tester.tap(find.text('Add Credit Card'));
    await settle(tester);

    final card = (await _balances(
      tester,
      c,
    )).firstWhere((b) => b.account.name == 'Visa');
    expect(card.balance, Money(-150000, 'EGP'));
    expect(card.account.last4, '4521');
    expect(card.account.creditLimit, 5000000);
    expect(find.byType(AccountsScreen), findsOneWidget);
  });

  testWidgets('the owed amount is needed once the switch is on', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Credit Card');
    await settle(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Visa');
    await tester.enterText(fields.at(2), '50000');
    await pickDay(tester, 0, '5th');
    await pickDay(tester, 1, '20th');
    await tester.ensureVisible(find.text('I already owe on it'));
    await tester.tap(find.text('I already owe on it'));
    await settle(tester);
    await tester.ensureVisible(find.text('Add Credit Card'));
    await tester.tap(find.text('Add Credit Card'));
    await settle(tester);
    expect(find.text('Enter an amount above zero'), findsOneWidget);
    expect(find.byType(AccountFormScreen), findsOneWidget);
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('the Statement Day and Due Day sheets open at half height '
        'and close with the x ($locale)', (tester) async {
      final c = await _onboarded(tester);
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {'locale': locale},
      );
      await _openChooser(tester);
      await _pick(tester, locale == 'en' ? 'Credit Card' : 'بطاقة ائتمان');
      await settle(tester);
      for (final index in [0, 1]) {
        final field = find.byIcon(Icons.calendar_today_outlined).at(index);
        await tester.ensureVisible(field);
        await tester.tap(field);
        await settle(tester);
        final sheet = find.byKey(const Key('expandingSheet'));
        expect(
          tester.getSize(sheet).height,
          closeTo(tester.view.physicalSize.height / 2, 1),
        );
        await tester.tap(find.byKey(const Key('sheetClose')));
        await settle(tester);
        expect(sheet, findsNothing);
      }
    });
  }

  testWidgets('the Opening Balance is grouped as it is typed', (tester) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Bank Account');
    await settle(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '38900');
    await tester.pump();
    expect(find.text('38,900'), findsOneWidget);
    await tester.enterText(fields.at(0), 'CIB');
    await tester.pump();
    expect(find.text('38,900'), findsOneWidget);
  });

  testWidgets('field captions are 12 px, sentence case, 8 above the field', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Credit Card');
    await settle(tester);
    final caption = find.text('Statement Day');
    expect(caption, findsOneWidget);
    expect(find.text('STATEMENT DAY'), findsNothing);
    expect(tester.widget<Text>(caption).style!.fontSize, 12);
    final field = find.ancestor(
      of: find.byIcon(Icons.calendar_today_outlined).first,
      matching: find.byType(InkWell),
    );
    expect(
      tester.getTopLeft(field.first).dy - tester.getBottomLeft(caption).dy,
      8,
    );
    // The section captions stay UPPERCASE.
    expect(find.text('LIMIT AND BILLING'), findsOneWidget);
  });

  testWidgets('in Arabic a money field still reads left to right, the currency '
      'on the left', (tester) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'ar'});
    await _openChooser(tester);
    await _pick(tester, 'بطاقة ائتمان');
    await settle(tester);
    final limit = find.byType(TextFormField).at(2);
    await tester.enterText(limit, '50000');
    await tester.pump();
    final prefix = find.descendant(
      of: limit,
      matching: find.textContaining('EGP'),
    );
    final digits = find.descendant(
      of: limit,
      matching: find.byType(EditableText),
    );
    expect(tester.getCenter(prefix).dx, lessThan(tester.getCenter(digits).dx));
  });

  testWidgets('the pinned button clears the last row and the reminder note '
      'scrolls fully into view', (tester) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Credit Card');
    await settle(tester);
    await pickDay(tester, 1, '20th');
    final scroll = find.byType(SingleChildScrollView).first;
    await tester.drag(scroll, const Offset(0, -2000));
    await settle(tester);
    final button = tester.getTopLeft(find.byType(PillButton).last).dy;
    expect(
      tester.getBottomLeft(find.byType(ToggleRow).last).dy,
      lessThanOrEqualTo(button),
    );
    final note = find.byType(InfoBanner);
    await tester.ensureVisible(note);
    await settle(tester);
    expect(tester.getBottomLeft(note).dy, lessThanOrEqualTo(button));
    expect(tester.getTopLeft(note).dy, greaterThanOrEqualTo(0));
  });

  testWidgets('an unsaved Debit Card can be edited and removed again', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Bank Account');
    await settle(tester);
    Future<void> dialogSave(String name, String last4) async {
      final dialog = find.byType(QirshDialog);
      final f = find.descendant(
        of: dialog,
        matching: find.byType(TextFormField),
      );
      await tester.enterText(f.at(0), name);
      await tester.enterText(f.at(1), last4);
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Save')),
      );
      await settle(tester);
    }

    await tester.ensureVisible(find.text('Add Debit Card'));
    await tester.tap(find.text('Add Debit Card'));
    await settle(tester);
    await dialogSave('Debit', '7730');
    await tester.ensureVisible(find.text('Debit'));
    await tester.tap(find.text('Debit'));
    await settle(tester);
    await dialogSave('Debit 2', '7731');
    expect(find.textContaining('7731'), findsOneWidget);
    expect(find.textContaining('7730'), findsNothing);
    await tester.tap(find.text('Debit 2'));
    await settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(QirshDialog),
        matching: find.text('Delete'),
      ),
    );
    await settle(tester);
    expect(find.textContaining('7731'), findsNothing);
    expect(_inPreview('No debit cards'), findsOneWidget);
  });

  testWidgets('a zero owed amount is refused too, and nothing is saved', (
    tester,
  ) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Credit Card');
    await settle(tester);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Visa');
    await tester.enterText(fields.at(2), '50000');
    await pickDay(tester, 0, '5th');
    await pickDay(tester, 1, '20th');
    await tester.ensureVisible(find.text('I already owe on it'));
    await tester.tap(find.text('I already owe on it'));
    await settle(tester);
    await tester.enterText(fields.at(3), '0');
    await tester.ensureVisible(find.text('Add Credit Card'));
    await tester.tap(find.text('Add Credit Card'));
    await settle(tester);
    expect(find.text('Enter an amount above zero'), findsOneWidget);
    expect(
      (await _balances(tester, c)).where((b) => b.account.name == 'Visa'),
      isEmpty,
    );
  });

  testWidgets('editing a Credit Card shows what it owes, and clearing the '
      'switch means it owes nothing', (tester) async {
    final c = await _onboarded(tester);
    late String id;
    await tester.runAsync(() async {
      id = await c
          .read(accountsRepositoryProvider)
          .createCreditCard(
            name: 'Visa',
            terms: CreditCardTerms(
              limit: Money(5000000, 'EGP'),
              statementDay: 5,
              dueDay: 20,
              last4: '4521',
              owed: Money(150000, 'EGP'),
            ),
          );
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await tester.tap(find.byTooltip('Accounts'));
    await settle(tester);
    await tester.tap(find.text('Visa'));
    await settle(tester);
    expect(find.text('Edit Credit Card'), findsOneWidget);
    expect(find.text('1,500.00'), findsOneWidget);
    expect(find.byTooltip('Delete'), findsOneWidget);
    await tester.ensureVisible(find.text('I already owe on it'));
    await tester.tap(find.text('I already owe on it'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(
      (await _balances(
        tester,
        c,
      )).firstWhere((b) => b.account.id == id).balance,
      Money(0, 'EGP'),
    );
  });

  testWidgets('the Bank Account preview follows the name, balance and cards; '
      'cards added before saving are saved with it', (tester) async {
    final c = await _onboarded(tester);
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await _openChooser(tester);
    await _pick(tester, 'Bank Account');
    await settle(tester);
    expect(_inPreview('Bank Account'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'CIB');
    await tester.enterText(fields.at(1), '38900');
    await tester.pump();
    expect(_inPreview('CIB'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardPreview),
        matching: find.textContaining('38,900.00'),
      ),
      findsOneWidget,
    );
    expect(_inPreview('Opening Balance'), findsOneWidget);
    expect(_inPreview('No debit cards'), findsOneWidget);

    await tester.ensureVisible(find.text('Starts below zero'));
    await tester.tap(find.text('Starts below zero'));
    await tester.pump();
    expect(_inPreview('Starts below zero'), findsOneWidget);

    await tester.ensureVisible(find.text('Add Debit Card'));
    await tester.tap(find.text('Add Debit Card'));
    await settle(tester);
    final dialog = find.byType(QirshDialog);
    final dialogFields = find.descendant(
      of: dialog,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogFields.at(0), 'Debit');
    await tester.enterText(dialogFields.at(1), '7730');
    await tester.tap(find.descendant(of: dialog, matching: find.text('Save')));
    await settle(tester);
    expect(_inPreview('1 debit card'), findsOneWidget);
    expect(find.textContaining('7730'), findsOneWidget);

    await tester.ensureVisible(find.text('Add Bank Account'));
    await tester.tap(find.text('Add Bank Account'));
    await settle(tester);
    final bank = (await _balances(
      tester,
      c,
    )).firstWhere((b) => b.account.name == 'CIB');
    expect(bank.balance, Money(-3890000, 'EGP'));
    final cards = await tester.runAsync(
      () => c.read(accountsRepositoryProvider).watchDebitCards().first,
    );
    expect(cards!.single.last4, '7730');
    expect(cards.single.bankAccountId, bank.account.id);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('the chooser and both forms hold at text scale 1.3 on 320 wide '
        '($language)', (tester) async {
      final c = await _onboarded(tester);
      await tester.runAsync(() async {
        await c
            .read(accountsRepositoryProvider)
            .createCreditCard(
              name: 'بطاقة بلاتينيوم بحد كبير جدًا',
              terms: CreditCardTerms(
                limit: Money(500000000, 'EGP'),
                statementDay: 25,
                dueDay: 12,
                last4: '4521',
                owed: Money(123456789, 'EGP'),
              ),
            );
      });
      await pumpQirsh(
        tester,
        c,
        textScale: 1.3,
        phoneStorage: {
          'locale': language,
          'arabicIndicDigits': language == 'ar',
        },
      );
      await _openChooser(tester);
      if (language == 'ar') expectRtl(tester, AccountTypeScreen);
      for (final label
          in language == 'en'
              ? ['Credit Card', 'Bank Account']
              : ['بطاقة ائتمان', 'حساب بنكي']) {
        await _pick(tester, label);
        expect(find.byType(AccountFormScreen), findsOneWidget);
        if (language == 'ar') expectRtl(tester, AccountFormScreen);
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), 'A long name for a small phone');
        if (label == 'Credit Card' || label == 'بطاقة ائتمان') {
          await tester.enterText(fields.at(2), '500000000');
          await pickDay(tester, 1, language == 'en' ? '31st' : '٣١');
          await tester.ensureVisible(find.byType(ToggleRow).first);
          await tester.tap(find.byType(ToggleRow).first);
        }
        await settle(tester);
        Navigator.of(tester.element(find.byType(AccountFormScreen))).pop();
        await settle(tester);
        await _openChooser(tester);
      }
      Navigator.of(tester.element(find.byType(AccountTypeScreen))).pop();
      await settle(tester);
      Scrollable.ensureVisible(
        tester.element(find.text('بطاقة بلاتينيوم بحد كبير جدًا')),
        alignment: 0.5,
      );
      await settle(tester);
      await tester.tap(find.text('بطاقة بلاتينيوم بحد كبير جدًا'));
      await settle(tester);
      expect(find.byType(AccountFormScreen), findsOneWidget);
    });
  }
}
