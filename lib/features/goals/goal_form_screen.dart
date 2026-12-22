import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/account_sheet.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/day_field.dart';
import '../../core/widgets/delete_button.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/goals_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../budgets/budgets_providers.dart';
import '../entries/add_entry_screen.dart';
import '../entries/entries_providers.dart';
import 'goal_widgets.dart';
import 'goals_providers.dart';

/// New Goal, and the same form to edit [goal]. Where the money is kept is
/// chosen once (ADR 0051).
class GoalFormScreen extends ConsumerStatefulWidget {
  const GoalFormScreen({super.key, this.goal});

  final Goal? goal;

  @override
  ConsumerState<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends ConsumerState<GoalFormScreen> {
  late final _name = TextEditingController(text: widget.goal?.name);
  final _target = HeroAmountController();
  final _affordable = TextEditingController();
  late CalendarDay? _date = widget.goal?.date;
  late String _currency =
      widget.goal?.target.currency ??
      ref.read(settingsProvider).value?.defaultCurrency ??
      'EGP';
  late String _keptIn = _currency;
  late String? _parentId = widget.goal?.parentId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    if (goal == null) return;
    _target.text = ref.amountText(goal.target);
    if (goal.affordable case final money?) {
      _affordable.text = ref.amountText(money);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _affordable.dispose();
    super.dispose();
  }

  Future<void> _pickDate(CalendarDay today) async {
    final picked = await pickDay(context, _date ?? today, first: today);
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickParent(List<AccountBalance> homes) async {
    final picked = await showAccountSheet(
      context,
      entries: [
        for (final b in homes)
          AccountSheetEntry(account: b.account, balance: b.balance),
      ],
      selectedId: _parentId,
    );
    if (picked != null && mounted) setState(() => _parentId = picked);
  }

  Future<void> _pickKeptIn() async {
    final picked = await showCurrencySheet(context, selected: _keptIn);
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() => _keptIn = picked);
  }

  Future<void> _save({
    required Money target,
    required Money? affordable,
    required String keptIn,
    required String? parentId,
    required GoalCheck? check,
  }) async {
    GoalPlan? plan = (date: _date!, affordable: affordable);
    if (check?.fixes(affordable) != null) {
      plan = await _askAboutPlan(check!, affordable!);
      if (plan == null || !mounted) return;
    }
    final (:date, affordable: amount) = plan;
    setState(() => _saving = true);
    final repo = ref.read(goalsRepositoryProvider);
    final id = widget.goal?.id;
    final saved = await saveOrShowError(
      context,
      () => id == null
          ? repo.create(
              name: _name.text,
              target: target,
              date: date,
              affordable: amount,
              keptIn: keptIn,
              parentId: parentId,
            )
          : repo.update(
              id,
              name: _name.text,
              target: target,
              date: date,
              affordable: amount,
            ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  /// Says the plan doesn't add up and offers both ways out. It never blocks:
  /// the plan can be saved as it is. Null when the sheet is only closed.
  Future<GoalPlan?> _askAboutPlan(GoalCheck check, Money affordable) =>
      showQirshSheet<GoalPlan>(
        context,
        builder: (_) => _PlanWarning(
          name: _name.text.trim(),
          check: check,
          affordable: affordable,
        ),
      );

  Future<void> _delete(Goal goal) async {
    final account = (ref.read(allBalancesProvider).value ?? [])
        .where((b) => b.account.id == goal.accountId)
        .firstOrNull;
    if (account == null) return;
    final name = isolate(goal.name);
    if (account.balance.minorUnits != 0) {
      final move = await showBlockedDialog(
        context,
        title: context.tr('goalEmptyFirst', args: [name]),
        message: context.tr(
          'settleBody',
          args: [name, GoalText(context, ref).money(account.balance)],
        ),
        actionLabel: context.tr('moveMoney'),
      );
      if (move && mounted) {
        await Navigator.of(context).push(
          MotionPageRoute<void>(
            builder: (_) =>
                AddEntryScreen(account: account.account, startAsTransfer: true),
          ),
        );
      }
      return;
    }
    final entries = await ref
        .read(accountsRepositoryProvider)
        .entryCount(goal.accountId);
    if (!mounted) return;
    final sure = await showConfirmDialog(
      context,
      title: context.tr('deleteConfirm', args: [name]),
      message: ref.digits(context.plural('deleteAccountBody', entries)),
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrShowError(
      context,
      () => ref.read(goalsRepositoryProvider).delete(goal.id),
    );
    // Back past the Goal's own screen, which has nothing left to show.
    if (deleted && mounted) {
      Navigator.of(context)
        ..pop()
        ..pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final goal = widget.goal;
    final say = GoalText(context, ref);
    final today = ref.watch(currentMonthDayProvider);
    // A Goal Account sits under a Bank Account or a Cash Wallet only.
    final homes = [
      for (final b in ref.watch(balancesProvider).value ?? <AccountBalance>[])
        if (b.account.type != AccountType.creditCard) b,
    ];
    final parent = homes
        .where((b) => b.account.id == _parentId)
        .firstOrNull
        ?.account;
    final facts = goal == null
        ? null
        : (ref.watch(goalsProvider).value ?? const <GoalFacts>[])
              .where((f) => f.goal.id == goal.id)
              .firstOrNull;
    final keptIn = facts?.balance.currency ?? parent?.currency ?? _keptIn;
    final target = ref.parseMoney(_target.text, _currency);
    final affordable = ref.parseMoney(_affordable.text, _currency);
    final date = _date;
    final nothing = Money(0, keptIn);
    final check = target == null || date == null
        ? null
        : goalProgress(
            (key) => ref.watch(dayRateProvider(key)).value?.rate,
            (
              goal: Goal(
                id: '',
                name: '',
                accountId: '',
                target: target,
                date: date,
              ),
              balance: facts?.balance ?? nothing,
              start: facts?.start ?? nothing,
              arrived: facts?.arrived ?? nothing,
            ),
            today,
          ).check;
    final canSave =
        !_saving &&
        _name.text.trim().isNotEmpty &&
        target != null &&
        date != null &&
        (affordable != null || _affordable.text.trim().isEmpty) &&
        (goal == null || facts != null);
    final parentName = parent == null
        ? null
        : isolate(accountPickerName(context, parent));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('closeGoal'),
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(context.tr(goal == null ? 'newGoal' : 'editGoal')),
      ),
      body: Column(
        children: [
          Expanded(
            child: BottomFade(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CaptionedField(
                      caption: context.tr('name'),
                      child: TextFormField(
                        key: const Key('goalName'),
                        controller: _name,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    SectionCaption(context.tr('goalTarget')),
                    HeroAmountField(
                      key: const Key('goalTarget'),
                      controller: _target,
                      currency: _currency,
                      currencyKey: const Key('goalCurrency'),
                      onCurrency: () async {
                        final picked = await showCurrencySheet(
                          context,
                          selected: _currency,
                        );
                        if (picked == null || picked.isEmpty || !mounted) {
                          return;
                        }
                        setState(() => _currency = picked);
                      },
                      hintText: ref.digits('0'),
                      onChanged: (_) => setState(() {}),
                    ),
                    _PickField(
                      key: const Key('goalDate'),
                      caption: context.tr('goalDate'),
                      text: date == null
                          ? null
                          : formatDay(
                              DateTime(date.year, date.month, date.day),
                              Localizations.localeOf(context).toLanguageTag(),
                              year: true,
                              arabicIndicDigits: ref.arabicIndic,
                            ),
                      hint: context.tr('pickADay'),
                      icon: Icons.calendar_today_outlined,
                      onTap: () => _pickDate(today),
                    ),
                    if (check != null &&
                        !check.isLate &&
                        check.needed.minorUnits > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: InsetGroupedRows(
                          children: [
                            Padding(
                              key: const Key('goalNeeds'),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.tr(
                                      'goalNeeds',
                                      args: [say.money(check.needed)],
                                    ),
                                    style: theme.textTheme.bodyLarge!.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(say.months(check), style: muted),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    CaptionedField(
                      caption: context.tr('goalAffordable'),
                      child: AmountRestyler(
                        controller: _affordable,
                        currency: _currency,
                        onRestyled: () => setState(() {}),
                        child: TextFormField(
                          key: const Key('goalAffordable'),
                          controller: _affordable,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [ref.moneyFormatter(_currency)],
                          textDirection: TextDirection.ltr,
                          textAlign: numberAlign(context),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            prefixIcon: CurrencyPrefix(_currency),
                            prefixIconConstraints: const BoxConstraints(),
                            hintText: ref.digits('0'),
                          ),
                        ),
                      ),
                    ),
                    if (goal == null) ...[
                      _PickField(
                        key: const Key('goalParent'),
                        caption: context.tr('goalUnderAccount'),
                        text: parentName,
                        hint: context.tr('none'),
                        icon: Icons.chevron_right,
                        onTap: () => _pickParent(homes),
                        onClear: () => setState(() => _parentId = null),
                      ),
                      // Under an Account it is in that Account's currency.
                      _PickField(
                        key: const Key('goalKeptIn'),
                        caption: context.tr('goalKeptIn'),
                        text: parentName == null
                            ? keptIn
                            : context.tr(
                                'goalKeptLike',
                                args: [keptIn, parentName],
                              ),
                        hint: '',
                        icon: parent == null
                            ? Icons.chevron_right
                            : Icons.lock_outline,
                        onTap: parent == null ? _pickKeptIn : null,
                      ),
                      const SizedBox(height: 16),
                      InfoBanner(
                        icon: accountIcon(AccountType.goalAccount),
                        text: parentName == null
                            ? context.tr('goalKeptNoteAlone')
                            : context.tr('goalKeptNote', args: [parentName]),
                      ),
                    ] else ...[
                      const SizedBox(height: 20),
                      InsetGroupedRows(
                        children: [
                          NavRow(
                            icon: Icons.lock_outline,
                            title: parentName == null
                                ? context.tr('goalLocked', args: [keptIn])
                                : context.tr(
                                    'goalLockedUnder',
                                    args: [keptIn, parentName],
                                  ),
                            subtitle: context.tr('goalLockedNote'),
                            chevron: false,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      DeletePillButton(
                        key: const Key('deleteGoal'),
                        label: context.tr('deleteGoal'),
                        onPressed: () => _delete(goal),
                      ),
                    ],
                    const SizedBox(height: kBottomFade + 16),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PillButton(
                key: const Key('saveGoal'),
                label: context.tr(goal == null ? 'saveGoal' : 'save'),
                onPressed: canSave
                    ? () => _save(
                        target: target,
                        affordable: affordable,
                        keptIn: keptIn,
                        parentId: parent?.id,
                        check: check,
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A caption over an outlined row that opens a picker. With a value and
/// [onClear], an × empties it.
class _PickField extends StatelessWidget {
  const _PickField({
    super.key,
    required this.caption,
    required this.text,
    required this.hint,
    required this.icon,
    required this.onTap,
    this.onClear,
  });

  final String caption;
  final String? text;
  final String hint;
  final IconData icon;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return CaptionedField(
      caption: caption,
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: InputDecorator(
            decoration: InputDecoration(
              suffixIcon: text != null && onClear != null
                  ? IconButton(
                      tooltip: context.tr('none'),
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: onClear,
                    )
                  : Icon(icon, size: 18, color: muted),
            ),
            child: Text(
              text ?? hint,
              style: text == null ? TextStyle(color: muted) : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanWarning extends ConsumerWidget {
  const _PlanWarning({
    required this.name,
    required this.check,
    required this.affordable,
  });

  final String name;
  final GoalCheck check;
  final Money affordable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final amber = theme.colorScheme.errorContainer;
    final say = GoalText(context, ref);
    void done(GoalPlan plan) => Navigator.of(context).pop(plan);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: amber.withAlpha(0x2E),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.calendar_today_outlined, color: amber),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('goalPlanTitle'),
            style: theme.textTheme.titleLarge!.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context.tr(
              'goalPlanBody',
              args: [
                isolate(name),
                say.money(check.needed),
                say.day(check.date),
                say.money(affordable),
              ],
            ),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          PlanFixes(check: check, affordable: affordable, onPicked: done),
          const SizedBox(height: 8),
          PillButton(
            key: const Key('saveAsIs'),
            kind: PillKind.ghost,
            label: context.tr('goalSaveAsIs'),
            onPressed: () => done((date: check.date, affordable: affordable)),
          ),
        ],
      ),
    );
  }
}
