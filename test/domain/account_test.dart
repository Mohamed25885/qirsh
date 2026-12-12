import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/account.dart';
import 'package:qirsh/domain/money.dart';

void main() {
  test('only a Credit Card reads a balance below zero as owed', () {
    expect(AccountType.creditCard.owesBelowZero, isTrue);
    expect(AccountType.bankAccount.owesBelowZero, isFalse);
    expect(AccountType.cashWallet.owesBelowZero, isFalse);
  });

  test('any other Account warns below zero, and nothing warns at zero', () {
    expect(AccountType.bankAccount.warnsBelowZero(Money(-1, 'EGP')), isTrue);
    expect(AccountType.cashWallet.warnsBelowZero(Money(-1, 'EGP')), isTrue);
    expect(AccountType.creditCard.warnsBelowZero(Money(-1, 'EGP')), isFalse);
    expect(AccountType.bankAccount.warnsBelowZero(Money(0, 'EGP')), isFalse);
    expect(AccountType.bankAccount.warnsBelowZero(Money(5, 'EGP')), isFalse);
  });
}
