import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/motion.dart';
import '../../core/time_zones.dart';
import '../../core/widgets/day_field.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../core/widgets/rows.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/local_time.dart';

/// The phone's time zone, asked again each time a form opens: the user may
/// have landed somewhere since. Null while it is read, or when unknown.
final phoneZoneProvider = FutureProvider.autoDispose<String?>(
  (ref) => ref.watch(locationSourceProvider).timeZone(),
);

/// [instant] on the phone: its day, and its time when the zone is known.
LocalMoment momentOnPhone(DateTime instant, String? zone) => zone == null
    ? LocalMoment(CalendarDay.of(instant))
    : LocalMoment.at(instant, zone);

/// The "Paid Date and Local Time" row of an Entry form (canvas ForeignSpend,
/// ADR 0012), and a sheet to change them. [now] is what the time follows
/// until the user sets one; null for a saved Entry, whose time stays.
class LocalTimeRow extends ConsumerWidget {
  const LocalTimeRow({
    super.key,
    required this.moment,
    required this.onChanged,
    this.now,
    this.first,
    this.last,
  });

  /// The days it can be moved between; null for any.
  final CalendarDay? first;
  final CalendarDay? last;
  final LocalMoment moment;
  final LocalMoment? now;
  final ValueChanged<LocalMoment> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = momentOnPhone(
      ref.watch(clockProvider)(),
      ref.watch(phoneZoneProvider).value,
    ).day;
    final time = moment.time;
    final date = _date(context, ref, moment.day);
    final named = moment.day == today
        ? context.tr('today')
        : moment.day == today.plusDays(-1)
        ? context.tr('yesterday')
        : null;
    return NavRow(
      key: const Key('paidDate'),
      title: context.tr(time == null ? 'paidDate' : 'paidDateAndTime'),
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [named ?? date, if (time != null) _clock(ref, time)].join(' · '),
          ),
          if (time != null)
            Text(
              [
                isolate(time.zone),
                if (named != null) context.tr('dayThere', args: [date]),
              ].join(' · '),
            ),
        ],
      ),
      chevron: false,
      onTap: () async {
        final picked = await showQirshSheet<LocalMoment>(
          context,
          title: context.tr('paidDateAndTime'),
          builder: (_) => LocalTimeSheet(
            initial: moment,
            now: now,
            first: first,
            last: last,
          ),
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}

DateTime _asDate(CalendarDay d) => DateTime(d.year, d.month, d.day);

String _date(BuildContext context, WidgetRef ref, CalendarDay day) => formatDay(
  _asDate(day),
  Localizations.localeOf(context).toLanguageTag(),
  arabicIndicDigits: ref.arabicIndic,
);

String _clock(WidgetRef ref, LocalTime time) => isolate(ref.digits(time.clock));

/// The day, the time and the time zone of an Entry. It pops the new moment
/// when Done is pressed; closing it any other way changes nothing.
class LocalTimeSheet extends ConsumerStatefulWidget {
  const LocalTimeSheet({
    super.key,
    required this.initial,
    this.now,
    this.first,
    this.last,
  });

  final CalendarDay? first;
  final CalendarDay? last;

  final LocalMoment initial;
  final LocalMoment? now;

  @override
  ConsumerState<LocalTimeSheet> createState() => _LocalTimeSheetState();
}

class _LocalTimeSheetState extends ConsumerState<LocalTimeSheet> {
  late LocalMoment _m = widget.initial;

  Future<void> _pickDay() async {
    final day = await pickDay(
      context,
      _m.day,
      first: widget.first,
      last: widget.last,
    );
    if (day == null || !mounted) return;
    final now = widget.now;
    final time = _m.time;
    // The time now says nothing about another day, in whatever zone it is
    // told.
    final follows =
        now != null && (time == null || _m == now.inZone(time.zone));
    setState(
      () => _m = LocalMoment(
        day,
        !follows
            ? time
            : day == now.day
            ? now.time
            : null,
      )._real,
    );
  }

  Future<void> _pickTime(String zone) async {
    final time = _m.time;
    final picked = await showMotionTimePicker(
      context: context,
      initialTime: time == null
          ? const TimeOfDay(hour: 12, minute: 0)
          : TimeOfDay(hour: time.hour, minute: time.minute),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _m = LocalMoment(
        _m.day,
        LocalTime(picked.hour, picked.minute, time?.zone ?? zone),
      )._real,
    );
  }

  Future<void> _pickZone() async {
    final picked = await showExpandingQirshSheet<String>(
      context,
      title: context.tr('timeZone'),
      builder: (_, controller) =>
          _ZoneList(controller: controller, selected: _m.time!.zone),
    );
    if (picked == null || !mounted) return;
    setState(() => _m = _m.inZone(picked));
  }

  @override
  Widget build(BuildContext context) {
    final time = _m.time;
    final zone = time?.zone ?? ref.watch(phoneZoneProvider).value;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NavRow(
              key: const Key('pickDay'),
              title: context.tr('paidDate'),
              // Under the title, so a long date is never cut.
              subtitle: _date(context, ref, _m.day),
              chevron: false,
              onTap: _pickDay,
            ),
            // Without a time zone a time would say nothing.
            if (zone != null)
              NavRow(
                key: const Key('pickTime'),
                title: context.tr('time'),
                subtitle: time == null
                    ? context.tr('timeNotSet')
                    : _clock(ref, time),
                chevron: false,
                onTap: () => _pickTime(zone),
              ),
            if (time != null)
              NavRow(
                key: const Key('pickZone'),
                title: context.tr('timeZone'),
                subtitle: isolate(time.zone),
                onTap: _pickZone,
              ),
            const SizedBox(height: 12),
            PillButton(
              label: context.tr('done'),
              onPressed: () => Navigator.of(context).pop(_m),
            ),
          ],
        ),
      ),
    );
  }
}

extension on LocalMoment {
  /// A time the clocks skipped that night, moved on as they were.
  LocalMoment get _real => time == null ? this : inZone(time!.zone);
}

class _ZoneList extends StatefulWidget {
  const _ZoneList({required this.controller, required this.selected});

  final ScrollController controller;
  final String selected;

  @override
  State<_ZoneList> createState() => _ZoneListState();
}

class _ZoneListState extends State<_ZoneList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // "ho chi" finds Asia/Ho_Chi_Minh.
    final query = _query.trim().toLowerCase().replaceAll(' ', '_');
    final zones = [
      if (query.isEmpty) widget.selected,
      for (final zone in timeZones)
        if (query.isEmpty
            ? zone != widget.selected
            : zone.toLowerCase().contains(query))
          zone,
    ];
    // The rows' ripples need a Material above the sheet's own colour.
    return Material(
      type: MaterialType.transparency,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              key: const Key('zoneSearch'),
              decoration: InputDecoration(
                hintText: context.tr('searchTimeZone'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (text) => setState(() => _query = text),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: widget.controller,
              itemCount: zones.length,
              itemBuilder: (context, i) => Semantics(
                selected: zones[i] == widget.selected,
                child: ListTile(
                  key: Key('zone.${zones[i]}'),
                  title: Text(isolate(zones[i])),
                  trailing: zones[i] == widget.selected
                      ? Icon(Icons.check, color: scheme.primary, size: 20)
                      : null,
                  onTap: () => Navigator.of(context).pop(zones[i]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
