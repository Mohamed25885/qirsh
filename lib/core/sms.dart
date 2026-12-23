import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One SMS, held only while it is read.
final class Sms {
  const Sms({required this.sender, required this.text, required this.at});

  final String sender;
  final String text;
  final DateTime at;
}

/// The SMS the phone has received (ADR 0058). Tests use a fake.
abstract interface class SmsInbox {
  /// Whether the user lets Qirsh read SMS now.
  Future<bool> allowed();

  /// Asks for the permission, and says whether Qirsh has it.
  Future<bool> ask();

  /// Those received at [from] or later, oldest first. Empty without the
  /// permission.
  Future<List<Sms>> since(DateTime from);
}

/// Android's own SMS store, through the app's channel. Any failure gives
/// nothing, and never takes the app down.
class AndroidSmsInbox implements SmsInbox {
  static const _channel = MethodChannel('qirsh/sms');

  Future<T?> _call<T>(String method, [Object? argument]) async {
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on Exception catch (e) {
      debugPrint('SMS $method failed: ${e.runtimeType}');
      return null;
    }
  }

  @override
  Future<bool> allowed() async => await _call<bool>('allowed') ?? false;

  @override
  Future<bool> ask() async => await _call<bool>('ask') ?? false;

  @override
  Future<List<Sms>> since(DateTime from) async => [
    for (final m
        in await _call<List<Object?>>('since', from.millisecondsSinceEpoch) ??
            const [])
      if (m case [final String sender, final String text, final int at])
        Sms(
          sender: sender,
          text: text,
          at: DateTime.fromMillisecondsSinceEpoch(at),
        ),
  ];
}

final smsInboxProvider = Provider<SmsInbox>((_) => AndroidSmsInbox());
