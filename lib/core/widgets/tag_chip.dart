import 'package:material_ui/material_ui.dart';

/// A Tag as a pill: its colour as a dot, a hairline border and a faint fill,
/// then its name. [large] is the 44-high one of the Edit Tag preview.
/// [onRemove] makes it a picked Tag on a form: a 36-high pill, a stronger
/// fill, and an x that takes it off. [outline] is a suggestion: no fill, a
/// regular name, and [onTap] picks it.
class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.name,
    required this.colour,
    this.large = false,
    this.onRemove,
    this.removeLabel,
    this.outline = false,
    this.onTap,
  });

  final String name;
  final Color colour;
  final bool large;
  final VoidCallback? onRemove;

  /// What a screen reader says for the x, such as "Remove work".
  final String? removeLabel;
  final bool outline;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dot = large ? 12.0 : 10.0;
    final picked = onRemove != null;
    final chip = Container(
      constraints: BoxConstraints(
        minHeight: large ? 44 : (picked || outline ? 36 : 32),
      ),
      padding: EdgeInsetsDirectional.only(start: 14, end: picked ? 6 : 14),
      decoration: BoxDecoration(
        color: outline ? null : colour.withValues(alpha: picked ? 0.2 : 0.12),
        border: Border.all(color: colour),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
          ),
          SizedBox(width: large ? 10 : 8),
          // Shrinks with an ellipsis before anything beside it is squeezed.
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (large
                          ? theme.textTheme.bodyLarge
                          : theme.textTheme.bodyMedium)!
                      .copyWith(fontWeight: picked ? FontWeight.w600 : null),
            ),
          ),
          if (picked) ...[
            const SizedBox(width: 4),
            Semantics(
              button: true,
              label: removeLabel,
              child: InkResponse(
                onTap: onRemove,
                radius: 18,
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ] else if (outline)
            const SizedBox(width: 4),
        ],
      ),
    );
    return onTap == null
        ? chip
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: chip,
          );
  }
}
