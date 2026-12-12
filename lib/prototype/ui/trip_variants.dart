// PROTOTYPE, throwaway: three Trip variants. See prototype.dart.
import 'package:material_ui/material_ui.dart';

import 'prototype.dart';

const _daily = 41.0;
const _today = 23.40;
const _tripBudget = 1500.0;
const _toDate = 146.0;
const _under = 18.0;

Widget _catchUp(BuildContext context) => Text(
  l(
    context,
    '${money('USD', _under)} under so far · Catch-up: up to ${money('USD', 45.50)}/day for the next 4 days',
    'أقل بـ ${money('USD', _under)} حتى الآن · للتعويض: حتى ${money('USD', 45.50)} يوميًا للأيام الأربعة القادمة',
  ),
  textAlign: TextAlign.center,
  style: TextStyle(color: cs(context).onSurfaceVariant),
);

Widget _todayFeed(BuildContext context) => Column(
  children: [
    DayHeader(
      l(context, 'Today · day 4', 'اليوم · اليوم 4'),
      money('USD', _today),
    ),
    for (final e in tripToday) EntryRow(e, home: 'USD'),
  ],
);

const _quick = QuickEntryBar(hintEn: '150k pho cash', hintAr: '150k فو كاش');

/// A · Ring: today's Daily Budget as a ring around what's left, the Catch-up
/// line, then a quiet Trip overview card.
class TripRing extends StatelessWidget {
  const TripRing({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: muted)),
          Text(value),
        ],
      ),
    );
    return Scaffold(
      appBar: tripAppBar(context),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 200),
        children: [
          Center(
            child: SizedBox.square(
              dimension: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: _today / _daily,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: cs(context).surfaceContainerHigh,
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BigMoney(
                          'USD',
                          _daily - _today,
                          style: tt(context).displaySmall,
                        ),
                        Text(
                          l(context, 'left today', 'متبقٍ اليوم'),
                          style: muted,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l(
              context,
              '${money('USD', _today)} of ${money('USD', _daily)} Daily Budget',
              '${money('USD', _today)} من الميزانية اليومية ${money('USD', _daily)}',
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          _catchUp(context),
          const SizedBox(height: 40),
          Card.filled(
            margin: EdgeInsets.zero,
            color: cs(context).surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l(
                      context,
                      '${money('USD', _tripBudget - _toDate)} left to spend',
                      'متبقٍ للإنفاق ${money('USD', _tripBudget - _toDate)}',
                    ),
                    style: tt(context).titleMedium,
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: _toDate / _tripBudget,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  const SizedBox(height: 12),
                  row(
                    l(context, 'Total to date', 'الإجمالي حتى الآن'),
                    money('USD', _toDate),
                  ),
                  row(
                    l(context, 'Daily average', 'المتوسط اليومي'),
                    money('USD', 36.50),
                  ),
                  row(
                    l(context, 'Day', 'اليوم'),
                    l(context, '4 of 25', '4 من 25'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _quick,
    );
  }
}

/// B · Day bars: one bar per Trip day against a dashed Daily Budget line, then
/// today's Entries.
class TripBars extends StatelessWidget {
  const TripBars({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    const height = 140.0;
    const max = 60.0;
    return Scaffold(
      appBar: tripAppBar(context),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 200),
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l(context, 'SPENT SO FAR', 'المصروف حتى الآن'),
                  style: tt(context).labelLarge!.merge(muted),
                ),
                const BigMoney('USD', _toDate),
                Text(
                  l(
                    context,
                    'of ${money('USD', _daily * 4)} for 4 days · ${money('USD', _under)} under',
                    'من ${money('USD', _daily * 4)} لأربعة أيام · أقل بـ ${money('USD', _under)}',
                  ),
                  style: muted,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: height,
                  child: Stack(
                    children: [
                      // Row flips in Arabic, so day 1 sits on the right there.
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var d = 0; d < tripDays; d++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Container(
                                  height: d < tripDaySpend.length
                                      ? tripDaySpend[d] / max * height
                                      : 4,
                                  decoration: BoxDecoration(
                                    color: d == 3
                                        ? cs(context).primary
                                        : d < tripDaySpend.length
                                        ? cs(context).primary
                                              .withValues(alpha: 0.45)
                                        : cs(context).surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      // Dashed Daily Budget line.
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: _daily / max * height,
                        child: Row(
                          children: [
                            for (var i = 0; i < 40; i++)
                              Expanded(
                                child: Container(
                                  height: 1.5,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 2,
                                  ),
                                  color: cs(context).onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l(context, '12 Dec', '12 ديسمبر'),
                        style: tt(context).bodySmall!.merge(muted),
                      ),
                    ),
                    Text(
                      l(
                        context,
                        '- - Daily Budget ${money('USD', _daily)}',
                        '- - الميزانية اليومية ${money('USD', _daily)}',
                      ),
                      style: tt(context).bodySmall!
                          .copyWith(color: cs(context).onSurfaceVariant),
                    ),
                    Expanded(
                      child: Text(
                        l(context, '5 Jan', '5 يناير'),
                        textAlign: TextAlign.end,
                        style: tt(context).bodySmall!.merge(muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _todayFeed(context),
          DayHeader(
            l(context, 'Day 1 · 12 Dec', 'اليوم 1 · 12 ديسمبر'),
            money('USD', 35.20),
          ),
          EntryRow(
            hostel,
            home: 'USD',
            note: l(context, 'Spread over 4 nights', 'موزّع على 4 ليالٍ'),
          ),
        ],
      ),
      bottomNavigationBar: _quick,
    );
  }
}

/// C · Wallet: the VND Cash Wallet leads, since cash is what runs out on a
/// trip; today's two numbers sit beneath it.
class TripWallet extends StatelessWidget {
  const TripWallet({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    Widget stat(String label, String value) => Expanded(
      child: Column(
        children: [
          Text(label, style: muted),
          const SizedBox(height: 4),
          Text(value, style: tt(context).titleLarge),
        ],
      ),
    );
    return Scaffold(
      appBar: tripAppBar(
        context,
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.currency_exchange),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 200),
        children: [
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [
                  cs(context).primaryContainer,
                  cs(context).surfaceContainerHigh,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.payments_outlined),
                    const SizedBox(width: 8),
                    Text(l(context, 'Cash Wallet · VND', 'محفظة نقدية · VND')),
                  ],
                ),
                const SizedBox(height: 16),
                BigMoney('VND', 2350000, style: tt(context).displaySmall),
                Text('≈ ${money('USD', 92.15)}', style: muted),
                const SizedBox(height: 16),
                Text(
                  l(
                    context,
                    'Lasts about 4 more days at today’s pace',
                    'تكفي نحو 4 أيام أخرى بمعدل اليوم',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () {},
                      icon: const Icon(Icons.atm),
                      label: Text(l(context, 'Exchange', 'صرف')),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {},
                      child: Text(l(context, 'Count cash', 'عُدّ النقد')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 32),
            leading: const Icon(Icons.payments_outlined),
            title: Text(l(context, 'Cash Wallet · USD', 'محفظة نقدية · USD')),
            trailing: Text(money('USD', 120)),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                stat(
                  l(context, 'Spent today', 'المصروف اليوم'),
                  money('USD', _today),
                ),
                stat(
                  l(context, 'Daily Budget', 'الميزانية اليومية'),
                  money('USD', _daily),
                ),
                stat(
                  l(context, 'Under so far', 'الوفر حتى الآن'),
                  money('USD', _under),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _todayFeed(context),
        ],
      ),
      bottomNavigationBar: _quick,
    );
  }
}
