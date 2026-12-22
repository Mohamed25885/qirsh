import 'money.dart';

/// The kinds of Account. A Debit Card is not an Account (GLOSSARY).
enum AccountType {
  cashWallet,
  bankAccount,
  creditCard,

  /// Holds a Goal's money (ADR 0026).
  goalAccount;

  /// Money goes in and out of a Goal Account only by Transfer or Exchange, so
  /// saving never mixes with spending or Income.
  bool get onlyMoves => this == goalAccount;
}

/// How a balance below zero reads, decided once (ADR 0015).
extension BalanceReading on AccountType {
  /// A Credit Card's balance below zero is what it owes: "owed".
  bool get owesBelowZero => this == AccountType.creditCard;

  /// Any other Account's balance below zero gets a warning.
  bool warnsBelowZero(Money balance) =>
      balance.minorUnits < 0 && !owesBelowZero;
}
