import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

/// One whole-record version of a Conflict (canvas Conflicts).
class ConflictSide {
  const ConflictSide({
    required this.label,
    required this.lines,
    this.flagged = false,
    this.highlighted = false,
  });

  /// "This phone" or "Backup".
  final String label;

  /// The record's lines; the first (the amount) is semi-bold.
  final List<String> lines;

  /// Shows the amber Flagged mark.
  final bool flagged;

  /// Draws the card with a 2 primary border.
  final bool highlighted;
}

/// Two whole-record versions side by side: 16-radius cards 8 apart, the
/// flagged one marked amber ("Flagged") and the highlighted one outlined 2 in
/// primary, then an optional muted note under them.
class ConflictPair extends StatelessWidget {
  const ConflictPair({
    super.key,
    required this.thisPhone,
    required this.backup,
    this.note,
  });

  final ConflictSide thisPhone;
  final ConflictSide backup;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 12,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(
              child: _SideCard(side: thisPhone, sideKey: 'thisPhone'),
            ),
            Expanded(
              child: _SideCard(side: backup, sideKey: 'backup'),
            ),
          ],
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(note!, style: muted),
          ),
      ],
    );
  }
}

class _SideCard extends StatelessWidget {
  const _SideCard({required this.side, required this.sideKey});

  final ConflictSide side;
  final String sideKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final caption = theme.textTheme.labelSmall!.copyWith(
      fontSize: 11,
      letterSpacing: arabic ? 0 : 1.3,
      fontWeight: arabic ? FontWeight.w600 : FontWeight.w500,
      color: scheme.onSurfaceVariant,
    );
    return Container(
      key: Key('conflict.$sideKey'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: side.highlighted ? scheme.primary : scheme.outline,
          width: side.highlighted ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(side.label.toUpperCase(), style: caption),
              if (side.flagged)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.flag_outlined, size: 12, color: scheme.error),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        context.tr('flagged'),
                        style: theme.textTheme.labelSmall!.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: scheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          for (final (i, line) in side.lines.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                line,
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontSize: 13,
                  fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
