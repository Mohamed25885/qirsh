import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry.dart';
import '../../domain/recurrence.dart';
import '../../domain/recurring_rule.dart';
import '../entries/entries_feed.dart';
import 'recurring_rule_form.dart';

/// "Every month", "Every 2 weeks".
String repeatSummary(BuildContext context, Recurrence r, WidgetRef ref) =>
    r.every == 1
    ? context.tr('repeat.one.${r.unit.name}')
    : context.tr(
        'repeat.many',
        args: [ref.digits('${r.every}'), context.tr('unitMany.${r.unit.name}')],
      );

/// The Recurring Rules, and where to add one or stop one (ADR 0023).
class RecurringRulesScreen extends ConsumerWidget {
  const RecurringRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recurringRulesProvider).value ?? [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('recurringRules'))),
      body: Column(
        children: [
          Expanded(
            child: rules.isEmpty
                ? emptyNote(context, 'noRecurringRules')
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      InsetGroupedRows(
                        children: [for (final r in rules) _RuleRow(r)],
                      ),
                    ],
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                key: const Key('addRule'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RecurringRuleForm(),
                  ),
                ),
                child: Text(context.tr('addRecurringRule')),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends ConsumerWidget {
  const _RuleRow(this.rule);

  final RecurringRule rule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final today = CalendarDay.of(ref.watch(clockProvider)());
    final next = rule.nextOnOrAfter(today);
    final nextText = formatDay(
      DateTime(next.year, next.month, next.day),
      Localizations.localeOf(context).toLanguageTag(),
      arabicIndicDigits: ref.arabicIndic,
    );
    // As an Upcoming row: icon, semi-bold name, muted schedule, then the
    // amount on the trailing side and the bin.
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 4, 12),
      child: Row(
        children: [
          Icon(
            Icons.event_repeat_outlined,
            size: 20,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isolate(rule.name),
                  style: theme.textTheme.bodyLarge!.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${repeatSummary(context, rule.recurrence, ref)} · '
                  '${context.tr('nextOn', args: [nextText])}',
                  style: muted,
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    if (rule.estimated) Text(context.tr('about'), style: muted),
                    MoneyText(
                      rule.amount,
                      income: rule.kind == EntryType.income,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            key: const Key('deleteRule'),
            tooltip: context.tr('delete'),
            color: theme.colorScheme.onSurfaceVariant,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.tr('deleteRule')),
        content: Text(context.tr('deleteRuleBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.tr('delete')),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await saveOrShowError(
      context,
      () => ref.read(recurringRepositoryProvider).delete(rule.id),
    );
  }
}
