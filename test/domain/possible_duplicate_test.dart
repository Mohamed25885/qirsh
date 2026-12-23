import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/ledger.dart';
import 'package:qirsh/domain/local_time.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/possible_duplicate.dart';

void main() {
  EntryItem entry(
    String id, {
    int amount = -9000,
    String account = 'card',
    int day = 20,
    String? time,
    bool pending = true,
    String zone = 'Africa/Cairo',
    int? usd,
    String? plan,
    EntryType type = EntryType.expense,
  }) => EntryItem(
    id: id,
    title: id,
    type: type,
    paidDate: CalendarDay(2026, 12, day),
    legs: [LegDraft(account, Money(amount, 'EGP'))],
    localTime: LocalTime.tryParse(time, zone),
    pending: pending,
    installmentPlanId: plan,
    original: usd == null ? null : Money(usd, 'USD'),
  );

  final mine = entry('b', time: '18:41');
  for (final (what, other, flagged) in [
    ('the same purchase, minutes before', entry('a', time: '18:40'), true),
    ('ten minutes before', entry('a', time: '18:31'), true),
    ('outside the window', entry('a', time: '18:30'), false),
    ('the later of the two', entry('a', time: '18:42'), false),
    ('the same minute, the other id', entry('a', time: '18:41'), true),
    ('the same minute, a later id', entry('c', time: '18:41'), false),
    ('another amount', entry('a', time: '18:40', amount: -9001), false),
    ('another Account', entry('a', time: '18:40', account: 'x'), false),
    ('money in', entry('a', time: '18:40', amount: 9000), false),
    ('no time, the same day', entry('a'), true),
    ('no time, another day', entry('a', day: 19), false),
    (
      'Confirmed two hours off',
      entry('z', time: '16:41', pending: false),
      true,
    ),
    (
      'Confirmed that morning',
      entry('z', time: '09:00', pending: false),
      false,
    ),
    ("an Installment's charge", entry('z', plan: 'p'), true),
    ('Confirmed, no time', entry('z', pending: false), true),
    (
      'Confirmed the day before',
      entry('z', day: 19, time: '18:41', pending: false),
      false,
    ),
  ]) {
    test('$what is ${flagged ? '' : 'not '}flagged', () {
      expect(
        possibleDuplicate(mine, [mine, other])?.id,
        flagged ? other.id : null,
      );
    });
  }

  test('around midnight a Confirmed Entry of the day before counts', () {
    final late = entry('z', day: 19, time: '23:30', pending: false);
    expect(possibleDuplicate(entry('b', time: '00:20'), [late]), late);
    expect(possibleDuplicate(entry('b', time: '01:31'), [late]), isNull);
  });

  test('in another time zone only the day counts', () {
    final there = entry('a', time: '03:00', zone: 'Asia/Ho_Chi_Minh');
    expect(possibleDuplicate(mine, [there]), there);
  });

  test('the same foreign price at another rate is flagged', () {
    final a = entry('a', time: '18:40', amount: -98600, usd: 2000);
    final b = entry('b', time: '18:41', amount: -99000, usd: 2000);
    expect(possibleDuplicate(b, [a]), a);
  });

  test("an Installment's charge itself is never flagged", () {
    expect(possibleDuplicate(entry('b', plan: 'p'), [mine]), isNull);
  });

  test('two payments Qirsh planned itself are not flagged', () {
    expect(possibleDuplicate(entry('b'), [entry('a')]), isNull);
  });

  test('of several alike one is never flagged, whatever is known of each', () {
    final all = [
      entry('1', time: '18:45'),
      entry('2'),
      entry('3', time: '18:40'),
      entry('0', time: '18:42', zone: 'Asia/Ho_Chi_Minh'),
    ];
    expect(all.where((e) => possibleDuplicate(e, all) == null), isNotEmpty);
  });

  test('a Confirmed Entry is never a duplicate', () {
    expect(possibleDuplicate(entry('b', pending: false), [entry('a')]), isNull);
  });

  test('one text, or a cut-off copy of it', () {
    const text = 'Card 2222 was charged EGP 90 at Zahra Market';
    for (final (other, same) in [
      (text, true),
      ('Card 2222 was charged EGP 90 at Za…', true),
      ('Card 2222 was charged EGP 90 at Za...', true),
      ('Card 2222 was charged EGP 90 at Noon', false),
      ('Card 2222…', false), // too short to tell
      // Not marked as cut off: another shop.
      ('$text Cairo', false),
    ]) {
      expect(isSameText(text, other), same, reason: other);
      expect(isSameText(other, text), same, reason: other);
    }
  });
}
