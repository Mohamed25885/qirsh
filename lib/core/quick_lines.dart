import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A line typed without opening Qirsh, and when (ADR 0067).
typedef QuickLine = ({String id, String text, DateTime at});

/// The phone's side of quick entry outside Qirsh: Android's Quick Settings
/// tile and "Add to Qirsh" on an iPhone (ADR 0067). Tests use a fake.
abstract interface class QuickLines {
  /// Calls [read] when a line was typed while Qirsh is open: in the box an
  /// iPhone shows over it.
  void onTyped(void Function() read);

  /// Those that wait to be read, oldest first.
  Future<List<QuickLine>> waiting();

  /// Deletes one that was read.
  Future<void> remove(String id);

  /// Tells the phone the [times] of day of the Inbox Reminders that are on
  /// ("21:00"), and when the [planned] ones come. With none still to come, it
  /// schedules them itself when a line is typed: Qirsh isn't running then.
  /// Those it scheduled before are cancelled, unless a line still waits.
  Future<void> remindAt(List<String> times, List<DateTime> planned);
}

/// Through the app's channel. Any failure gives nothing, and never takes the
/// app down.
class PhoneQuickLines implements QuickLines {
  static const _channel = MethodChannel('qirsh/quick_entry');

  Future<T?> _call<T>(String method, [Object? argument]) async {
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on Exception catch (e) {
      debugPrint('Quick entry $method failed: ${e.runtimeType}');
      return null;
    }
  }

  @override
  void onTyped(void Function() read) => _channel.setMethodCallHandler(
    (call) async => call.method == 'typed' ? read() : null,
  );

  @override
  Future<List<QuickLine>> waiting() async => [
    for (final l in await _call<List<Object?>>('waiting') ?? const [])
      if (l case [final String id, final String text, final int at])
        (id: id, text: text, at: DateTime.fromMillisecondsSinceEpoch(at)),
  ];

  @override
  Future<void> remove(String id) => _call<void>('remove', id);

  @override
  Future<void> remindAt(List<String> times, List<DateTime> planned) =>
      _call<void>('remindAt', {
        'times': times,
        'planned': [for (final at in planned) at.millisecondsSinceEpoch],
        // In the language Qirsh is in, which the phone doesn't know.
        'title': 'reminder.inboxTitle'.tr(),
        'body': 'reminder.inboxBody'.tr(),
        'channel': 'reminder.channel'.tr(),
      });
}

final quickLinesProvider = Provider<QuickLines>((_) => PhoneQuickLines());
