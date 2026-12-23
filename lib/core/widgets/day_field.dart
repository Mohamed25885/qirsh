import 'package:easy_localization/easy_localization.dart' hide TextDirection;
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
    this.year = false,
    this.icon,
  });

  final String caption;

  /// Null until one is picked: the field then says so, and the picker opens
  /// on [first].
  final CalendarDay? day;
  final ValueChanged<CalendarDay> onPicked;
  final CalendarDay? first;
  final CalendarDay? last;

  /// Always says the year, for a day that may be years away.
  final bool year;
  final IconData? icon;

  Future<void> _pick(BuildContext context) async {
    final picked = await pickDay(
      context,
      day ?? first ?? CalendarDay.of(DateTime.now()),
      first: first,
      last: last,
    );
    if (picked != null && context.mounted) onPicked(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final day = this.day;
    final text = Text(
      day == null
          ? context.tr('pickADay')
          : formatDay(
              _date(day),
              Localizations.localeOf(context).toLanguageTag(),
              year: year,
              arabicIndicDigits: ref.arabicIndic,
            ),
      style: theme.textTheme.bodyLarge!.copyWith(
        color: day == null ? muted : null,
      ),
    );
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
              child: icon == null
                  ? text
                  : Row(
                      children: [
                        Expanded(child: text),
                        Icon(icon, size: 18, color: muted),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
