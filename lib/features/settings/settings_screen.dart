import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/device_preferences.dart';
import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/languages.dart';
import '../../core/motion/motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/confirm_sheet.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/picker_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/money.dart';
import '../../domain/number_marks.dart';
import '../app_lock/app_lock_providers.dart';
import '../budgets/budgets_providers.dart';
import '../budgets/budgets_screen.dart';
import '../entries/entries_providers.dart';
import '../inbox/bank_messages.dart';
import '../installments/installment_plans_screen.dart';
import '../installments/installments_providers.dart';
import '../manage/manage_categories_screen.dart';
import '../manage/manage_tags_screen.dart';
import '../models/model_controller.dart';
import '../models/models_screen.dart';
import '../people/people_screen.dart';
import '../recurring/recurring_rules_screen.dart';
import '../reminders/reminder_permission.dart';
import '../trips/trips_providers.dart';
import '../trips/trips_screen.dart';
import 'bank_messages_screen.dart';
import 'iphone_bank_setup_screen.dart';
import 'saved_answers_screen.dart';
import 'security_screen.dart';

/// The Number format's two forced styles, shown as a sample number.
const _commaSample = '1,000.50', _dotSample = '1.000,50';

/// A sample number as a label: Western digits and marks whatever the Digits
/// setting says (it shows which marks each option writes), and one
/// left-to-right run so it reads the same in Arabic.
String _sample(String number) => '$ltrIsolateStart$number$ltrIsolateEnd';

const _themeOptions = [
  (ThemeMode.system, 'themeSystem'),
  (ThemeMode.dark, 'themeDark'),
  (ThemeMode.light, 'themeLight'),
];

