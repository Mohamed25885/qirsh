import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

/// One row of a manage list (Categories, Tags): [index] is its place in the
/// [ReorderableListView], whose first and last rows round the card's corners.
class ManageRow extends StatelessWidget {
  const ManageRow({
    super.key,
    required this.index,
    required this.count,
    required this.leading,
    required this.body,
    required this.onTap,
  });

  final int index;
  final int count;
  final Widget leading;
  final Widget body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.vertical(
      top: Radius.circular(index == 0 ? 16 : 0),
      bottom: Radius.circular(index == count - 1 ? 16 : 0),
    );
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: index == 0
                ? null
                : Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 16,
              end: 4,
              top: 8,
              bottom: 8,
            ),
            child: Row(
              children: [
                leading,
                Expanded(child: body),
                // Only the handle starts a drag, so a tap on the row opens it.
                ReorderableDragStartListener(
                  index: index,
                  child: Semantics(
                    label: context.tr('dragToReorder'),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.drag_handle,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An order the user just dropped a row into, held on screen until the saved
/// order catches up, so the row doesn't spring back to its old place while the
/// database answers (ADR 0031).
class DroppedOrder {
  List<String>? _ids;

  /// Remembers the ids in their new order.
  void drop(List<String> ids) => _ids = ids;

  /// [items] as the user left them: in the dropped order until the saved one
  /// is the same (or the list gained or lost a row), then as saved.
  List<T> apply<T>(List<T> items, String Function(T) id) {
    final ids = _ids;
    if (ids == null) return items;
    final saved = [for (final i in items) id(i)];
    if (saved.length != ids.length ||
        saved.toSet().difference(ids.toSet()).isNotEmpty ||
        _same(saved, ids)) {
      _ids = null;
      return items;
    }
    final byId = {for (final i in items) id(i): i};
    return [for (final i in ids) byId[i] as T];
  }

  static bool _same(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The new order after the row at [oldIndex] is dropped at [newIndex], as
/// [ReorderableListView.onReorderItem] reports it (already adjusted).
List<T> reordered<T>(List<T> items, int oldIndex, int newIndex) {
  final next = [...items];
  next.insert(newIndex, next.removeAt(oldIndex));
  return next;
}
