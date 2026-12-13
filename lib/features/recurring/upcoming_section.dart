import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry.dart';
import '../../domain/upcoming.dart';
import '../entries/add_entry_screen.dart';
import '../reminders/reminders_providers.dart';

/// Home's UPCOMING section: the next Occurrences of Recurring Rules and the
/// next Due Day of a Credit Card that still owes something, each with an
/// "I paid" for the card (docs/design/theme.md). Nothing shows when nothing is
/// coming.
class UpcomingSection extends ConsumerWidget {
  const UpcomingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recurringRulesProvider).value ?? [];
    final cards = ref.watch(owingCardsProvider);
    final now = ref.watch(clockProvider)();
    final items = upcoming(
      today: CalendarDay.of(now),
      rules: rules,
      cards: [for (final c in cards) c.due],
    );
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCaption(context.tr('upcoming')),
        InsetGroupedRows(
          children: [
            for (final item in items)
              _Row(
                item,
                card: item.card == null
                    ? null
                    : cards
                          .firstWhere((c) => c.due.id == item.card!.id)
                          .balance,
              ),
          ],
        ),
      ],
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row(this.item, {this.card});

  final UpcomingItem item;

  /// The Credit Card's balance, for a card row.
  final AccountBalance? card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final day = item.day;
    final date = formatDay(
      DateTime(day.year, day.month, day.day),
      Localizations.localeOf(context).toLanguageTag(),
      arabicIndicDigits: ref.arabicIndic,
    );
    final rule = item.rule;
    final card = this.card;
    final title = rule != null
        ? isolate(rule.name)
        : context.tr('cardPaymentDue', args: [isolate(item.card!.name)]);
    final amountStyle = theme.textTheme.bodyLarge;
    // The title has the row's whole width, so "Visa payment due" never
    // wraps; the date and the amount share the line under it.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            rule != null ? Icons.event_repeat_outlined : Icons.credit_card,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: Text(date, style: muted)),
                    const SizedBox(width: 8),
                    if (rule != null)
                      OneLineMoney(
                        rule.amount,
                        income: rule.kind == EntryType.income,
                        style: amountStyle,
                      )
                    else
                      // The card's own balance, below zero, so it reads "owed".
                      OneLineMoney(
                        card!.balance,
                        owed: true,
                        style: amountStyle,
                      ),
                  ],
                ),
                if (rule != null && rule.estimated)
                  Text(
                    context.tr('about'),
                    textAlign: TextAlign.end,
                    style: muted,
                  ),
                if (card != null)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      key: const Key('payCard'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      // A Card Payment of what is owed, to change before
                      // saving (ADR 0016). Saving it is what clears the Due
                      // Day Reminder.
                      onPressed: () => Navigator.of(context).push(
                        MotionPageRoute<void>(
                          builder: (_) => AddEntryScreen(
                            account: card.account,
                            payCard: card,
                          ),
                        ),
                      ),
                      child: Text(context.tr('iPaid')),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
