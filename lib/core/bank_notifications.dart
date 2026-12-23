import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sms.dart';

/// A notification that came while Qirsh was away, waiting to be read.
final class WaitingNotification {
  const WaitingNotification({
    required this.id,
    required this.message,
    this.app,
  });

  final String id;
  final Sms message;

  /// The banking app's package. None for an SMS shown by the Messages app.
  final String? app;
}

/// An app on the phone.
typedef PhoneApp = ({String package, String name, bool banking});

/// The notifications of banking apps, and of the Messages app while Qirsh
/// can't read SMS (ADR 0059). Tests use a fake.
abstract interface class BankNotifications {
  /// Whether the user lets Qirsh read notifications now.
  Future<bool> allowed();

  /// Opens Android's Notification access, where only the user can allow it.
  /// False when the phone has no such page.
  Future<bool> openSettings();

  /// Keeps new ones waiting, or stops and forgets those that wait. [apps] are
  /// the picked packages; null when no app is picked, and then every one that
  /// looks like a bank's counts.
  Future<void> watch({required bool on, Set<String>? apps});

  /// Those that wait, oldest first.
  Future<List<WaitingNotification>> waiting();

  /// Deletes one that was read.
  Future<void> remove(String id);

  /// The apps the user can open, by name.
  Future<List<PhoneApp>> apps();
}

/// Android's notification listener, through the app's channel. Any failure
/// gives nothing, and never takes the app down.
class AndroidBankNotifications implements BankNotifications {
  static const _channel = MethodChannel('qirsh/notifications');

  Future<T?> _call<T>(String method, [Object? argument]) async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on Exception catch (e) {
      debugPrint('Notifications $method failed: ${e.runtimeType}');
      return null;
    }
  }

  @override
  Future<bool> allowed() async => await _call<bool>('allowed') ?? false;

  @override
  Future<bool> openSettings() async =>
      await _call<bool>('openSettings') ?? false;

  @override
  Future<void> watch({required bool on, Set<String>? apps}) =>
      _call<void>('watch', {'on': on, 'apps': apps?.toList()});

  @override
  Future<List<WaitingNotification>> waiting() async => [
    for (final n in await _call<List<Object?>>('waiting') ?? const [])
      if (n case [
        final String id,
        final String? app,
        final String sender,
        final String text,
        final int at,
      ])
        WaitingNotification(
          id: id,
          app: app,
          message: Sms(
            sender: sender,
            text: text,
            at: DateTime.fromMillisecondsSinceEpoch(at),
          ),
        ),
  ];

  @override
  Future<void> remove(String id) => _call<void>('remove', id);

  @override
  Future<List<PhoneApp>> apps() async => [
    for (final a in await _call<List<Object?>>('apps') ?? const [])
      if (a case [
        final String package,
        final String name,
        final bool banking,
      ])
        (package: package, name: name, banking: banking),
  ];
}

final bankNotificationsProvider = Provider<BankNotifications>(
  (_) => AndroidBankNotifications(),
);
