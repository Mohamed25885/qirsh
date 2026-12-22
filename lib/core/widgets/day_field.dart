import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/calendar_day.dart';
import '../digits.dart';
import '../format_day.dart';
import '../motion/motion.dart';
import 'captioned_field.dart';

DateTime _date(CalendarDay d) => DateTime(d.year, d.month, d.day);

/// Opens the date picker on [day], for a day between [first] and [last].
Future<CalendarDay?> pickDay(
  BuildContext context,
  CalendarDay day, {
  CalendarDay? first,
  CalendarDay? last,
}) async {
  final to = last ?? CalendarDay(2100, 1, 1);
  // A phone that flew west can have a today before [first].
  final from = switch (first) {
    final first? => first > to ? to : first,
    null => CalendarDay(2000, 1, 1),
  };
  // The picker refuses a day outside its range.
  final shown = day > to
      ? to
      : day < from
      ? from
      : day;
  final picked = await showMotionDatePicker(
    context: context,
    initialDate: _date(shown),
    firstDate: _date(from),
    lastDate: _date(to),
  );
  return picked == null ? null : CalendarDay.of(picked);
}

/// One day the user picks between [first] and [last]: a caption over a 52
/// outlined row that opens the date picker (docs/design/theme.md).
class DayField extends ConsumerWidget {
  const DayField({
    super.key,
    required this.caption,
    required this.day,
    required this.onPicked,
    this.first,
    this.last,
  });

  final String caption;
  final CalendarDay day;
  final ValueChanged<CalendarDay> onPicked;
  final CalendarDay? first;
  final CalendarDay? last;

  Future<void> _pick(BuildContext context) async {
    final picked = await pickDay(context, day, first: first, last: last);
    if (picked != null && context.mounted) onPicked(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return CaptionedField(
      caption: caption,
      child: Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _pick(context),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Text(
                formatDay(
                  _date(day),
                  Localizations.localeOf(context).toLanguageTag(),
                  arabicIndicDigits: ref.arabicIndic,
                ),
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
