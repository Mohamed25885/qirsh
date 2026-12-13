import 'package:drift/drift.dart';

import 'package:uuid/uuid.dart';

import '../domain/account.dart';
import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';
import '../domain/rate.dart';
import 'accounts_repository.dart';
import 'database.dart';
import 'rate_source.dart';
import 'rates_repository.dart';
import 'tables.dart';

/// A live Expense, for linking a Refund to it.
typedef ExpenseSummary = ({
  String id,
  String categoryId,
  CalendarDay paidDate,
  Money amount,
});

class EntriesRepository {
  EntriesRepository(this._db, this._hlc, this._rates);

  final AppDatabase _db;
  final HlcClock _hlc;
  final RatesRepository _rates;

  static const _uuid = Uuid();

  /// Records a Confirmed Expense of [amount] paid from [accountId], and
  /// returns its id. The amount must be in the Account's currency: a Cash
  /// Wallet holds exactly one.
  Future<String> logExpense({
    required String accountId,
    required Money amount,
    required String categoryId,
    required CalendarDay paidDate,
    DayRate? dayRate,
  }) => _record(
    EntryType.expense,
    expenseLegs(from: accountId, amount: amount),
    paidDate,
    categoryId: categoryId,
    dayRate: dayRate,
  );

  /// Records Income of [amount] into [accountId].
  Future<String> logIncome({
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    DayRate? dayRate,
  }) => _record(
    EntryType.income,
    incomeLegs(into: accountId, amount: amount),
    paidDate,
    dayRate: dayRate,
  );

  /// Records a Refund into [accountId], either linked to the Expense
  /// [refundOfEntryId] or assigned to [categoryId]. A linked Refund takes the
  /// Expense's Category (ADR 0016).
  // shortcut: a Refund may exceed its Expense and may be in another
  // currency, until Reports need the two to match.
  Future<String> logRefund({
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    String? refundOfEntryId,
    String? categoryId,
    DayRate? dayRate,
  }) async {
    if ((refundOfEntryId == null) == (categoryId == null)) {
      throw ArgumentError('A Refund needs an Expense or a Category, not both');
    }
    var category = categoryId;
    if (refundOfEntryId != null) {
      final expense =
          await (_db.select(_db.entries)..where(
                (e) =>
                    e.id.equals(refundOfEntryId) &
                    e.deleted.not() &
                    e.type.equalsValue(EntryType.expense),
              ))
              .getSingleOrNull();
      if (expense == null) {
        throw ArgumentError.value(refundOfEntryId, 'refundOfEntryId');
      }
      category = expense.categoryId;
    }
    return _record(
      EntryType.refund,
      refundLegs(into: accountId, amount: amount),
      paidDate,
      categoryId: category,
      refundOfEntryId: refundOfEntryId,
      dayRate: dayRate,
    );
  }

  /// Moves [amount] from [fromAccountId] to [toAccountId]; null is External.
  /// Into a Credit Card it is stored as a Card Payment (ADR 0016), which may
  /// be any amount at any time.
  Future<String> logTransfer({
    required String? fromAccountId,
    required String? toAccountId,
    required Money amount,
    required CalendarDay paidDate,
    DayRate? dayRate,
  }) async {
    final legs = transferLegs(
      from: fromAccountId,
      to: toAccountId,
      amount: amount,
    );
    final to = toAccountId == null ? null : await _live(toAccountId);
    return _record(
      to?.type == AccountType.creditCard
          ? EntryType.cardPayment
          : EntryType.transfer,
      legs,
      paidDate,
      dayRate: dayRate,
    );
  }

  /// A Card Payment of [amount] into the Credit Card [cardId].
  Future<String> logCardPayment({
    required String cardId,
    required String? fromAccountId,
    required Money amount,
    required CalendarDay paidDate,
    DayRate? dayRate,
  }) async {
    final card = await _live(cardId);
    if (card.type != AccountType.creditCard) {
      throw ArgumentError.value(cardId, 'cardId', 'Not a Credit Card');
    }
    return logTransfer(
      fromAccountId: fromAccountId,
      toAccountId: cardId,
      amount: amount,
      paidDate: paidDate,
      dayRate: dayRate,
    );
  }

