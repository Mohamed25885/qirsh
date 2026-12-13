import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The 24 icons of [categoryIcons] in a grid, 6 to a row. The chosen one has
/// a primary outline and shows in [colour] on a tint of it. Categories only:
/// a Tag has no icon.
class IconPicker extends StatelessWidget {
  const IconPicker({
    super.key,
    required this.selected,
    required this.colour,
    required this.onChanged,
  });

  /// The key of the chosen icon.
  final String selected;

  /// The Category's colour, for the chosen cell.
  final Color colour;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final keys = categoryIcons.keys.toList();
    return Column(
      children: [
        for (var row = 0; row < keys.length; row += 6)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 8),
            child: Row(
              children: [
                for (var i = row; i < row + 6; i++) ...[
                  if (i > row) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: keys[i] == selected,
                      label: keys[i],
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onChanged(keys[i]),
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: keys[i] == selected
                                ? colour.withValues(alpha: 0.18)
                                : null,
                            border: Border.all(
                              width: keys[i] == selected ? 2 : 1,
                              color: keys[i] == selected
                                  ? scheme.primary
                                  : scheme.surfaceContainerHigh,
                            ),
                          ),
                          child: Icon(
                            categoryIcons[keys[i]],
                            size: 22,
                            color: keys[i] == selected
                                ? colour
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
