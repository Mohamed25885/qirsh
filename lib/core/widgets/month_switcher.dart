import 'package:material_ui/material_ui.dart';

import '../../domain/calendar_day.dart';

/// A month's name between two chevrons (Reports and the Entries Calendar).
/// It moves no further than [first] and [last].
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({
    super.key,
    required this.id,
    required this.month,
    required this.label,
    required this.first,
    required this.last,
    required this.onChanged,
  });

  /// Names the keys: [id], [id].back and [id].next.
  final String id;

  /// Months, each by its first day.
  final CalendarDay month, first, last;
  final String label;
  final ValueChanged<CalendarDay> onChanged;

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    return Row(
      children: [
        IconButton(
          key: Key('$id.back'),
          tooltip: words.previousMonthTooltip,
          icon: const Icon(Icons.chevron_left),
          onPressed: first < month
              ? () => onChanged(month.plusDays(-1).firstOfMonth)
              : null,
        ),
        Flexible(
          child: Text(
            label,
            key: Key(id),
            style: Theme.of(context).textTheme.bodyLarge!
                .copyWith(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          key: Key('$id.next'),
          tooltip: words.nextMonthTooltip,
          icon: const Icon(Icons.chevron_right),
          onPressed: month < last
              ? () => onChanged(month.firstOfNextMonth)
              : null,
        ),
      ],
    );
  }
}
