import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks the phone to let Qirsh go on for a while after the user leaves it
/// (ADR 0061). It is a request: the phone may stop the work at any time, so
/// whatever runs must be able to start again.
abstract interface class BackgroundWork {
  /// Android shows [notice] while the work runs, as one of the [channel] the
  /// user can turn off in the phone's settings.
  Future<void> start(String notice, {required String channel});
  Future<void> stop();
}

class PhoneBackgroundWork implements BackgroundWork {
  const PhoneBackgroundWork();

  static const _channel = MethodChannel('qirsh/background');

  @override
  Future<void> start(String notice, {required String channel}) =>
      _call('start', {'notice': notice, 'channel': channel});

  @override
  Future<void> stop() => _call('stop');

  /// A phone that refuses only means the work stops with the app.
  Future<void> _call(String method, [Map<String, String>? words]) async {
    try {
      await _channel.invokeMethod<void>(method, words);
    } on Object catch (e) {
      debugPrint('Background work: ${e.runtimeType}');
    }
  }
}

final backgroundWorkProvider = Provider<BackgroundWork>(
  (_) => const PhoneBackgroundWork(),
);
