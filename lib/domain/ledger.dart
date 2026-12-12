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

/// A Card Payment into [card] from [from]; null is External. Any amount, so
/// nothing here looks at what the card owes.
List<LegDraft> cardPaymentLegs({
  required String card,
  required String? from,
  required Money amount,
}) => transferLegs(from: from, to: card, amount: amount);

/// What Home needs of one Entry: its type and the sum of its Legs.
typedef FlowEntry = ({EntryType type, Money net});

/// Money in, money out and External inflows over some Entries, in one
/// currency (GLOSSARY).
final class CashFlow {
  CashFlow._(this.moneyIn, this.moneyOut, this.externalIn);

  /// Income only. A Refund is never money in.
  final Money moneyIn;

  /// Spending, less Refunds. Transfers are never spending.
  final Money moneyOut;

  /// Money that arrived from External, by Transfer or Card Payment. It is
  /// not Income.
  final Money externalIn;

  /// Entries in other currencies are left out.
  // shortcut: no conversion to the Default Currency, until Day's Rates land.
  factory CashFlow.of(Iterable<FlowEntry> entries, String currency) {
    var income = 0, out = 0, external = 0;
    for (final e in entries) {
      if (e.net.currency != currency) continue;
      final net = e.net.minorUnits;
      switch (e.type) {
        case EntryType.income:
          income += net;
        case EntryType.expense:
          out -= net;
        case EntryType.refund:
          out -= net;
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
    );
  }
}
