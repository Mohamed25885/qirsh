import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// Where text from other apps arrives (ADR 0022). Both streams include what
/// started the app. Nothing here is trusted: every item goes through
/// `cleanImportText` or `importTextFromLink` before it is read.
abstract interface class IncomingSource {
  /// Text shared to Qirsh from another app.
  Stream<String> get sharedText;

  /// `qirsh://` links opened, by an iOS Shortcut or anything else.
  Stream<Uri> get links;
}

/// The plugins, behind [IncomingSource]: the one file that names them. A
/// plugin that fails (no platform support, a platform error) is logged and
/// gives nothing; it never takes the app down.
class PluginIncomingSource implements IncomingSource {
  @override
  Stream<String> get sharedText async* {
    try {
      final share = ReceiveSharingIntent.instance;
      final first = await share.getInitialMedia();
      // Said once: the same share must not import again on the next start.
      await share.reset();
      yield* Stream.fromIterable(_texts(first));
      await for (final batch in share.getMediaStream()) {
        yield* Stream.fromIterable(_texts(batch));
      }
    } on Object catch (error) {
      debugPrint('Share receiver unavailable: $error');
    }
  }

  static Iterable<String> _texts(List<SharedMediaFile> files) => [
    for (final f in files)
      if (f.type == SharedMediaType.text) f.path,
  ];

  @override
  Stream<Uri> get links => AppLinks().uriLinkStream.handleError(
    (Object error) => debugPrint('Link receiver failed: $error'),
  );
}

/// Tests override this with a fake that never touches a plugin.
final incomingSourceProvider = Provider<IncomingSource>(
  (ref) => PluginIncomingSource(),
);
