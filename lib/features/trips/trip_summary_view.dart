import 'dart:math';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../core/countries.dart';
import '../../core/digits.dart';
import '../../core/format_day.dart';
import '../../core/format_money.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/day_bars.dart';
import '../../core/widgets/projected_bar.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/calendar_day.dart';
import '../../domain/money.dart';
import '../../domain/trip.dart';
import '../../domain/trip_budget.dart';
import '../../domain/trip_summary.dart';
import '../entries/category_display.dart';
import '../entries/entries_providers.dart';

/// A Past Trip's figures under its total (canvas PastTrip): the daily average,
/// what was set aside, a bar for each day, by Category and by country.
class TripSummary extends ConsumerWidget {
  const TripSummary({super.key, required this.trip, required this.totals});

  final Trip trip;
  final TripTotals totals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 12,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final locale = Localizations.localeOf(context);
    final budget = TripBudget(trip, totals, trip.lastDay);
    final categories = ref.watch(categoriesProvider).value ?? [];
    final byCategory = tripByCategory(totals);
    final byCountry = tripByCountry(trip, totals, countryOfTimeZone);

    String line(Money m) => moneyShortLine(
      m,
      locale.toLanguageTag(),
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    Money floor(Money m) => m.minorUnits < 0 ? Money(0, m.currency) : m;
    // Refunds above spending are money back, said in words, as on Home.
    String amount(Money m) =>
        m.minorUnits < 0 ? '${line(-m)} ${context.tr('moneyBack')}' : line(m);
    String day(CalendarDay d) => formatDay(
      DateTime(d.year, d.month, d.day),
      locale.toLanguageTag(),
      arabicIndicDigits: ref.arabicIndic,
    );
    Widget card(String key, String label, Money value) => Expanded(
      child: Container(
        key: Key(key),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(label, style: muted),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                line(value),
                style: theme.textTheme.titleLarge!.copyWith(fontSize: 20),
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              card(
                'tripAverage',
                context.tr('dailyAverage'),
                floor(budget.dailyAverage),
              ),
              card(
                'tripSetAside',
                context.tr('preTripAndOneOffs'),
                floor(budget.setAside),
              ),
            ],
          ),
        ),
        SectionCaption(context.tr('eachDayCoverage')),
        DayBars(
          key: const Key('tripDayBars'),
          days: [for (final d in budget.spentOn) d.minorUnits],
          budget: budget.dailyBudget.minorUnits,
          semanticLabel: [
            context.tr('spentEachDay'),
            for (final (i, d) in budget.spentOn.indexed)
              ref.digits(
                context.tr('dayAmount', args: ['${i + 1}', line(floor(d))]),
              ),
          ].join(', '),
        ),
        const SizedBox(height: 6),
        Row(
          spacing: 8,
          children: [
            Expanded(child: Text(day(trip.start), style: muted)),
            Expanded(
              flex: 2,
              child: Text(
                '- - ${context.tr('dailyBudgetLine', args: [line(budget.dailyBudget)])}',
                textAlign: TextAlign.center,
                style: muted,
              ),
            ),
            Expanded(
              child: Text(
                day(trip.lastDay),
                textAlign: TextAlign.end,
                style: muted,
              ),
            ),
          ],
        ),
        if (byCategory.isNotEmpty) ...[
          SectionCaption(context.tr('byCategory')),
          InsetGroupedRows(
            children: [
              for (final row in byCategory)
                _CategoryRow(
                  key: Key('tripCategory.${row.categoryId}'),
                  look:
                      categoryById(categories, row.categoryId)?.look ??
                      categoryStyleOf('other', null, null),
                  name: switch (categoryById(categories, row.categoryId)) {
                    final c? => categoryLabel(context, c),
                    null => context.tr('categoryName.other'),
                  },
                  amount: amount(row.amount),
                  // Against the largest, whose bar is full.
                  part:
                      max(row.amount.minorUnits, 0) /
                      max(byCategory.first.amount.minorUnits, 1),
                ),
            ],
          ),
        ],
        if (byCountry.isNotEmpty) ...[
          SectionCaption(context.tr('byCountry')),
          InsetGroupedRows(
            children: [
              for (final row in byCountry)
                Padding(
                  key: Key('tripCountry.${row.country}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: countryName(row.country, locale.languageCode),
                            children: [
                              if (row.days > 0)
                                TextSpan(
                                  text:
                                      ' · ${ref.digits(context.plural('dayCount', row.days))}',
                                  style: muted,
                                ),
                            ],
                          ),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          amount(row.amount),
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    super.key,
    required this.look,
    required this.name,
    required this.amount,
    required this.part,
  });

  final CategoryStyle look;
  final String name;
  final String amount;

  /// The bar, 0 to 1.
  final double part;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!
        .copyWith(fontSize: 14);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: look.colour.withValues(alpha: 0.18),
            foregroundColor: look.colour,
            child: Icon(look.icon, size: 16),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    Expanded(child: Text(name, style: style)),
                    Expanded(
                      child: Text(
                        amount,
                        textAlign: TextAlign.end,
                        style: style,
                      ),
                    ),
                  ],
                ),
                ProjectedBar(confirmed: part, projected: 0, height: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
