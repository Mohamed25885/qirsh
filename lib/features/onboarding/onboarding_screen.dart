import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/languages.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/money.dart';

/// First launch: pick the Default Currency, the language and the digits. Finishing it
/// creates the Cash Wallet, and the app switches to Home on its own.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  String? _currency;
  bool _saving = false;

  Future<void> _start() async {
    // Checked here as well as on the button: a second tap can arrive before
    // the disabled button is drawn.
    if (_saving) return;
    setState(() => _saving = true);
    // On success the app switches to Home on its own.
    final saved = await saveOrShowError(context, () async {
      // Keeps the language shown now, even if it was only the phone's.
      await context.setLocale(context.locale);
      await ref
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: _currency!);
    });
    if (!saved && mounted) setState(() => _saving = false);
  }

  Future<void> _pickCurrency() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _CurrencySheet(),
    );
    if (picked != null) setState(() => _currency = picked);
  }

  @override
  Widget build(BuildContext context) {
    // The app is already in the language picked here (or the phone's).
    final language = context.locale.languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('welcome'))),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          SectionCaption(context.tr('defaultCurrency')),
          // A sheet that only picks on an explicit tap: the DropdownMenu this
          // replaces could select its first entry before the user chose.
          InkWell(
            key: const Key('defaultCurrency'),
            borderRadius: BorderRadius.circular(12),
            onTap: _pickCurrency,
            child: InputDecorator(
              decoration: const InputDecoration(
                suffixIcon: Icon(Icons.arrow_drop_down),
              ),
              isEmpty: _currency == null,
              child: Text(_currency ?? ''),
            ),
          ),
          SectionCaption(context.tr('language')),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              for (final MapEntry(key: code, value: name)
                  in supportedLanguages.entries)
                ButtonSegment(value: code, label: Text(name)),
            ],
            selected: {language},
            onSelectionChanged: (s) => context.setLocale(Locale(s.single)),
          ),
          SectionCaption(context.tr('digits')),
          // Shown as themselves, so they read the same in every language.
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('123')),
              ButtonSegment(value: true, label: Text('١٢٣')),
            ],
            selected: {ref.watch(arabicIndicDigitsProvider).value ?? false},
            onSelectionChanged: (s) =>
                ref.read(arabicIndicDigitsProvider.notifier).set(s.single),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: _currency == null || _saving ? null : _start,
            child: Text(context.tr('start')),
          ),
        ],
      ),
    );
  }
}

/// Every currency, filtered by what the user types. Returns the tapped code.
class _CurrencySheet extends StatefulWidget {
  const _CurrencySheet();

  @override
  State<_CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<_CurrencySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toUpperCase();
    final matches = [
      for (final c in Money.currencies)
        if (c.contains(query)) c,
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: true,
                decoration: InputDecoration(
                  hintText: context.tr('searchCurrency'),
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (text) => setState(() => _query = text),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final c in matches)
                    ListTile(
                      title: Text(c),
                      onTap: () => Navigator.of(context).pop(c),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
