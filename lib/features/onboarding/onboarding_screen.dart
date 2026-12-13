import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/languages.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/segmented_control.dart';
import '../../data/providers.dart';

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
      builder: (_) => const CurrencySheet(),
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
          CaptionedField(
            caption: context.tr('defaultCurrency'),
            // A sheet that only picks on an explicit tap: the DropdownMenu
            // this replaces could select its first entry before the user
            // chose.
            child: InkWell(
              key: const Key('defaultCurrency'),
              borderRadius: BorderRadius.circular(12),
              onTap: _pickCurrency,
              child: InputDecorator(
                // A hint, so the empty picker reads as one to tap.
                decoration: InputDecoration(
                  hintText: context.tr('chooseCurrency'),
                  suffixIcon: const Icon(Icons.arrow_drop_down),
                ),
                isEmpty: _currency == null,
                child: Text(_currency ?? ''),
              ),
            ),
          ),
          CaptionedField(
            caption: context.tr('language'),
            child: SegmentedControl<String>(
              options: [
                for (final MapEntry(key: code, value: name)
                    in supportedLanguages.entries)
                  SegmentedOption(code, name),
              ],
              selected: language,
              onChanged: (code) => context.setLocale(Locale(code)),
            ),
          ),
          CaptionedField(
            caption: context.tr('digits'),
            // Shown as themselves, so they read the same in every language.
            child: SegmentedControl<bool>(
              options: const [
                SegmentedOption(false, '123'),
                SegmentedOption(true, '١٢٣'),
              ],
              selected: ref.arabicIndic,
              onChanged: (on) =>
                  ref.read(arabicIndicDigitsProvider.notifier).set(on),
            ),
          ),
          const SizedBox(height: 32),
          PillButton(
            label: context.tr('start'),
            onPressed: _currency == null || _saving ? null : _start,
          ),
        ],
      ),
    );
  }
}
