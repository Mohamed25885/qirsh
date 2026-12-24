import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/model_store.dart';

import '../model_helpers.dart';

void main() {
  late Directory phone;
  late ModelStore store;

  setUp(() {
    phone = Directory.systemTemp.createTempSync('qirsh_model');
    store = ModelStore(() async => phone);
    addTearDown(() => phone.deleteSync(recursive: true));
  });

  Directory folder() => Directory('${phone.path}/$modelFolder');
  List<String> files() => [
    for (final f in folder().listSync()) f.uri.pathSegments.last,
  ];

  test('the shipped checksum is one of SHA-256', () {
    expect('${sha256.convert(smallModelBytes)}', smallModel.sha256);
  });

  test('the right file is installed under its own name', () async {
    downloadInto(phone, smallModelBytes);
    expect(await store.installed(smallModel), isNull);
    expect(await store.arrived(smallModel), isTrue);

    expect(await store.check(smallModel), isTrue);
    expect(
      await (await store.installed(smallModel))!.readAsBytes(),
      smallModelBytes,
    );
    expect(files(), [smallModel.file]);
  });

  test('a tampered file of the right size is refused and removed', () async {
    downloadInto(phone, [...smallModelBytes]..[2] ^= 1);
    expect(await store.check(smallModel), isFalse);
    expect(await store.installed(smallModel), isNull);
    expect(files(), isEmpty);
  });

  test('a cut-off file is refused and removed', () async {
    downloadInto(phone, smallModelBytes.sublist(1));
    expect(await store.arrived(smallModel), isFalse);
    expect(await store.check(smallModel), isFalse);
    expect(files(), isEmpty);
  });

  test('a new model takes the place of the old one', () async {
    downloadInto(phone, smallModelBytes);
    File('${folder().path}/old.litertlm').writeAsBytesSync([1]);
    expect(await store.check(smallModel), isTrue);
    expect(files(), [smallModel.file]);
  });

  test('a refused one leaves the old model alone', () async {
    downloadInto(phone, [1]);
    File('${folder().path}/old.litertlm').writeAsBytesSync([1]);
    expect(await store.check(smallModel), isFalse);
    expect(files(), ['old.litertlm']);
  });

  test(
    'clearing takes everything off, and is fine with nothing there',
    () async {
      await store.clear();
      downloadInto(phone, smallModelBytes);
      await store.clear();
      expect(folder().existsSync(), isFalse);
    },
  );
}
