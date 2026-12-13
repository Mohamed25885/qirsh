import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

/// Onboarding's progress: one dot per step, the current one a wider pill.
/// Steps reached are primary, the ones to come are muted. Spoken as
/// "Step 2 of 3". The order follows the reading direction.
class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.count, required this.current});

  final int count;

  /// Zero-based.
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: context.tr('stepOf', args: ['${current + 1}', '$count']),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Container(
              width: i == current ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i <= current
                    ? scheme.primary
                    : scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
