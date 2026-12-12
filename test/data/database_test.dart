import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:sqlite3/sqlite3.dart';

const _key = '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
const _otherKey =
    'ffeeddccbbaa99887766554433221100ffeeddccbbaa99887766554433221100';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('qirsh_db_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the database runs on SQLCipher', () async {
    final db = AppDatabase.encrypted(key: _key);
    final row = await db.customSelect('PRAGMA cipher_version').getSingle();
    expect(row.data.values.single, isNotEmpty);
    await db.close();
  });

  test('the database file is unreadable without its key', () async {
    final file = File('${dir.path}/qirsh.db');
    final db = AppDatabase.encrypted(key: _key, file: file);
    await db.customStatement("CREATE TABLE secret (v TEXT)");
    await db.customStatement("INSERT INTO secret VALUES ('my salary')");
    await db.close();

    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes).contains('my salary'), isFalse);

    final plain = sqlite3.open(file.path);
    expect(() => plain.select('SELECT * FROM sqlite_master'),
        throwsA(isA<SqliteException>()));
    plain.close();

    final wrongKey = AppDatabase.encrypted(key: _otherKey, file: file);
    await expectLater(
        wrongKey.customSelect('SELECT * FROM secret').get(), throwsA(anything));
    await wrongKey.close();
  });

  test('a key that is not 32 bytes of hex is refused', () {
    expect(() => AppDatabase.encrypted(key: "x'; --"), throwsArgumentError);
  });
}
