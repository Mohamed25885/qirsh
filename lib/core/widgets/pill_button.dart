import 'package:material_ui/material_ui.dart';

enum PillKind {
  /// The screen's one filled action.
  primary,

  /// A second action beside it: the ghost pill.
  outlined,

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
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final PillKind kind;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Text(label);
    final leading = icon == null ? null : Icon(icon);
    switch (kind) {
      case PillKind.primary:
        return leading == null
            ? FilledButton(onPressed: onPressed, child: text)
            : FilledButton.icon(
                onPressed: onPressed,
                icon: leading,
                label: text,
              );
      case PillKind.outlined:
        return leading == null
            ? OutlinedButton(onPressed: onPressed, child: text)
            : OutlinedButton.icon(
                onPressed: onPressed,
                icon: leading,
                label: text,
              );
      case PillKind.destructive:
        final style = FilledButton.styleFrom(
          backgroundColor: scheme.errorContainer,
          foregroundColor: scheme.onErrorContainer,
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
