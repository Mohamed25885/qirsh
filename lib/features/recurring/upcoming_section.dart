import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/widgets/money_text.dart';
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                rule != null ? Icons.event_repeat_outlined : Icons.credit_card,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(date, style: muted),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Flexible, so a long amount wraps instead of overflowing.
              Flexible(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (rule != null) ...[
                      MoneyText(
                        rule.amount,
                        income: rule.kind == EntryType.income,
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (rule.estimated)
                        Text(context.tr('about'), style: muted),
                    ] else
                      // The card's own balance, below zero, so it reads "owed".
                      MoneyText(
                        card!.balance,
                        owed: true,
                        style: theme.textTheme.bodyLarge,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (card != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('payCard'),
                // A Card Payment of what is owed, to change before saving
                // (ADR 0016). Saving it is what clears the Due Day Reminder.
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        AddEntryScreen(account: card.account, payCard: card),
                  ),
                ),
                child: Text(context.tr('iPaid')),
              ),
            ),
        ],
      ),
    );
  }
}
