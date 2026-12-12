import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/domain/account.dart';

void main() {
  test(
    'a version 1 database upgrades to 2 and keeps its Cash Wallet',
    () async {
      // The accounts table as version 1 created it.
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute(
              'CREATE TABLE accounts (id TEXT NOT NULL PRIMARY KEY, '
              'hlc TEXT NOT NULL, deleted INTEGER NOT NULL DEFAULT 0 '
              'CHECK ("deleted" IN (0, 1)), type TEXT NOT NULL, '
              'currency TEXT NOT NULL)',
            );
            raw.execute(
              "INSERT INTO accounts (id, hlc, type, currency) "
              "VALUES ('w', 'h', 'cashWallet', 'EGP')",
            );
            raw.execute('PRAGMA user_version = 1');
          },
        ),
      );
      addTearDown(db.close);
      final wallet = await db.select(db.accounts).getSingle();
      expect(wallet.type, AccountType.cashWallet);
      expect(wallet.name, isNull);
      expect(wallet.openingBalance, 0);
      expect(wallet.creditLimit, isNull);
      // The new table exists and can be used.
      expect(await db.select(db.debitCards).get(), isEmpty);
    },
  );
}
