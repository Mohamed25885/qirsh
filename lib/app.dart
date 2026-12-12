import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/settings_provider.dart';

/// The app, with its translations. Call `EasyLocalization.ensureInitialized()`
/// before showing it.
class QirshApp extends StatelessWidget {
  const QirshApp({super.key});

  @override
  Widget build(BuildContext context) => EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ar')],
    path: 'assets/translations',
    fallbackLocale: const Locale('en'),
    useOnlyLangCode: true,
    // The chosen language lives in the database with the other settings.
    saveLocale: false,
    child: const _App(),
  );
}

class _App extends ConsumerWidget {
  const _App();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Before onboarding the phone's language is used; after it, the saved one.
    ref.listen(settingsProvider, (_, next) {
      final language = next.value?.language;
      if (language != null && language != context.locale.languageCode) {
        context.setLocale(Locale(language));
      }
    });
    final settings = ref.watch(settingsProvider);
    return MaterialApp(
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
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: switch (settings) {
        AsyncData(value: null) => const OnboardingScreen(),
        AsyncData() => const HomeScreen(),
        AsyncError(:final error) => Scaffold(
          body: Center(child: Text('$error')),
        ),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      },
    );
  }
}
