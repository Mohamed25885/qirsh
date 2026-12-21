/// The kinds of Entry. A Card Payment is a Transfer into a Credit Card, but
/// it is its own type so Reports can tell it apart (ADR 0016). An Exchange
/// moves money between two currencies (ADR 0017). An Installment is one
/// payment toward an Installment Plan (ADR 0038).
enum EntryType {
  expense,
  income,
  refund,
  transfer,
  cardPayment,
  exchange,
  installment,
}

/// Whether an Entry counts. A Pending Entry was created or imported by Qirsh
/// and waits in the Inbox: it is left out of balances and totals until the
/// user confirms it, and it never confirms by itself (ADR 0022).
enum EntryStatus { confirmed, pending }
