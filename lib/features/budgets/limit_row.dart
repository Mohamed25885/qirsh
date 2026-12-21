import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_money.dart';
import '../../core/digits.dart';
import '../../core/number_marks.dart';
import '../../core/theme.dart';
import '../../core/widgets/projected_bar.dart';
import '../../data/database.dart';
import '../../domain/budget.dart';
import '../../domain/money.dart';
import '../entries/category_display.dart';

/// One Category Limit or Tag Limit row (canvas BudgetSet and Main): the
/// icon (or a Tag dot), the name, what is left or over (amber when over), the
/// spent-of-limit line and percent, a ProjectedBar with the Pending part
/// striped, and the "+ EGP 240 projected, Pending" line when there is one.
class LimitRow extends ConsumerWidget {
  const LimitRow({
    super.key,
    required this.kind,
    this.category,
    this.tag,
    required this.limit,
    required this.spent,
    required this.pending,
    this.onTap,
  });

  final LimitKind kind;
  final Category? category;
  final Tag? tag;
  final Money limit;
  final int spent;
  final int pending;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 12,
      color: scheme.onSurfaceVariant,
    );
    String fmt(Money money) => moneyShortLine(
      money,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    final name = kind == LimitKind.tag
        ? '${tag?.name ?? ''} \u00b7 ${context.tr('tag')}'
        : (category == null ? '' : categoryLabel(context, category!));
    final left = limit.minorUnits - spent;
    final over = left < 0;
    final pct = limit.minorUnits <= 0
        ? 0
        : ((spent * 100) / limit.minorUnits).round();
    final Widget leading;
    if (kind == LimitKind.tag) {
      final colour = tag?.colour == null
          ? defaultTagColour
          : Color(tag!.colour!);
      leading = Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colour.withValues(alpha: 0.18),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(shape: BoxShape.circle, color: colour),
        ),
      );
    } else {
      final style = categoryStyleOf(
        category?.builtIn,
        category?.colour,
        category?.icon,
      );
      leading = CircleAvatar(
        radius: 18,
        backgroundColor: style.colour.withValues(alpha: 0.18),
        foregroundColor: style.colour,
        child: Icon(style.icon, size: 18),
      );
    }
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(
                        name,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Text(
                        over
                            ? context.tr(
                                'limitOver',
                                args: [fmt(Money(-left, limit.currency))],
                              )
                            : context.tr(
                                'limitLeft',
                                args: [fmt(Money(left, limit.currency))],
                              ),
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          fontSize: 14,
                          color: over ? scheme.error : scheme.onSurfaceVariant,
                          fontWeight: over ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(
                          'spentOfLimit',
                          args: [
                            fmt(Money(spent, limit.currency)),
                            moneyShortNumber(
                              limit,
                              arabicIndic: ref.arabicIndic,
                              marks: ref.marks,
                            ),
                          ],
                        ),
                        style: muted,
                      ),
                    ),
                    Text('$pct%', style: muted),
                  ],
                ),
                const SizedBox(height: 6),
                ProjectedBar(
                  confirmed: limit.minorUnits <= 0
                      ? 0
                      : spent / limit.minorUnits,
                  projected: pending > 0 && limit.minorUnits > 0
                      ? pending / limit.minorUnits
                      : 0,
                  height: 4,
                  color: over ? scheme.error : null,
                ),
                if (pending > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '+ ${context.tr('projectedPending', args: [fmt(Money(pending, limit.currency))])}',
                      style: muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}
