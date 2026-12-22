import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/widgets/snackbars.dart';
import 'reminders_providers.dart';

const _askedKey = 'notificationPermissionAsked';

/// Asks the phone to allow notifications, at most once (ADR 0024). Whether it
/// was asked is a Device preference kept next to the language (ADR 0011): a
/// "no" is remembered and never nagged about.
class ReminderPermission {
  ReminderPermission(this._ref);

  final Ref _ref;
  bool _asking = false;

  /// Asks unless it was asked before, and returns true when the user said no
  /// just now (so the caller can say Reminders are off). The question is only
  /// worth asking when some Reminder first needs scheduling and the user has
  /// just done something that explains it.
  Future<bool> askOnce() async {
    if (_asking) return false;
    _asking = true;
    try {
      final phone = await SharedPreferences.getInstance();
      if (phone.getBool(_askedKey) ?? false) return false;
      // Recorded first, so a failure or a crash mid-question doesn't repeat it.
      await phone.setBool(_askedKey, true);
      final granted = await _ref
          .read(reminderSchedulerProvider)
          .requestPermission()
          .catchError((Object _) => false);
      // What was planned while they were not allowed was never scheduled.
      if (granted) _ref.invalidate(reminderSyncProvider);
      return !granted;
    } finally {
      _asking = false;
    }
  }
}

final reminderPermissionProvider = Provider(ReminderPermission.new);

/// Asks for notification permission the first time any Reminder is needed, and
/// tells the user Reminders are off if they say no. A "no" never undoes what
/// they were doing.
Future<void> askToRemindOnce(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final off = context.tr('remindersOff');
  if (await ref.read(reminderPermissionProvider).askOnce()) {
    showInfoSnackbar(messenger, off);
  }
}
