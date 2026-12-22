import 'package:material_ui/material_ui.dart';

enum PillKind {
  /// The screen's one filled action.
  primary,

  /// A second action beside it: the outlined pill.
  outlined,

  /// A quiet last-resort action under the filled one ("Not now"): primary
  /// text on nothing, no border.
  ghost,

  /// Wiping or deleting: amber, never red.
  destructive,
}

/// A full-width pill, 52 high (the sizes come from the theme).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.kind = PillKind.primary,
    this.icon,
    this.compact = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final PillKind kind;
  final IconData? icon;

  /// A 40-high pill that is only as wide as its label (96 at least), for a
  /// row's own action; the full-width one is a screen's main action.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Text(label, textAlign: TextAlign.center);
    final leading = icon == null ? null : Icon(icon);
    final sized = compact
        ? FilledButton.styleFrom(minimumSize: const Size(96, 40))
        : null;
    switch (kind) {
      case PillKind.primary:
        return leading == null
            ? FilledButton(style: sized, onPressed: onPressed, child: text)
            : FilledButton.icon(
                style: sized,
                onPressed: onPressed,
                icon: leading,
                label: text,
              );
      case PillKind.outlined:
        return leading == null
            ? OutlinedButton(style: sized, onPressed: onPressed, child: text)
            : OutlinedButton.icon(
                style: sized,
                onPressed: onPressed,
                icon: leading,
                label: text,
              );
      case PillKind.ghost:
        final style = TextButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: compact ? const Size(96, 40) : const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: Theme.of(context).textTheme.labelLarge!
              .copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        );
        return leading == null
            ? TextButton(style: style, onPressed: onPressed, child: text)
            : TextButton.icon(
                style: style,
                onPressed: onPressed,
                icon: leading,
                label: text,
              );
      case PillKind.destructive:
        final style = FilledButton.styleFrom(
          backgroundColor: scheme.errorContainer,
          foregroundColor: scheme.onErrorContainer,
          minimumSize: compact ? const Size(96, 40) : null,
        );
        return leading == null
            ? FilledButton(style: style, onPressed: onPressed, child: text)
            : FilledButton.icon(
                style: style,
                onPressed: onPressed,
                icon: leading,
                label: text,
              );
    }
  }
}
