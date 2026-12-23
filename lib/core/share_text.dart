import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a text to the phone's share sheet, where the user picks who gets it.
/// An iPad opens it from the button at `from`. Tests use a fake.
final shareTextProvider = Provider<Future<void> Function(String, {Rect? from})>(
  (_) =>
      (text, {from}) => SharePlus.instance.share(
        ShareParams(text: text, sharePositionOrigin: from),
      ),
);
