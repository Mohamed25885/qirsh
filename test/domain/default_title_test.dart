import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/default_title.dart';
import 'package:qirsh/domain/entry.dart';

void main() {
  String tr(String k) => 'T:$k';

  test('a Category label wins for an Expense, else the kind names it', () {
    expect(
      defaultTitle(type: EntryType.expense, categoryLabel: 'Food'),
      'Food',
    );
    expect(
      defaultTitle(type: EntryType.expense, categoryLabel: ' '),
      'Expense',
    );
    expect(defaultTitle(type: EntryType.expense, tr: tr), 'T:kind.expense');
  });

  test('Exchange, Card Payment and Fee are named by kind, never Category', () {
    for (final (type, fee, name) in [
      (EntryType.exchange, false, 'Exchange'),
      (EntryType.cardPayment, false, 'Card Payment'),
      (EntryType.expense, true, 'Fee'),
    ]) {
      expect(defaultTitle(type: type, fee: fee, categoryLabel: 'Fees'), name);
    }
  });
}
