import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/money.dart';
import '../domain/number_marks.dart';
import '../domain/reminders.dart';
import 'digits.dart';
import 'format_money.dart';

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
    this.marks = _standard,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// Whether numbers in a notification use Arabic-Indic digits, asked when the
  /// notification is made, so it follows the setting.
  final bool Function() arabicIndic;

  static bool _never() => false;

  /// The Number format, asked when the notification is made too.
  final NumberMarks Function() marks;

  static NumberMarks _standard() => NumberMarks.standard;

  void Function(String goalId)? _onGoal;
  void Function(String jobId)? _onReading;

  static const _readingChannel = 'reading';
  static const _readingPayload = 'reading/';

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
    onDidReceiveNotificationResponse: _tapped,
  );

  void _tapped(NotificationResponse? response) {
    final about = response?.payload ?? '';
    if (about.startsWith(_readingPayload)) {
      _onReading?.call(about.substring(_readingPayload.length));
    } else if (about.isNotEmpty) {
      _onGoal?.call(about);
    }
  }

  @override
  Future<void> onTapped({
    required void Function(String goalId) goal,
    required void Function(String jobId) reading,
  }) async {
    _onGoal = goal;
    _onReading = reading;
    await _init();
    // One that started the app isn't told of any other way.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _tapped(launch!.notificationResponse);
    }
  }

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
  Future<void> showReading(
    String jobId, {
    required String title,
    required String body,
  }) async {
    await _init();
    await _plugin.show(
      id: notificationId(jobId),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _readingChannel,
          'reading.channel'.tr(),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: '$_readingPayload$jobId',
    );
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {
    await _init();
    await _plugin.cancelAllPendingNotifications();
    for (final shown in await _plugin.getActiveNotifications()) {
      // Android tells the channel, iOS the payload.
      final reading =
          shown.channelId == _readingChannel ||
          (shown.payload?.startsWith(_readingPayload) ?? false);
      if (shown.id case final id? when !reading) await _plugin.cancel(id: id);
    }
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
            // A Goal's names an amount, so a locked screen can hide it.
            visibility: r.kind == ReminderKind.goal
                ? NotificationVisibility.private
                : null,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: _title(r),
        body: _body(r),
        payload: r.goal?.goalId,
      );
    }
  }

  String _n(int n) => arabicIndic() ? toArabicIndic('$n') : '$n';

  /// No amounts but a Goal's own: a Reminder shows on a locked screen.
  String _title(Reminder r) => switch (r.kind) {
    ReminderKind.rule || ReminderKind.goal => r.subject,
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
    ReminderKind.goal => goalLineText(
      r.goal!,
      r.subject,
      arabicIndic: arabicIndic(),
      marks: marks(),
    ),
  };
}

/// What a Goal's notification says, under its name (ADR 0054).
String goalLineText(
  GoalLine line,
  String name, {
  bool arabicIndic = false,
  NumberMarks marks = NumberMarks.standard,
}) {
  final goal = isolate(name);
  String money(Money money) =>
      '${line.about ? '≈ ' : ''}'
      '${moneyShortLine(money, Intl.getCurrentLocale(), arabicIndic: arabicIndic, marks: marks)}';
  return switch (line.kind) {
    GoalLineKind.saved => 'reminder.goalSaved'.tr(
      args: [
        money(line.amount!),
        '$ltrIsolateStart'
            '${moneyShortNumber(line.target!, arabicIndic: arabicIndic, marks: marks)}'
            '$ltrIsolateEnd',
      ],
    ),
    GoalLineKind.percent => 'reminder.goalPercent'.tr(
      args: [
        goal,
        arabicIndic ? toArabicIndic('${line.percent}') : '${line.percent}',
      ],
    ),
    GoalLineKind.left => 'reminder.goalLeft'.tr(
      args: [money(line.amount!), goal],
    ),
    GoalLineKind.halfway => 'reminder.goalHalfway'.tr(),
    GoalLineKind.month => 'reminder.goalMonth'.tr(
      args: [money(line.amount!), goal],
    ),
    GoalLineKind.put => 'reminder.goalPut'.tr(
      args: [money(line.amount!), goal],
    ),
  };
}
