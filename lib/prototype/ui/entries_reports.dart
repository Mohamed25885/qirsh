// PROTOTYPE, throwaway: round 2's Entries and Reports tabs, opened from
// Home D's floating nav. Hard-coded sample data.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'prototype.dart';

// Last 6 months: (en, ar, money in, money out), EGP.
const _months = [
  ('Jul', 'يوليو', 25000, 10050),
  ('Aug', 'أغسطس', 25000, 13200),
  ('Sep', 'سبتمبر', 27500, 9760),
  ('Oct', 'أكتوبر', 25000, 11480),
  ('Nov', 'نوفمبر', 26200, 10920),
  ('Dec', 'ديسمبر', 3000, 7850),
];

String _compact(num v) =>
    v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : v.round().toString();

class EntriesScreen extends StatefulWidget {
  const EntriesScreen({super.key});

  @override
  State<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends State<EntriesScreen> {
  var _view = 0;

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    Widget stat(String label, String value, [Color? color]) => Expanded(
      child: Column(
        children: [
          Text(label, style: tt(context).labelMedium!.merge(muted)),
          const SizedBox(height: 4),
          Text(value, style: tt(context).titleMedium!.copyWith(color: color)),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l(context, 'Entries', 'القيود'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 200),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                stat(
                  l(context, 'In', 'داخل'),
                  money('EGP', 3000),
                  positive(context),
                ),
                stat(l(context, 'Out', 'خارج'), money('EGP', 7850)),
                stat(l(context, 'Net', 'الصافي'), money('EGP', -4850)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 0,
                  label: Text(l(context, 'Daily', 'يومي')),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text(l(context, 'Calendar', 'تقويم')),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text(l(context, 'Monthly', 'شهري')),
                ),
              ],
              selected: {_view},
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
          ),
          ...switch (_view) {
            0 => [
              for (final (en, ar, entries) in homeDays) ...[
                DayHeader(
                  l(context, en, ar),
                  money('EGP', entries.fold<num>(0, (s, e) => s + e.$7)),
                ),
                for (final e in entries) EntryRow(e, home: 'EGP'),
              ],
            ],
            1 => [_calendar(context)],
            _ => [
              for (final (en, ar, inn, out) in _months.reversed)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  title: Text('${l(context, en, ar)} 2026'),
                  subtitle: Text(
                    '${l(context, 'In', 'داخل')} ${money('EGP', inn)}',
                    style: TextStyle(color: positive(context)),
                  ),
                  trailing: Text(
                    money('EGP', out),
                    style: tt(context).titleMedium,
                  ),
                ),
            ],
          },
        ],
      ),
    );
  }

  Widget _calendar(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    const offset = 3; // 1 Dec 2026 is a Tuesday; weeks start on Saturday.
    const today = 11;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              for (final d
                  in isAr(context)
                      ? const ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج']
                      : const ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'])
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: tt(context).labelSmall!.merge(muted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.8,
            children: [
              for (var i = 0; i < offset; i++) const SizedBox(),
              for (var day = 1; day <= 31; day++)
                Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: day == today ? cs(context).primaryContainer : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          fontWeight: day == today ? FontWeight.w700 : null,
                          color: day > today
                              ? cs(context).onSurfaceVariant
                              : null,
                        ),
                      ),
                      Text(
                        day <= today && decemberDays[day - 1] > 0
                            ? _compact(decemberDays[day - 1])
                            : '',
                        style: tt(context).labelSmall!.copyWith(
                          fontSize: 9,
                          color: cs(context).onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    final spent = [...categories.where((c) => c.$5 > 0)]
      ..sort((a, b) => b.$5.compareTo(a.$5));
    final total = spent.fold<num>(0, (s, c) => s + c.$5);
    const size = 280.0;
    // Mid-angle of each slice, starting at 12 o'clock and going clockwise.
    final mids = <double>[];
    var start = -math.pi / 2;
    for (final c in spent) {
      final sweep = c.$5 / total * 2 * math.pi;
      mids.add(start + sweep / 2);
      start += sweep;
    }
    const maxIn = 27500;
    return Scaffold(
      appBar: AppBar(
        title: Text(l(context, 'Reports · December', 'التقارير · ديسمبر')),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 200),
        children: [
          Center(
            child: SizedBox.square(
              dimension: size,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _Donut([
                        for (final c in spent) (c.$5.toDouble(), c.$4),
                      ]),
                    ),
                  ),
                  for (final (i, c) in spent.indexed)
                    Align(
                      alignment: Alignment(
                        math.cos(mids[i]) * 0.97,
                        math.sin(mids[i]) * 0.97,
                      ),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: c.$4.withValues(alpha: 0.18),
                        foregroundColor: c.$4,
                        child: Icon(c.$1, size: 16),
                      ),
                    ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BigMoney(
                          'EGP',
                          total,
                          style: tt(context).headlineMedium,
                        ),
                        Text(
                          l(context, '+12% vs Nov', '+12% عن نوفمبر'),
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final c in spent)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: CircleAvatar(
                backgroundColor: c.$4.withValues(alpha: 0.18),
                foregroundColor: c.$4,
                child: Icon(c.$1, size: 20),
              ),
              title: Row(
                children: [
                  Expanded(child: Text(l(context, c.$2, c.$3))),
                  Text(money('EGP', c.$5)),
                ],
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: math.min(c.$5 / c.$6, 1).toDouble(),
                        minHeight: 3,
                        borderRadius: BorderRadius.circular(2),
                        // Over the Category Limit: calm amber, never red.
                        color: c.$5 > c.$6 ? amber : c.$4,
                        backgroundColor: cs(context).surfaceContainerHigh,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '\u2066${(c.$5 / c.$6 * 100).round()}%\u2069',
                      style: tt(context).labelSmall!.copyWith(
                        color: c.$5 > c.$6
                            ? amber
                            : cs(context).onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 28, 20, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l(context, 'MONEY IN VS OUT', 'الداخل مقابل الخارج'),
                    style: tt(context).labelLarge!.merge(muted),
                  ),
                ),
                Icon(Icons.circle, size: 10, color: positive(context)),
                Text(l(context, ' In   ', ' داخل   '), style: muted),
                Icon(Icons.circle, size: 10, color: chart(context)),
                Text(l(context, ' Out', ' خارج'), style: muted),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (en, ar, inn, out) in _months)
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final (v, color) in [
                                (inn, positive(context)),
                                (out, chart(context)),
                              ])
                                Container(
                                  width: 10,
                                  height: v / maxIn * 120,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l(context, en, ar),
                            style: tt(context).labelSmall!.merge(muted),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Donut extends CustomPainter {
  _Donut(this.slices);

  final List<(double, Color)> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold<double>(0, (s, e) => s + e.$1);
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 * 0.62,
    );
    var start = -math.pi / 2;
    for (final (v, color) in slices) {
      final sweep = v / total * 2 * math.pi;
      canvas.drawArc(
        rect,
        start + 0.02,
        sweep - 0.04,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..color = color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Donut old) => false;
}
