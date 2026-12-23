import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/motion/page_route.dart';
import '../../core/widgets/big_money.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/person.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/entry_item.dart';
import '../../domain/money.dart';
import '../../domain/paybacks.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_feed.dart';
import '../entries/entries_providers.dart';
import '../inbox/inbox_screen.dart';

/// Every Pending Entry, also one for a later day, which the Inbox doesn't
/// show yet.
final _allPendingProvider = StreamProvider.autoDispose<List<EntryItem>>(
  (ref) => ref.watch(entriesRepositoryProvider).watchPending(),
);

/// Everyone's Paybacks (ADR 0034).
final paybacksProvider = Provider.autoDispose<List<PersonPaybacks>>(
  (ref) => paybacksByPerson(
    ref.watch(_allPendingProvider).value ?? const [],
    ref.watch(entryItemsProvider).value ?? const [],
  ),
);

/// Who still has to pay the user back, and how much (canvas `PeopleView`).
class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = _muted(context);
    final all = ref.watch(paybacksProvider);
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    final owing = [
      for (final p in all)
        if (p.open.isNotEmpty) p,
    ];
    final settled = [
      for (final p in all)
        if (p.open.isEmpty) p,
    ];
    final open = [for (final p in owing) ...p.open];
    String bills(int n) => ref.digits(context.plural('billCount', n));
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('people'))),
      body: all.isEmpty || home == null
          ? emptyNote(context, 'noPaybacks')
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                SectionCaption(context.tr('toComeBack')),
                BigMoney(paybackTotals(open, home).first),
                for (final more in paybackTotals(open, home).skip(1))
                  MoneyText(more, style: muted),
                if (owing.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    context.tr(
                      'fromPeopleBills',
                      args: [
                        ref.digits(context.plural('peopleCount', owing.length)),
                        bills(billCount(open)),
                      ],
                    ),
                    style: muted,
                  ),
                  const SizedBox(height: 20),
                  InsetGroupedRows(
                    children: [
                      for (final p in owing)
                        _PersonRow(
                          p,
                          note: bills(billCount(p.open)),
                          amounts: [
                            for (final m in paybackTotals(p.open, home))
                              if (m.minorUnits > 0) m,
                          ],
                        ),
                    ],
                  ),
                ],
                if (settled.isNotEmpty) ...[
                  SectionCaption(context.tr('settled')),
                  InsetGroupedRows(
                    children: [
                      for (final p in settled)
                        _PersonRow(
                          p,
                          note:
                              '${context.tr('allPaidBack')} · '
                              '${bills(billCount(p.paid))}',
                          amounts: [Money(0, home)],
                        ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

TextStyle _muted(BuildContext context) =>
    Theme.of(context).textTheme.bodyMedium!
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

class _PersonRow extends StatelessWidget {
  const _PersonRow(this.paybacks, {required this.note, required this.amounts});

  final PersonPaybacks paybacks;
  final String note;
  final List<Money> amounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final person = paybacks.person;
    return InkWell(
      key: Key('person.${person.id}'),
      onTap: () => Navigator.of(context)
          .push(MotionPageRoute<void>(builder: (_) => PersonScreen(person.id))),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 10, 12),
        child: Row(
          spacing: 12,
          children: [
            PersonAvatar(id: person.id, name: person.name),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(person.name, style: theme.textTheme.bodyLarge),
                  Text(note, style: _muted(context).copyWith(fontSize: 13)),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final m in amounts)
                    OneLineMoney(
                      m,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// One Person's Paybacks: those to come, which can be confirmed here too, and
/// those that came.
class PersonScreen extends ConsumerWidget {
  const PersonScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paybacks = ref
        .watch(paybacksProvider)
        .where((p) => p.person.id == id)
        .firstOrNull;
    final home = ref.watch(settingsProvider).value?.defaultCurrency;
    return Scaffold(
      appBar: AppBar(title: Text(paybacks?.person.name ?? '')),
      body: paybacks == null || home == null
          ? const SizedBox.shrink()
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (paybacks.open.isNotEmpty)
                  _inset(SectionCaption(context.tr('toComeBack'))),
                for (final e in paybacks.open) PendingCard(e, home),
                if (paybacks.paid.isNotEmpty) ...[
                  _inset(SectionCaption(context.tr('paidBack'))),
                  _inset(
                    InsetGroupedRows(
                      children: [
                        for (final e in paybacks.paid)
                          InkWell(
                            key: Key('paid.${e.id}'),
                            onTap: () => Navigator.of(context).push(
                              MotionPageRoute<void>(
                                builder: (_) => EditEntryScreen(entry: e),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              child: Row(
                                spacing: 12,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${e.title} · ${formatShortDay(DateTime(e.paidDate.year, e.paidDate.month, e.paidDate.day), Localizations.localeOf(context).toString(), arabicIndicDigits: ref.arabicIndic)}',
                                    ),
                                  ),
                                  OneLineMoney(e.shownIn(home).amount),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: child,
  );
}
