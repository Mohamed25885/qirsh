import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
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
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/segmented_control.dart';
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
import '../reminders/reminder_permission.dart';
import 'goal_use.dart';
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

  /// Null for a Goal by a date. It is chosen once.
  late GoalEvery? _every = widget.goal?.every;
  late String _currency =
      widget.goal?.target.currency ??
      ref.read(settingsProvider).value?.defaultCurrency ??
      'EGP';
  late String _keptIn = _currency;
  late String? _parentId = widget.goal?.parentId;
  late TripLink? _trip = widget.goal?.trip;
  late bool _notes = widget.goal?.notes ?? true;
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

  Future<void> _pickParent(List<AccountBalance> homes) async {
    final picked = await showAccountSheet(
      context,
      entries: [
        for (final b in homes)
          AccountSheetEntry(account: b.account, balance: b.balance),
      ],
      selectedId: _parentId,
      noneNote: context.tr('goalNoParentNote'),
    );
    if (picked == null || !mounted) return;
    setState(() => _parentId = picked.isEmpty ? null : picked);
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
    final every = _every;
    var date = every == null ? _date : null;
    var amount = every == null ? affordable : null;
    if (check?.fixes(affordable) != null) {
      final plan = await _askAboutPlan(check!, affordable!);
      if (plan == null || !mounted) return;
      date = plan.date;
      amount = plan.affordable;
    }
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
              every: every,
              started: every == null ? null : ref.read(currentMonthDayProvider),
              affordable: amount,
              keptIn: keptIn,
              parentId: parentId,
              trip: every == null ? _trip : null,
              notes: _notes,
            )
          : repo
                .update(
                  id,
                  name: _name.text,
                  target: target,
                  date: date,
                  affordable: amount,
                )
                .then((_) async {
                  if (_trip != widget.goal!.trip) await repo.link(id, _trip);
                  if (_notes != widget.goal!.notes) {
                    await repo.setNotes(id, _notes);
                  }
                }),
    );
    if (!mounted) return;
    if (saved) {
      if (_notes && !(widget.goal?.notes ?? false)) {
        await askToRemindOnce(context, ref);
        if (!mounted) return;
      }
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
    final accounts = ref.read(allBalancesProvider).value ?? [];
    AccountBalance? byId(String? id) =>
        accounts.where((b) => b.account.id == id).firstOrNull;
    final account = byId(goal.accountId);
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
            builder: (_) => AddEntryScreen(
              account: account.account,
              startAsTransfer: true,
              moveTo: byId(goal.parentId)?.account,
              moveTitle: goal.name,
            ),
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
    final every = _every;
    final date = every == null ? _date : null;
    final firstWeekday = ref.watch(firstWeekdayProvider);
    final nothing = Money(0, keptIn);
    final check = target == null || date == null
        ? null
        : goalProgress((key) => ref.watch(dayRateProvider(key)).value?.rate, (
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
            moves: const [],
          ), today).check;
    final canSave =
        !_saving &&
        _name.text.trim().isNotEmpty &&
        target != null &&
        (every != null ||
            date != null &&
                (affordable != null || _affordable.text.trim().isEmpty)) &&
        (goal == null || facts != null);
    final parentName = parent == null
        ? null
        : isolate(accountPickerName(context, parent));
    final tripRow = NavRow(
      key: const Key('goalTrip'),
      icon: Icons.flight_outlined,
      title: context.tr('goalForTripOptional'),
      value: tripLinkText(context, ref, _trip),
      onTap: () async {
        final picked = await pickTripLink(context, ref, _trip);
        if (picked != null && mounted) setState(() => _trip = picked.value);
      },
    );

    final name = _name.text.trim();
    final notesRow = GoalNotesRow(
      key: const Key('goalNotes'),
      every: every,
      value: _notes,
      onChanged: (on) => setState(() => _notes = on),
      put: every == null || target == null || name.isEmpty
          ? null
          : (name: name, amount: target),
    );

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
                    if (goal == null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: SegmentedControl<GoalEvery?>(
                          key: const Key('goalKind'),
                          selected: every,
                          onChanged: (kind) => setState(() => _every = kind),
                          options: [
                            SegmentedOption(null, context.tr('goalKindDate')),
                            SegmentedOption(
                              GoalEvery.week,
                              context.tr('goalKindWeek'),
                            ),
                            SegmentedOption(
                              GoalEvery.month,
                              context.tr('goalKindMonth'),
                            ),
                          ],
                        ),
                      ),
                    CaptionedField(
                      caption: context.tr('name'),
                      child: TextFormField(
                        key: const Key('goalName'),
                        controller: _name,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    SectionCaption(
                      context.tr(switch (every) {
                        null => 'goalTarget',
                        GoalEvery.week => 'goalEveryWeek',
                        GoalEvery.month => 'goalEveryMonth',
                      }),
                    ),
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
                    if (every != null)
                      Text(
                        every == GoalEvery.month
                            ? ref.digits(context.tr('goalMonthNote'))
                            : context.tr(
                                'goalWeekNote',
                                args: [
                                  say.weekday(firstWeekday),
                                  say.weekday(firstWeekday + 6),
                                ],
                              ),
                        style: muted,
                      )
                    else
                      DayField(
                        key: const Key('goalDate'),
                        caption: context.tr('goalDate'),
                        day: date,
                        first: today,
                        year: true,
                        icon: Icons.calendar_today_outlined,
                        onPicked: (day) => setState(() => _date = day),
                      ),
                    if (check != null &&
                        !check.isLate &&
                        check.status != GoalStatus.reached &&
                        check.needed.minorUnits > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: InsetGroupedRows(
                          children: [
                            Container(
                              key: const Key('goalNeeds'),
                              width: double.infinity,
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
                    if (every == null)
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
                      const SizedBox(height: 4),
                      SectionCaption(context.tr('goalKeptWhere')),
                      InsetGroupedRows(
                        children: [
                          NavRow(
                            key: const Key('goalParent'),
                            icon: accountIcon(AccountType.bankAccount),
                            title: context.tr('goalUnderAccount'),
                            value: parentName ?? context.tr('none'),
                            onTap: () => _pickParent(homes),
                          ),
                          // Under an Account it is in that Account's currency.
                          NavRow(
                            key: const Key('goalKeptIn'),
                            title: context.tr('goalKeptIn'),
                            value: parentName == null
                                ? keptIn
                                : context.tr(
                                    'goalKeptLike',
                                    args: [keptIn, parentName],
                                  ),
                            onTap: parent == null ? _pickKeptIn : null,
                            chevron: parent == null,
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                        child: Text(
                          parentName == null
                              ? context.tr('goalKeptNoteAlone')
                              : context.tr('goalKeptNote', args: [parentName]),
                          style: muted.copyWith(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 20),
                      InsetGroupedRows(
                        children: [notesRow, if (every == null) tripRow],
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
                          notesRow,
                          if (every == null) tripRow,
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
          Row(
            spacing: 12,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: amber.withAlpha(0x2E),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.calendar_today_outlined, color: amber),
              ),
              Expanded(
                child: Text(
                  context.tr('goalPlanTitle'),
                  style: theme.textTheme.titleLarge!.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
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
