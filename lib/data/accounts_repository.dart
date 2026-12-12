import 'package:drift/drift.dart';

import '../domain/account.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import 'database.dart';
import 'tables.dart';

typedef AccountBalance = ({String id, AccountType type, Money balance});

class AccountsRepository {
  AccountsRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// The Cash Wallet for [currency] has the same id on every device.
  static String cashWalletId(String currency) =>
      stableId('cash-wallet/$currency');

  /// Creates the Cash Wallet for [currency] unless it already exists.
  Future<void> ensureCashWallet(String currency) => _db
      .into(_db.accounts)
      .insert(
        AccountsCompanion.insert(
          id: cashWalletId(currency),
          hlc: _hlc.tick().toString(),
          type: AccountType.cashWallet,
          currency: currency,
        ),
        mode: InsertMode.insertOrIgnore,
      );

  /// Every Account with its balance, updating live. A balance is the sum of
  /// the legs of Entries that aren't deleted (ADR 0005).
  Stream<List<AccountBalance>> watchBalances() => _db
      .customSelect(
        'SELECT a.id, a.type, a.currency, COALESCE(SUM(l.amount), 0) AS balance '
        'FROM accounts a LEFT JOIN legs l ON l.account_id = a.id '
        'AND l.entry_id IN (SELECT id FROM entries WHERE deleted = 0) '
        'WHERE a.deleted = 0 GROUP BY a.id ORDER BY a.currency',
        readsFrom: {_db.accounts, _db.legs, _db.entries},
      )
      .map(
        (row) => (
          id: row.read<String>('id'),
          type: AccountType.values.byName(row.read<String>('type')),
          balance: Money(
            row.read<int>('balance'),
            row.read<String>('currency'),
          ),
        ),
      )
      .watch();
}
