import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/account_field_row.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/receipt_reading.dart';
import 'package:qirsh/features/entries/add_entry_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// The Add form over Home, for a Bank Account in EGP.
  Future<void> open(
    WidgetTester tester,
    Widget Function(Account bank) form,
  ) async {
    late Account bank;
    final ProviderContainer c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final accounts = c.read(accountsRepositoryProvider);
      final id = await accounts.createBankAccount(name: 'CIB', currency: 'EGP');
      bank = (await accounts.watchBalances().first)
          .firstWhere((b) => b.account.id == id)
          .account;
    });
    await pumpQirsh(tester, c);
    Navigator.of(tester.element(find.byType(Scaffold).last))
        .push(MaterialPageRoute<void>(builder: (_) => form(bank)))
        .ignore();
    await settle(tester);
  }

  testWidgets('a reading picked in the Account\'s currency is in it', (
    tester,
  ) async {
    await open(
      tester,
      (bank) => AddEntryScreen(
        account: bank,
        read: (
          id: 'j',
          state: ReadingState.partial,
          draft: ReceiptDraft(
            title: 'Blue Cup',
            amount: Money(2000, 'USD'),
            other: ReceiptDraft(amount: Money(98800, 'EGP')),
          ),
        ),
      ),
    );
    String pill() => tester
        .widget<Text>(
          find
              .descendant(
                of: find.byKey(const Key('currencyPill')),
                matching: find.byType(Text),
              )
              .first,
        )
        .data!;
    expect(pill(), 'USD');
    for (final (who, currency) in [('model', 'EGP'), ('rules', 'USD')]) {
      final chip = find.byKey(Key('${who}Read.amount'));
      await Scrollable.ensureVisible(tester.element(chip), alignment: .5);
      await settle(tester);
      await tester.tap(chip);
      await settle(tester);
      expect(pill(), currency);
    }
  });

  testWidgets('a suggested Card Payment goes out of a Bank Account', (
    tester,
  ) async {
    await open(
      tester,
      (bank) => AddEntryScreen(
        account: bank,
        review: ReviewItem(
          id: 'r',
          reason: ReviewReason.kind,
          accountId: bank.id,
          day: '2026-12-20',
          tries: 1,
          suggestedKind: MessageKind.cardPayment,
          suggestedAmount: 50000,
          suggestedCurrency: 'EGP',
        ),
      ),
    );
    String side(String key) =>
        tester.widget<AccountFieldRow>(find.byKey(Key(key))).name;
    expect(side('fromAccountField'), 'CIB');
    expect(side('toAccountField'), 'External');
  });
}
