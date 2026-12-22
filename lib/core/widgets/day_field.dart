import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/calendar_day.dart';
import '../digits.dart';
import '../format_day.dart';
import '../motion/motion.dart';
import 'captioned_field.dart';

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

  static DateTime _date(CalendarDay d) => DateTime(d.year, d.month, d.day);

  Future<void> _pick(BuildContext context) async {
    final from = first ?? CalendarDay(2000, 1, 1);
    final to = last ?? CalendarDay(2100, 1, 1);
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
    if (picked != null && context.mounted) onPicked(CalendarDay.of(picked));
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
