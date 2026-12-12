import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/money.dart';

/// First launch: pick the Default Currency and the language. Finishing it
/// creates the Cash Wallet, and the app switches to Home on its own.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  String? _currency;

  @override
  Widget build(BuildContext context) {
    // The app is already in the language picked here (or the phone's).
    final language = context.locale.languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('welcome'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownMenu<String>(
            label: Text(context.tr('defaultCurrency')),
            expandedInsets: EdgeInsets.zero,
            enableFilter: true,
            requestFocusOnTap: true,
            onSelected: (c) => setState(() => _currency = c),
            dropdownMenuEntries: [
              for (final c in Money.currencies)
                DropdownMenuEntry(value: c, label: c),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('language'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              // Each language is named in itself.
              ButtonSegment(value: 'ar', label: Text('العربية')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {language},
            onSelectionChanged: (s) => context.setLocale(Locale(s.single)),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: _currency == null
                ? null
                : () => ref
                      .read(settingsRepositoryProvider)
                      .completeOnboarding(
                        defaultCurrency: _currency!,
                        language: language,
                      ),
            child: Text(context.tr('start')),
          ),
        ],
      ),
    );
  }
}
