import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/app_localizations.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/settings/settings_provider.dart';

class QirshApp extends ConsumerWidget {
  const QirshApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final language = settings.value?.language;
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      // Before onboarding, follow the phone's language.
      locale: language == null ? null : Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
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
