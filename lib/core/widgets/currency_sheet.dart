import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../../domain/currency_symbols.dart';
import '../../domain/money.dart';
import '../../domain/rate.dart';
import '../currency_names.dart';
import '../digits.dart';
import '../format_day.dart';
import '../format_money.dart';
import '../number_marks.dart';
import 'qirsh_sheet.dart';
import 'widgets.dart';

/// Opens a [CurrencySheet] and returns the tapped code, an empty string for
/// "None" when [allowNone] is set, or null when closed without a pick.
/// [selected] gets a check; [exclude] is left out of the list (the Default
/// Currency, when picking a Display Currency).
Future<String?> showCurrencySheet(
  BuildContext context, {
  bool allowNone = false,
  String? exclude,
  String? selected,
}) => showQirshSheet<String>(
  context,
  title: context.tr('currency'),
  builder: (_) =>
      CurrencySheet(allowNone: allowNone, exclude: exclude, selected: selected),
);

/// Every currency, filtered by what the user types, search first. With no
/// text the currencies in use come first under Recent: those of the user's
/// Accounts, their Default and their Display Currency.
class CurrencySheet extends ConsumerStatefulWidget {
  const CurrencySheet({
    super.key,
    this.allowNone = false,
    this.exclude,
    this.selected,
  });

  final bool allowNone;
  final String? exclude;
  final String? selected;

  @override
  ConsumerState<CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends ConsumerState<CurrencySheet> {
  String _query = '';

  /// The currencies the user already holds: their Default and Display
  /// Currency and those of their Accounts, minus [CurrencySheet.exclude].
  // shortcut: "recent" is the currencies the user already holds, not the
  // ones last picked; track picks when that proves too coarse.
  List<String> _recent() {
    final settings = ref.watch(settingsProvider).value;
    return <String>{
          ?settings?.defaultCurrency,
          ?settings?.displayCurrency,
          for (final b in ref.watch(balancesProvider).value ?? [])
            b.account.currency,
        }
        .where((c) => c != widget.exclude && Money.currencies.contains(c))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final query = _query.trim().toUpperCase();
    final recent = _recent();
    final showRecent = query.isEmpty && recent.isNotEmpty;
    final matches = [
      for (final c in Money.currencies)
        if (c != widget.exclude &&
            c.contains(query) &&
            !(showRecent && recent.contains(c)))
          c,
    ];
    final defaultCurrency = ref.watch(settingsProvider).value?.defaultCurrency;
    // Cache only: the sheet never fetches (#64).
    final rates = defaultCurrency == null
        ? const <String, ({Rate rate, CalendarDay day})>{}
        : ref.watch(cachedRatesToProvider(defaultCurrency)).value ?? const {};
    final today = CalendarDay.of(ref.watch(clockProvider)());
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    Widget tile(String code) {
      final symbol = currencySymbol(code);
      final name = currencyName(code, language);
      final cached = code == defaultCurrency ? null : rates[code];
      final older = cached != null && cached.day != today;
      return ListTile(
        key: Key('currency.$code'),
        title: Text(symbol == null ? code : '$code · $symbol'),
        subtitle: name == null && cached == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (name != null) Text(name),
                  if (cached != null)
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        if (older)
                          Icon(
                            Icons.schedule,
                            size: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        Text(
                          rateMoneyLine(
                            code,
                            cached.rate,
                            defaultCurrency!,
                            marks: ref.marks,
                            arabicIndic: ref.arabicIndic,
                          ),
                          style: muted,
                        ),
                        if (older)
                          Text(
                            context.tr(
                              'rateFrom',
                              args: [
                                formatShortDay(
                                  DateTime(
                                    cached.day.year,
                                    cached.day.month,
                                    cached.day.day,
                                  ),
                                  language,
                                  arabicIndicDigits: ref.arabicIndic,
                                ),
                              ],
                            ),
                            style: muted,
                          ),
                      ],
                    ),
                ],
              ),
        trailing: code == widget.selected
            ? Icon(Icons.check, color: scheme.primary, size: 20)
            : null,
        onTap: () => Navigator.of(context).pop(code),
      );
    }

    return FractionallySizedBox(
      heightFactor: 0.8,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: context.tr('searchCurrency'),
                prefixIcon: const Icon(Icons.search),
              ),
              onChanged: (text) => setState(() => _query = text),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (widget.allowNone)
                  ListTile(
                    title: Text(context.tr('none')),
                    onTap: () => Navigator.of(context).pop(''),
                  ),
                if (showRecent) ...[
                  SectionCaption(context.tr('recentCurrencies')),
                  for (final c in recent) tile(c),
                  SectionCaption(context.tr('allCurrencies')),
                ],
                for (final c in matches) tile(c),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
