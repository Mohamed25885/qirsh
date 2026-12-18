import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';

import '../helpers.dart';

void main() {
  Future<dynamic> start() async {
    final c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    return c;
  }

  test('Location-Based Currency is off by default and is saved in the synced '
      'settings record, with a newer stamp', () async {
    final c = await start();
    final before = (await latest(c, settingsProvider.future))!;
    expect(before.locationBasedCurrency, isFalse);

    await c.read(settingsRepositoryProvider).setLocationBasedCurrency(true);

    final after = (await latest(c, settingsProvider.future))!;
    expect(after.locationBasedCurrency, isTrue);
    expect(after.hlc.compareTo(before.hlc), greaterThan(0));
  });

  test('changing the Default Currency saves it, makes its Cash Wallet and '
      'keeps the old wallet', () async {
    final c = await start();
    await c.read(settingsRepositoryProvider).setDefaultCurrency('USD');

    expect((await latest(c, settingsProvider.future))!.defaultCurrency, 'USD');
    final ids = (await latest(
      c,
      balancesProvider.future,
    )).map((b) => b.account.id);
    expect(
      ids,
      containsAll([
        AccountsRepository.cashWalletId('EGP'),
        AccountsRepository.cashWalletId('USD'),
      ]),
    );
  });

  test('a new Default Currency that was the Display Currency clears it, and '
      'an unknown one is refused', () async {
    final c = await start();
    final settings = c.read(settingsRepositoryProvider);
    await settings.setDisplayCurrency('USD');
    await settings.setDefaultCurrency('USD');
    expect((await latest(c, settingsProvider.future))!.displayCurrency, isNull);
    expect(settings.setDefaultCurrency('XYZ'), throwsArgumentError);
  });

  test('changing the Default Currency stamps the settings record anew, and '
      'clearing the Display Currency is part of that same write', () async {
    final c = await start();
    final settings = c.read(settingsRepositoryProvider);
    await settings.setDisplayCurrency('USD');
    final before = (await latest(c, settingsProvider.future))!;
    final first = c.read(hlcClockProvider).tick().counter;
    await settings.setDefaultCurrency('USD');
    final last = c.read(hlcClockProvider).tick().counter;

    final after = (await latest(c, settingsProvider.future))!;
    expect(after.defaultCurrency, 'USD');
    expect(after.displayCurrency, isNull);
    expect(after.hlc.compareTo(before.hlc), greaterThan(0));
    // Two stamps between the probes: the Cash Wallet's and the one settings
    // write that also cleared the Display Currency.
    expect(last - first, 3);
  });

  test('AppSettings has no column for a Device preference (ADR 0011)', () {
    final names = AppDatabase(
      NativeDatabase.memory(),
    ).appSettings.$columns.map((c) => c.name);
    expect(
      names,
      isNot(anyOf(contains('language'), contains('theme'), contains('digits'))),
    );
    expect(names, contains('location_based_currency'));
  });
}
