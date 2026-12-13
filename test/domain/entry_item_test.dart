import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';

Money egp(int minor) => Money(minor, 'EGP');
Money usd(int minor) => Money(minor, 'USD');

EntryItem item(
  EntryType type,
  List<LegDraft> legs, {
  String? categoryId,
  Set<String> tags = const {},
  DayRate? rate,
}) => EntryItem(
  id: 'e',
  title: 't',
  type: type,
  paidDate: CalendarDay(2026, 12, 12),
  legs: legs,
  categoryId: categoryId,
  tagIds: tags,
  dayRate: rate,
);

void main() {
  final fifty = DayRate(Rate.tryParse('50')!, 'EGP', RateKind.fetched);

  test('amount is the size of the money, whichever way the Leg points', () {
    expect(
      item(EntryType.expense, [LegDraft('a', egp(-500))]).amount,
      egp(500),
    );
    expect(item(EntryType.income, [LegDraft('a', egp(500))]).amount, egp(500));
    expect(
      item(EntryType.transfer, [
        LegDraft('a', egp(-700)),
        LegDraft('b', egp(700)),
      ]).amount,
      egp(700),
    );
    expect(
      item(EntryType.transfer, [LegDraft('a', egp(-700))]).amount,
      egp(700),
    );
    expect(
      item(EntryType.exchange, [
        LegDraft('a', usd(-100)),
        LegDraft('b', egp(5000)),
      ]).amount,
      usd(100),
    );
  });

  test('shownIn converts with the kept rate and keeps the original', () {
    final e = item(EntryType.expense, [LegDraft('a', usd(-100))], rate: fifty);
    expect(e.shownIn('EGP'), (amount: egp(5000), original: usd(100)));
    final home = item(EntryType.expense, [LegDraft('a', egp(-100))]);
    expect(home.shownIn('EGP'), (amount: egp(100), original: null));
    // No rate into that currency: shown as it was paid.
    expect(e.shownIn('EUR'), (amount: usd(100), original: null));
  });

  test('flowIn nets the Legs and converts with the kept rate', () {
    final e = item(EntryType.expense, [LegDraft('a', usd(-100))], rate: fifty);
    expect(e.flowIn('EGP'), (type: EntryType.expense, net: egp(-5000)));
  });

  test('a filter matches Account, Category, Tag and type, all together', () {
    final e = item(
      EntryType.expense,
      [LegDraft('bank', egp(-500))],
      categoryId: 'food',
      tags: {'work', 'trip'},
    );
    expect(const EntryFilter().matches(e), isTrue);
    expect(const EntryFilter(accountId: 'bank').matches(e), isTrue);
    expect(const EntryFilter(accountId: 'cash').matches(e), isFalse);
    expect(const EntryFilter(categoryId: 'food').matches(e), isTrue);
    expect(const EntryFilter(categoryId: 'fees').matches(e), isFalse);
    expect(const EntryFilter(tagId: 'work').matches(e), isTrue);
    expect(const EntryFilter(tagId: 'x').matches(e), isFalse);
    expect(const EntryFilter(type: EntryType.expense).matches(e), isTrue);
    expect(const EntryFilter(type: EntryType.income).matches(e), isFalse);
    expect(
      const EntryFilter(
        type: EntryType.expense,
        accountId: 'bank',
        tagId: 'trip',
      ).matches(e),
      isTrue,
    );
    expect(
      const EntryFilter(accountId: 'bank', tagId: 'x').matches(e),
      isFalse,
    );
  });

  test('an EntryFilter copy changes one field, and can clear it', () {
    const f = EntryFilter(type: EntryType.expense, accountId: 'bank');
    final g = f.copyWith(tagId: () => 'work');
    expect((g.type, g.accountId, g.tagId), (EntryType.expense, 'bank', 'work'));
    final cleared = g.copyWith(type: () => null);
    expect(
      (cleared.type, cleared.accountId, cleared.tagId),
      (null, 'bank', 'work'),
    );
    expect(g.copyWith().tagId, 'work');
  });
}
