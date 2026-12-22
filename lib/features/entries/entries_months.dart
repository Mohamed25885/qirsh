import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/theme.dart';
import '../../core/widgets/money_text.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/ledger.dart';
import 'entries_feed.dart';

/// The Entries tab's Calendar: [month] in weeks from Saturday, each day with
/// what was spent on it, in short. [picked] is outlined, today filled.
class EntriesCalendar extends ConsumerWidget {
  const EntriesCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.picked,
    required this.items,
    required this.currency,
    required this.onPick,
  });

  /// The month's first day.
  final CalendarDay month;
  final CalendarDay today;
  final CalendarDay? picked;

  /// The month's Entries.
  final List<EntryItem> items;
  final String currency;
  final ValueChanged<CalendarDay> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.labelSmall!.copyWith(
      fontSize: 11,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final byDay = <CalendarDay, List<EntryItem>>{};
    for (final e in items) {
      (byDay[e.paidDate] ??= []).add(e);
    }
    // Arabic's short weekday names are whole words, so it shows letters.
    final weekday = DateFormat(locale == 'ar' ? 'EEEEE' : 'EEE', locale);
    // DateTime counts from Monday (1); these weeks start on Saturday.
    final blanks =
        (DateTime.utc(month.year, month.month).weekday + 1) %
        DateTime.daysPerWeek;
    final days = month.daysUntil(month.firstOfNextMonth);
    return Column(
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < DateTime.daysPerWeek; i++)
                Expanded(
                  child: Text(
                    // 1 January 2000 was a Saturday.
                    weekday.format(DateTime(2000, 1, 1 + i)),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: muted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (var first = -blanks; first < days; first += DateTime.daysPerWeek)
          Row(
            children: [
              for (var i = first; i < first + DateTime.daysPerWeek; i++)
                Expanded(
                  child: i < 0 || i >= days
                      ? const SizedBox()
                      : _day(
                          context,
                          ref,
                          month.plusDays(i),
                          byDay[month.plusDays(i)] ?? const [],
                          locale,
                          muted,
                        ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _day(
    BuildContext context,
    WidgetRef ref,
    CalendarDay day,
    List<EntryItem> entries,
    String locale,
    TextStyle muted,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final spent = summaryOf(entries, currency).moneyOut;
    // Refunds above spending are money back: a green plus, as on their rows.
    final back = spent.minorUnits < 0;
    final said = moneyShortLine(
      back ? -spent : spent,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    final isPicked = day == picked;
    return Semantics(
      button: true,
      selected: isPicked,
      label: [
        if (day == today) context.tr('today'),
        formatDay(
          DateTime(day.year, day.month, day.day),
          locale,
          arabicIndicDigits: ref.arabicIndic,
        ),
        if (spent.minorUnits != 0)
          '${context.tr('moneyOut')} $said'
              '${back ? ' ${context.tr('moneyBack')}' : ''}',
      ].join(', '),
      excludeSemantics: true,
      onTap: () => onPick(day),
      child: InkWell(
        key: Key('day.$day'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => onPick(day),
        child: Container(
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: day == today ? scheme.secondaryContainer : null,
            border: Border.all(
              color: isPicked ? scheme.primary : Colors.transparent,
              width: 1.5,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                ref.digits('${day.day}'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: day == today ? FontWeight.w700 : null,
                  color: day > today ? scheme.onSurfaceVariant : null,
                ),
              ),
              if (spent.minorUnits != 0)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${back ? '+' : ''}${moneyCompact(spent, arabicIndic: ref.arabicIndic, marks: ref.marks)}',
                    textDirection: TextDirection.ltr,
                    style: back
                        ? muted.copyWith(color: goodNewsText(scheme))
                        : muted,
                  ),
                )
              else
                // Keeps the numbers of a week on one line.
                Text('', style: muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of the Entries tab's Monthly view: the month over the Income in
/// it, and what went out. Tapping it opens the month in the Calendar.
class EntriesMonthRow extends StatelessWidget {
  const EntriesMonthRow({
    super.key,
    required this.label,
    required this.flow,
    required this.onTap,
  });

  final String label;
  final CashFlow flow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget said(String key, Widget money) =>
        Semantics(label: context.tr(key), child: money);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodyLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (flow.moneyIn.minorUnits > 0)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: said(
                        'moneyIn',
                        MoneyText(
                          flow.moneyIn,
                          income: true,
                          style: theme.textTheme.bodySmall!.copyWith(
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: said(
                  'moneyOut',
                  MoneyText(flow.moneyOut, style: theme.textTheme.titleMedium),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [items] by month, each month by its first day, newest first.
Map<CalendarDay, List<EntryItem>> byMonth(List<EntryItem> items) {
  final months = <CalendarDay, List<EntryItem>>{};
  for (final e in items) {
    (months[e.paidDate.firstOfMonth] ??= []).add(e);
  }
  return months;
}
