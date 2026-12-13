import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';

/// Every currency, filtered by what the user types. Returns the tapped code,
/// or an empty string for "None" when [allowNone] is set. [exclude] is left
/// out of the list (the Default Currency, when picking a Display Currency).
class CurrencySheet extends StatefulWidget {
  const CurrencySheet({super.key, this.allowNone = false, this.exclude});

  final bool allowNone;
  final String? exclude;

  @override
  State<CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<CurrencySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toUpperCase();
    final matches = [
      for (final c in Money.currencies)
        if (c != widget.exclude && c.contains(query)) c,
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: true,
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
                  for (final c in matches)
                    ListTile(
                      title: Text(c),
                      onTap: () => Navigator.of(context).pop(c),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
