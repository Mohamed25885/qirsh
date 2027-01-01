import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_sharing_intent/flutter_sharing_intent.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/features/inbox/incoming.dart';

const _shares = MethodChannel('flutter_sharing_intent');
const _shareEvents = EventChannel('flutter_sharing_intent/events-sharing');
const _links = MethodChannel('com.llfbandit.app_links/messages');
const _linkEvents = EventChannel('com.llfbandit.app_links/events');

// The plugin's own numbers.
const _text = 0, _url = 1, _image = 2, _video = 3, _file = 4;

/// The real [PluginIncomingSource] over the plugins' own channels.
void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Directory cache;
  late List<String> calls;
  late MockStreamHandlerEventSink shares, links;

  /// What the plugin says started the app.
  Object? initial;

  setUp(() {
    cache = Directory.systemTemp.createTempSync('incoming');
    calls = [];
    initial = null;
    messenger.setMockMethodCallHandler(_shares, (call) async {
      calls.add(call.method);
      if (call.method != 'getInitialSharing') return null;
      if (initial case final PlatformException e) throw e;
      return initial;
    });
    messenger.setMockMethodCallHandler(_links, (_) async => null);
    messenger.setMockStreamHandler(
      _shareEvents,
      MockStreamHandler.inline(
        onListen: (_, sink) {
          calls.add('listen');
          shares = sink;
        },
      ),
    );
    messenger.setMockStreamHandler(
      _linkEvents,
      MockStreamHandler.inline(onListen: (_, sink) => links = sink),
    );
  });

  tearDown(() {
    messenger
      ..setMockMethodCallHandler(_shares, null)
      ..setMockMethodCallHandler(_links, null)
      ..setMockStreamHandler(_shareEvents, null)
      ..setMockStreamHandler(_linkEvents, null);
    if (cache.existsSync()) cache.deleteSync(recursive: true);
  });

  PluginIncomingSource make() => PluginIncomingSource(
    plugin: FlutterSharingIntent.forTesting(),
    tempDir: () async => cache,
    maxBytes: 100,
    maxPhoto: 50,
  );

  /// A copy as the plugin makes one, in a folder of its own.
  File copy(List<int> bytes, {String root = 'fsi', String name = 'a.qirsh'}) =>
      File('${cache.path}/$root/uuid${bytes.length}/$name')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes);

  String items(List<Map<String, Object?>> items) => jsonEncode(items);

  /// Long enough for what must not arrive; for what must, until it is [done],
  /// as reading a file can take longer on a busy computer.
  Future<void> wait([bool Function()? done]) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (var i = 0; i < 100 && done?.call() == false; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  Future<(List<String>, List<Uint8List?>, PluginIncomingSource)> start({
    int opened = 0,
  }) async {
    final source = make();
    final texts = <String>[];
    final files = <Uint8List?>[];
    source.sharedText.listen(texts.add);
    source.openedFiles.listen(files.add);
    await wait(() => files.length >= opened);
    return (texts, files, source);
  }

  test('it listens before it asks what started the app, so nothing waits in '
      'the plugin', () async {
    make();
    await wait();
    expect(calls.take(2), ['listen', 'getInitialSharing']);
  });

  test('shared text arrives once, a web link too, and the plugin log is '
      'cleared each time', () async {
    initial = items([
      {'value': '85 coffee', 'type': _text},
    ]);
    final (texts, files, _) = await start();
    expect(texts, ['85 coffee']);
    expect(calls.last, 'clearDebugLogs');
    calls.clear();
    shares.success(
      items([
        {'value': 'https://example.com/85', 'type': _url},
      ]),
    );
    await wait();
    expect(texts, ['85 coffee', 'https://example.com/85']);
    expect(calls, ['clearDebugLogs']);
    expect(files, isEmpty);
  });

  test('what arrives before anyone listens is kept', () async {
    initial = items([
      {'value': '85 coffee', 'type': _text},
    ]);
    final source = make();
    await wait();
    expect(await source.sharedText.first, '85 coffee');
  });

  test('a link the plugin saw opened is left to app_links, which leaves '
      'files alone', () async {
    final (texts, files, source) = await start();
    final opened = <Uri>[];
    source.links.listen(opened.add);
    await wait();
    calls.clear();
    shares.success(
      items([
        {'value': 'qirsh://import?text=85', 'type': _url, 'isViewAction': true},
      ]),
    );
    links
      ..success('content://files/1')
      ..success('file:///sdcard/a.qirsh')
      ..success('qirsh://import?text=85');
    await wait();
    expect(texts, isEmpty);
    expect(files, isEmpty);
    expect(opened, [Uri.parse('qirsh://import?text=85')]);
    expect(calls, ['clearDebugLogs', 'clearDebugLogs']);
  });

  for (final root in ['fsi', 'FSIShares']) {
    test('an opened file is read and its $root copy deleted, once', () async {
      final file = copy([1, 2, 3], root: root);
      final item = {
        // iOS gives an address, Android a path.
        'value': root == 'fsi' ? file.path : file.uri.toString(),
        'type': _file,
        'isViewAction': true,
      };
      initial = items([item]);
      final (_, files, _) = await start(opened: 1);
      // iOS can say it twice.
      shares.success(items([item]));
      await wait();
      expect(files, [
        [1, 2, 3],
      ]);
      expect(file.parent.existsSync(), isFalse);
    });
  }

  test('a file that is too large is not read, and its copy is deleted '
      'too', () async {
    final file = copy(List.filled(101, 0));
    initial = items([
      {'value': file.path, 'type': _file, 'isViewAction': true},
    ]);
    final (_, files, _) = await start(opened: 1);
    expect(files, [null]);
    expect(file.parent.existsSync(), isFalse);
  });

  test(
    'a file outside the plugin folder is neither read nor deleted',
    () async {
      final own = File('${cache.path}/own/photo.jpg')
        ..createSync(recursive: true)
        ..writeAsBytesSync([1]);
      Directory('${cache.path}/fsi/x').createSync(recursive: true);
      final (_, files, _) = await start();
      for (final path in [
        own.path,
        '${cache.path}/fsi/x/../../own/photo.jpg',
      ]) {
        shares.success(
          items([
            {'value': path, 'type': _file, 'isViewAction': true},
          ]),
        );
      }
      await wait(() => files.length >= 2);
      expect(files, [null, null]);
      expect(own.existsSync(), isTrue);
    },
  );

  test('a shared file is not imported, and no copy or thumbnail '
      'stays', () async {
    final file = copy([1]), thumb = copy([1, 2], name: 'a.png');
    final (texts, files, _) = await start();
    shares.success(
      items([
        {'value': file.path, 'thumbnail': thumb.path, 'type': _video},
      ]),
    );
    await wait(() => !thumb.parent.existsSync());
    expect(texts, isEmpty);
    expect(files, isEmpty);
    expect(file.parent.existsSync(), isFalse);
    expect(thumb.parent.existsSync(), isFalse);
  });

  test('a shared photo arrives once, without its caption, and its copy is '
      'deleted', () async {
    final file = copy([1, 2, 3], name: 'receipt.jpg');
    final item = {'value': file.path, 'type': _image};
    initial = items([
      item,
      {'value': '85 coffee', 'type': _text},
    ]);
    final (texts, files, source) = await start();
    final photos = <Uint8List?>[];
    source.sharedPhotos.listen(photos.add);
    await wait(() => photos.isNotEmpty);
    shares.success(items([item]));
    await wait();
    expect(photos, [
      [1, 2, 3],
    ]);
    expect(texts, isEmpty);
    expect(files, isEmpty);
    expect(file.parent.existsSync(), isFalse);
  });

  test('a photo its sender calls a plain file is a photo, a text file is '
      'not', () async {
    final photo = copy([1, 2, 3], name: 'receipt');
    final note = copy([1, 2], name: 'note.txt');
    final (texts, files, source) = await start();
    final photos = <Uint8List?>[];
    source.sharedPhotos.listen(photos.add);
    shares
      ..success(
        items([
          {'value': note.path, 'type': _file, 'mimeType': 'text/plain'},
        ]),
      )
      ..success(
        items([
          {
            'value': photo.path,
            'type': _file,
            'mimeType': 'application/octet-stream',
          },
          {'value': '85 coffee', 'type': _text},
        ]),
      );
    await wait(() => photos.isNotEmpty);
    expect(photos, [
      [1, 2, 3],
    ]);
    expect(texts, isEmpty);
    expect(files, isEmpty);
    expect(note.parent.existsSync(), isFalse);
  });

  test('text shared with a preview picture stays text', () async {
    final preview = copy([1, 2, 3], name: 'preview.jpg');
    final (texts, _, source) = await start();
    final photos = <Uint8List?>[];
    source.sharedPhotos.listen(photos.add);
    // The plugin puts first what the share is about.
    shares.success(
      items([
        {'value': '85 coffee', 'type': _text},
        {'value': preview.path, 'type': _image},
      ]),
    );
    await wait(() => !preview.parent.existsSync());
    expect(texts, ['85 coffee']);
    expect(photos, isEmpty);
    expect(preview.parent.existsSync(), isFalse);
  });

  test('a photo that is too large is told, not read, and its copy is '
      'deleted', () async {
    final file = copy(List.filled(51, 0), name: 'receipt.jpg');
    final (_, _, source) = await start();
    final photos = <Uint8List?>[];
    source.sharedPhotos.listen(photos.add);
    shares.success(
      items([
        {'value': file.path, 'type': _image},
      ]),
    );
    await wait(() => photos.isNotEmpty);
    expect(photos, [null]);
    expect(file.parent.existsSync(), isFalse);
  });

  test('a file the plugin could not read is told, and later ones still '
      'arrive', () async {
    initial = PlatformException(code: 'UNREADABLE_SHARE');
    final (texts, files, _) = await start();
    expect(files, [null]);
    shares
      ..error(code: 'UNREADABLE_SHARE')
      ..success(
        items([
          {'value': '85 coffee', 'type': _text},
        ]),
      );
    await wait();
    expect(files, [null, null]);
    expect(texts, ['85 coffee']);
  });

  test('without the plugin it gives nothing and does not throw', () async {
    messenger
      ..setMockMethodCallHandler(_shares, null)
      ..setMockStreamHandler(_shareEvents, null);
    final (texts, files, _) = await start();
    expect(texts, isEmpty);
    expect(files, isEmpty);
  });
}