  /// Moves [sent] out of [fromAccountId] and [received] into [toAccountId], in
  /// two currencies: an ATM withdrawal abroad, or an exchange booth. It keeps
  /// the rate it implies. A [fee], if given, is saved as its own Expense in
  /// the Fees Category, paid from [fromAccountId] (ADR 0017), in the sending
  /// Account's currency. When that is not the Default Currency the Fee needs a
  /// rate: [feeRate] if the user typed one, else the cached or fetched one.
  /// Both are saved together or not at all.
  Future<String> logExchange({
    required String fromAccountId,
    required String toAccountId,
    required Money sent,
    required Money received,
    required CalendarDay paidDate,
    Money? fee,
    DayRate? feeRate,
  }) async {
    final exchange = await _draft(
      EntryType.exchange,
      exchangeLegs(
        from: fromAccountId,
        to: toAccountId,
        sent: sent,
        received: received,
      ),
      paidDate,
      dayRate: DayRate(
        Rate.implied(sent, received),
        received.currency,
        RateKind.implied,
      ),
    );
    final feeEntry = fee == null
        ? null
        : await _draft(
            EntryType.expense,
            expenseLegs(from: fromAccountId, amount: fee),
            paidDate,
            categoryId: stableId('category/fees'),
            dayRate: feeRate,
          );
    await _db.transaction(() async {
      await _insert(exchange);
      if (feeEntry != null) await _insert(feeEntry);
    });
    return exchange.id;
  }

