import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/save_or_show_error.dart';
import '../../core/widgets/action_sheet.dart';
import '../../data/providers.dart';
import '../../domain/entry.dart';
import '../../domain/entry_item.dart';
import '../trips/trip_text.dart';
import '../trips/trips_providers.dart';
import 'edit_entry_screen.dart';
import 'entry_undo.dart';

/// A long-press on an Entry row: its ActionSheet, then what was picked.
/// Duplicate's new Entry shows up in the list by itself, with the new-Entry
/// glow; Delete is the swipe's delete with Undo (ADR 0019).
Future<void> showEntryActions(
  BuildContext context,
  WidgetRef ref,
  EntryItem e,
) async {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final trips = ref.read(tripsProvider).value ?? const [];
  final action = await showEntryActionSheet(
    context,
    title:
        '${isolate(e.title)} · '
        '${moneyLine(e.amount, locale, arabicIndic: ref.arabicIndic, marks: ref.marksNow)}',
    canDuplicate: e.type != EntryType.installment,
    canMove: trips.isNotEmpty,
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case EntryAction.edit:
      await Navigator.of(
        context,
      ).push(MotionPageRoute<void>(builder: (_) => EditEntryScreen(entry: e)));
    case EntryAction.duplicate:
      await saveOrShowError(
        context,
        () => ref.read(entriesRepositoryProvider).duplicate(e.id),
      );
    case EntryAction.delete:
      await deleteEntryWithUndo(context, ref, e.id);
    case EntryAction.moveToTrip:
      final picked = await showTripPicker(context, trips, e.tripId);
      if (picked == null || picked.value == e.tripId || !context.mounted) {
        return;
      }
      await saveOrShowError(
        context,
        () => ref
            .read(entriesRepositoryProvider)
            .update(e.id, trip: Value(picked.value)),
      );
  }
}
