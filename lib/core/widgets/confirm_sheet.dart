import 'package:material_ui/material_ui.dart';

import '../motion/motion.dart';
import 'pill_button.dart';

/// Asks before wiping or deleting, in a bottom sheet: an amber pill to go
/// ahead, Cancel under it. Amber, never red. Returns true only when the
/// amber button is tapped.
Future<bool> showConfirmSheet(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  required String cancelLabel,
  IconData icon = Icons.delete_outline,
  Color? iconColour,
  Widget? child,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final ok = await showMotionSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: scheme.surfaceContainer,
    showDragHandle: false,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => ConfirmSheet(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      icon: icon,
      iconColour: iconColour,
      child: child,
    ),
  );
  return ok == true;
}

/// The sheet [showConfirmSheet] shows; it pops true or false.
class ConfirmSheet extends StatelessWidget {
  const ConfirmSheet({
    super.key,
    required this.title,
    this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    this.icon = Icons.delete_outline,
    this.iconColour,
    this.child,
  });

  final String title;
  final String? message;
  final String confirmLabel;
  final String cancelLabel;
  final IconData icon;

  /// The round icon's colour; amber unless the sheet is about something with
  /// a colour of its own (a Category).
  final Color? iconColour;

  /// Under the message, above the buttons: a choice the sheet asks for.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amber = iconColour ?? theme.colorScheme.errorContainer;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: amber.withAlpha(0x2E),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: amber, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium!.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (message != null) ...[
              const SizedBox(height: 10),
              Text(message!, style: theme.textTheme.bodyMedium),
            ],
            if (child != null) ...[const SizedBox(height: 14), child!],
            const SizedBox(height: 14),
            PillButton(
              label: confirmLabel,
              kind: PillKind.destructive,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 4),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(cancelLabel),
            ),
          ],
        ),
      ),
    );
  }
}
