import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/add_chip.dart';
import '../../core/widgets/amount_restyler.dart';
import '../../core/widgets/captioned_field.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/currency_sheet.dart';
import '../../core/widgets/hero_amount_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/goal.dart';
import '../../domain/money.dart';
import '../../domain/trip.dart';
import '../budgets/budgets_providers.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../goals/goal_use.dart';
import '../goals/goal_widgets.dart';
import '../goals/goals_providers.dart';
import 'trips_providers.dart';

/// New Trip (canvas `NewTrip`), and the same form to edit [trip].
class TripFormScreen extends ConsumerStatefulWidget {
  const TripFormScreen({super.key, this.trip});

  final Trip? trip;

  @override
  ConsumerState<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends ConsumerState<TripFormScreen> {
  late final _name = TextEditingController(text: widget.trip?.name);
  final _budget = HeroAmountController();
  final _daily = TextEditingController();
  late CalendarDay? _start = widget.trip?.start;
  late CalendarDay? _end = widget.trip?.end;
  late String? _budgetCurrency = widget.trip?.currency;
  late final List<String> _currencies = [...?widget.trip?.currencies];
  late final List<String> _offered = [..._currencies];

  /// Only what the user ticked or unticked; the rest is as saved.
  final _ticks = <String, bool>{};
  int _shown = 8;
  bool _saving = false;

  /// The Goal whose target became the Trip Budget.
  String? _goalId;

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    if (trip?.budget case final budget?) _budget.text = ref.amountText(budget);
    if (trip?.dailyBudget case final daily?) {
      _daily.text = ref.amountText(daily);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    _daily.dispose();
    super.dispose();
  }

  Future<void> _pickDay({required bool start}) async {
    final today = ref.read(currentMonthDayProvider);
    final first = start ? CalendarDay(2000, 1, 1) : _start ?? today;
    final at = (start ? _start : _end) ?? _start ?? today;
    final picked = await showMotionDatePicker(
      context: context,
      initialDate: _date(at < first ? first : at),
      firstDate: _date(first),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    final day = CalendarDay.of(picked);
    setState(() {
      if (!start) {
        _end = day;
        return;
      }
      // A Trip that moves keeps its length.
      final from = _start, to = _end;
      if (from != null && to != null) {
        _end = day.plusDays(from.daysUntil(to));
      } else if (to != null && to < day) {
        _end = day;
      }
      _start = day;
    });
  }

  /// What [field] holds, or null when it is empty or no amount above zero.
  Money? _typed(TextEditingController field, String currency) {
    final money = ref.parseMoney(field.text, currency);
    return money == null || money.minorUnits <= 0 ? null : money;
  }

  static DateTime _date(CalendarDay d) => DateTime(d.year, d.month, d.day);

  Future<void> _addCurrency() async {
    final picked = await showCurrencySheet(context);
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() {
      if (!_offered.contains(picked)) _offered.add(picked);
      if (!_currencies.contains(picked)) _currencies.add(picked);
    });
  }

  Future<void> _save(Money? budget, Money? daily, String? goalId) async {
    setState(() => _saving = true);
    final saved = await saveOrShowError(
      context,
      () => ref
          .read(tripsRepositoryProvider)
          .save(
            id: widget.trip?.id,
            name: _name.text,
            start: _start!,
            end: _end,
            budget: budget,
            dailyBudget: daily,
            currencies: _currencies,
            goalId: goalId,
            // Whatever the start is now: moving it must not undo a tick.
            add: {
              for (final MapEntry(:key, :value) in _ticks.entries)
                if (value) key,
            },
            remove: {
              for (final MapEntry(:key, :value) in _ticks.entries)
                if (!value) key,
            },
          ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.of(context).pop();
    } else {
      setState(() => _saving = false);
    }
  }

  Future<void> _delete(Trip trip) async {
    final sure = await showConfirmDialog(
      context,
      title: context.tr('deleteConfirm', args: [isolate(trip.name)]),
      message: context.tr('deleteTripBody'),
    );
    if (!sure || !mounted) return;
    final deleted = await saveOrShowError(
      context,
      () => ref.read(tripsRepositoryProvider).delete(trip.id),
    );
    // Back past the Trip's own screen, which has nothing left to show.
    if (deleted && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      fontSize: 13,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final trip = widget.trip;
    final today = ref.watch(currentMonthDayProvider);
    final home = ref.watch(settingsProvider).value?.defaultCurrency ?? 'EGP';
    final currency = _budgetCurrency ?? home;
    // Either may be left empty, but what is typed must be an amount.
    final budget = _typed(_budget, currency);
    final daily = _typed(_daily, currency);
    final wrong =
        budget == null && _budget.text.trim().isNotEmpty ||
        daily == null && _daily.text.trim().isNotEmpty;
    final start = _start, end = _end;
    final locale = Localizations.localeOf(context).toLanguageTag();
    String day(CalendarDay d) =>
        formatDay(_date(d), locale, arabicIndicDigits: ref.arabicIndic);
    String money(Money m) => moneyShortLine(
      m,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );

    // Only its days matter here.
    final draft = start == null
        ? null
        : Trip(
            id: trip?.id ?? '',
            name: _name.text,
            start: start,
            end: end,
            dailyBudget: Money(1, currency),
            endedOn: trip?.endedOn,
          );
    final trips = ref.watch(tripsProvider).value;
    final clash = draft == null
        ? null
        : (trips?.where((t) => t.id != trip?.id && t.overlaps(draft)).toList()
                ?..sort((a, b) => b.start.daysUntil(a.start)))
              ?.firstOrNull;

    final choices = ref
        .watch(
          preTripChoicesProvider((
            start: start ?? today.plusDays(1),
            tripId: trip?.id,
          )),
        )
        .value;
    bool ticked(EntryItem e) =>
        _ticks[e.id] ?? (trip != null && e.tripId == trip.id);
    // What is already on the Trip is never hidden behind "Show more".
    final rows = [
      for (final (i, e) in (choices ?? const <EntryItem>[]).indexed)
        if (i < _shown || ticked(e)) e,
    ];
    // The Goals saved for a Trip that isn't created yet: the one with this
    // Trip's name if there is one.
    final waiting = [
      if (trip == null && trips != null)
        for (final g in ref.watch(goalProgressProvider))
          if (g.goal.trip != null &&
              liveTripLink(ref, g.goal.trip)!.tripId == null)
            g,
    ];
    final named = [
      for (final g in waiting)
        if (g.goal.name.toLowerCase() == _name.text.trim().toLowerCase()) g,
    ];
    final offered = named.isEmpty ? waiting : named;
    // The one whose target is still the Trip Budget, else the one named so.
    final used = waiting.where(
      (g) => g.goal.id == _goalId && g.goal.target == budget,
    );
    final goalId = used.followedBy(named).firstOrNull?.goal.id;
    final canSave =
        !_saving &&
        _name.text.trim().isNotEmpty &&
        draft != null &&
        trips != null &&
        clash == null &&
        !wrong &&
        (daily != null || budget != null && end != null);
    final days = draft?.days;
    final all = daily == null || days == null
        ? null
        : Money(daily.minorUnits * days, currency);
    final tooMuch =
        all != null && budget != null && all.minorUnits > budget.minorUnits;

    Widget dayField(
      String key,
      String caption,
      CalendarDay? value,
      bool from,
    ) => CaptionedField(
      caption: context.tr(caption),
      child: Semantics(
        button: true,
        child: InkWell(
          key: Key(key),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _pickDay(start: from),
          child: InputDecorator(
            decoration: InputDecoration(
              // The × takes its place, so the date keeps to one line.
              prefixIcon: from || value == null
                  ? const Icon(Icons.calendar_today_outlined, size: 18)
                  : null,
              suffixIcon: from || value == null
                  ? null
                  : IconButton(
                      key: const Key('clearTripEnd'),
                      tooltip: context.tr('noEndDate'),
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _end = null),
                    ),
            ),
            child: Text(
              value == null
                  ? context.tr(from ? 'pickADay' : 'noEndDate')
                  : day(value),
              style: value == null ? muted : null,
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('closeTrip'),
          tooltip: context.tr('close'),
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(context.tr(trip == null ? 'newTrip' : 'editTrip')),
        actions: [
          if (trip != null)
            IconButton(
              key: const Key('deleteTrip'),
              tooltip: context.tr('delete'),
              color: theme.colorScheme.error,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(trip),
            ),
        ],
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
                      caption: context.tr('tripName'),
                      child: TextFormField(
                        key: const Key('tripName'),
                        controller: _name,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    // Side by side only where both dates fit on one line.
                    LayoutBuilder(
                      builder: (context, box) {
                        final starts = dayField(
                          'tripStart',
                          'tripStarts',
                          start,
                          true,
                        );
                        final ends = dayField(
                          'tripEnd',
                          'tripEnds',
                          end,
                          false,
                        );
                        final wide =
                            box.maxWidth >=
                            MediaQuery.textScalerOf(context).scale(310);
                        return wide
                            ? Row(
                                // Level, even when one date takes two lines.
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: starts),
                                  const SizedBox(width: 10),
                                  Expanded(child: ends),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [starts, ends],
                              );
                      },
                    ),
                    if (clash != null || days != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: clash == null
                            ? Text(
                                ref.digits(context.plural('dayCount', days!)),
                                style: muted,
                              )
                            : Text(
                                // Open itself, it only has to end in time.
                                end == null && clash.start > start!
                                    ? context.tr(
                                        'tripNeedsEnd',
                                        args: [
                                          isolate(clash.name),
                                          day(clash.start),
                                        ],
                                      )
                                    : clash.lastCovered == null
                                    ? context.tr(
                                        'tripOverlapOpen',
                                        args: [isolate(clash.name)],
                                      )
                                    : context.tr(
                                        'tripOverlap',
                                        args: [
                                          isolate(clash.name),
                                          '${day(clash.start)} – ${day(clash.lastCovered!)}',
                                        ],
                                      ),
                                key: const Key('tripOverlap'),
                                style: theme.inputDecorationTheme.errorStyle,
                              ),
                      ),
                    for (final g in offered)
                      _FromGoal(
                        g,
                        onUse: () => setState(() {
                          _goalId = g.goal.id;
                          _budgetCurrency = g.goal.target.currency;
                          _budget.text = ref.amountText(g.goal.target);
                        }),
                      ),
                    SectionCaption(context.tr('tripBudgetOptional')),
                    HeroAmountField(
                      key: const Key('tripBudget'),
                      controller: _budget,
                      currency: currency,
                      currencyKey: const Key('tripCurrency'),
                      onCurrency: () async {
                        final picked = await showCurrencySheet(
                          context,
                          selected: currency,
                        );
                        if (picked == null || picked.isEmpty || !mounted) {
                          return;
                        }
                        setState(() => _budgetCurrency = picked);
                      },
                      hintText: ref.digits('0'),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (offered.isNotEmpty)
                      Text(context.tr('orTypeYourOwn'), style: muted),
                    if (budget != null && currency != home)
                      TodaysEquivalent(budget, home),
                    CaptionedField(
                      caption: context.tr(
                        end == null ? 'dailyBudget' : 'dailyBudgetOptional',
                      ),
                      child: AmountRestyler(
                        controller: _daily,
                        currency: currency,
                        onRestyled: () => setState(() {}),
                        child: TextFormField(
                          key: const Key('tripDaily'),
                          controller: _daily,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [ref.moneyFormatter(currency)],
                          textDirection: TextDirection.ltr,
                          textAlign: numberAlign(context),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            prefixIcon: CurrencyPrefix(currency),
                            prefixIconConstraints: const BoxConstraints(),
                            hintText: ref.digits('0'),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: tooMuch
                          ? Text(
                              ref.digits(
                                context.plural(
                                  'dailyBudgetTooMuch',
                                  days!,
                                  args: [ref.digits('$days')],
                                  namedArgs: {'total': money(all)},
                                ),
                              ),
                              key: const Key('dailyTooMuch'),
                              style: theme.inputDecorationTheme.errorStyle,
                            )
                          : Text(
                              context.tr(
                                end == null
                                    ? 'dailyBudgetNeeded'
                                    : 'dailyBudgetHint',
                              ),
                              style: muted,
                            ),
                    ),
                    SectionCaption(context.tr('tripCurrencies')),
                    ChipRow(
                      inset: 20,
                      children: [
                        for (final c in {..._offered, currency, home})
                          FilterChip(
                            key: Key('tripUses.$c'),
                            label: Text(c),
                            selected: _currencies.contains(c),
                            onSelected: (on) => setState(
                              () => on
                                  ? _currencies.add(c)
                                  : _currencies.remove(c),
                            ),
                          ),
                        AddChip(label: context.tr('add'), onTap: _addCurrency),
                      ],
                    ),
                    SectionCaption(context.tr('preTripExpenses')),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(context.tr('preTripNote'), style: muted),
                    ),
                    if (rows.isNotEmpty)
                      InsetGroupedRows(
                        children: [
                          for (final e in rows)
                            _PreTripRow(
                              e,
                              currency: currency,
                              date: day(e.paidDate),
                              ticked: ticked(e),
                              onChanged: (on) =>
                                  setState(() => _ticks[e.id] = on),
                            ),
                        ],
                      )
                    else if (choices != null)
                      Text(context.tr('noPreTrip'), style: muted),
                    if (choices != null && choices.length > rows.length)
                      TextButton(
                        key: const Key('morePreTrip'),
                        onPressed: () => setState(() => _shown += 20),
                        child: Text(context.tr('showMore')),
                      ),
                    const SizedBox(height: 16),
                    Text(context.tr('oneOffNote'), style: muted),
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
                key: const Key('saveTrip'),
                label: context.tr(trip == null ? 'createTrip' : 'save'),
                onPressed: canSave ? () => _save(budget, daily, goalId) : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A Goal for a Trip that isn't created yet: its target can be the Trip
/// Budget (canvas `NewTripGoal`).
class _FromGoal extends ConsumerWidget {
  const _FromGoal(this.progress, {required this.onUse});

  final GoalProgress progress;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final say = GoalText(context, ref);
    final goal = progress.goal;
    final saved = progress.saved;
    return Container(
      key: Key('fromGoal.${goal.id}'),
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 12,
            children: [
              const GoalTile(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('fromYourGoal', args: [isolate(goal.name)]),
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (saved != null)
                      Text(
                        '${say.of(saved, goal.target, about: progress.converted)}'
                        ' · ${context.tr('goalStatus.${progress.status!.name}')}',
                        style: theme.textTheme.bodySmall!.copyWith(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PillButton(
            key: Key('useAsBudget.${goal.id}'),
            kind: PillKind.outlined,
            label: context.tr('useAsBudget', args: [say.money(goal.target)]),
            onPressed: onUse,
          ),
        ],
      ),
    );
  }
}

/// "≈ EGP 74,100 at today's rate" under an amount; nothing without a rate.
class TodaysEquivalent extends ConsumerWidget {
  const TodaysEquivalent(this.amount, this.currency, {super.key});

  final Money amount;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref
        .watch(
          dayRateProvider((
            from: amount.currency,
            to: currency,
            day: ref.watch(currentMonthDayProvider),
          )),
        )
        .value;
    if (rate == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        children: [
          DisplayCurrencyLine(amount, currency: currency, rate: rate.rate),
          Text(
            context.tr('atTodaysRate'),
            style: theme.textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// An Expense to tick as a Pre-trip Expense: what it is in the Trip Budget's
/// currency, with the amount paid under it when that is another.
class _PreTripRow extends ConsumerWidget {
  const _PreTripRow(
    this.entry, {
    required this.currency,
    required this.date,
    required this.ticked,
    required this.onChanged,
  });

  final EntryItem entry;
  final String currency;
  final String date;
  final bool ticked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref
        .watch(entryValueProvider((entryId: entry.id, currency: currency)))
        .value;
    final category = categoryById(
      ref.watch(categoriesProvider).value ?? [],
      entry.categoryId,
    );
    return MergeSemantics(
      child: InkWell(
        key: Key('preTrip.${entry.id}'),
        onTap: () => onChanged(!ticked),
        child: Row(
          children: [
            Expanded(
              child: EntryRow(
                category: category?.builtIn,
                style: category?.look,
                title: entry.title,
                subtitle: date,
                amount: value ?? entry.paid,
                original: entry.paid,
                // The checkbox brings space of its own.
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 0, 8),
              ),
            ),
            Checkbox(value: ticked, onChanged: (on) => onChanged(on ?? false)),
          ],
        ),
      ),
    );
  }
}
