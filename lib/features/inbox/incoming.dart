import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException, Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';
import 'package:flutter_sharing_intent/model/sharing_file.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/backup_repository.dart' show maxBackupBytes;

/// Where text and files from other apps arrive (ADR 0022, 0043). The streams
/// include what started the app. Nothing here is trusted: every text goes
/// through `cleanImportText` or `importTextFromLink` before it is read, and a
/// file must prove that it is a Backup.
abstract interface class IncomingSource {
  /// Text shared to Qirsh from another app.
  Stream<String> get sharedText;

  /// `qirsh://` links opened, by an iOS Shortcut or anything else.
  Stream<Uri> get links;

  /// What is in each file opened with Qirsh. Null: it couldn't be read, or is
  /// larger than any Backup. A share the phone couldn't read is a null here
  /// too: the plugin doesn't say what it was.
  Stream<Uint8List?> get openedFiles;

  /// Photos shared to Qirsh from another app, to read as receipts (ADR 0068).
  /// Null: it couldn't be read, or is larger than any photo.
  Stream<Uint8List?> get sharedPhotos;
}

/// More than a phone's camera makes.
const maxPhotoBytes = 40 * 1024 * 1024;

/// The plugins, behind [IncomingSource]: the one file that names them. A
/// plugin that fails (no platform support, a platform error) is logged and
/// gives nothing; it never takes the app down. An error is logged by its type
/// only, as it may quote what was shared.
///
/// It listens as soon as it is made and keeps what arrives, so `main` makes it
/// first: the sharing plugin writes a share that nobody listens for to the
/// system log.
class PluginIncomingSource implements IncomingSource {
  PluginIncomingSource({
    FlutterSharingIntent? plugin,
    this._tempDir = getTemporaryDirectory,
    this._maxBytes = maxBackupBytes,
    this._maxPhoto = maxPhotoBytes,
  }) : _plugin = plugin ?? FlutterSharingIntent.instance {
    _plugin.getMediaStream().listen(_receive, onError: _failed);
    _plugin.getInitialSharing().then(_receive, onError: _failed);
  }

  final FlutterSharingIntent _plugin;
  final Future<Directory> Function() _tempDir;
  final int _maxBytes;
  final int _maxPhoto;

  // Not broadcast: these keep what arrives before their listener.
  final _text = StreamController<String>();
  final _files = StreamController<Uint8List?>();
  final _photos = StreamController<Uint8List?>();

  /// The copies seen: an iPhone can report one twice.
  final _seen = <String>{};

  @override
  Stream<String> get sharedText => _text.stream;

  @override
  Stream<Uint8List?> get openedFiles => _files.stream;

  @override
  Stream<Uint8List?> get sharedPhotos => _photos.stream;

  @override
  Stream<Uri> get links => AppLinks().uriLinkStream
      // Opened files come through the sharing plugin.
      .where((link) => link.scheme != 'content' && link.scheme != 'file')
      .map((link) {
        // On an iPhone the sharing plugin logs links too.
        unawaited(_clearLog());
        return link;
      })
      .handleError(
        (Object error) =>
            debugPrint('Link receiver failed: ${error.runtimeType}'),
      );

  Future<void> _receive(List<SharedFile> items) async {
    if (items.isEmpty) return;
    // What the share is about comes first: a photo before its caption, a text
    // before its preview picture. Some apps call a photo a plain file.
    final first = items.first;
    final isPhoto =
        !first.isViewAction &&
        (first.type == SharedMediaType.IMAGE ||
            first.type == SharedMediaType.FILE &&
                !first.resolvedMimeType.startsWith('text/'));
    for (final item in items) {
      final value = item.value;
      if (value == null) continue;
      if (item.isFile) {
        if (!_seen.add(value)) continue;
        final bytes = await _take(
          value,
          most: isPhoto
              ? _maxPhoto
              : item.isViewAction
              ? _maxBytes
              : null,
        );
        if (item.thumbnail case final path?) await _take(path);
        // Any other file that was shared, not opened, is no import.
        if (isPhoto) _photos.add(bytes);
        if (item.isViewAction) _files.add(bytes);
      } else if (!item.isViewAction &&
          // A photo's caption would be a second Expense.
          !isPhoto &&
          (item.type == SharedMediaType.TEXT ||
              item.type == SharedMediaType.URL)) {
        // An opened link is app_links' to report.
        _text.add(value);
      }
    }
    await _clearLog();
  }

  void _failed(Object error) {
    if (error is PlatformException && error.code == 'UNREADABLE_SHARE') {
      _files.add(null);
    } else {
      debugPrint('Share receiver failed: ${error.runtimeType}');
    }
    unawaited(_clearLog());
  }

  /// What is in the plugin's copy at [value], if that is at [most] so many
  /// bytes. Without [most] it isn't read. The copy and its folder are deleted
  /// either way. A path outside the plugin's own folders is somebody's file: it
  /// isn't touched.
  Future<Uint8List?> _take(String value, {int? most}) async {
    Directory? folder;
    try {
      final file = File(
        await File(
          value.startsWith('file:') ? Uri.parse(value).toFilePath() : value,
        ).resolveSymbolicLinks(),
      );
      final root = file.parent.parent;
      final cache = await (await _tempDir()).resolveSymbolicLinks();
      final name = root.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (root.parent.path != cache ||
          // Android's name for it, then iOS's.
          !const {'fsi', 'FSIShares'}.contains(name)) {
        return null;
      }
      folder = file.parent;
      if (most == null || await file.length() > most) return null;
      return await file.readAsBytes();
    } on Object catch (error) {
      debugPrint('Opened file failed: ${error.runtimeType}');
      return null;
    } finally {
      try {
        await folder?.delete(recursive: true);
      } on FileSystemException {
        debugPrint('Could not delete the copy of an opened file');
      }
    }
  }

  Future<void> _clearLog() async {
    try {
      await _plugin.clearDebugLogs();
    } on Object catch (error) {
      debugPrint('Could not clear the share log: ${error.runtimeType}');
    }
  }
}

/// `main` makes the real one; tests use a fake that never touches a plugin.
final incomingSourceProvider = Provider<IncomingSource>(
  (ref) => throw UnimplementedError('incomingSourceProvider is set in main'),
);
