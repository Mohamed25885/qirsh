// PROTOTYPE, throwaway: three Home variants. See prototype.dart.
import 'package:material_ui/material_ui.dart';

import 'prototype.dart';

const _spent = 7850.0;
const _budget = 12000.0;

String _monthLabel(BuildContext c) => l(c, 'THIS MONTH', 'هذا الشهر');

/// A · Focus: one big month figure, a thin bar, a big Inbox chip, then the
/// Accounts as a quiet inset-grouped list.
class HomeFocus extends StatelessWidget {
  const HomeFocus({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    return Scaffold(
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
        padding: const EdgeInsetsDirectional.fromSTEB(24, 32, 24, 200),
        children: [
          Text(
            _monthLabel(context),
            style: tt(context).labelLarge!.merge(muted),
          ),
          const SizedBox(height: 8),
          const BigMoney('EGP', _spent),
          Text(
            l(
              context,
              'of ${money('EGP', _budget)} Monthly Budget · ≈ ${money('USD', 159)}',
              'من ${money('EGP', _budget)} الميزانية الشهرية · ≈ ${money('USD', 159)}',
            ),
            style: muted,
          ),
          const SizedBox(height: 24),
          LinearProgressIndicator(
            value: _spent / _budget,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
          ),
          const SizedBox(height: 8),
          Text(
            l(
              context,
              '${money('EGP', _budget - _spent)} left · 19 days to go',
              'متبقٍ ${money('EGP', _budget - _spent)} · 19 يومًا',
            ),
            style: muted,
          ),
          const SizedBox(height: 40),
          Material(
            color: cs(context).primaryContainer,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {},
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      color: cs(context).onPrimaryContainer,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        l(
                          context,
                          '3 Pending in your Inbox',
                          '3 معلّقة في الوارد',
                        ),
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
          const SizedBox(height: 40),
          Text(
            l(context, 'ACCOUNTS', 'الحسابات'),
            style: tt(context).labelLarge!.merge(muted),
          ),
          const SizedBox(height: 8),
          // Inset grouped: label leading, value trailing.
          Card.filled(
            margin: EdgeInsets.zero,
            color: cs(context).surfaceContainerLow,
            child: Column(
              children: [
                for (final (i, a) in accounts.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 56),
                  ListTile(
                    leading: Icon(a.$1, color: cs(context).onSurfaceVariant),
                    title: Text(accountName(context, a)),
                    // Cash Wallets already say so in the title.
                    subtitle: a.$3 == 'Cash Wallet'
                        ? null
                        : Text(l(context, a.$3, a.$4)),
                    trailing: Text(
                      a.$7
                          ? l(
                              context,
                              '${money(a.$5, a.$6)} owed',
                              'مستحق ${money(a.$5, a.$6)}',
                            )
                          : money(a.$5, a.$6),
                      style: tt(context).titleSmall,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const QuickEntryBar(
        hintEn: '120 coffee cash',
        hintAr: '120 قهوة كاش',
      ),
    );
  }
}

/// B · Timeline: a compact month strip, Accounts as horizontal chips, then a
/// feed of Entries grouped by day (converted amount, original underneath).
class HomeTimeline extends StatelessWidget {
  const HomeTimeline({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 200),
          children: [
            // Month strip.
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 12, 16),
              decoration: BoxDecoration(
                color: cs(context).surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _monthLabel(context),
                          style: tt(context).labelMedium!.merge(muted),
                        ),
                        BigMoney(
                          'EGP',
                          _spent,
                          style: tt(context).headlineMedium,
                        ),
                        Text(
                          l(
                            context,
                            'of ${money('EGP', _budget)}',
                            'من ${money('EGP', _budget)}',
                          ),
                          style: tt(context).bodySmall!.merge(muted),
                        ),
                      ],
                    ),
                  ),
                  ActionChip(
                    avatar: const Text('🇻🇳'),
                    label: Text(l(context, 'Day 4', 'اليوم 4')),
                    onPressed: () => openTrip(context),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 56,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final a in accounts)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Chip(
                        avatar: Icon(a.$1, size: 18),
                        label: Text(
                          '${accountName(context, a)}  ${money(a.$5, a.$6)}${a.$7 ? l(context, ' owed', ' مستحق') : ''}',
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              leading: Badge(
                label: const Text('3'),
                child: Icon(Icons.inbox_outlined, color: cs(context).primary),
              ),
              title: Text(
                l(
                  context,
                  'Pending Entries are waiting in the Inbox',
                  'قيود معلّقة تنتظر في الوارد',
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {},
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
      ),
      bottomNavigationBar: const QuickEntryBar(
        hintEn: '85 coffee cash',
        hintAr: '85 قهوة كاش',
      ),
    );
  }
}

/// C · Tiles: a month card and a 2-column grid of Account tiles, with a
/// floating pill navigation (Trip is a tab) over the content.
class HomeTiles extends StatelessWidget {
  const HomeTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(color: cs(context).onSurfaceVariant);
    return Scaffold(
      extendBody: true,
      appBar: AppBar(title: Text(l(context, 'Qirsh', 'قرش'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 240),
        children: [
          Card.filled(
            margin: EdgeInsets.zero,
            color: cs(context).primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_monthLabel(context), style: tt(context).labelLarge),
                  const SizedBox(height: 8),
                  BigMoney('EGP', _spent, style: tt(context).displaySmall),
                  const SizedBox(height: 16),
                  LinearProgressIndicator(
                    value: _spent / _budget,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l(
                      context,
                      '65% of ${money('EGP', _budget)} Monthly Budget',
                      '65% من الميزانية الشهرية ${money('EGP', _budget)}',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              for (final a in accounts)
                Card.filled(
                  margin: EdgeInsets.zero,
                  color: cs(context).surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(a.$1, color: cs(context).primary),
                        const Spacer(),
                        Text(
                          accountName(context, a),
                          style: tt(context).bodyMedium!.merge(muted),
                        ),
                        Text(money(a.$5, a.$6), style: tt(context).titleLarge),
                        if (a.$7)
                          Text(
                            l(context, 'owed', 'مستحق'),
                            style: tt(context).bodySmall!.merge(muted),
                          ),
                      ],
                    ),
                  ),
                ),
              Card.outlined(
                margin: EdgeInsets.zero,
                child: InkWell(
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.inbox_outlined, color: cs(context).primary),
                        const Spacer(),
                        Text(
                          l(context, 'Inbox', 'الوارد'),
                          style: tt(context).bodyMedium!.merge(muted),
                        ),
                        Text(
                          l(context, '3 Pending', '3 معلّقة'),
                          style: tt(context).titleLarge,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: const QuickEntryBar(
              hintEn: '640 groceries visa',
              hintAr: '640 بقالة فيزا',
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(48, 0, 48, 12),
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
                        onPressed: () {},
                        icon: const Icon(Icons.home_outlined),
                      ),
                      IconButton(
                        onPressed: () => openTrip(context),
                        icon: const Icon(Icons.flight_takeoff),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Badge(
                          label: Text('3'),
                          child: Icon(Icons.inbox_outlined),
                        ),
                      ),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.settings_outlined),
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
