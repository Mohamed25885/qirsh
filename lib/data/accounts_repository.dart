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
  Future<void> ensureCashWallet(String currency) =>
      _db.into(_db.accounts).insert(
            AccountsCompanion.insert(
              id: cashWalletId(currency),
              hlc: _hlc.tick().toString(),
              type: AccountType.cashWallet,
              currency: currency,
            ),
            mode: InsertMode.insertOrIgnore,
          );

  /// Every Account with its balance, updating live.
  Stream<List<AccountBalance>> watchBalances() => (_db.select(_db.accounts)
        ..where((a) => a.deleted.not())
        ..orderBy([(a) => OrderingTerm(expression: a.currency)]))
      .map(
        (a) => (
          id: a.id,
          type: a.type,
          balance: Money(0, a.currency),
        ),
      )
      .watch();
}
