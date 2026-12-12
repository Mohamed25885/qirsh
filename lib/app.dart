import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/languages.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/settings_provider.dart';
import 'prototype/ui/prototype.dart';

/// The app, with its translations. Call `EasyLocalization.ensureInitialized()`
/// before showing it.
class QirshApp extends StatelessWidget {
  const QirshApp({super.key});

  @override
  Widget build(BuildContext context) => EasyLocalization(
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
    child: const _App(),
  );
}

class _App extends ConsumerWidget {
  const _App();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final lang = context.locale.languageCode;
    // PROTOTYPE (prototype/ui): blue light/dark themes and the variant switcher.
    return ValueListenableBuilder(
      valueListenable: protoThemeMode,
      builder: (context, themeMode, _) => MaterialApp(
        builder: prototypeBuilder,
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
        theme: protoTheme(Brightness.light, lang),
        darkTheme: protoTheme(Brightness.dark, lang),
        themeMode: themeMode,
        home: switch (settings) {
          // PROTOTYPE: skip onboarding so a fresh install shows the variants.
          AsyncData() when kDebugMode => const PrototypeHome(),
          AsyncData(value: null) => const OnboardingScreen(),
          AsyncData() =>
            kDebugMode ? const PrototypeHome() : const HomeScreen(),
          // Most likely the database couldn't be opened (for example its key
          // is gone). Details go to the log, not to the screen.
          AsyncError(:final error) => _DataError(error),
          _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
        },
      ),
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
