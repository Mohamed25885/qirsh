import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Where a photo of a receipt comes from. Only its bytes come out: no copy is
/// left behind as a plain file (ADR 0061).
abstract interface class ReceiptPhotos {
  /// Null when the user goes back without one.
  Future<Uint8List?> take();
  Future<Uint8List?> pick();

  /// The photo Android closed Qirsh on, while its camera was open.
  Future<Uint8List?> lost();
}

class PhoneReceiptPhotos implements ReceiptPhotos {
  final _picker = ImagePicker();

  @override
  Future<Uint8List?> take() => _from(ImageSource.camera);

  @override
  Future<Uint8List?> pick() => _from(ImageSource.gallery);

  Future<Uint8List?> _from(ImageSource source) async =>
      // Without its metadata iOS needs no leave to read the whole library.
      _taken(
        await _picker.pickImage(source: source, requestFullMetadata: false),
      );

  @override
  Future<Uint8List?> lost() async => Platform.isAndroid
      ? _taken((await _picker.retrieveLostData()).file)
      : null;

  /// The plugin hands over its own copy, in the cache.
  Future<Uint8List?> _taken(XFile? copy) async {
    if (copy == null) return null;
    try {
      return await copy.readAsBytes();
    } finally {
      try {
        await File(copy.path).delete();
      } on Object catch (e) {
        // The phone clears its cache in time; the photo itself is safe.
        debugPrint('A photo stayed in the cache: ${e.runtimeType}');
      }
    }
  }
}

final receiptPhotosProvider = Provider<ReceiptPhotos>(
  (_) => PhoneReceiptPhotos(),
);
