import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/countries.dart';
import '../../core/format_money.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../data/tables.dart' show stableId;
import '../../domain/entry.dart';
import '../../domain/money.dart';
import '../trips/trips_providers.dart';
import 'entries_providers.dart';

/// The currency a new Entry starts in away from home. [country] is where the
/// phone is, or null when it came from the Trip.
typedef SuggestedCurrency = ({String currency, String? country});

/// The currency of the country the phone is in; with Location-Based Currency
/// off, or nowhere detected, the one last spent in on today's Trip (ADR 0012).
/// Null when that is the Default Currency: there is nothing to suggest.
Future<SuggestedCurrency?> suggestCurrency(WidgetRef ref) async {
  final settings = await ref.read(settingsProvider.future);
  if (settings == null) return null;
  // Read before waiting on the phone: the screen may be gone by then.
  final trip = ref.read(activeTripProvider);
  final entries = ref.read(entryItemsProvider).value ?? [];
  if (settings.locationBasedCurrency) {
    final country = await ref.read(locationSourceProvider).country();
    final currency = country == null ? null : currencyOfCountry(country);
    if (currency != null && Money.currencies.contains(currency)) {
      return currency == settings.defaultCurrency
          ? null
          : (currency: currency, country: country);
    }
  }
  if (trip == null) return null;
  // Newest first. A Pre-trip Expense was paid at home, so it says nothing.
  final last = entries
      .where(
        (e) =>
            e.tripId == trip.id &&
            e.type == EntryType.expense &&
            // A card's foreign fee is in its own currency, not the place's.
            e.categoryId != stableId('category/fees') &&
            e.paidDate >= trip.start,
      )
      .firstOrNull
      ?.paid
      .currency;
  return last == null || last == settings.defaultCurrency
      ? null
      : (currency: last, country: null);
}

/// Under an Expense's amount away from home (canvas `ForeignSpend`): "VND ·
/// here", the Trip's other currencies and the Default Currency, one tap away,
/// and why the first was picked.
class AwayCurrencies extends ConsumerWidget {
  const AwayCurrencies(
    this.away, {
    super.key,
    required this.home,
    required this.selected,
    required this.onPicked,
  });

  final SuggestedCurrency away;
  final String? home;
  final String selected;
  final ValueChanged<String> onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final country = away.country;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        ChipRow(
          inset: 20,
          children: [
            for (final c in {
              away.currency,
              ...?ref.watch(activeTripProvider)?.currencies,
              ?home,
            })
              ChoiceChip(
                key: Key('away.$c'),
                label: Text(
                  c == away.currency && country != null
                      ? context.tr('currencyHere', args: [c])
                      : c,
                ),
                selected: c == selected,
                showCheckmark: false,
                onSelected: (_) => onPicked(c),
              ),
          ],
        ),
        if (country != null && selected == away.currency)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              context.tr(
                'suggestedHere',
                args: [
                  isolate(away.currency),
                  countryName(
                    country,
                    Localizations.localeOf(context).languageCode,
                  ),
                ],
              ),
              style: theme.textTheme.bodySmall!.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
