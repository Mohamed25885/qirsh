import 'dart:math';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/currency_names.dart';
import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/languages.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/coin_mark.dart';
import '../../core/widgets/qirsh_mark.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/radio_option.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/step_dots.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/money.dart';
import '../app_lock/pin_flow_screen.dart';

const _quickCurrencies = ['EGP', 'USD', 'EUR', 'SAR', 'AED'];
const _steps = 3;

/// The 26 light heading of steps 2 and 3.
TextStyle _headingStyle(ThemeData theme) => theme.textTheme.headlineSmall!
    .copyWith(fontSize: 26, fontWeight: FontWeight.w300, height: 1.3);

/// The space above the coin so that it sits [canvas] from the screen's top
/// on the 844-high canvas, less what is already above it ([above], and the
/// status bar). It shrinks with a shorter screen so 320x568 still has room
/// for the pinned Continue.
double _topGap(BuildContext context, double canvas, {double above = 0}) {
  final media = MediaQuery.of(context);
  final scale = (media.size.height / 844).clamp(0.0, 1.0);
  return max(8, canvas * scale - media.padding.top - above);
}

/// First launch, in three steps: Welcome and language, Default Currency and
/// digits, and a suggestion to lock the app. The language and digits are
/// Device preferences, saved as soon as they are picked (ADR 0011); the
/// Default Currency is a Money setting, saved with the Cash Wallet when the
/// last step ends. The app then switches to Home on its own.
class OnboardingScreen extends ConsumerStatefulWidget {
  /// [suggestion] is the currency, and the name of the country it came from,
  /// that the phone's network points to. It is chosen to begin with and
  /// named under the field.
  // shortcut: nothing passes a suggestion yet; Location-Based Currency (#21)
  // supplies it from app.dart.
  const OnboardingScreen({super.key, this.suggestion});

  final ({String currency, String country})? suggestion;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  // Egypt's, as on the canvas, until a suggestion says otherwise.
  late String _currency = widget.suggestion?.currency ?? 'EGP';
  bool _saving = false;

  void _go(int step) => setState(() => _step = step);

  Future<void> _finish() async {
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
          .completeOnboarding(defaultCurrency: _currency);
    });
    if (!saved && mounted) setState(() => _saving = false);
  }

  /// Sets a PIN, then ends as "Not now" does. Closing the PIN steps stays
  /// here.
  Future<void> _setPin() async {
    if (await showPinFlow(context, PinFlow.set) && mounted) await _finish();
  }

  Future<void> _pickCurrency() async {
    final picked = await showCurrencySheet(context, selected: _currency);
    if (picked != null) setState(() => _currency = picked);
  }

  @override
  Widget build(BuildContext context) {
    final (body, actions) = switch (_step) {
      0 => (_welcome(context), _continueButton(1)),
      1 => (_currencyStep(context), _continueButton(2)),
      _ => (_lockStep(context), _lockButtons(context)),
    };
    return PopScope(
      // The phone's back goes to the step before, not out of the app.
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(_step - 1);
      },
      child: Scaffold(
        appBar: _step == 0
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                leading: BackButton(onPressed: () => _go(_step - 1)),
              ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: body,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StepDots(count: _steps, current: _step),
                    const SizedBox(height: 18),
                    ...actions,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _continueButton(int next) => [
    PillButton(label: context.tr('continue'), onPressed: () => _go(next)),
  ];

  Widget _welcome(BuildContext context) {
    final theme = Theme.of(context);
    // The app is already in the language picked here (or the phone's).
    final language = context.locale.languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: _topGap(context, 96)),
        const Center(child: QirshMark(size: 88)),
        const SizedBox(height: 24),
        Text(
          context.tr('appTitle'),
          textAlign: TextAlign.center,
          style: theme.textTheme.displaySmall!.copyWith(
            fontSize: 34,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: Text(
              context.tr('tagline'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge!.copyWith(height: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 16),
        CaptionedField(
          caption: context.tr('language'),
          child: Column(
            children: [
              for (final MapEntry(key: code, value: lang)
                  in supportedLanguages.entries) ...[
                RadioOption(
                  title: lang.name,
                  subtitle: lang.direction,
                  selected: code == language,
                  onTap: () => context.setLocale(Locale(code)),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _currencyStep(BuildContext context) {
    final theme = Theme.of(context);
    final language = context.locale.languageCode;
    final suggestion = widget.suggestion;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.tr('countTitle'), style: _headingStyle(theme)),
        const SizedBox(height: 8),
        Text(
          context.tr('countHint'),
          style: theme.textTheme.bodyMedium!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        CaptionedField(
          caption: context.tr('defaultCurrency'),
          // A sheet that only picks on an explicit tap.
          child: InkWell(
            key: const Key('defaultCurrency'),
            borderRadius: BorderRadius.circular(12),
            onTap: _pickCurrency,
            child: InputDecorator(
              decoration: InputDecoration(
                suffixIcon: Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    _currency,
                    style: theme.textTheme.bodyLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (currencyName(_currency, language) case final name?) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (suggestion != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                Icon(
                  Icons.public,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    context.tr(
                      'suggestedFromNetwork',
                      args: [isolate(suggestion.country)],
                    ),
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final code in _quickCurrencies)
              ChoiceChip(
                label: Text(code),
                showCheckmark: false,
                selected: _currency == code,
                onSelected: (_) => setState(() => _currency = code),
              ),
          ],
        ),
        CaptionedField(
          caption: context.tr('digits'),
          // Shown as themselves, so they read the same in every language.
          child: SegmentedControl<bool>(
            options: [
              SegmentedOption(false, context.tr('digitsWestern')),
              SegmentedOption(true, context.tr('digitsArabicIndic')),
            ],
            selected: ref.arabicIndic,
            onChanged: (on) =>
                ref.read(arabicIndicDigitsProvider.notifier).set(on),
          ),
        ),
        const SizedBox(height: 10),
        InsetGroupedRows(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('preview'),
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BigMoney(Money(785000, _currency), size: 26),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _lockStep(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: _topGap(context, 120, above: kToolbarHeight)),
        const CoinMark(icon: Icons.shield_outlined),
        const SizedBox(height: 24),
        Text(
          context.tr('lockTitle'),
          textAlign: TextAlign.center,
          style: _headingStyle(theme),
        ),
        const SizedBox(height: 10),
        Text(
          context.tr('lockBody'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge!.copyWith(height: 1.55),
        ),
        const SizedBox(height: 32),
        InsetGroupedRows(
          children: [
            NavRow(
              icon: Icons.lock_outline,
              title: context.tr('lockPin'),
              chevron: false,
            ),
            NavRow(
              icon: Icons.fingerprint,
              title: context.tr('lockFingerprint'),
              chevron: false,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 12, 28, 16),
          child: Text(
            context.tr('lockAnyTime'),
            textAlign: TextAlign.center,
            style: muted,
          ),
        ),
      ],
    );
  }

  List<Widget> _lockButtons(BuildContext context) => [
    PillButton(
      label: context.tr('setPin'),
      onPressed: _saving ? null : _setPin,
    ),
    const SizedBox(height: 10),
    PillButton(
      label: context.tr('notNow'),
      kind: PillKind.ghost,
      onPressed: _saving ? null : _finish,
    ),
  ];
}
