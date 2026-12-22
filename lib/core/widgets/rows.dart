import 'package:material_ui/material_ui.dart';

/// A tappable row of an [InsetGroupedRows]: an optional leading icon, a
/// title with an optional muted line under it, an optional muted value and a
/// chevron that faces the reading direction.
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.title,
    this.icon,
    this.subtitle,
    this.subtitleWidget,
    this.titleTrailing,
    this.value,
    this.onTap,
    this.chevron = true,
    this.enabled = true,
    this.iconColor,
  });

  final String title;
  final IconData? icon;

  /// Amber for a row that leads to wiping data; muted otherwise.
  final Color? iconColor;
  final String? subtitle;

  /// A richer muted line than [subtitle] (a Wrap of amounts); wins over it.
  final Widget? subtitleWidget;

  /// A small mark after the title, such as the Default tag on a wallet.
  final Widget? titleTrailing;
  final String? value;
  final VoidCallback? onTap;

  /// False for a row that does not lead to another screen (a date picker).
  final bool chevron;

  /// False for a row that cannot be used yet (App Lock before it exists): it
  /// is muted, ignores taps and is read out as disabled.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final titleStyle = enabled
        ? theme.textTheme.bodyLarge
        : theme.textTheme.bodyLarge!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          );
    return Semantics(
      container: true,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: LayoutBuilder(
            builder: (context, box) => Row(
              children: [
                ..._leading(theme, icon, iconColor),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(title, style: titleStyle)),
                          if (titleTrailing != null) ...[
                            const SizedBox(width: 8),
                            titleTrailing!,
                          ],
                        ],
                      ),
                      if (subtitleWidget != null)
                        DefaultTextStyle.merge(
                          style: muted,
                          child: subtitleWidget!,
                        )
                      else if (subtitle != null)
                        Text(subtitle!, style: muted),
                    ],
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: 12),
                  // The title has priority: the value takes at most a third of
                  // the row, then ellipsizes.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth / 3),
                    child: Text(
                      value!,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                ],
                if (chevron) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of an [InsetGroupedRows] that does something, in primary: "+ New Goal",
/// "Stop this Goal".
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    this.icon = Icons.add,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    color: primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of an [InsetGroupedRows] with a Switch on the trailing side; the
/// whole row flips it.
class ToggleRow extends StatelessWidget {
  const ToggleRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
  });

  final String title;
  final IconData? icon;

  /// A muted line under the title.
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              ..._leading(theme, icon),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodyLarge),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Switch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

/// The optional icon and the gap after it, shared by the rows.
List<Widget> _leading(ThemeData theme, IconData? icon, [Color? color]) => [
  if (icon != null) ...[
    Icon(icon, size: 22, color: color ?? theme.colorScheme.onSurfaceVariant),
    const SizedBox(width: 12),
  ],
];
