import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the phone's own contact picker and gives the name of the contact the
/// user picked, or null. Qirsh gets that one name and no contacts permission
/// (ADR 0034). Tests use a fake.
final contactPickerProvider = Provider<Future<String?> Function()>(
  (_) => () async {
    try {
      return await const MethodChannel('qirsh/contacts')
          .invokeMethod<String>('pickName');
    } on Exception catch (e) {
      debugPrint('No contact picked: $e');
      return null;
    }
  },
);
