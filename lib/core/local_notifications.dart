import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/reminders.dart';
import 'digits.dart';

/// Shows [Reminder]s as local notifications through flutter_local_notifications
/// (ADR 0024). The only file that touches the plugin, so replacing it changes
/// one file.
///
/// - **Android:** inexact alarms (`inexactAllowWhileIdle`), so no exact-alarm
///   permission is asked for: a Reminder may arrive a few minutes late, which a
///   morning bill reminder can bear. `POST_NOTIFICATIONS` is asked on Android
///   13 and up, and only once, when a Reminder first needs scheduling.
/// - **iOS: unverified.** Written from the plugin's documentation and not built
///   or run here (no Mac). It asks for alert, sound and badge permission the
///   same way, and iOS keeps at most 64 scheduled notifications, which
///   [maxReminders] stays under.
class LocalNotificationScheduler implements ReminderScheduler {
  LocalNotificationScheduler({
    FlutterLocalNotificationsPlugin? plugin,
    this.arabicIndic = _never,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// Whether numbers in a notification use Arabic-Indic digits, asked when the
  /// notification is made, so it follows the setting.
  final bool Function() arabicIndic;

  static bool _never() => false;

  Future<void>? _ready;

  /// Initialised once, and without asking for permission: that waits until a
  /// Reminder first needs scheduling.
  Future<void> _init() => _ready ??= _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    await _init();
    await _plugin.cancelAll();
    if (reminders.isEmpty) return;
    // Denied: nothing to show them with. They are planned again at the next
    // start, so allowing notifications later in Settings takes effect then.
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null && await android.areNotificationsEnabled() == false) {
      return;
    }
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        // The instant is exact whatever zone names it, so UTC is enough and
        // no time zone database or lookup is needed.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'reminders',
            'reminder.channel'.tr(),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: _title(r),
        body: _body(r),
      );
    }
  }

  String _n(int n) => arabicIndic() ? toArabicIndic('$n') : '$n';

  /// No amounts: a Reminder shows on a locked screen.
  String _title(Reminder r) => switch (r.kind) {
    ReminderKind.rule => r.subject,
    ReminderKind.cardDue => 'reminder.cardTitle'.tr(args: [r.subject]),
    ReminderKind.pending => 'reminder.pendingTitle'.tr(),
  };

  String _body(Reminder r) => switch (r.kind) {
    ReminderKind.rule => switch (r.daysBefore) {
      0 => 'reminder.ruleToday'.tr(),
      1 => 'reminder.ruleTomorrow'.tr(),
      final n => 'reminder.ruleDays'.tr(args: [_n(n)]),
    },
    ReminderKind.cardDue =>
      r.daysBefore == 0
          ? 'reminder.cardToday'.tr()
          : 'reminder.cardDays'.tr(args: [_n(r.daysBefore)]),
    ReminderKind.pending => 'reminder.pendingBody'.tr(),
  };
}
