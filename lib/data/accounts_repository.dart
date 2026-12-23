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

/// What a Credit Card has besides its name: [limit] (which sets the currency),
/// the two days of the month, an optional [last4], and what it [owed] when
/// it started (null: nothing).
class CreditCardTerms {
  const CreditCardTerms({
    required this.limit,
    required this.statementDay,
    required this.dueDay,
    this.last4,
    this.owed,
  });

  final Money limit;
  final int statementDay;
  final int dueDay;
  final String? last4;
  final Money? owed;

  void check() {
    if (limit.minorUnits <= 0) throw ArgumentError.value(limit, 'limit');
    if (last4 != null) AccountsRepository._last4(last4!);
    if (owed != null &&
        (owed!.currency != limit.currency || owed!.minorUnits < 0)) {
      throw ArgumentError.value(owed, 'owed');
    }
    // Days 29 to 31 are fine: a short month clamps them to its last day
    // (CalendarDay.nextDayOfMonth, ADR 0023).
    for (final day in [statementDay, dueDay]) {
      if (day < 1 || day > 31) throw ArgumentError.value(day, 'day');
    }
  }
}

typedef AccountBalance = ({Account account, Money balance});

class AccountsRepository {
  AccountsRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// The id the auto-created Cash Wallet for [currency] has on every device
  /// (ADR 0009, ADR 0036). A wallet the user adds gets a random id.
  static String cashWalletId(String currency) =>
      stableId('cash-wallet/$currency');

  /// Makes sure [currency] has its default Cash Wallet, and creates it if it
  /// has none (ADR 0036). If the stable-id wallet's default flag is missing
  /// (data from before v17), a wallet is promoted instead. A deleted
  /// stable-id wallet is revived as an untitled default when no wallet
  /// remains.
  Future<void> ensureCashWallet(String currency) async {
    if (!Money.currencies.contains(currency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    await _db.transaction(() async {
      if (await _defaultWallet(currency) != null) return;
      final wallets = await _liveWallets(currency);
      if (wallets.isNotEmpty) {
        final stable = wallets.where((w) => w.id == cashWalletId(currency));
        final chosen = stable.firstOrNull ?? wallets.first;
        await _write(chosen.id, const AccountsCompanion(isDefault: Value(true)));
        return;
      }
      final id = cashWalletId(currency);
      final marker = await (_db.select(
        _db.accounts,
      )..where((a) => a.id.equals(id))).getSingleOrNull();
      if (marker != null) {
        await _write(
          id,
          const AccountsCompanion(
            deleted: Value(false),
            isDefault: Value(true),
            name: Value(null),
          ),
        );
        return;
      }
      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              hlc: _hlc.stamp(),
              type: AccountType.cashWallet,
              currency: currency,
              isDefault: const Value(true),
            ),
          );
    });
  }

