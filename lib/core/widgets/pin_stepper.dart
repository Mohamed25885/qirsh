import 'package:material_ui/material_ui.dart';

/// The step pills over the PIN dots (canvas rows 12 and 18): "Current",
/// "New", "Repeat", the current one filled with secondaryContainer and
/// semi-bold, the rest muted.
class PinStepper extends StatelessWidget {
  const PinStepper({super.key, required this.steps, required this.current});

  final List<String> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Shrinks rather than overflows at a large text size.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 6,
        children: [
          for (final (i, label) in steps.indexed)
            Container(
              key: Key('pinStep.$i'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: i == current
                    ? scheme.secondaryContainer
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                label,
                style: theme.textTheme.bodySmall!.copyWith(
                  fontSize: 12,
                  fontWeight: i == current ? FontWeight.w600 : FontWeight.w400,
                  color: i == current
                      ? scheme.onSurface
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The PIN dots (canvas rows 12 and 18): 14 round dots 18 apart, filled ones
/// primary and empty ones a 2 outline ring. With [mismatch] every dot turns
/// amber and an amber 13 line sits 10 below; otherwise a muted 13 [hint]
/// sits 18 below.
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.filled,
    this.count = 4,
    this.mismatch = false,
    this.message,
    this.hint,
  });

  final int filled;
  final int count;
  final bool mismatch;

  /// The amber line shown with [mismatch].
  final String? message;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          textDirection: TextDirection.ltr,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 18,
          children: [
            for (var i = 0; i < count; i++)
              Container(
                key: Key('pinDot.$i'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: mismatch
                      ? scheme.error
                      : i < filled
                      ? scheme.primary
                      : null,
                  border: mismatch || i < filled
                      ? null
                      : Border.all(color: scheme.outline, width: 2),
                ),
              ),
          ],
        ),
        if (mismatch && message != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              message!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium!.copyWith(
                fontSize: 13,
                color: scheme.error,
              ),
            ),
          )
        else if (!mismatch && hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Text(
              hint!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium!.copyWith(
                fontSize: 13,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}
