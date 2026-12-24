import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/on_device_model.dart';

/// Asks the phone for its memory, its free space, and whether it can run
/// on-device models at all (ADR 0063).
final phoneRoomProvider = FutureProvider.autoDispose<PhoneRoom>((_) async {
  try {
    final room = await const MethodChannel('qirsh/phone')
        .invokeMapMethod<String, Object?>('room');
    return (
      runsModels: room?['runsModels'] as bool? ?? true,
      memory: room?['memory'] as int?,
      freeSpace: room?['freeSpace'] as int?,
    );
  } on Object catch (e) {
    debugPrint('Asking for the phone\'s room failed: ${e.runtimeType}');
    return (runsModels: true, memory: null, freeSpace: null);
  }
});
