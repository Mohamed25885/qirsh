import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_field_row.dart';
import 'package:qirsh/core/widgets/account_sheet.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/money.dart';

import '../widget_helpers.dart';

Account _account(
  String id,
  AccountType type, {
  String currency = 'EGP',
  String? name,
}) => Account(
  id: id,
  hlc: 'h',
  deleted: false,
  type: type,
  currency: currency,
  name: name,
  openingBalance: 0,
  isDefault: false,
);

final _cash = _account('cash-egp', AccountType.cashWallet);
final _travel = _account(
  'cash-usd',
  AccountType.cashWallet,
  currency: 'USD',
  name: 'Travel cash',
);
final _cib = _account('cib', AccountType.bankAccount, name: 'CIB');
final _visa = _account('visa', AccountType.creditCard, name: 'Visa');

List<AccountSheetEntry> _entries() => [
  AccountSheetEntry(account: _visa, balance: Money(-320000, 'EGP')),
  AccountSheetEntry(account: _cib, balance: Money(1214000, 'EGP')),
  AccountSheetEntry(account: _travel, balance: Money(12000, 'USD')),
  AccountSheetEntry(account: _cash, balance: Money(55500, 'EGP')),
];

void main() {
  testWidgets('AccountFieldRow shows the caption, name and balance, and taps', (
    tester,
  ) async {
    var taps = 0;
    await pumpInLocale(
      tester,
      AccountFieldRow(
        key: const Key('field'),
        caption: 'Account',
        icon: Icons.account_balance_outlined,
        name: 'CIB',
        balance: Money(1214000, 'EGP'),
        onTap: () => taps++,
      ),
      language: 'en',
    );
    expect(find.text('ACCOUNT'), findsOneWidget);
    expect(find.text('CIB'), findsOneWidget);
    expect(
      find.textContaining('EGP 12,140.00', findRichText: true),
      findsOneWidget,
    );
    expect(Icons.chevron_right.matchTextDirection, isTrue);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('field')),
        matching: find.byType(InkWell),
      ),
    );
    expect(taps, 1);
  });

  testWidgets('AccountFieldRow shows owed and the External variant', (
    tester,
  ) async {
    await pumpInLocale(
      tester,
      Column(
        children: [
          AccountFieldRow(
            caption: 'Account',
            icon: Icons.credit_card_outlined,
            name: 'Visa',
            balance: Money(-320000, 'EGP'),
            owed: true,
            onTap: () {},
          ),
          AccountFieldRow(
            caption: 'From',
            icon: Icons.public,
            name: 'External',
            detail: 'Outside your Accounts',
            onTap: () {},
          ),
        ],
      ),
      language: 'en',
    );
    expect(
      find.textContaining('EGP 3,200', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('owed', findRichText: true), findsOneWidget);
    expect(find.text('External'), findsOneWidget);
    expect(find.text('Outside your Accounts'), findsOneWidget);
  });

  testWidgets('AccountFieldRow works in Arabic, right-to-left, at 1.3x', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      AccountFieldRow(
        caption: 'Account',
        icon: Icons.payments_outlined,
        name: 'نقد',
        balance: Money(55500, 'EGP'),
        onTap: () {},
      ),
    );
    expect(
      Directionality.of(tester.element(find.byType(AccountFieldRow))),
      TextDirection.rtl,
    );
    expect(
      find.textContaining('EGP 555.00', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('AccountSheet groups by Account type, marks the pick and '
      'returns the picked id', (tester) async {
    String? picked;
    await pumpInLocale(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            picked = await showAccountSheet(
              context,
              entries: _entries(),
              selectedId: 'cib',
            );
          },
          child: const Text('open'),
        ),
      ),
      language: 'en',
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsOneWidget);
    expect(find.byKey(const Key('accountSheet')), findsOneWidget);
    final cashY = tester.getTopLeft(find.text('CASH WALLETS')).dy;
    final bankY = tester.getTopLeft(find.text('BANK ACCOUNTS')).dy;
    final cardsY = tester.getTopLeft(find.text('CREDIT CARDS')).dy;
    expect(cashY < bankY && bankY < cardsY, isTrue);
    expect(find.text('Travel cash'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(
      find.textContaining('EGP 3,200', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('owed', findRichText: true), findsOneWidget);
    // One check in primary, on the picked Account.
    final check = tester.widget<Icon>(find.byIcon(Icons.check));
    expect(check.color, Theme.of(tester.element(find.byIcon(Icons.check))).colorScheme.primary);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.byKey(const Key('account.cash-usd')));
    await tester.pumpAndSettle();
    expect(picked, 'cash-usd');
    expect(find.byType(AccountSheet), findsNothing);
  });

  testWidgets('AccountSheet leaves an empty group out', (tester) async {
    await pumpInLocale(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAccountSheet(
            context,
            entries: [
              AccountSheetEntry(
                account: _cib,
                balance: Money(1214000, 'EGP'),
              ),
            ],
          ),
          child: const Text('open'),
        ),
      ),
      language: 'en',
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('BANK ACCOUNTS'), findsOneWidget);
    expect(find.text('CASH WALLETS'), findsNothing);
    expect(find.text('CREDIT CARDS'), findsNothing);
  });

  testWidgets('AccountSheet External sits first, above a divider, and returns '
      'an empty string', (tester) async {
    String? picked;
    await pumpInLocale(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            picked = await showAccountSheet(
              context,
              entries: _entries(),
              includeExternal: true,
              selectedId: 'cib',
            );
          },
          child: const Text('open'),
        ),
      ),
      language: 'en',
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('account.external')), findsOneWidget);
    expect(find.text('Money from or to outside your Accounts'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
    final externalY = tester
        .getTopLeft(find.byKey(const Key('account.external')))
        .dy;
    expect(externalY < tester.getTopLeft(find.text('CASH WALLETS')).dy, isTrue);
    await tester.tap(find.byKey(const Key('account.external')));
    await tester.pumpAndSettle();
    expect(picked, isEmpty);
    expect(find.byType(AccountSheet), findsNothing);
  });

  testWidgets('AccountSheet dims an Account that cannot be picked and keeps '
      'the sheet open', (tester) async {
    String? picked;
    await pumpInLocale(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            picked = await showAccountSheet(
              context,
              entries: [
                AccountSheetEntry(
                  account: _cib,
                  balance: Money(1214000, 'EGP'),
                  enabled: false,
                  note: 'Already the From side',
                ),
                AccountSheetEntry(
                  account: _travel,
                  balance: Money(12000, 'USD'),
                ),
              ],
              selectedId: 'cib',
            );
          },
          child: const Text('open'),
        ),
      ),
      language: 'en',
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Already the From side'), findsOneWidget);
    final row = find.byKey(const Key('account.cib'));
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: row, matching: find.byType(Opacity)).first,
    );
    expect(opacity.opacity, 0.4);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(picked, isNull);
  });

  testWidgets('AccountSheet fits Arabic, right-to-left, at 1.3x', (
    tester,
  ) async {
    await pumpInArabic(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showAccountSheet(
            context,
            entries: [
              AccountSheetEntry(
                account: _visual('visa', AccountType.creditCard, 'فيزا'),
                balance: Money(-320000, 'EGP'),
              ),
              AccountSheetEntry(
                account: _visual('cib-ar', AccountType.bankAccount, 'حساب بنكي'),
                balance: Money(1214000, 'EGP'),
                enabled: false,
                note: context.tr('alreadyFromSide'),
              ),
              AccountSheetEntry(
                account: _visual('cash-ar', AccountType.cashWallet, null),
                balance: Money(55500, 'EGP'),
              ),
            ],
            selectedId: 'cash-ar',
            includeExternal: true,
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountSheet), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(AccountSheet))),
      TextDirection.rtl,
    );
    expect(
      find.text(
        tester.element(find.byType(AccountSheet)).tr('alreadyFromSide'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

Account _visual(String id, AccountType type, String? name) => Account(
  id: id,
  hlc: 'h',
  deleted: false,
  type: type,
  currency: 'EGP',
  name: name,
  openingBalance: 0,
  isDefault: false,
);
