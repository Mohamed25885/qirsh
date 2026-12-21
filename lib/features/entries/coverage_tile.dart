import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/segmented_control.dart';
import '../../domain/calendar_day.dart';
import '../../domain/coverage.dart';

DateTime _asDate(CalendarDay d) => DateTime(d.year, d.month, d.day);

/// "4 nights" or "5 days", in the phone's digits.
String coverageCount(BuildContext context, WidgetRef ref, Coverage c) =>
    ref.digits(
      context.plural(
        c.unit == CoverageUnit.nights ? 'nightCount' : 'dayCount',
        c.count,
      ),
    );

/// The Coverage row of an Expense form (docs/design/theme.md): what it
/// covers, and a sheet to change it. [onChanged] gets the new Coverage, or
/// null when it is removed. A new one starts at the Paid Date and counts in
/// [defaultUnit] (ADR 0020).
class CoverageTile extends ConsumerWidget {
  const CoverageTile({
    super.key,
    required this.coverage,
    required this.paidDate,
    required this.defaultUnit,
    required this.onChanged,
  });

  final Coverage? coverage;
  final CalendarDay paidDate;
  final CoverageUnit defaultUnit;
  final ValueChanged<Coverage?> onChanged;

  Future<void> _edit(BuildContext context) async {
    final result = await showQirshSheet<({Coverage? coverage})>(
      context,
      title: context.tr('coverage'),
      builder: (_) => CoverageSheet(
        initial:
            coverage ?? Coverage(paidDate, paidDate.plusDays(1), defaultUnit),
        removable: coverage != null,
      ),
    );
    // Closing the sheet any other way changes nothing.
    if (result != null) onChanged(result.coverage);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    String day(CalendarDay d) =>
        formatDay(_asDate(d), locale, arabicIndicDigits: ref.arabicIndic);
    final c = coverage;
    return NavRow(
      key: const Key('coverage'),
      title: context.tr('coverage'),
      subtitle: c == null
          ? context.tr('coverageNone')
          : '${day(c.start)} – ${day(c.end)} · '
                '${coverageCount(context, ref, c)}',
      onTap: () => _edit(context),
    );
  }
}

/// A bottom sheet to choose a Coverage: the first and last date, and whether
/// they count Nights or Days. It pops the result when Done or Remove is
/// pressed; closing it any other way changes nothing.
class CoverageSheet extends ConsumerStatefulWidget {
  const CoverageSheet({
    super.key,
    required this.initial,
    required this.removable,
  });

  final Coverage initial;
  final bool removable;

  @override
  ConsumerState<CoverageSheet> createState() => _CoverageSheetState();
}

class _CoverageSheetState extends ConsumerState<CoverageSheet> {
  late Coverage _c = widget.initial;

  /// Changes the dates and unit, keeping them valid: the end moves out of the
  /// way of the start, and Nights need at least one night.
  void _set({CalendarDay? start, CalendarDay? end, CoverageUnit? unit}) {
    final s = start ?? _c.start;
    final u = unit ?? _c.unit;
    var e = end ?? _c.end;
    final least = u == CoverageUnit.nights ? s.plusDays(1) : s;
    if (s.daysUntil(e) < s.daysUntil(least)) e = least;
    setState(() => _c = Coverage(s, e, u));
  }

  Future<CalendarDay?> _pick(CalendarDay from) async {
    final picked = await showMotionDatePicker(
      context: context,
      initialDate: _asDate(from),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    return picked == null ? null : CalendarDay.of(picked);
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    Widget dateRow(
      String label,
      CalendarDay d,
      ValueChanged<CalendarDay> set,
    ) => NavRow(
      title: context.tr(label),
      value: formatDay(_asDate(d), locale, arabicIndicDigits: ref.arabicIndic),
      chevron: false,
      onTap: () async {
        final picked = await _pick(d);
        if (picked != null) set(picked);
      },
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            dateRow('coverageFrom', _c.start, (d) => _set(start: d)),
            dateRow('coverageTo', _c.end, (d) => _set(end: d)),
            const SizedBox(height: 8),
            SegmentedControl<CoverageUnit>(
              key: const Key('coverageUnit'),
              options: [
                for (final u in CoverageUnit.values)
                  SegmentedOption(u, context.tr(u.name)),
              ],
              selected: _c.unit,
              onChanged: (u) => _set(unit: u),
            ),
            const SizedBox(height: 8),
            Text(
              coverageCount(context, ref, _c),
              key: const Key('coverageCount'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            PillButton(
              label: context.tr('done'),
              onPressed: () => Navigator.of(context).pop((coverage: _c)),
            ),
            if (widget.removable)
              TextButton(
                onPressed: () => Navigator.of(context).pop((coverage: null)),
                child: Text(context.tr('removeCoverage')),
              ),
          ],
        ),
      ),
    );
  }
}
