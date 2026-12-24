import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';

/// One segment of a [SegmentedControl].
class SegmentedOption<T> {
  const SegmentedOption(this.value, this.label, {this.enabled = true});

  final T value;
  final String label;
  final bool enabled;
}

/// Daily / Calendar / Monthly: segments in a rounded tray, labels semi-bold,
/// the selected one filled (secondaryContainer). Segments share the width.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<SegmentedOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Text label(SegmentedOption<T> o) => Text(
      o.label,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelLarge!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: !o.enabled
            ? scheme.onSurfaceVariant
            : o.value == selected
            ? scheme.onSecondaryContainer
            : scheme.onSurface,
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      // The selected fill is one tile that slides between the segments.
      child: Stack(
        children: [
          Positioned.fill(
            child: SlidingFill(
              index: options.indexWhere((o) => o.value == selected),
              count: options.length,
              duration: Motion.short,
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Row(
            children: [
              for (final o in options)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: o.value == selected,
                    enabled: o.enabled,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: o.enabled ? () => onChanged(o.value) : null,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: o.label.contains(' ')
                            ? label(o)
                            // One word can't wrap: it shrinks before it breaks.
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: label(o),
                              ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
