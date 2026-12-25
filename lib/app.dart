import 'package:easy_localization/easy_localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/plural_rules.dart' show pluralRules;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/countries.dart';
import 'core/device_preferences.dart';
import 'core/languages.dart';
import 'core/theme.dart';
import 'data/providers.dart';
import 'domain/money.dart';
import 'features/app_lock/app_lock_gate.dart';
import 'features/inbox/import_listener.dart';
import 'features/splash/splash_screen.dart';
import 'features/shell/main_shell.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/onboarding/setting_up.dart';

/// The app, with its translations. Call `EasyLocalization.ensureInitialized()`
/// before showing it.
class QirshApp extends StatelessWidget {
  const QirshApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Arabic picks its own forms (3 أيام, 25 يومًا). English keeps the plain
    // zero / one / other, as its own rule has no zero ("No Entries").
    pluralRules.remove('en');
    return EasyLocalization(
      ignorePluralRules: false,
      supportedLocales: [
        for (final code in supportedLanguages.keys) Locale(code),
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      useOnlyLangCode: true,
      // The language is a device preference: easy_localization keeps it on this
      // phone, never in the synced database (ADR 0011). Until one is picked,
      // the phone's language is used.
      saveLocale: true,
      child: const AppLockScope(child: _App()),
    );
  }
}

/// For what has to open a sheet from above the screens.
final _navigatorKey = GlobalKey<NavigatorState>();

/// The country the phone is in and its currency, for onboarding's suggestion.
final _homeProvider = FutureProvider((ref) async {
  final country = await ref.watch(locationSourceProvider).country();
  final currency = country == null ? null : currencyOfCountry(country);
  return currency != null && Money.currencies.contains(currency)
      ? (country: country!, currency: currency)
      : null;
});

class _App extends ConsumerWidget {
  const _App();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
      navigatorKey: _navigatorKey,
      onGenerateTitle: (context) => context.tr('appTitle'),
      // Arabic switches every screen to right-to-left.
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: [
        // material_ui's own Material and Cupertino strings come first:
        // easy_localization only brings those of package:flutter/material,
        // which material_ui widgets don't read. For a type listed twice, the
        // first delegate wins.
        ...GlobalMaterialLocalizations.delegates,
        ...context.localizationDelegates,
      ],
      // System follows the phone's light or dark setting; Settings can fix
      // Dark or Light (docs/design/theme.md).
      themeMode: ref.watch(themeModeProvider).value ?? ThemeMode.system,
      // Above onboarding, so a share that starts the app is held, not lost.
      // The lock lies over every screen and dialog, and the splash over
      // everything on a cold start (never on resume).
      builder: (context, child) => ImportListener(
        navigator: _navigatorKey,
        child: ColdStartSplash(
          child: AppLockGate(child: child ?? const SizedBox.shrink()),
        ),
      ),
      theme: qirshTheme(Brightness.light),
      darkTheme: qirshTheme(Brightness.dark),
      debugShowCheckedModeBanner: false,
      home: switch (settings) {
        AsyncData(:final value)
            when value == null || ref.watch(settingUpProvider) =>
          OnboardingScreen(
            suggestion: switch (ref.watch(_homeProvider).value) {
              (:final country, :final currency) => (
                currency: currency,
                country: countryName(country, context.locale.languageCode),
              ),
              null => null,
            },
          ),
        AsyncData() => const MainShell(),
        // Most likely the database couldn't be opened (for example its key
        // is gone). Details go to the log, not to the screen.
        AsyncError(:final error) => _DataError(error),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      },
    );
  }
}

class _DataError extends StatelessWidget {
  _DataError(Object error) {
    debugPrint('Could not load settings: $error');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(context.tr('dataError'), textAlign: TextAlign.center),
      ),
    ),
  );
}
