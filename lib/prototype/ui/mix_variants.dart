// PROTOTYPE, throwaway: round 2, D · Mix of Home and Trip, chosen by the user
// from round 1's A/B/C. Pieces are copied, not shared, so each variant stays
// free to change. See prototype.dart.
import 'package:material_ui/material_ui.dart';

import 'entries_reports.dart';
import 'prototype.dart';

TextStyle _muted(BuildContext c) => TextStyle(color: cs(c).onSurfaceVariant);

void _openWallet(BuildContext context, String currency, num amount) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WalletScreen(currency, amount)),
    );

/// Home D · Mix: A's month top with a safe-to-spend line, A's Inbox banner,
/// B's Account chips, a 7-day strip, B's day-grouped feed, C's floating nav.
class HomeMix extends StatefulWidget {
  const HomeMix({super.key});

  @override
  State<HomeMix> createState() => _HomeMixState();
}

class _HomeMixState extends State<HomeMix> {
  var _period = 2; // Today, Week, Month

  void _push(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  static const _dayEn = ['S', 'S', 'M', 'T', 'W', 'T', 'F'];
  static const _dayAr = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];

  @override
  Widget build(BuildContext context) {
    final muted = _muted(context);
    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(l(context, 'December', 'ديسمبر')),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.flight_takeoff),
            label: Text(l(context, 'Vietnam', 'فيتنام')),
            onPressed: () => openTrip(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 260),
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          l(context, 'TODAY', 'اليوم'),
                          l(context, 'THIS WEEK', 'هذا الأسبوع'),
                          l(context, 'THIS MONTH', 'هذا الشهر'),
                        ][_period],
                        style: tt(context).labelLarge!.merge(muted),
                      ),
                    ),
                    for (final (i, en, ar) in const [
                      (0, 'Today', 'اليوم'),
                      (1, 'Week', 'أسبوع'),
                      (2, 'Month', 'شهر'),
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 4),
                        child: ChoiceChip(
                          label: Text(l(context, en, ar)),
                          selected: _period == i,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => setState(() => _period = i),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                BigMoney('EGP', const [725, 2980, 7850][_period]),
                Text(
                  l(
                    context,
                    'of ${money('EGP', 12000)} · ≈ ${money('USD', 159)}',
                    'من ${money('EGP', 12000)} · ≈ ${money('USD', 159)}',
                  ),
                  style: muted,
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(
                  value: 7850 / 12000,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
                const SizedBox(height: 10),
                Text(
                  l(
                    context,
                    '${money('EGP', 4150)} left · about ${money('EGP', 218)}/day for 19 days',
                    'متبقٍ ${money('EGP', 4150)} · نحو ${money('EGP', 218)} يوميًا لمدة 19 يومًا',
                  ),
                  // The hero subline: what's safe to spend.
                  style: tt(context).titleMedium!.copyWith(
                    color: cs(context).primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          // A's Inbox banner.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
            child: Material(
              color: cs(context).primaryContainer,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {},
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        color: cs(context).onPrimaryContainer,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          l(context, '3 Pending', '3 معلّقة'),
                          style: tt(context).titleMedium!
                              .copyWith(color: cs(context).onPrimaryContainer),
                        ),
                      ),
                      Text(
                        l(context, 'Review', 'راجِع'),
                        style: TextStyle(color: cs(context).onPrimaryContainer),
                      ),
                      Icon(
                        Icons.chevron_right,
                        color: cs(context).onPrimaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Upcoming: Recurring Rule occurrences and the Credit Card Due Day.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 4),
            child: Text(
              l(context, 'UPCOMING', 'القادم'),
              style: tt(context).labelLarge!.merge(muted),
            ),
          ),
          for (final (icon, en, ar, date, amount, income) in [
            (
              Icons.movie_outlined,
              'Netflix',
              'نتفليكس',
              l(context, '15 Dec', '15 ديسمبر'),
              money('USD', 7.99),
              false,
            ),
            (
              Icons.credit_card,
              'Visa ••4521 due',
              'استحقاق Visa ••4521',
              l(context, '20 Dec', '20 ديسمبر'),
              money('EGP', 3200),
              false,
            ),
            (
              Icons.work_outline,
              'Salary',
              'الراتب',
              l(context, '25 Dec', '25 ديسمبر'),
              '\u2066+${money('EGP', 25000)}\u2069',
              true,
            ),
          ])
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: Icon(icon, color: cs(context).onSurfaceVariant),
              title: Text(l(context, en, ar)),
              subtitle: Text(date),
              trailing: Text(
                amount,
                style: tt(context).bodyLarge!
                    .copyWith(color: income ? positive(context) : null),
              ),
              onTap: () {}, // Would open the Inbox.
            ),
          const SizedBox(height: 8),
          // B's Account chips; a Cash Wallet chip opens its wallet card.
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final a in accounts)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ActionChip(
                      avatar: Icon(a.$1, size: 18),
                      label: Text(
                        '${accountName(context, a)}  ${money(a.$5, a.$6)}'
                        '${a.$7 ? l(context, ' owed', ' مستحق') : ''}',
                      ),
                      onPressed: a.$3 == 'Cash Wallet'
                          ? () => _openWallet(context, a.$5, a.$6)
                          : () {},
                    ),
                  ),
              ],
            ),
          ),
          // 7-day strip.
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          width: 14,
                          height: 4 + decemberDays[4 + i] / 1400 * 40,
                          decoration: BoxDecoration(
                            color: i == 6
                                ? cs(context).primary
                                : cs(context).primary.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l(context, _dayEn[i], _dayAr[i]),
                          style: tt(context).labelSmall!.copyWith(
                            color: i == 6
                                ? cs(context).primary
                                : cs(context).onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          for (final (en, ar, entries) in homeDays) ...[
            DayHeader(
              l(context, en, ar),
              money('EGP', entries.fold<num>(0, (s, e) => s + e.$7)),
            ),
            for (final e in entries) EntryRow(e, home: 'EGP'),
          ],
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: ColoredBox(
              color: cs(context).surface,
              child: const QuickEntryBar(
                hintEn: '85 coffee cash',
                hintAr: '85 قهوة كاش',
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 40, 12),
              child: Material(
                color: cs(context).surfaceContainerHighest,
                elevation: 6,
                shape: const StadiumBorder(),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton.filledTonal(
                        tooltip: l(context, 'Home', 'الرئيسية'),
                        onPressed: () {},
                        icon: const Icon(Icons.home_outlined),
                      ),
                      IconButton(
                        tooltip: l(context, 'Entries', 'القيود'),
                        onPressed: () => _push(const EntriesScreen()),
                        icon: const Icon(Icons.receipt_long_outlined),
                      ),
                      IconButton(
                        tooltip: l(context, 'Reports', 'التقارير'),
                        onPressed: () => _push(const ReportsScreen()),
                        icon: const Icon(Icons.insights_outlined),
                      ),
                      IconButton(
                        tooltip: l(context, 'Accounts', 'الحسابات'),
                        onPressed: () {},
                        icon: const Icon(Icons.account_balance_wallet_outlined),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Trip D · Mix: a compact Daily Budget ring with Catch-up, B's day bars,
/// today's Entries, A's overview rows, and the VND Cash Wallet as a chip.
class TripMix extends StatelessWidget {
  const TripMix({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = _muted(context);
    const barHeight = 110.0;
    const max = 60.0;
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
        padding: const EdgeInsets.only(bottom: 200),
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ActionChip(
                avatar: const Icon(Icons.payments_outlined, size: 18),
                label: Text(
                  '${l(context, 'Cash Wallet', 'محفظة نقدية')}  ${money('VND', 2350000)}',
                ),
                onPressed: () => _openWallet(context, 'VND', 2350000),
              ),
            ),
          ),
          // Compact ring, about 60% of round 1's.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 144,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: 23.40 / 41,
                        strokeWidth: 8,
                        strokeCap: StrokeCap.round,
                        backgroundColor: cs(context).surfaceContainerHigh,
                      ),
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BigMoney(
                              'USD',
                              17.60,
                              style: tt(context).headlineMedium,
                            ),
                            Text(
                              l(context, 'left today', 'متبقٍ اليوم'),
                              style: tt(context).bodySmall!.merge(muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l(
                          context,
                          '${money('USD', 23.40)} of ${money('USD', 41)} Daily Budget',
                          '${money('USD', 23.40)} من الميزانية اليومية ${money('USD', 41)}',
                        ),
                      ),
                      const SizedBox(height: 8),
                      catchUpLine(context, 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // B's day bars with the dashed Daily Budget line.
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: SizedBox(
              height: barHeight,
              child: Stack(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var d = 0; d < tripDays; d++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Container(
                              height: d < tripDaySpend.length
                                  ? tripDaySpend[d] / max * barHeight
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
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 41 / max * barHeight,
                    child: Row(
                      children: [
                        for (var i = 0; i < 40; i++)
                          Expanded(
                            child: Container(
                              height: 1.5,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              color: cs(context).onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text(
              l(
                context,
                '- - Daily Budget ${money('USD', 41)} · day 4 of 25',
                '- - الميزانية اليومية ${money('USD', 41)} · اليوم 4 من 25',
              ),
              style: tt(context).bodySmall!.merge(muted),
            ),
          ),
          DayHeader(
            l(context, 'Today · day 4', 'اليوم · اليوم 4'),
            money('USD', 23.40),
          ),
          for (final e in tripToday) EntryRow(e, home: 'USD'),
          DayHeader(
            l(context, 'Day 1 · 12 Dec', 'اليوم 1 · 12 ديسمبر'),
            money('USD', 35.20),
          ),
          EntryRow(
            hostel,
            home: 'USD',
            note: l(context, 'Spread over 4 nights', 'موزّع على 4 ليالٍ'),
          ),
          // A's overview rows.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: Card.filled(
              margin: EdgeInsets.zero,
              color: cs(context).surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    row(
                      l(context, 'Left to spend', 'متبقٍ للإنفاق'),
                      money('USD', 1354),
                    ),
                    LinearProgressIndicator(
                      value: 146 / 1500,
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    const SizedBox(height: 6),
                    row(
                      l(context, 'Total to date', 'الإجمالي حتى الآن'),
                      money('USD', 146),
                    ),
                    row(
                      l(context, 'Daily average', 'المتوسط اليومي'),
                      money('USD', 36.50),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const QuickEntryBar(
        hintEn: '150k pho cash',
        hintAr: '150k فو كاش',
      ),
    );
  }
}

/// C's wallet card as a detail screen for one Cash Wallet.
class WalletScreen extends StatelessWidget {
  const WalletScreen(this.currency, this.amount, {super.key});

  final String currency;
  final num amount;

  @override
  Widget build(BuildContext context) {
    final muted = _muted(context);
    // shortcut: fixed sample rates, fine for a prototype.
    final usd = switch (currency) {
      'VND' => amount / 25500,
      'EGP' => amount / 49.4,
      _ => null,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text('${l(context, 'Cash Wallet', 'محفظة نقدية')} · $currency'),
      ),
      body: ListView(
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
                const Icon(Icons.payments_outlined),
                const SizedBox(height: 16),
                BigMoney(currency, amount, style: tt(context).displaySmall),
                if (usd != null)
                  Text('≈ ${money('USD', usd.round())}', style: muted),
                if (currency == 'VND') ...[
                  const SizedBox(height: 16),
                  Text(
                    l(
                      context,
                      'Lasts about 4 more days at today’s pace',
                      'تكفي نحو 4 أيام أخرى بمعدل اليوم',
                    ),
                  ),
                ],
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
        ],
      ),
    );
  }
}
