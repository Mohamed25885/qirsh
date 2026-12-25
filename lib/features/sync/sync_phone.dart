import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// What a Sync needs of the phone itself. Tests use a fake.
abstract interface class SyncPhone {
  /// The camera, which it asks for once shown. [onCode] gets the text of each
  /// QR code it sees, again and again; [onNoCamera] says that it can't look.
  Widget scanner({
    required ValueChanged<String> onCode,
    required VoidCallback onNoCamera,
  });

  /// Keeps the screen on, or lets it go off again.
  Future<void> keepScreenOn(bool on);

  /// Qirsh's page in the phone's own settings.
  Future<void> openSettings();
}

final syncPhoneProvider = Provider<SyncPhone>((_) => const _RealSyncPhone());

class _RealSyncPhone implements SyncPhone {
  const _RealSyncPhone();

  @override
  Widget scanner({
    required ValueChanged<String> onCode,
    required VoidCallback onNoCamera,
  }) => _Camera(onCode: onCode, onNoCamera: onNoCamera);

  @override
  Future<void> keepScreenOn(bool on) => _call('keepScreenOn', on);

  @override
  Future<void> openSettings() => _call('openAppSettings');

  static Future<void> _call(String method, [Object? argument]) async {
    try {
      await const MethodChannel('qirsh/phone')
          .invokeMethod<void>(method, argument);
    } on Object catch (e) {
      debugPrint('$method failed: ${e.runtimeType}');
    }
  }
}

class _Camera extends StatefulWidget {
  const _Camera({required this.onCode, required this.onNoCamera});

  final ValueChanged<String> onCode;
  final VoidCallback onNoCamera;

  @override
  State<_Camera> createState() => _CameraState();
}

class _CameraState extends State<_Camera> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );

  // The package leaves this to whoever makes the controller.
  late final _life = AppLifecycleListener(
    onInactive: () {
      if (_controller.value.hasCameraPermission) unawaited(_controller.stop());
    },
    onResume: () {
      final now = _controller.value;
      if (now.hasCameraPermission && !now.isStarting) {
        unawaited(_controller.start());
      }
    },
  );

  @override
  void initState() {
    super.initState();
    _controller.addListener(_look);
    _life;
  }

  void _look() {
    // Refused, or a phone whose camera doesn't work.
    if (_controller.value.error != null) widget.onNoCamera();
  }

  @override
  void dispose() {
    _life.dispose();
    _controller.removeListener(_look);
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MobileScanner(
    controller: _controller,
    // The Sync's own screen says it.
    errorBuilder: (_, _) => const SizedBox.shrink(),
    placeholderBuilder: (_) => const SizedBox.shrink(),
    onDetect: (seen) {
      for (final code in seen.barcodes) {
        if (code.rawValue case final text?) widget.onCode(text);
      }
    },
  );
}
