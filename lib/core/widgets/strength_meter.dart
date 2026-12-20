import 'package:material_ui/material_ui.dart';

/// A passphrase's strength (canvas row 18): four equal segments in primary
/// for filled and surfaceContainerHigh for empty, and a plain word under it.
/// Never red or green.
class StrengthMeter extends StatelessWidget {
  const StrengthMeter({
    super.key,
    required this.filled,
    required this.label,
    this.segments = 4,
  });

  /// How many segments are filled, 0 to [segments].
  final int filled;
  final String label;
  final int segments;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 6,
          children: [
            for (var i = 0; i < segments; i++)
              Expanded(
                child: Container(
                  key: Key('strengthSegment.$i'),
                  height: 6,
                  decoration: BoxDecoration(
                    color: i < filled
                        ? scheme.primary
                        : scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: theme.textTheme.bodyMedium!.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
