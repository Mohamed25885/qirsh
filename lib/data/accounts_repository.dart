import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/account.dart';
import '../domain/hlc.dart';
import '../domain/money.dart';
import 'database.dart';
import 'tables.dart';

/// Deleting an Account whose balance isn't exactly zero would silently drop
/// money from the totals (ADR 0015).
class AccountNotSettledException implements Exception {
  @override
  String toString() => 'AccountNotSettledException';
}

/// A Debit Card waiting for its Bank Account to be saved.
typedef NewDebitCard = ({String name, String last4});

typedef AccountBalance = ({Account account, Money balance});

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
          hlc: _hlc.stamp(),
          type: AccountType.cashWallet,
          currency: currency,
        ),
        mode: InsertMode.insertOrIgnore,
      );

  /// The Cash Wallet for [currency] as it is, or as it will be once an Entry
  /// is saved to it: nothing is written, so picking a currency and backing out
  /// leaves no wallet behind. Entries create it in their own save transaction.
  Future<Account> pendingCashWallet(String currency) async {
    if (!Money.currencies.contains(currency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    final id = cashWalletId(currency);
    return await (_db.select(
          _db.accounts,
        )..where((a) => a.id.equals(id))).getSingleOrNull() ??
        Account(
          id: id,
          hlc: '',
          deleted: false,
          type: AccountType.cashWallet,
          currency: currency,
          openingBalance: 0,
        );
  }

  /// The Cash Wallet for [currency], created first if this is the first time
  /// the currency is used.
  Future<Account> cashWallet(String currency) async {
    if (!Money.currencies.contains(currency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    await ensureCashWallet(currency);
    return (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(cashWalletId(currency)))).getSingle();
  }

  /// Creates a Bank Account. [openingBalance], if given, must be in
  /// [currency] and counts toward the balance (ADR 0015).
  Future<String> createBankAccount({
    required String name,
    required String currency,
    Money? openingBalance,
  }) {
    if (openingBalance != null && openingBalance.currency != currency) {
      throw ArgumentError.value(openingBalance, 'openingBalance');
    }
    return _create(
      AccountsCompanion.insert(
        id: _uuid.v4(),
        hlc: _hlc.stamp(),
        type: AccountType.bankAccount,
        currency: currency,
        name: Value(_name(name)),
        openingBalance: Value(openingBalance?.minorUnits ?? 0),
      ),
    );
  }

  /// Creates a Bank Account and its Debit [cards] as one save: every card is
  /// checked before anything is written, and a failure leaves nothing behind.
  Future<String> createBankAccountWithCards({
    required String name,
    required String currency,
    Money? openingBalance,
    required List<NewDebitCard> cards,
  }) async {
    final checked = [
      for (final c in cards) (name: _name(c.name), last4: _last4(c.last4)),
    ];
    return _db.transaction(() async {
      final id = await createBankAccount(
        name: name,
        currency: currency,
        openingBalance: openingBalance,
      );
      for (final c in checked) {
        await addDebitCard(id, name: c.name, last4: c.last4);
      }
      return id;
    });
  }

  Future<void> updateBankAccount(
    String id, {
    required String name,
    Money? openingBalance,
  }) async {
    final account = await _live(id, AccountType.bankAccount);
    if (openingBalance != null && openingBalance.currency != account.currency) {
      throw ArgumentError.value(openingBalance, 'openingBalance');
    }
    await _write(
      id,
      AccountsCompanion(
        name: Value(_name(name)),
        openingBalance: Value(openingBalance?.minorUnits ?? 0),
      ),
    );
  }

  /// Creates a Credit Card in the currency of its [limit]. What it owes starts
  /// at [owed] (nothing if null): the opening balance, below zero. [last4] is
  /// optional.
  Future<String> createCreditCard({
    required String name,
    required Money limit,
    required int statementDay,
    required int dueDay,
    String? last4,
    Money? owed,
  }) {
    _checkCard(limit, statementDay, dueDay, last4, owed);
    return _create(
      AccountsCompanion.insert(
        id: _uuid.v4(),
        hlc: _hlc.stamp(),
        type: AccountType.creditCard,
        currency: limit.currency,
        name: Value(_name(name)),
        creditLimit: Value(limit.minorUnits),
        statementDay: Value(statementDay),
        dueDay: Value(dueDay),
        last4: Value(last4),
        openingBalance: Value(-(owed?.minorUnits ?? 0)),
      ),
    );
  }

  /// Edits a Credit Card; [last4] and [owed] are set as given, so null clears
  /// the last 4 and means it started owing nothing.
  Future<void> updateCreditCard(
    String id, {
    required String name,
    required Money limit,
    required int statementDay,
    required int dueDay,
    String? last4,
    Money? owed,
  }) async {
    final account = await _live(id, AccountType.creditCard);
    if (limit.currency != account.currency) {
      throw ArgumentError.value(limit, 'limit');
    }
    _checkCard(limit, statementDay, dueDay, last4, owed);
    await _write(
      id,
      AccountsCompanion(
        name: Value(_name(name)),
        creditLimit: Value(limit.minorUnits),
        statementDay: Value(statementDay),
        dueDay: Value(dueDay),
        last4: Value(last4),
        openingBalance: Value(-(owed?.minorUnits ?? 0)),
      ),
    );
  }

  /// Creates the Bank Account, or edits it if [id] is given (a currency
  /// can't change, so [currency] only counts when creating).
  Future<void> saveBankAccount(
    String? id, {
    required String name,
    required String currency,
    Money? openingBalance,
  }) => id == null
      ? createBankAccount(
          name: name,
          currency: currency,
          openingBalance: openingBalance,
        )
      : updateBankAccount(id, name: name, openingBalance: openingBalance);

  /// Creates the Credit Card, or edits it if [id] is given.
  Future<void> saveCreditCard(
    String? id, {
    required String name,
    required Money limit,
    required int statementDay,
    required int dueDay,
    String? last4,
    Money? owed,
  }) => id == null
      ? createCreditCard(
          name: name,
          limit: limit,
          statementDay: statementDay,
          dueDay: dueDay,
          last4: last4,
          owed: owed,
        )
      : updateCreditCard(
          id,
          name: name,
          limit: limit,
          statementDay: statementDay,
          dueDay: dueDay,
          last4: last4,
          owed: owed,
        );

  /// Deletes a Bank Account or Credit Card, and a Bank Account's Debit Cards,
  /// by marking them (ADR 0003). Only when its balance is exactly zero,
  /// otherwise [AccountNotSettledException]: money must never silently leave
  /// the totals (ADR 0015).
  Future<void> delete(String id) => _db.transaction(() async {
    final account = await _live(id);
    final row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(amount), 0) AS legs FROM legs WHERE account_id = ? '
          'AND entry_id IN (SELECT id FROM entries '
          "WHERE deleted = 0 AND status = $confirmedStatusSql)",
          variables: [Variable.withString(id)],
        )
        .getSingle();
    if (account.openingBalance + row.read<int>('legs') != 0) {
      throw AccountNotSettledException();
    }
    await _write(id, const AccountsCompanion(deleted: Value(true)));
    final cards = await (_db.select(
      _db.debitCards,
    )..where((d) => d.bankAccountId.equals(id) & d.deleted.not())).get();
    for (final card in cards) {
      await deleteDebitCard(card.id);
    }
  });

  /// How many Entries (not deleted, not Pending) touch [accountId]: what a
  /// delete leaves in the history under the Account's name.
  Future<int> entryCount(String accountId) async {
    final row = await _db
        .customSelect(
          'SELECT COUNT(DISTINCT entry_id) AS n FROM legs WHERE account_id = ? '
          'AND entry_id IN (SELECT id FROM entries '
          "WHERE deleted = 0 AND status = $confirmedStatusSql)",
          variables: [Variable.withString(accountId)],
        )
        .getSingle();
    return row.read<int>('n');
  }

  /// Attaches a Debit Card to a Bank Account. [last4] is exactly 4 digits.
  Future<String> addDebitCard(
    String bankAccountId, {
    required String name,
    required String last4,
  }) async {
    await _live(bankAccountId, AccountType.bankAccount);
    final id = _uuid.v4();
    await _db
        .into(_db.debitCards)
        .insert(
          DebitCardsCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            bankAccountId: bankAccountId,
            name: _name(name),
            last4: _last4(last4),
          ),
        );
    return id;
  }

  Future<void> updateDebitCard(
    String id, {
    required String name,
    required String last4,
  }) => _writeCard(
    id,
    DebitCardsCompanion(name: Value(_name(name)), last4: Value(_last4(last4))),
  );

  Future<void> deleteDebitCard(String id) =>
      _writeCard(id, const DebitCardsCompanion(deleted: Value(true)));

  /// Every Debit Card that isn't deleted, updating live.
  Stream<List<DebitCard>> watchDebitCards() =>
      (_db.select(_db.debitCards)..where((d) => d.deleted.not())).watch();

  static const _uuid = Uuid();

  /// A Debit Card's last 4 digits: exactly 4, Western digits.
  static final last4Pattern = RegExp(r'^\d{4}$');

  /// Changes the Debit Card [id]; a missing or deleted card is refused.
  Future<void> _writeCard(String id, DebitCardsCompanion changes) async {
    final changed =
        await (_db.update(_db.debitCards)
              ..where((d) => d.id.equals(id) & d.deleted.not()))
            .write(changes.copyWith(hlc: Value(_hlc.stamp())));
    if (changed == 0) throw ArgumentError.value(id, 'id');
  }

  Future<String> _create(AccountsCompanion account) async {
    await _db.into(_db.accounts).insert(account);
    return account.id.value;
  }

  Future<void> _write(String id, AccountsCompanion changes) =>
      (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        changes.copyWith(hlc: Value(_hlc.stamp())),
      );

  /// The Account [id] if it isn't deleted and is of [type]; if [type] is
  /// omitted, any type but a Cash Wallet, which can't be changed here.
  Future<Account> _live(String id, [AccountType? type]) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(id) & a.deleted.not())).getSingleOrNull();
    if (account == null ||
        (type == null
            ? account.type == AccountType.cashWallet
            : account.type != type)) {
      throw ArgumentError.value(id, 'id');
    }
    return account;
  }

  static String _name(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    return trimmed;
  }

  static String _last4(String last4) {
    if (!last4Pattern.hasMatch(last4)) {
      throw ArgumentError.value(last4, 'last4', 'Must be 4 digits');
    }
    return last4;
  }

  static void _checkCard(
    Money limit,
    int statementDay,
    int dueDay,
    String? last4,
    Money? owed,
  ) {
    if (limit.minorUnits <= 0) throw ArgumentError.value(limit, 'limit');
    if (last4 != null) _last4(last4);
    if (owed != null &&
        (owed.currency != limit.currency || owed.minorUnits < 0)) {
      throw ArgumentError.value(owed, 'owed');
    }
    // Days 29 to 31 are fine: a short month clamps them to its last day
    // (CalendarDay.nextDayOfMonth, ADR 0023).
    for (final day in [statementDay, dueDay]) {
      if (day < 1 || day > 31) throw ArgumentError.value(day, 'day');
    }
  }

  /// Every Account with its balance, updating live. A balance is the Account's
  /// opening balance plus the sum of the legs of Entries that are Confirmed
  /// and aren't deleted: a Pending Entry never counts (ADR 0005, ADR 0022).
  Stream<List<AccountBalance>> watchBalances() => _db
      .customSelect(
        'SELECT a.*, a.opening_balance + COALESCE(SUM(l.amount), 0) AS balance '
        'FROM accounts a LEFT JOIN legs l ON l.account_id = a.id '
        'AND l.entry_id IN (SELECT id FROM entries '
        "WHERE deleted = 0 AND status = $confirmedStatusSql) "
        // A stable order, the same in every language and on every start.
        'WHERE a.deleted = 0 GROUP BY a.id '
        'ORDER BY a.currency, a.type, a.name, a.id',
        readsFrom: {_db.accounts, _db.legs, _db.entries},
      )
      .map(
        (row) => (
          account: _db.accounts.map(row.data),
          balance: Money(
            row.read<int>('balance'),
            row.read<String>('currency'),
          ),
        ),
      )
      .watch();
}
