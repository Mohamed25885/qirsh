import 'money.dart';

/// The kinds of Account. A Debit Card is not an Account (GLOSSARY).
enum AccountType { cashWallet, bankAccount, creditCard }

/// How a balance below zero reads, decided once (ADR 0015).
extension BalanceReading on AccountType {
  /// A Credit Card's balance below zero is what it owes: "owed".
  bool get owesBelowZero => this == AccountType.creditCard;

  /// Any other Account's balance below zero gets a warning.
  bool warnsBelowZero(Money balance) =>
      balance.minorUnits < 0 && !owesBelowZero;
}
