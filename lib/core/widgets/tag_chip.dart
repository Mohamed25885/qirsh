import 'package:material_ui/material_ui.dart';

/// A Tag as a pill: its colour as a dot, a hairline border and a faint fill,
/// then its name. [large] is the 44-high one of the Edit Tag preview.
class TagChip extends StatelessWidget {
  const TagChip({
    super.key,
    required this.name,
    required this.colour,
    this.large = false,
  });

  final String name;
  final Color colour;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dot = large ? 12.0 : 10.0;
    return Container(
      constraints: BoxConstraints(minHeight: large ? 44 : 32),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.12),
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
              style: (large
                  ? theme.textTheme.bodyLarge
                  : theme.textTheme.bodyMedium),
            ),
          ),
        ],
      ),
    );
  }
}