  /// The default Cash Wallet of [currency], if it has one; otherwise a wallet
  /// as it will be once an Entry is saved to it. Nothing is written, so
  /// picking a currency and backing out leaves no wallet behind. Entries
  /// create it in their own save transaction.
  Future<Account> pendingCashWallet(String currency) async {
    if (!Money.currencies.contains(currency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    return await _defaultWallet(currency) ?? newCashWallet(currency);
  }

  /// The first Cash Wallet of [currency] as it will be once it is created.
  static Account newCashWallet(String currency) => Account(
    id: cashWalletId(currency),
    hlc: '',
    deleted: false,
    type: AccountType.cashWallet,
    currency: currency,
    openingBalance: 0,
    isDefault: true,
  );

  /// The default Cash Wallet of [currency], created first if this is the
  /// first time the currency is used.
  Future<Account> cashWallet(String currency) async {
    await ensureCashWallet(currency);
    return (await _defaultWallet(currency))!;
  }

  /// The default live Cash Wallet of [currency], or null when there is none.
  Future<Account?> defaultCashWallet(String currency) =>
      _defaultWallet(currency);

  /// The id of the Cash Wallet that cash in [currency] goes to or comes from,
  /// made with the first Entry on it if there is none yet.
  Future<String> cashFor(String currency) async =>
      (await _defaultWallet(currency))?.id ?? cashWalletId(currency);

  Future<Account?> _defaultWallet(String currency) =>
      (_db.select(_db.accounts)
            ..where(
              (a) =>
                  a.deleted.not() &
                  a.type.equalsValue(AccountType.cashWallet) &
                  a.currency.equals(currency) &
                  a.isDefault.equals(true),
            )
            ..orderBy([
              (a) => OrderingTerm.asc(a.hlc),
              (a) => OrderingTerm.asc(a.id),
            ])
            ..limit(1))
          .getSingleOrNull();

  /// The live Cash Wallets of [currency], the one least recently changed
  /// first.
  Future<List<Account>> _liveWallets(String currency) =>
      (_db.select(_db.accounts)
            ..where(
              (a) =>
                  a.deleted.not() &
                  a.type.equalsValue(AccountType.cashWallet) &
                  a.currency.equals(currency),
            )
            ..orderBy([
              (a) => OrderingTerm.asc(a.hlc),
              (a) => OrderingTerm.asc(a.id),
            ]))
          .get();

  /// Adds a Cash Wallet the user asked for (ADR 0036). The first wallet of a
  /// currency is its default. A second wallet in a currency needs a [title];
  /// [makeDefault] makes it the default instead of the one the currency had.
  Future<String> createCashWallet({
    required String currency,
    String? title,
    bool makeDefault = false,
    Money? openingBalance,
  }) async {
    if (!Money.currencies.contains(currency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    if (openingBalance != null && openingBalance.currency != currency) {
      throw ArgumentError.value(openingBalance, 'openingBalance');
    }
    final trimmed = _optionalTitle(title);
    return _db.transaction(() async {
      final wallets = await _liveWallets(currency);
      final first = wallets.isEmpty;
      if (!first && trimmed == null) {
        throw ArgumentError.value(
          title,
          'title',
          'A second wallet needs a title',
        );
      }
      final id = _uuid.v4();
      final makeItDefault = first || makeDefault;
      if (makeItDefault && !first) await _clearDefault(currency);
      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              hlc: _hlc.stamp(),
              type: AccountType.cashWallet,
              currency: currency,
              name: Value(trimmed),
              openingBalance: Value(openingBalance?.minorUnits ?? 0),
              isDefault: Value(makeItDefault),
            ),
          );
      return id;
    });
  }

  /// Edits a Cash Wallet's title and makes it the default when [makeDefault]
  /// is set. The currency can't change. When its currency has more than one
  /// wallet it needs a title; the default stays the default until another
  /// wallet is made the default.
  Future<void> updateCashWallet(
    String id, {
    String? title,
    bool makeDefault = false,
  }) async {
    await _db.transaction(() async {
      final wallet = await _liveCashWallet(id);
      final wallets = await _liveWallets(wallet.currency);
      final trimmed = _optionalTitle(title);
      final anotherUntitled = wallets.any(
        (w) =>
            w.id != id &&
            (w.name == null || w.name!.trim().isEmpty),
      );
      if (trimmed == null && anotherUntitled) {
        throw ArgumentError.value(title, 'title', 'A wallet needs a title');
      }
      final becomesDefault = makeDefault && !wallet.isDefault;
      if (becomesDefault) await _clearDefault(wallet.currency);
      await _write(
        id,
        AccountsCompanion(
          name: Value(trimmed),
          isDefault: Value(wallet.isDefault || becomesDefault),
        ),
      );
    });
  }

  /// Deletes an empty Cash Wallet (ADR 0036). Its Entries stay in the
  /// history. When it was the default, the stable-id wallet if it is still
  /// live, else the oldest stamp, becomes the default.
  Future<void> deleteCashWallet(String id) async {
    await _db.transaction(() async {
      final wallet = await _liveCashWallet(id);
      if (await _settledBalance(id) != 0) throw AccountNotSettledException();
      await _write(
        id,
        const AccountsCompanion(deleted: Value(true), isDefault: Value(false)),
      );
      if (wallet.isDefault) {
        final rest = await _liveWallets(wallet.currency);
        if (rest.isNotEmpty) {
          final stable = rest.where(
            (w) => w.id == cashWalletId(wallet.currency),
          );
          final promoted = stable.firstOrNull ?? rest.first;
          await _write(
            promoted.id,
            const AccountsCompanion(isDefault: Value(true)),
          );
        }
      }
    });
  }

  /// Picks the deleted Accounts that hold money: an Entry changed after the
  /// delete, here or on another phone (ADR 0015).
  static final deletedWithMoneySql =
      'deleted = 1 AND '
      'opening_balance + (SELECT COALESCE(SUM(l.amount), 0) FROM legs l '
      'JOIN entries e ON e.id = l.entry_id WHERE l.account_id = accounts.id '
      'AND e.deleted = 0 AND e.status = $confirmedStatusSql) <> 0';

  /// Brings back every deleted Account that holds money again, so the money
  /// stays in the totals (ADR 0015). A Cash Wallet comes back as the default
  /// only when its currency has no other (ADR 0036).
  Future<void> bringBackWithMoney() async {
    final found = await _db
        .customSelect(
          'SELECT id, type, currency FROM accounts '
          'WHERE $deletedWithMoneySql ORDER BY hlc, id',
        )
        .get();
    for (final row in found) {
      final isDefault =
          row.read<String>('type') == AccountType.cashWallet.name &&
          (await _liveWallets(row.read('currency'))).isEmpty;
      await _write(
        row.read('id'),
        AccountsCompanion(
          deleted: const Value(false),
          isDefault: Value(isDefault),
        ),
      );
    }
  }

  /// The balance of a live Account: its opening balance plus the legs of
  /// Confirmed Entries that aren't deleted (ADR 0005, ADR 0022).
  Future<Money> balanceOf(String accountId) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId) & a.deleted.not())).getSingle();
    return Money(await _settledBalance(accountId), account.currency);
  }

  Future<int> _settledBalance(String accountId) async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(amount), 0) AS legs FROM legs WHERE account_id = ? '
          'AND entry_id IN (SELECT id FROM entries '
          "WHERE deleted = 0 AND status = $confirmedStatusSql)",
          variables: [Variable.withString(accountId)],
        )
        .getSingle();
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    return account.openingBalance + row.read<int>('legs');
  }

  /// Clears the default flag on every Cash Wallet of [currency].
  Future<void> _clearDefault(String currency) =>
      (_db.update(_db.accounts)..where(
            (a) =>
                a.deleted.not() &
                a.type.equalsValue(AccountType.cashWallet) &
                a.currency.equals(currency) &
                a.isDefault.equals(true),
          ))
          .write(
            AccountsCompanion(
              isDefault: const Value(false),
              hlc: Value(_hlc.stamp()),
            ),
          );

  Future<Account> _liveCashWallet(String id) async {
    final wallet = await (_db.select(_db.accounts)..where(
          (a) =>
              a.id.equals(id) &
              a.deleted.not() &
              a.type.equalsValue(AccountType.cashWallet),
        )).getSingleOrNull();
    if (wallet == null) throw ArgumentError.value(id, 'id');
    return wallet;
  }

  static String? _optionalTitle(String? title) {
    final trimmed = title?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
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

  /// Creates a Credit Card in the currency of the [terms]' limit. What it
  /// owes starts at `terms.owed`: the opening balance, below zero.
  Future<String> createCreditCard({
    required String name,
    required CreditCardTerms terms,
  }) {
    terms.check();
    return _create(
      _cardFields(name, terms).copyWith(
        id: Value(_uuid.v4()),
        hlc: Value(_hlc.stamp()),
        type: const Value(AccountType.creditCard),
        currency: Value(terms.limit.currency),
      ),
    );
  }

  /// Edits a Credit Card; `last4` and `owed` are set as given, so null clears
  /// the last 4 and means it started owing nothing.
  Future<void> updateCreditCard(
    String id, {
    required String name,
    required CreditCardTerms terms,
  }) async {
    final account = await _live(id, AccountType.creditCard);
    if (terms.limit.currency != account.currency) {
      throw ArgumentError.value(terms.limit, 'limit');
    }
    terms.check();
    await _write(id, _cardFields(name, terms));
  }

  /// The columns a Credit Card is made of, the same to create and to edit.
  AccountsCompanion _cardFields(String name, CreditCardTerms terms) =>
      AccountsCompanion(
        name: Value(_name(name)),
        creditLimit: Value(terms.limit.minorUnits),
        statementDay: Value(terms.statementDay),
        dueDay: Value(terms.dueDay),
        last4: Value(terms.last4),
        openingBalance: Value(-(terms.owed?.minorUnits ?? 0)),
      );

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
    required CreditCardTerms terms,
  }) => id == null
      ? createCreditCard(name: name, terms: terms)
      : updateCreditCard(id, name: name, terms: terms);

  /// Deletes a Bank Account or Credit Card, and a Bank Account's Debit Cards,
  /// by marking them (ADR 0003). Only when its balance is exactly zero,
  /// otherwise [AccountNotSettledException]: money must never silently leave
  /// the totals (ADR 0015).
  Future<void> delete(String id) => _db.transaction(() async {
    final account = await _live(id);
    if (await _settledBalance(account.id) != 0) {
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

  /// Every Account with its balance, updating live. A balance is the Account's
  /// opening balance plus the sum of the legs of Entries that are Confirmed
  /// and aren't deleted: a Pending Entry never counts (ADR 0005, ADR 0022).
  /// Goal Accounts are left out unless [goals] is set.
  Stream<List<AccountBalance>> watchBalances({bool goals = false}) => _db
      .customSelect(
        'SELECT a.*, a.opening_balance + COALESCE(SUM(l.amount), 0) AS balance '
        'FROM accounts a LEFT JOIN legs l ON l.account_id = a.id '
        'AND l.entry_id IN (SELECT id FROM entries '
        "WHERE deleted = 0 AND status = $confirmedStatusSql) "
        // A stable order, the same in every language and on every start.
        'WHERE a.deleted = 0 '
        "${goals ? '' : "AND a.type <> '${AccountType.goalAccount.name}' "}"
        'GROUP BY a.id '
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
