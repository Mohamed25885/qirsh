import 'package:material_ui/material_ui.dart';

/// How long Undo stays (ADR 0019).
const undoDuration = Duration(seconds: 5);

const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 12);

/// Says [message] for a moment. The one place a SnackBar is built
/// (docs/design/theme.md, "Delete and dialogs").
void showInfoSnackbar(ScaffoldMessengerState messenger, String message) =>
    messenger
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message), padding: _padding));

/// "Entry deleted · in Recently deleted for 30 days" with Undo, for 5 s. It
/// replaces any snackbar already showing. Pass the [messenger] taken before
/// any await, so it outlives the screen that asked.
void showUndoSnackbar(
  ScaffoldMessengerState messenger, {
  required String message,
  required String undoLabel,
  required VoidCallback onUndo,
}) => messenger
  ..clearSnackBars()
  ..showSnackBar(
    SnackBar(
      content: Text(message),
      padding: _padding,
      duration: undoDuration,
      action: SnackBarAction(label: undoLabel, onPressed: onUndo),
    ),
  );
