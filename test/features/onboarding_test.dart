import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/home/home_providers.dart';
import 'package:qirsh/features/settings/settings_provider.dart';

import '../helpers.dart';

void main() {
  test('first launch has no settings yet, so onboarding is shown', () async {
    final c = makeContainer();
    expect(await latest(c, settingsProvider.future), isNull);
  });

  test('onboarding saves the Default Currency and language, and creates a '
      'Cash Wallet in that currency', () async {
    final c = makeContainer();

    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP', language: 'ar');

    final settings = await latest(c, settingsProvider.future);
    expect(settings?.defaultCurrency, 'EGP');
    expect(settings?.language, 'ar');
    final wallets = await latest(c, balancesProvider.future);
    expect(wallets, hasLength(1));
    expect(wallets.single.type, AccountType.cashWallet);
    expect(wallets.single.balance, Money(0, 'EGP'));
  });

  test('finishing onboarding twice still leaves one Cash Wallet', () async {
    final c = makeContainer();
    final settings = c.read(settingsRepositoryProvider);

    await settings.completeOnboarding(defaultCurrency: 'EGP', language: 'en');
    await settings.completeOnboarding(defaultCurrency: 'EGP', language: 'en');

    expect(await latest(c, balancesProvider.future), hasLength(1));
  });

  test('an unknown currency or language is refused', () async {
    final settings = makeContainer().read(settingsRepositoryProvider);
    expect(
      settings.completeOnboarding(defaultCurrency: 'XYZ', language: 'en'),
      throwsArgumentError,
    );
    expect(
      settings.completeOnboarding(defaultCurrency: 'EGP', language: 'fr'),
      throwsArgumentError,
    );
  });
}
