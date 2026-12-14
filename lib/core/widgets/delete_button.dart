import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// The bin in an app bar: amber (amber-dark on light), never red.
class DeleteBinButton extends StatelessWidget {
  const DeleteBinButton({super.key, required this.onPressed, this.tooltip});

  /// Null disables it.
  final VoidCallback? onPressed;

  /// Spoken and shown on long press; "Delete" when null.
  final String? tooltip;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip ?? context.tr('delete'),
    color: Theme.of(context).colorScheme.error,
    icon: const Icon(Icons.delete_outline),
    onPressed: onPressed,
  );
}

/// An outlined amber pill at the end of a form ("Delete Account").
class DeletePillButton extends StatelessWidget {
  const DeletePillButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final amber = Theme.of(context).colorScheme.error;
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: amber,
        side: BorderSide(color: amber),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.delete_outline),
      label: Text(label),
    );
  }
}

/// A row that deletes when swiped toward the start (left in English, right in
/// Arabic), over an amber background with a bin. [onDelete] does the work (or
/// asks first); the row always springs back, and leaves when the list drops
/// it, so a "no" costs nothing.
class SwipeToDelete extends StatelessWidget {
  const SwipeToDelete({
    super.key,
    required this.dismissKey,
    required this.onDelete,
    required this.child,
  });

  /// Tells this row from the others in its list.
  final String dismissKey;
  final Future<void> Function() onDelete;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final back = Container(
      color: scheme.errorContainer,
      padding: const EdgeInsetsDirectional.only(end: 16),
      alignment: AlignmentDirectional.centerEnd,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline, color: scheme.onErrorContainer),
          const SizedBox(width: 6),
          Text(
            context.tr('delete'),
            style: Theme.of(context).textTheme.labelLarge!.copyWith(
              color: scheme.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    final swipe = Dismissible(
      key: ValueKey('swipe:$dismissKey'),
      // Directional: "end to start" is leftward in English, rightward in
      // Arabic.
      direction: DismissDirection.endToStart,
      background: back,
      secondaryBackground: back,
      confirmDismiss: (_) async {
        await onDelete();
        return false;
      },
      child: child,
    );
    // A swipe can't be done by a screen reader, so Delete is also an action.
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: context.tr('delete')): () {
          onDelete();
        },
      },
      child: swipe,
    );
  }
}
