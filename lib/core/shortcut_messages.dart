import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A Bank Message an iPhone's Shortcuts handed over while Qirsh was closed.
typedef ShortcutMessage = ({String id, String text, DateTime at});

/// Those that wait to be read (ADR 0033). Tests use a fake.
abstract interface class ShortcutMessages {
  /// Oldest first.
  Future<List<ShortcutMessage>> waiting();

  /// Deletes one that was read.
  Future<void> remove(String id);
}

/// The files the "Import to Qirsh" action leaves, through the app's channel.
/// Any failure gives nothing, and never takes the app down.
class IphoneShortcutMessages implements ShortcutMessages {
  static const _channel = MethodChannel('qirsh/phone');

  Future<T?> _call<T>(String method, [Object? argument]) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return null;
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on Exception catch (e) {
      debugPrint('Shortcuts $method failed: ${e.runtimeType}');
      return null;
    }
  }

  @override
  Future<List<ShortcutMessage>> waiting() async => [
    for (final m in await _call<List<Object?>>('waitingMessages') ?? const [])
      if (m case [final String id, final String text, final int at])
        (id: id, text: text, at: DateTime.fromMillisecondsSinceEpoch(at)),
  ];

  @override
  Future<void> remove(String id) => _call<void>('removeMessage', id);
}

final shortcutMessagesProvider = Provider<ShortcutMessages>(
  (_) => IphoneShortcutMessages(),
);
