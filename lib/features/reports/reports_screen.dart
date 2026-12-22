import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/number_marks.dart';
import '../../core/theme.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/category_amount_row.dart';
import '../../core/widgets/month_switcher.dart';
import '../../core/widgets/segmented_control.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/budget.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../../domain/report.dart';
import '../../domain/installment_plan.dart';
import '../accounts/account_display.dart';
import '../budgets/budgets_providers.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';
import '../installments/installments_providers.dart';
import 'reports_providers.dart';

/// The Reports tab (canvas Reports, ADR 0048): the month by Category, money in
/// and out, what went into Goals, an Account's balance over time and what is
/// owed on Credit Cards.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _accountId;

  bool get _rtl => Directionality.of(context) == TextDirection.rtl;

  /// Time runs from the start side, which fl_chart doesn't know about.
  List<T> _ordered<T>(List<T> items) => _rtl ? items.reversed.toList() : items;

  String get _locale => Localizations.localeOf(context).toLanguageTag();

  String _line(Money m) => moneyShortLine(
    m,
    _locale,
    arabicIndic: ref.arabicIndic,
    marks: ref.marks,
  );

  /// Refunds above spending are money back, said in words, as on Home.
  String _spent(Money m) =>
      m.minorUnits < 0 ? '${_line(-m)} ${context.tr('moneyBack')}' : _line(m);

  String _month(CalendarDay m, {bool short = false}) => short
      ? (DateFormat.LLL(
          _locale,
        )..useNativeDigits = false).format(DateTime(m.year, m.month))
      : formatMonth(
          m,
          _locale,
          now: ref.read(currentMonthDayProvider),
          arabicIndicDigits: ref.arabicIndic,
        );

  TextStyle get _muted => Theme.of(context).textTheme.bodySmall!.copyWith(
    fontSize: 12,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );

  @override
  Widget build(BuildContext context) {
    final by = ref.watch(reportGroupingProvider);
    final month = ref.watch(reportMonthProvider);
    final range = ref.watch(reportRangeProvider);
    final report = ref.watch(categoryReportProvider);
    final flows = ref.watch(monthFlowsProvider);
    final goals = ref.watch(goalsReportProvider);
    final accounts = ref.watch(balancesProvider).value ?? <AccountBalance>[];
    final account =
        accounts.where((b) => b.account.id == _accountId).firstOrNull ??
        accounts.firstOrNull;
    final owed = ref.watch(cardsOwedProvider);
    final grouping = context.tr('reportBy.${by.name}');

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav.reports'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          MonthSwitcher(
            id: 'reportMonth',
            month: month,
            label: _month(month),
            first: range.first,
            last: range.last,
            onChanged: ref.read(reportMonthProvider.notifier).set,
          ),
          const SizedBox(height: 8),
          SegmentedControl<ReportGrouping>(
            options: [
              for (final g in ReportGrouping.values)
                SegmentedOption(g, context.tr('reportGroup.${g.name}')),
            ],
            selected: by,
            onChanged: ref.read(reportGroupingProvider.notifier).set,
          ),
          if (report != null) ...[
            SectionCaption(
              context.tr('monthByCategory', args: [_month(month), grouping]),
            ),
            ..._byCategory(report, month, by),
          ],
          if (flows != null) ...[
            SectionCaption(
              [
                ref.digits(context.tr('inVsOut', args: ['$reportMonths'])),
                grouping,
              ].join(' · '),
            ),
            ..._inAndOut(flows),
          ],
          if (goals != null &&
              (goals.rows.isNotEmpty || goals.uncounted > 0)) ...[
            SectionCaption(context.tr('putIntoGoals', args: [_month(month)])),
            ..._goals(goals),
          ],
          if (account != null) ...[
            SectionCaption(
              context.tr(
                'accountBalances',
                args: [
                  isolate(accountWithCard(context, ref, account.account)),
                  context.tr('reportBy.paidDate'),
                ],
              ),
            ),
            _balances(account),
            const SizedBox(height: 16),
            ChipRow(
              children: [
                for (final b in accounts)
                  AccountChip(
                    key: Key('reportAccount.${b.account.id}'),
                    icon: accountIcon(b.account.type),
                    name: b.account.type == AccountType.cashWallet
                        ? '${accountWithCard(context, ref, b.account)} · '
                              '${b.account.currency}'
                        : isolate(accountWithCard(context, ref, b.account)),
                    selected: b.account.id == account.account.id,
                    onPressed: () => setState(() => _accountId = b.account.id),
                  ),
              ],
            ),
          ],
          if (owed.isNotEmpty) ...[
            SectionCaption(context.tr('owedOnCards')),
            InsetGroupedRows(
              children: [for (final card in owed) ..._owed(card)],
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _notes(int uncounted, {bool approximate = false}) => [
    for (final note in [
      if (uncounted > 0)
        context.tr('entriesNotCounted', args: [ref.digits('$uncounted')]),
      if (approximate) context.tr('approximateTotals'),
    ])
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
        child: Text(note, style: _muted),
      ),
  ];

  /// A row's name and look.
  ({String name, CategoryStyle look}) _kind(SpendingKind kind) {
    if (kind.installments) {
      return (
        name: context.tr('kind.installment'),
        look: (
          icon: Icons.percent,
          colour: Theme.of(context).colorScheme.primary,
        ),
      );
    }
    final category = categoryById(
      ref.watch(categoriesProvider).value ?? [],
      kind.categoryId,
    );
    return (
      name: category == null
          ? context.tr('categoryName.other')
          : categoryLabel(context, category),
      look: category?.look ?? categoryStyleOf('other', null, null),
    );
  }

  List<Widget> _byCategory(
    CategoryReport report,
    CalendarDay month,
    ReportGrouping by,
  ) {
    final notes = _notes(report.uncounted, approximate: report.approximate);
    if (report.rows.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: Text(context.tr('nothingSpent'), style: _muted),
        ),
        ...notes,
      ];
    }
    final now = ref.watch(currentMonthDayProvider).firstOfMonth;
    // A Limit is this month's, and compared by Paid Date (ADR 0037).
    final limits = {
      if (month == now && by == ReportGrouping.paidDate)
        for (final l in ref.watch(limitRowsProvider))
          if (l.kind == LimitKind.category &&
              l.limit.currency == report.total.currency)
            l.targetId: l.limit,
    };
    final largest = max(report.rows.first.amount.minorUnits, 1);
    return [
      _donut(report),
      const SizedBox(height: 16),
      InsetGroupedRows(
        children: [
          for (final r in report.rows)
            CategoryAmountRow(
              key: Key(
                'reportCategory.'
                '${r.kind.installments ? 'installments' : r.kind.categoryId}',
              ),
              look: _kind(r.kind).look,
              name: _kind(r.kind).name,
              percent: r.amount.minorUnits <= 0
                  ? null
                  : ref.digits(
                      context.tr(
                        'percent',
                        args: ['${report.percentOf(r.amount)}'],
                      ),
                    ),
              amount: _spent(r.amount),
              part:
                  max(r.amount.minorUnits, 0) /
                  (limits[r.kind.categoryId]?.minorUnits ?? largest),
              limit: switch (limits[r.kind.categoryId]) {
                null => null,
                final limit when limit.minorUnits < r.amount.minorUnits => (
                  text: context.tr(
                    'overLimit',
                    args: [
                      _line(
                        Money(
                          r.amount.minorUnits - limit.minorUnits,
                          limit.currency,
                        ),
                      ),
                    ],
                  ),
                  over: true,
                ),
                final limit => (
                  text: context.tr('ofLimit', args: [_line(limit)]),
                  over: false,
                ),
              },
            ),
        ],
      ),
      ...notes,
    ];
  }

  Widget _donut(CategoryReport report) {
    final theme = Theme.of(context);
    final slices = _ordered([
      for (final r in report.rows)
        if (r.amount.minorUnits > 0) r,
    ]);
    final all = slices.fold(0, (sum, r) => sum + r.amount.minorUnits);
    return Semantics(
      container: true,
      label: [
        '${context.tr('reportSpent')} ${_spent(report.total)}',
        for (final r in report.rows)
          '${_kind(r.kind).name} ${_spent(r.amount)}',
      ].join(', '),
      excludeSemantics: true,
      child: SizedBox(
        key: const Key('reportDonut'),
        height: 232,
        child: Stack(
          alignment: Alignment.center,
          children: [
            PieChart(
              PieChartData(
                startDegreeOffset: -90,
                centerSpaceRadius: 62,
                sectionsSpace: slices.length > 1 ? 3 : 0,
                pieTouchData: PieTouchData(enabled: false),
                sections: [
                  for (final r in slices)
                    PieChartSectionData(
                      value: r.amount.minorUnits.toDouble(),
                      color: _kind(r.kind).look.colour,
                      radius: 18,
                      showTitle: false,
                      badgePositionPercentageOffset: 1.95,
                      // On a thin slice the icons would lie on each other.
                      badgeWidget: r.amount.minorUnits / all < 0.04
                          ? null
                          : CategoryCircle(_kind(r.kind).look, radius: 13),
                    ),
                ],
              ),
              duration: Motion.duration(context, Motion.short),
            ),
            SizedBox(
              width: 108,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    child: Text(context.tr('reportSpent'), style: _muted),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _spent(report.total),
                      key: const Key('reportTotal'),
                      style: theme.textTheme.headlineSmall!.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _inAndOut(FlowReport report) {
    final flows = report.months;
    final scheme = Theme.of(context).colorScheme;
    const green = QirshColours.green;
    final shown = _ordered(flows);
    BarChartRodData rod(Money m, Color colour, double fill) => BarChartRodData(
      // A month with more back than spent has no bar.
      toY: max(m.minorUnits, 0) * fill,
      width: 12,
      color: colour,
      borderRadius: BorderRadius.circular(3),
    );
    final top = flows.fold(
      1,
      (t, f) => [t, f.income.minorUnits, f.out.minorUnits].reduce(max),
    );
    Widget legend(Color colour, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        CircleAvatar(radius: 4, backgroundColor: colour),
        Flexible(child: Text(text, style: _muted)),
      ],
    );
    final external = [
      for (final f in flows)
        if (f.externalIn.minorUnits > 0)
          context.tr(
            'amountInMonth',
            args: [_line(f.externalIn), _month(f.month, short: true)],
          ),
    ];
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            legend(green, context.tr('moneyInIncome')),
            legend(scheme.primary, context.tr('moneyOut')),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Semantics(
        container: true,
        excludeSemantics: true,
        label: [
          for (final f in flows)
            '${_month(f.month)}: ${context.tr('moneyIn')} ${_line(f.income)}, '
                '${context.tr('moneyOut')} ${_spent(f.out)}',
        ].join('. '),
        child: SizedBox(
          key: const Key('reportFlows'),
          height: 140,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Motion.duration(context, Motion.fill),
            curve: Motion.emphasizedDecelerate,
            builder: (context, fill, _) => BarChart(
              BarChartData(
                maxY: top.toDouble(),
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                titlesData: _months([for (final f in shown) f.month]),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    maxContentWidth: 200,
                    getTooltipColor: (_) => scheme.surfaceContainerHighest,
                    getTooltipItem: (_, x, rod, _) => BarTooltipItem(
                      rod.color == green
                          ? _line(shown[x].income)
                          : _spent(shown[x].out),
                      _muted.copyWith(color: scheme.onSurface),
                      textDirection: Directionality.of(context),
                    ),
                  ),
                ),
                barGroups: [
                  for (final (x, f) in shown.indexed)
                    BarChartGroupData(
                      x: x,
                      barsSpace: 3,
                      barRods: _ordered([
                        rod(f.income, green, fill),
                        rod(f.out, scheme.primary, fill),
                      ]),
                    ),
                ],
              ),
              duration: Duration.zero,
            ),
          ),
        ),
      ),
      if (external.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            context.tr('externalApart', args: [external.join(' · ')]),
            key: const Key('reportExternal'),
            style: _muted,
          ),
        ),
      ..._notes(report.uncounted, approximate: report.approximate),
    ];
  }

  /// Put into Goals: never part of money in or out (ADR 0026).
  List<Widget> _goals(GoalsReport report) {
    final names = ref.watch(goalAccountNamesProvider).value ?? const {};
    String moved(Money m) => m.minorUnits < 0
        ? context.tr('goalTakenOut', args: [_line(-m)])
        : _line(m);
    return [
      if (report.rows.isNotEmpty) ...[
        Padding(
          key: const Key('reportGoalsTotal'),
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: report.total.minorUnits < 0
              ? Text(
                  moved(report.total),
                  style: Theme.of(context).textTheme.titleLarge,
                )
              : BigMoney(report.total, size: 34),
        ),
        InsetGroupedRows(
          children: [
            for (final r in report.rows)
              Padding(
                key: Key('reportGoal.${r.accountId}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  spacing: 14,
                  children: [
                    Icon(
                      accountIcon(AccountType.goalAccount),
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    Expanded(child: Text(names[r.accountId] ?? '')),
                    Flexible(
                      child: Text(moved(r.amount), textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
        child: Text(context.tr('putIntoGoalsNote'), style: _muted),
      ),
      ..._notes(report.uncounted, approximate: report.approximate),
    ];
  }

  /// Month names under a chart, and nothing on its other sides.
  FlTitlesData _months(List<CalendarDay> months) => FlTitlesData(
    leftTitles: const AxisTitles(),
    topTitles: const AxisTitles(),
    rightTitles: const AxisTitles(),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        interval: 1,
        reservedSize: 28,
        // A line's chart asks at its own edges too, between months.
        getTitlesWidget: (x, meta) => x != x.roundToDouble()
            ? const SizedBox.shrink()
            : SideTitleWidget(
                meta: meta,
                child: SizedBox(
                  width: 48,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _month(months[x.round()], short: true),
                      style: _muted.copyWith(fontSize: 11),
                    ),
                  ),
                ),
              ),
      ),
    ),
  );

  Widget _balances(AccountBalance account) {
    final scheme = Theme.of(context).colorScheme;
    final points = ref.watch(
      accountBalancesOverTimeProvider(account.account.id),
    );
    if (points.isEmpty) return const SizedBox(height: 120);
    final shown = _ordered(points);
    final amounts = [for (final p in points) p.balance.minorUnits];
    final low = amounts.reduce(min), high = amounts.reduce(max);
    // Room for the line's own width, and for a balance that never moved.
    final room = max((high - low) * 0.12, 1.0);
    String said(Money m) =>
        account.account.type.owesBelowZero && m.minorUnits < 0
        ? '${_line(-m)} ${context.tr('owed')}'
        : _line(m);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: [for (final p in points) '${_month(p.month)}: ${said(p.balance)}']
          .join('. '),
      child: SizedBox(
        key: const Key('reportBalances'),
        height: 150,
        child: LineChart(
          LineChartData(
            minX: -0.4,
            maxX: shown.length - 0.6,
            minY: low - room,
            maxY: high + room,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(
              border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
            ),
            titlesData: _months([for (final p in shown) p.month]),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                maxContentWidth: 200,
                getTooltipColor: (_) => scheme.surfaceContainerHighest,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    LineTooltipItem(
                      said(shown[s.spotIndex].balance),
                      _muted.copyWith(color: scheme.onSurface),
                      textDirection: Directionality.of(context),
                    ),
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: [
                  for (final (x, p) in shown.indexed)
                    FlSpot(x.toDouble(), p.balance.minorUnits.toDouble()),
                ],
                color: scheme.primary,
                barWidth: 2.5,
                dotData: FlDotData(
                  // The end of the line: where it stands.
                  checkToShowDot: (spot, _) =>
                      spot.x == (_rtl ? 0 : shown.length - 1),
                  getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                    radius: 4,
                    color: scheme.primary,
                    strokeWidth: 0,
                  ),
                ),
              ),
            ],
          ),
          duration: Motion.duration(context, Motion.short),
        ),
      ),
    );
  }

  List<Widget> _owed(CardOwed card) {
    final payments = ref.watch(installmentPaymentsProvider).value ?? const [];
    final due = formatDay(
      DateTime(card.due.year, card.due.month, card.due.day),
      _locale,
      arabicIndicDigits: ref.arabicIndic,
    );
    return [
      if (card.owed.minorUnits > 0)
        _OwedRow(
          key: Key('reportOwed.${card.card.account.id}'),
          icon: Icons.credit_card,
          name: isolate(accountWithCard(context, ref, card.card.account)),
          note: context.tr('cardDueOn', args: [due]),
          amount: '${_line(card.owed)} ${context.tr('owed')}',
        ),
      for (final (:plan, :owed) in card.plans)
        _OwedRow(
          key: Key('reportOwed.${plan.id}'),
          icon: Icons.percent,
          name: isolate(plan.name),
          note: context.tr(
            'leftOf',
            args: [
              ref.digits('${installmentsLeft(plan, payments)}'),
              ref.digits('${plan.months}'),
            ],
          ),
          amount: '${_line(owed)} ${context.tr('owed')}',
        ),
    ];
  }
}

class _OwedRow extends StatelessWidget {
  const _OwedRow({
    super.key,
    required this.icon,
    required this.name,
    required this.note,
    required this.amount,
  });

  final IconData icon;
  final String name;
  final String note;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          Icon(icon, size: 22, color: theme.colorScheme.primary),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  note,
                  style: theme.textTheme.bodySmall!.copyWith(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              amount,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyLarge!.copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
