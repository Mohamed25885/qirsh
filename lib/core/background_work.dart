import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks the phone to let Qirsh go on for a while after the user leaves it
/// (ADR 0061). It is a request: the phone may stop the work at any time, so
/// whatever runs must be able to start again.
abstract interface class BackgroundWork {
  /// Android shows [notice] while the work runs.
  Future<void> start(String notice);
  Future<void> stop();
}

class PhoneBackgroundWork implements BackgroundWork {
  const PhoneBackgroundWork();

  static const _channel = MethodChannel('qirsh/background');

  @override
  Future<void> start(String notice) => _call('start', notice);

  @override
  Future<void> stop() => _call('stop');

  /// A phone that refuses only means the work stops with the app.
  Future<void> _call(String method, [String? notice]) async {
    try {
      await _channel.invokeMethod<void>(method, notice);
    } on Object catch (e) {
      debugPrint('Background work: ${e.runtimeType}');
    }
  }
}

final backgroundWorkProvider = Provider<BackgroundWork>(
  (_) => const PhoneBackgroundWork(),
);