/// Settings: Money settings (synced, ADR 0011), Manage, This phone (Device
/// preferences), Security and backup (Backup not built yet) and About.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MotionPageRoute<void>(builder: (_) => screen));

  /// Asks for the new currency first, then says what the change does with
  /// that currency named, and saves only on confirm.
  Future<void> _changeDefault(
    BuildContext context,
    WidgetRef ref,
    String current,
    String? display,
  ) async {
    final picked = await _pickCurrency(context, selected: current);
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
    String? selected,
  }) => showCurrencySheet(
    context,
    allowNone: none,
    exclude: exclude,
    selected: selected,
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

  Future<void> _pickLanguage(BuildContext context) async {
    final picked = await showPickerSheet<String>(
      context,
      title: context.tr('language'),
      selected: context.locale.languageCode,
      options: [
        for (final MapEntry(:key, :value) in supportedLanguages.entries)
          (value: key, label: value.name, leading: null),
      ],
    );
    if (picked != null && context.mounted) {
      await context.setLocale(Locale(picked.value));
    }
  }

  Future<void> _setReminders(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    await ref.read(remindersEnabledProvider.notifier).set(on);
    // Turning on asks the phone for permission, if it was never asked.
    if (on && context.mounted) await askToRemindOnce(context, ref);
  }

  /// One Inbox Reminder: its switch and, while it is on, its time (ADR 0067).
  List<Widget> _inboxReminder(
    BuildContext context,
    WidgetRef ref,
    AsyncNotifierProvider<PhonePreference<InboxReminder>, InboxReminder>
    provider,
    String name,
    IconData icon,
  ) {
    final saved = ref.watch(provider).value;
    if (saved == null) return const [];
    final (:hour, :minute, :on) = saved;
    final time = TimeOfDay(hour: hour, minute: minute);
    return [
      ToggleRow(
        key: Key(name),
        icon: icon,
        title: context.tr(name),
        subtitle: context.tr('${name}Hint'),
        value: on,
        onChanged: (on) => ref.read(provider.notifier).set((
          hour: hour,
          minute: minute,
          on: on,
        )),
      ),
      if (on)
        NavRow(
          key: Key('${name}Time'),
          icon: Icons.schedule,
          title: context.tr('time'),
          value: ref.digits(
            '${'$hour'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')}',
          ),
          chevron: false,
          onTap: () async {
            final picked = await showMotionTimePicker(
              context: context,
              initialTime: time,
            );
            if (picked == null || !context.mounted) return;
            await ref.read(provider.notifier).set((
              hour: picked.hour,
              minute: picked.minute,
              on: true,
            ));
          },
        ),
    ];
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
    // It lets no app read SMS: Shortcuts hands them over (ADR 0033).
    final iPhone = Theme.of(context).platform == TargetPlatform.iOS;
    final settings = ref.watch(settingsProvider).value;
    final theme = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final reminders = ref.watch(remindersEnabledProvider).value ?? true;
    final budgetRow = ref.watch(monthlyBudgetProvider).value;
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
              // Budgets (#15): the Monthly Budget and the Limits.
              NavRow(
                key: const Key('settingsBudgets'),
                icon: Icons.savings_outlined,
                title: context.tr('budgets'),
                subtitle: context.tr('budgetsHint'),
                value: budgetRow == null
                    ? null
                    : moneyShortLine(
                        Money(budgetRow.amount, budgetRow.currency),
                        Localizations.localeOf(context).toLanguageTag(),
                        arabicIndic: ref.arabicIndic,
                        marks: ref.marks,
                      ),
                onTap: () => openBudgets(context),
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
              NavRow(
                key: const Key('settingsTrips'),
                icon: Icons.flight_outlined,
                title: context.tr('trips'),
                value: count(ref.watch(tripsProvider).value?.length),
                onTap: () => _open(context, const TripsScreen()),
              ),
              NavRow(
                key: const Key('settingsPeople'),
                icon: Icons.group_outlined,
                title: context.tr('people'),
                value: count(
                  ref
                      .watch(paybacksProvider)
                      .where((p) => p.open.isNotEmpty)
                      .length,
                ),
                onTap: () => _open(context, const PeopleScreen()),
              ),
              // Installment Plans (#11).
              NavRow(
                key: const Key('settingsInstallmentPlans'),
                icon: Icons.percent,
                title: context.tr('installmentPlans'),
                value: count(ref.watch(installmentPlansProvider).value?.length),
                onTap: () => _open(context, const InstallmentPlansScreen()),
              ),
            ],
          ),
          _caption(context, context.tr('settingsReading')),
          InsetGroupedRows(
            children: [
              NavRow(
                key: const Key('settingsModels'),
                icon: Icons.memory,
                title: context.tr('models.title'),
                value: context.tr(
                  ref.watch(modelBetaProvider).value ?? false
                      ? 'appLockOn'
                      : 'appLockOff',
                ),
                onTap: () => _open(context, const ModelsScreen()),
              ),
              NavRow(
                key: const Key('settingsBankMessages'),
                icon: Icons.sms_outlined,
                title: context.tr('bankMessages'),
                value: iPhone
                    ? null
                    : context.tr(
                        ref.watch(bankMessagesWorkProvider)
                            ? 'appLockOn'
                            : 'appLockOff',
                      ),
                onTap: () => _open(
                  context,
                  iPhone
                      ? const IphoneBankSetupScreen()
                      : const BankMessagesScreen(),
                ),
              ),
              NavRow(
                key: const Key('settingsSavedAnswers'),
                icon: Icons.lightbulb_outline,
                title: context.tr('savedAnswers.title'),
                onTap: () => _open(context, const SavedAnswersScreen()),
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
                key: const Key('settingsDigits'),
                icon: Icons.pin_outlined,
                title: context.tr('digits'),
                labels: const ['123', '١٢٣'],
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
                key: const Key('settingsNumberFormat'),
                icon: Icons.numbers,
                title: context.tr('numberFormat'),
                labels: [
                  context.tr('numberFormatDefault'),
                  _sample(_commaSample),
                  _sample(_dotSample),
                ],
                caption: ref.marks == NumberMarks.standard
                    ? context.tr('numberFormatCaption')
                    : null,
                child: SegmentedControl<NumberMarks>(
                  options: [
                    SegmentedOption(
                      NumberMarks.standard,
                      context.tr('numberFormatDefault'),
                    ),
                    SegmentedOption(NumberMarks.comma, _sample(_commaSample)),
                    SegmentedOption(NumberMarks.dot, _sample(_dotSample)),
                  ],
                  selected: ref.marks,
                  onChanged: (m) =>
                      ref.read(numberMarksProvider.notifier).set(m),
                ),
              ),
              _ChoiceRow(
                key: const Key('settingsTheme'),
                icon: Icons.brightness_6_outlined,
                title: context.tr('theme'),
                labels: [for (final (_, key) in _themeOptions) context.tr(key)],
                child: SegmentedControl<ThemeMode>(
                  options: [
                    for (final (mode, key) in _themeOptions)
                      SegmentedOption(mode, context.tr(key)),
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
              if (reminders) ...[
                ..._inboxReminder(
                  context,
                  ref,
                  inboxEveningProvider,
                  'inboxEvening',
                  Icons.nights_stay_outlined,
                ),
                ..._inboxReminder(
                  context,
                  ref,
                  inboxMorningProvider,
                  'inboxMorning',
                  Icons.wb_sunny_outlined,
                ),
              ],
              ToggleRow(
                key: const Key('settingsUpcomingTrip'),
                icon: Icons.flight_takeoff,
                title: context.tr('upcomingTripRow'),
                subtitle: context.tr('upcomingTripRowHint'),
                value: ref.watch(upcomingTripCardProvider).value ?? true,
                onChanged: (on) =>
                    ref.read(upcomingTripCardProvider.notifier).set(on),
              ),
            ],
          ),
          _caption(context, context.tr('settingsSecurity')),
          InsetGroupedRows(
            children: [
              NavRow(
                key: const Key('settingsAppLock'),
                icon: Icons.lock_outline,
                title: context.tr('appLock'),
                value: context.tr(
                  ref.watch(appLockProvider).isOn ? 'appLockOn' : 'appLockOff',
                ),
                onTap: () => _open(context, const SecurityScreen()),
              ),
              NavRow(
                key: const Key('settingsBackup'),
                icon: Icons.shield_outlined,
                title: context.tr('backup'),
                onTap: () => _open(context, const SecurityScreen()),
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

/// A row with a title and a segmented choice, on one line as the canvas
/// draws it. Only when the title and the control don't both fit (a small
/// phone, large text) does the control drop to a line under the title.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    super.key,
    required this.icon,
    required this.title,
    required this.labels,
    required this.child,
    this.caption,
  });

  final IconData icon;
  final String title;

  /// The segments' labels, to know how wide the control needs to be.
  final List<String> labels;
  final Widget child;

  /// A muted line under the row.
  final String? caption;

  double _width(BuildContext context, String text, TextStyle style) =>
      (TextPainter(
        text: TextSpan(
          text: text,
          // As Text does for the phone's own bold text setting.
          style: MediaQuery.boldTextOf(context)
              ? style.copyWith(fontWeight: FontWeight.bold)
              : style,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout()).width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final segment = theme.textTheme.labelLarge!.copyWith(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    // The segments share the widest label's width: 8 padding in the tray and
    // 16 inside each segment (SegmentedControl).
    final control =
        8 +
        labels.length *
            (16 +
                labels
                    // Rounded up: a hair too narrow would break a word.
                    .map((l) => _width(context, l, segment).ceilToDouble() + 1)
                    .reduce((a, b) => a > b ? a : b));
    final heading = Row(
      children: [
        Icon(icon, size: 22, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: theme.textTheme.bodyLarge)),
      ],
    );
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: LayoutBuilder(
        builder: (context, box) {
          final titleWidth = _width(context, title, theme.textTheme.bodyLarge!);
          // Icon and gaps: 22 + 12 before the title, 12 before the control.
          final inline = box.maxWidth >= 22 + 12 + titleWidth + 12 + control;
          if (!inline) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [heading, const SizedBox(height: 8), child],
            );
          }
          return Row(
            children: [
              Expanded(child: heading),
              const SizedBox(width: 12),
              SizedBox(width: control, child: child),
            ],
          );
        },
      ),
    );
    final caption = this.caption;
    if (caption == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(50, 0, 16, 10),
          child: Text(
            caption,
            style: theme.textTheme.bodySmall!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
