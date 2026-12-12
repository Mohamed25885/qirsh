import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/home/home_providers.dart';

import '../helpers.dart';

void main() {
  late ProviderContainer c;
  late String walletId;
  late String foodId;

  setUp(() async {
    c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP', language: 'en');
    walletId = (await latest(c, balancesProvider.future)).single.id;
    foodId = (await latest(c, categoriesProvider.future)).first.id;
  });

  Future<String> logExpense(int minorUnits) =>
      c.read(entriesRepositoryProvider).logExpense(
            accountId: walletId,
            amount: Money(minorUnits, 'EGP'),
            categoryId: foodId,
            paidDate: DateTime(2026, 12, 12),
          );

  Future<Money> walletBalance() async =>
      (await latest(c, balancesProvider.future)).single.balance;

  test('logging Expenses lowers the Cash Wallet balance', () async {
    await logExpense(1250);
    expect(await walletBalance(), Money(-1250, 'EGP'));

    await logExpense(300);
    expect(await walletBalance(), Money(-1550, 'EGP'));
  });
}
