import 'entry.dart';
import 'money.dart';

// The leg-building rules for each Entry type (ADR 0005, ADR 0016). External
// has no balance, so money to or from it is a null Account and gets no Leg.

/// One Leg before it is stored: an Account and a signed amount.
final class LegDraft {
  LegDraft(this.accountId, this.amount);

  final String accountId;
  final Money amount;

  @override
  bool operator ==(Object other) =>
      other is LegDraft &&
      other.accountId == accountId &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(accountId, amount);

  @override
  String toString() => 'LegDraft($accountId, $amount)';
}

Money _positive(Money amount) {
  if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
  return amount;
}

/// An Expense: money leaves [from].
List<LegDraft> expenseLegs({required String from, required Money amount}) => [
  LegDraft(from, -_positive(amount)),
];

/// Income: money arrives in [into].
List<LegDraft> incomeLegs({required String into, required Money amount}) => [
  LegDraft(into, _positive(amount)),
];

/// A Refund: money arrives in [into]. What it refunds is not a Leg's business.
List<LegDraft> refundLegs({required String into, required Money amount}) => [
  LegDraft(into, _positive(amount)),
];

/// A Transfer from [from] to [to]; null is External. Between two Accounts the
/// Legs cancel out. With External on one side there is one Leg, so its sign
/// says which way the money went.
List<LegDraft> transferLegs({
  required String? from,
  required String? to,
  required Money amount,
}) {
  _positive(amount);
  if (from == to) throw ArgumentError('A Transfer needs two different places');
  return [
    if (from != null) LegDraft(from, -amount),
    if (to != null) LegDraft(to, amount),
  ];
}

/// An Exchange: [sent] leaves [from] and [received] arrives in [to], in two
/// different currencies, so the Legs do not cancel out (ADR 0017).
List<LegDraft> exchangeLegs({
  required String from,
  required String to,
  required Money sent,
  required Money received,
}) {
  _positive(sent);
  _positive(received);
  if (from == to) throw ArgumentError('An Exchange needs two different places');
  if (sent.currency == received.currency) {
    throw ArgumentError('An Exchange needs two currencies');
  }
  return [LegDraft(from, -sent), LegDraft(to, received)];
}

/// What Home needs of one Entry: its type and the sum of its Legs.
typedef FlowEntry = ({EntryType type, Money net});

/// Money in, money out and External inflows over some Entries, in one
/// currency (GLOSSARY).
final class CashFlow {
  CashFlow._(
    this.moneyIn,
    this.moneyOut,
    this.externalIn,
    this.uncounted,
    this.approximate,
  );

  /// Income only. A Refund is never money in.
  final Money moneyIn;

  /// Spending, less Refunds. Transfers are never spending.
  final Money moneyOut;

  /// Money that arrived from External, by Transfer or Card Payment. It is
  /// not Income.
  final Money externalIn;

  /// How many Entries are left out of the totals because no rate into the
  /// currency is known (Home says so, rather than hiding them).
  final int uncounted;

  /// Whether some Entry was converted in two steps, the second at today's
  /// rate, so the totals are not exact.
  final bool approximate;

  /// [entries] are already converted to [currency] with each Entry's Day's
  /// Rate; any still in another currency (no usable rate) are left out, and
  /// counted in [uncounted] unless they net to nothing or are Exchanges.
  /// [approximate] is set by whoever did a second conversion step.
  factory CashFlow.of(
    Iterable<FlowEntry> entries,
    String currency, {
    bool approximate = false,
  }) {
    var income = 0, out = 0, external = 0, uncounted = 0;
    for (final e in entries) {
      if (e.net.currency != currency) {
        if (e.net.minorUnits != 0 && e.type != EntryType.exchange) uncounted++;
        continue;
      }
      final net = e.net.minorUnits;
      switch (e.type) {
        case EntryType.income:
          income += net;
        case EntryType.expense:
          out -= net;
        case EntryType.installment:
          // Money left an Account to pay an Installment: spending, as an
          // Expense is (ADR 0038).
          out -= net;
        case EntryType.refund:
          out -= net;
        case EntryType.exchange:
          // Between two currencies: neither spending nor Income. This is the
          // only place Exchanges are left out of Home's totals.
          break;
        case EntryType.transfer || EntryType.cardPayment:
          // Net above zero: money came in from External. Between Accounts
          // the Legs cancel out, and money sent to External is not shown.
          if (net > 0) external += net;
      }
    }
    return CashFlow._(
      Money(income, currency),
      Money(out, currency),
      Money(external, currency),
      uncounted,
      approximate,
    );
  }
}
