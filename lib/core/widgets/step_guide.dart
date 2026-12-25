import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../digits.dart';

/// One numbered step of a StepGuide: a 30 circle, a semi-bold title and a muted
/// line, with [child] under them.
class GuideStep extends ConsumerWidget {
  const GuideStep({
    super.key,
    required this.number,
    required this.title,
    required this.hint,
    this.child,
  });

  final int number;
  final String title;
  final String hint;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: theme.colorScheme.secondaryContainer,
          foregroundColor: theme.colorScheme.onSecondaryContainer,
          child: Text(
            ref.digits('$number'),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyLarge!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                hint,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              ?child,
            ],
          ),
        ),
      ],
    );
  }
}