  Future<Account> _live(String id) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(id) & a.deleted.not())).getSingleOrNull();
    if (account == null) throw ArgumentError.value(id, 'accountId');
    return account;
  }

  /// The Leg's Account, or the Cash Wallet it would create: a wallet exists
  /// only once an Entry in its currency is saved ([_insert] creates it).
  Future<Account> _liveOrNewWallet(LegDraft leg) async {
    final currency = leg.amount.currency;
    if (leg.accountId != AccountsRepository.cashWalletId(currency)) {
      return _live(leg.accountId);
    }
    return AccountsRepository(_db, _hlc).pendingCashWallet(currency);
  }

  Future<String> _record(
    EntryType type,
    List<LegDraft> legs,
    CalendarDay paidDate, {
    String? categoryId,
    String? refundOfEntryId,
    DayRate? dayRate,
  }) async {
    final draft = await _draft(
      type,
      legs,
      paidDate,
      categoryId: categoryId,
      refundOfEntryId: refundOfEntryId,
      dayRate: dayRate,
    );
    await _db.transaction(() => _insert(draft));
    return draft.id;
  }

  /// Checks an Entry and settles its Day's Rate, before anything is written
  /// (the network is never used inside a transaction). Every Leg's Account
  /// must exist and hold the Leg's currency. An Entry in a foreign currency
  /// keeps [dayRate] if given, otherwise the rate for its Paid Date, or this
  /// throws [RateUnavailableException] when there is none to use and the user
  /// has to type one. An Entry with two Legs needs none for its totals.
  Future<_Draft> _draft(
    EntryType type,
    List<LegDraft> legs,
    CalendarDay paidDate, {
    String? categoryId,
    String? refundOfEntryId,
    DayRate? dayRate,
  }) async {
    for (final leg in legs) {
      final account = await _liveOrNewWallet(leg);
      if (account.currency != leg.amount.currency) {
        throw ArgumentError.value(
          leg.amount,
          'amount',
          'Must be in the Account currency, ${account.currency}',
        );
      }
    }
    var rate = dayRate;
    if (type != EntryType.exchange) {
      final currency = legs.first.amount.currency;
      final settings = await _db.select(_db.appSettings).getSingleOrNull();
      final home = settings?.defaultCurrency;
      if (home == null || currency == home || legs.length > 1) {
        rate = null;
      } else {
        if (rate != null && rate.to != home) {
          throw ArgumentError.value(
            rate.to,
            'dayRate',
            'Must convert to $home',
          );
        }
        rate ??=
            await _rates.dayRate(currency, home, paidDate) ??
            (throw RateUnavailableException(from: currency, to: home));
      }
    }
    return _Draft(
      _uuid.v4(),
      type,
      legs,
      paidDate,
      categoryId,
      refundOfEntryId,
      rate,
    );
  }

  /// Stores a checked Entry and its Legs. Call inside a transaction.
  Future<void> _insert(_Draft d) async {
    await _db
        .into(_db.entries)
        .insert(
          EntriesCompanion.insert(
            id: d.id,
            hlc: _hlc.stamp(),
            type: d.type,
            categoryId: Value(d.categoryId),
            refundOfEntryId: Value(d.refundOfEntryId),
            paidDate: d.paidDate.toString(),
            dayRate: Value(d.dayRate?.rate.toString()),
            dayRateTo: Value(d.dayRate?.to),
            dayRateKind: Value(d.dayRate?.kind),
          ),
        );
    for (final leg in d.legs) {
      // Insert-or-ignore: a wallet made for the first Entry in a currency.
      if (leg.accountId ==
          AccountsRepository.cashWalletId(leg.amount.currency)) {
        await AccountsRepository(
          _db,
          _hlc,
        ).ensureCashWallet(leg.amount.currency);
      }
      await _db
          .into(_db.legs)
          .insert(
            LegsCompanion.insert(
              id: _uuid.v4(),
              entryId: d.id,
              accountId: leg.accountId,
              amount: leg.amount.minorUnits,
              currency: leg.amount.currency,
            ),
          );
    }
  }

  /// Deletes an Entry by marking it, so Merge can pass the delete on and it
  /// can be undone (ADR 0003). Its legs stop counting toward balances.
  Future<void> delete(String id) =>
      (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(deleted: const Value(true), hlc: Value(_hlc.stamp())),
      );

  /// The latest live Expenses in [currency], newest first, to pick one to
  /// link a Refund to.
  // shortcut: the latest 30 only, until Entries has a searchable list (#6).
  Stream<List<ExpenseSummary>> watchRecentExpenses(String currency) => _db
      .customSelect(
        'SELECT e.id, e.category_id, e.paid_date, SUM(l.amount) AS net '
        'FROM entries e JOIN legs l ON l.entry_id = e.id '
        "WHERE e.deleted = 0 AND e.type = 'expense' AND l.currency = ? "
        'GROUP BY e.id ORDER BY e.paid_date DESC, e.hlc DESC LIMIT 30',
        variables: [Variable.withString(currency)],
        readsFrom: {_db.entries, _db.legs},
      )
      .map((row) {
        return (
          id: row.read<String>('id'),
          categoryId: row.read<String>('category_id'),
          paidDate: CalendarDay.parse(row.read<String>('paid_date')),
          amount: Money(-row.read<int>('net'), currency),
        );
      })
      .watch();

  /// Money in, money out and External inflows for Paid Dates from [from] up
  /// to, not including, [before], in [currency] (ADR 0016). Entries in other
  /// currencies are converted with their own Day's Rate (ADR 0017). When that
  /// rate targets some other currency than [currency], the result goes a
  /// second hop at the latest rate (the CashFlow is then approximate); with
  /// no rate at all the Entry is counted in `uncounted`, not hidden.
  Stream<CashFlow> watchCashFlow(
    String currency,
    CalendarDay from,
    CalendarDay before,
  ) => _db
      .customSelect(
        'SELECT e.type, l.currency, SUM(l.amount) AS net, e.day_rate, '
        'e.day_rate_to FROM entries e JOIN legs l ON l.entry_id = e.id '
        'WHERE e.deleted = 0 AND e.paid_date >= ? '
        'AND e.paid_date < ? GROUP BY e.id, l.currency',
        variables: [
          Variable.withString(from.toString()),
          Variable.withString(before.toString()),
        ],
        readsFrom: {_db.entries, _db.legs},
      )
      .watch()
      .asyncMap((rows) async {
        final hops = <String, RateLookup?>{};
        var approximate = false;
        final entries = <FlowEntry>[];
        for (final row in rows) {
          final own = row.read<String>('currency');
          var net = Money(row.read<int>('net'), own);
          final rate = Rate.tryParse(
            row.readNullable<String>('day_rate') ?? '',
          );
          final to = row.readNullable<String>('day_rate_to');
          if (own != currency && rate != null && to != null) {
            net = rate.convert(net, to);
            if (to != currency) {
              final hop = hops[to] ??= await _rates.latest(to, currency);
              if (hop != null) {
                net = hop.rate.convert(net, currency);
                approximate = true;
              }
            }
          }
          entries.add((
            type: EntryType.values.byName(row.read<String>('type')),
            net: net,
          ));
        }
        return CashFlow.of(entries, currency, approximate: approximate);
      });
}

/// An Entry that has been checked and has its Day's Rate, ready to store.
class _Draft {
  _Draft(
    this.id,
    this.type,
    this.legs,
    this.paidDate,
    this.categoryId,
    this.refundOfEntryId,
    this.dayRate,
  );

  final String id;
  final EntryType type;
  final List<LegDraft> legs;
  final CalendarDay paidDate;
  final String? categoryId;
  final String? refundOfEntryId;
  final DayRate? dayRate;
}
