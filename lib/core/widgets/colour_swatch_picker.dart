import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The 12 soft colours of [categoryColours] as round swatches, 6 to a row.
/// The chosen one has a gap and a primary ring around it and a check. Used by
/// Edit Category and Edit Tag.
class ColourSwatchPicker extends StatelessWidget {
  const ColourSwatchPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Color selected;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (var row = 0; row < categoryColours.length; row += 6)
          Padding(
            padding: EdgeInsets.only(top: row == 0 ? 0 : 14),
            child: Row(
              children: [
                for (final c in categoryColours.skip(row).take(6))
                  Expanded(
                    child: Center(
                      child: Semantics(
                        button: true,
                        selected: c.toARGB32() == selected.toARGB32(),
                        label:
                            '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}',
                        child: GestureDetector(
                          onTap: () => onChanged(c),
                          child: _Swatch(
                            c,
                            chosen: c.toARGB32() == selected.toARGB32(),
                            ring: scheme.primary,
                            gap: scheme.surface,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(
    this.colour, {
    required this.chosen,
    required this.ring,
    required this.gap,
  });

  final Color colour;
  final bool chosen;
  final Color ring;
  final Color gap;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: colour,
      // Painted in order, so the gap sits over the ring.
      boxShadow: chosen
          ? [
              BoxShadow(color: ring, spreadRadius: 5),
              BoxShadow(color: gap, spreadRadius: 3),
            ]
          : null,
    ),
    child: chosen
        ? const Icon(Icons.check, size: 18, color: Color(0xFF0A0A0A))
        : null,
  );
}
