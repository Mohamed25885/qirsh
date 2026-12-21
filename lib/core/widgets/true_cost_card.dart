import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The navy card that shows what an Installment Plan really costs (canvas
/// Installment): a navy-06 card (radius 28, padding 20 by 18) with a muted
/// True Cost caption, a 36 light percent with a 14 navy-02 suffix, a 14/1.5
/// white explanation and navy-02 13 notes 16 apart. It keeps its colours in
/// both themes.
class TrueCostCard extends StatelessWidget {
  const TrueCostCard({
    super.key,
    required this.percent,
    required this.suffix,
    required this.explanation,
    this.notes = const [],
  });

  /// The yearly cost, such as "31.7%".
  final String percent;

  /// The word after the figure, such as "a year".
  final String suffix;

  /// The plain explanation, with any quoted rate in bold.
  final Widget explanation;

  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final caption = theme.textTheme.labelSmall!.copyWith(
      fontSize: 11,
      letterSpacing: arabic ? 0 : 1.3,
      fontWeight: arabic ? FontWeight.w600 : FontWeight.w500,
      color: QirshColours.navy02,
    );
    return Container(
      key: const Key('trueCostCard'),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: QirshColours.navy06,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('trueCost').toUpperCase(), style: caption),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '\u2066$percent\u2069',
                style: theme.textTheme.headlineMedium!.copyWith(
                  fontSize: 36,
                  fontWeight: FontWeight.w300,
                  color: QirshColours.textOnDark,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  suffix,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    fontSize: 14,
                    color: QirshColours.navy02,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          DefaultTextStyle(
            style: theme.textTheme.bodyMedium!.copyWith(
              fontSize: 14,
              height: 1.5,
              color: QirshColours.textOnDark,
            ),
            child: explanation,
          ),
          if (notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  for (final note in notes)
                    Text(
                      note,
                      style: theme.textTheme.bodySmall!.copyWith(
                        fontSize: 13,
                        color: QirshColours.navy02,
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
