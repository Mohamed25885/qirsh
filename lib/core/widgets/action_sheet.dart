import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import 'qirsh_sheet.dart';

/// What an [ActionSheet] row does when tapped.
enum EntryAction { edit, duplicate, moveToTrip, delete }

/// Opens an [ActionSheet] titled [title] (an Entry's "title · amount") and
/// returns the row tapped, or null when it is closed without one.
Future<EntryAction?> showEntryActionSheet(
  BuildContext context, {
  required String title,
  bool canDuplicate = true,
  bool canMove = false,
}) => showQirshSheet<EntryAction>(
  context,
  title: title,
  builder: (_) => ActionSheet(canDuplicate: canDuplicate, canMove: canMove),
);

/// The actions of an Entry, from a long-press on its row: Edit, Duplicate,
/// Move to Trip, then a divider and Delete, last and amber.
class ActionSheet extends StatelessWidget {
  const ActionSheet({
    super.key,
    this.canDuplicate = true,
    this.canMove = false,
  });

  /// False for an Entry that is not duplicated (an Installment payment).
  final bool canDuplicate;

  /// False while there is no Trip to move it to.
  final bool canMove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget row(
      EntryAction action,
      IconData icon,
      String label, {
      Color? colour,
      bool enabled = true,
    }) {
      final tint = !enabled
          ? scheme.onSurface.withAlpha(0x61)
          : colour ?? scheme.onSurface;
      return InkWell(
        key: Key('action:${action.name}'),
        onTap: enabled ? () => Navigator.of(context).pop(action) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: enabled ? colour ?? scheme.primary : tint,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label, style: TextStyle(color: tint)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        row(EntryAction.edit, Icons.edit_outlined, context.tr('edit')),
        row(
          EntryAction.duplicate,
          Icons.copy_outlined,
          context.tr('duplicate'),
          enabled: canDuplicate,
        ),
        // shortcut: disabled until Trips exist (#12), when it opens a Trip
        // picker and moves the Entry into the chosen Trip.
        row(
          EntryAction.moveToTrip,
          Icons.flight_outlined,
          context.tr('moveToTrip'),
          enabled: canMove,
        ),
        Divider(height: 17, color: scheme.outlineVariant),
        row(
          EntryAction.delete,
          Icons.delete_outline,
          context.tr('delete'),
          colour: scheme.error,
        ),
      ],
    );
  }
}
