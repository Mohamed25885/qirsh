import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/device_preferences.dart';
import '../../core/digits.dart';
import '../../core/languages.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/radio_option.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../entries/entries_providers.dart';
import '../manage/manage_categories_screen.dart';
import '../manage/manage_tags_screen.dart';
import '../recurring/recurring_rules_screen.dart';
import '../reminders/reminder_permission.dart';

/// Settings: Money settings (synced, ADR 0011), Manage, This phone (Device
/// preferences), Security and backup (not built yet) and About.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  /// Asks for the new currency first, then says what the change does with
  /// that currency named, and saves only on confirm.
  Future<void> _changeDefault(
    BuildContext context,
    WidgetRef ref,
    String current,
    String? display,
  ) async {
    final picked = await _pickCurrency(context);
    if (picked == null || picked.isEmpty || picked == current) return;
    if (!context.mounted) return;
    final ok = await showConfirmSheet(
      context,
      title: context.tr('changeDefaultTitle'),
      message: [
        context.tr('changeDefaultMessage', args: [picked]),
        if (display == picked) context.tr('changeDefaultClears'),
      ].join(' '),
      confirmLabel: context.tr('changeDefaultConfirm', args: [picked]),
      cancelLabel: context.tr('cancel'),
      icon: Icons.currency_exchange,
    );
    if (!ok) return;
    await ref.read(settingsRepositoryProvider).setDefaultCurrency(picked);
  }

  Future<String?> _pickCurrency(
    BuildContext context, {
    bool none = false,
    String? exclude,
  }) => showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => CurrencySheet(allowNone: none, exclude: exclude),
  );

  /// The Default Currency is left out of the list: the two must differ.
  Future<void> _changeDisplay(
    BuildContext context,
    WidgetRef ref,
    String defaultCurrency,
  ) async {
    final picked = await _pickCurrency(
      context,
      none: true,
      exclude: defaultCurrency,
    );
    if (picked == null) return;
    await ref
        .read(settingsRepositoryProvider)
        .setDisplayCurrency(picked.isEmpty ? null : picked);
  }

  Future<void> _pickLanguage(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final MapEntry(:key, :value) in supportedLanguages.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: RadioOption(
                      title: value.name,
                      selected: context.locale.languageCode == key,
                      onTap: () async {
                        Navigator.of(sheet).pop();
                        await context.setLocale(Locale(key));
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

  Future<void> _setReminders(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    await ref.read(remindersEnabledProvider.notifier).set(on);
    // Turning on asks the phone for permission, if it was never asked.
    if (on && context.mounted) await askToRemindOnce(context, ref);
  }

  Widget _caption(BuildContext context, String title, [String? hint]) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCaption(title),
        if (hint != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 8),
            child: Text(
              hint,
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final theme = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final reminders = ref.watch(remindersEnabledProvider).value ?? true;
    final language = supportedLanguages[context.locale.languageCode];
    String? count(int? n) => n == null ? null : ref.digits('$n');
    final defaultCurrency = settings?.defaultCurrency ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _caption(
            context,
            context.tr('settingsMoney'),
            context.tr('settingsMoneyHint'),
          ),
          InsetGroupedRows(
            children: [
              NavRow(
                key: const Key('settingsDefaultCurrency'),
                icon: Icons.payments_outlined,
                title: context.tr('defaultCurrency'),
                subtitle: context.tr('defaultCurrencyHint'),
                value: defaultCurrency,
                onTap: () => _changeDefault(
                  context,
                  ref,
                  defaultCurrency,
                  settings?.displayCurrency,
                ),
              ),
              NavRow(
                key: const Key('settingsDisplayCurrency'),
                icon: Icons.public,
                title: context.tr('displayCurrency'),
                subtitle: context.tr('displayCurrencyHint'),
                value: settings?.displayCurrency ?? context.tr('none'),
                onTap: () => _changeDisplay(context, ref, defaultCurrency),
              ),
              ToggleRow(
                key: const Key('settingsLocation'),
                icon: Icons.location_on_outlined,
                title: context.tr('locationBasedCurrency'),
                subtitle: context.tr('locationBasedCurrencyHint'),
                value: settings?.locationBasedCurrency ?? false,
                onChanged: (on) => ref
                    .read(settingsRepositoryProvider)
                    .setLocationBasedCurrency(on),
              ),
            ],
          ),
          _caption(
            context,
            context.tr('settingsManage'),
            context.tr('settingsManageHint'),
          ),
          InsetGroupedRows(
            children: [
              NavRow(
                key: const Key('settingsCategories'),
                icon: Icons.category_outlined,
                title: context.tr('categories'),
                value: count(ref.watch(categoriesProvider).value?.length),
                onTap: () => _open(context, const ManageCategoriesScreen()),
              ),
              NavRow(
                key: const Key('settingsTags'),
                icon: Icons.sell_outlined,
                title: context.tr('tags'),
                value: count(ref.watch(tagsProvider).value?.length),
                onTap: () => _open(context, const ManageTagsScreen()),
              ),
              NavRow(
                key: const Key('settingsRecurring'),
                icon: Icons.event_repeat_outlined,
                title: context.tr('recurringRules'),
                value: count(ref.watch(recurringRulesProvider).value?.length),
                onTap: () => _open(context, const RecurringRulesScreen()),
              ),
            ],
          ),
          _caption(
            context,
            context.tr('settingsPhone'),
            context.tr('settingsPhoneHint'),
          ),
          InsetGroupedRows(
            children: [
              NavRow(
                key: const Key('settingsLanguage'),
                icon: Icons.translate,
                title: context.tr('language'),
                value: language?.name,
                onTap: () => _pickLanguage(context),
              ),
              _ChoiceRow(
                icon: Icons.pin_outlined,
                title: context.tr('digits'),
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
              _ChoiceRow(
                icon: Icons.brightness_6_outlined,
                title: context.tr('theme'),
                child: SegmentedControl<ThemeMode>(
                  options: [
                    SegmentedOption(
                      ThemeMode.system,
                      context.tr('themeSystem'),
                    ),
                    SegmentedOption(ThemeMode.dark, context.tr('themeDark')),
                    SegmentedOption(ThemeMode.light, context.tr('themeLight')),
                  ],
                  selected: theme,
                  onChanged: (m) => ref.read(themeModeProvider.notifier).set(m),
                ),
              ),
              ToggleRow(
                key: const Key('settingsReminders'),
                icon: Icons.notifications_outlined,
                title: context.tr('remindersRow'),
                subtitle: context.tr('remindersRowHint'),
                value: reminders,
                onChanged: (on) => _setReminders(context, ref, on),
              ),
            ],
          ),
          _caption(context, context.tr('settingsSecurity')),
          InsetGroupedRows(
            children: [
              // Disabled until App Lock (#17) and Backup (#18) exist.
              NavRow(
                key: const Key('settingsAppLock'),
                icon: Icons.lock_outline,
                title: context.tr('appLock'),
                value: context.tr('comingSoon'),
                chevron: false,
                enabled: false,
              ),
              NavRow(
                key: const Key('settingsBackup'),
                icon: Icons.shield_outlined,
                title: context.tr('backup'),
                value: context.tr('comingSoon'),
                chevron: false,
                enabled: false,
              ),
            ],
          ),
          const SizedBox(height: 16),
          InsetGroupedRows(
            children: [
              NavRow(
                key: const Key('settingsAbout'),
                icon: Icons.info_outline,
                title: context.tr('aboutQirsh'),
                value: context.tr(
                  'versionLabel',
                  args: [ref.digits(appVersion)],
                ),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: context.tr('appTitle'),
                  applicationVersion: appVersion,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              context.tr('settingsFooter'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row with a title and a segmented choice. The title takes what it needs
/// and the control the rest, so three segments still fit a small phone.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: theme.textTheme.bodyLarge)),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
