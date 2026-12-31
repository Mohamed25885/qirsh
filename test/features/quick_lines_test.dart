import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/device_preferences.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/review_items_repository.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/reminders.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/inbox/quick_lines_reader.dart';
import 'package:qirsh/features/reminders/reminders_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  late FakeQuickLines phone;
  late FakeReminderScheduler scheduler;
  late FakeClock clock;
  late ProviderContainer c;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    phone = FakeQuickLines();
    scheduler = FakeReminderScheduler();
    clock = FakeClock()..now = DateTime(2026, 12, 13, 8);
    c = makeContainer(clock: clock, quickLines: phone, reminders: scheduler);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
  });

  var typed = 0;

  /// Typed the evening before.
  void type(String text, {int hour = 19, int minute = 30}) => phone.kept.add((
    id: 'line ${typed++}',
    text: text,
    at: DateTime(2026, 12, 12, hour, minute),
  ));
  Future<void> read() => c.read(quickLinesReaderProvider).readNew();
  Future<List<EntryItem>> pending() => latest(c, pendingEntriesProvider.future);
  Future<List<ReviewItem>> reviews() => latest(c, reviewItemsProvider.future);

  test(
    'a line that can be read is a Pending Expense of when it was typed',
    () async {
      type('20 biscuits');
      await read();
      final entry = (await pending()).single;
      expect(
        (entry.type, entry.title, entry.amount, entry.paidDate),
        (
          EntryType.expense,
          'biscuits',
          Money(2000, 'EGP'),
          CalendarDay(2026, 12, 12),
        ),
      );
      expect(entry.localTime?.clock, '19:30');
      expect(
        entry.legs.single.accountId,
        AccountsRepository.cashWalletId('EGP'),
      );
      expect(await reviews(), isEmpty);
      expect(phone.kept, isEmpty);
    },
  );

  test('a line typed over an open Qirsh is read at once', () async {
    await read();
    type('20 biscuits');
    phone.typed();
    await pumpEventQueue();
    expect(phone.kept, isEmpty);
    expect((await pending()).single.title, 'biscuits');
  });

  test('a line typed while others are read is read right after', () async {
    type('20 biscuits');
    phone.onRemove = () {
      phone.onRemove = null;
      type('30 tea');
      phone.typed();
    };
    await read();
    expect([for (final e in await pending()) e.title], hasLength(2));
    expect(phone.kept, isEmpty);
  });

  test(
    'a line with no amount keeps its words, one with no words its amount',
    () async {
      type('biscuits');
      type('20', minute: 31);
      await read();
      expect(await pending(), isEmpty);
      final [amount, words] = await reviews();
      expect(
        (words.reason, words.suggestedTitle, words.money),
        (ReviewReason.typed, 'biscuits', null),
      );
      expect((words.day, words.localTime), ('2026-12-12', '19:30'));
      expect((amount.suggestedTitle, amount.money), (null, Money(2000, 'EGP')));
      expect(phone.kept, isEmpty);
    },
  );

  test('no line is lost, whatever is in it', () async {
    final long = 'word ' * 200;
    type('biscuits 20 30');
    type('20 usd\u0007 and 5 eur\nfor tea', minute: 31);
    type(long, minute: 32);
    type('  ', minute: 33);
    // It looks like a bank's message, but the user typed it.
    type('EGP 90 was charged to card 9999 at Shop', minute: 34);
    await read();
    expect(
      {for (final r in await reviews()) r.suggestedTitle}
        ..addAll({for (final e in await pending()) e.title}),
      containsAll([
        'biscuits 20 30',
        '20 usd and 5 eur for tea',
        long.trim(),
        contains('charged'),
      ]),
    );
    expect((await reviews()).length + (await pending()).length, 4);
    expect(phone.kept, isEmpty);
  });

  test('one read before Qirsh was closed on it is not added twice', () async {
    type('20 biscuits');
    type('biscuits', minute: 31);
    final again = [...phone.kept];
    await read();
    phone.kept.addAll(again);
    await read();
    expect(await pending(), hasLength(1));
    expect(await reviews(), hasLength(1));
    expect(phone.kept, isEmpty);
  });

  test('before Qirsh is set up a line goes on waiting', () async {
    c = makeContainer(clock: clock, quickLines: phone);
    type('20 biscuits');
    await read();
    expect(phone.kept, hasLength(1));
  });

  group('the Inbox Reminders', () {
    Future<List<String>> inbox() async {
      final sub = c.listen(reminderSyncProvider, (_, _) {});
      addTearDown(sub.close);
      await pumpEventQueue(times: 50);
      return [
        for (final r in scheduler.scheduled)
          if (r.kind == ReminderKind.inbox) '${r.at.day} ${r.at.hour}',
      ];
    }

    test('of a line count from when it was typed', () async {
      // Reminded about at 9 the evening before, so only 11 am is left.
      type('biscuits');
      await inbox();
      await read();
      expect(await inbox(), ['13 11']);
    });

    test('of lines read together come no more than for one', () async {
      await inbox();
      for (var i = 0; i < 4; i++) {
        type('biscuits', minute: i);
      }
      await read();
      expect(await inbox(), ['13 11']);
    });

    test('set to the same time are one', () async {
      await c.read(inboxMorningProvider.notifier).set((
        hour: 21,
        minute: 0,
        on: true,
      ));
      await inbox();
      expect(phone.times, ['21:00']);
    });

    test(
      'are told to the phone, for a line typed while Qirsh is closed',
      () async {
        await inbox();
        expect(phone.times, ['21:00', '11:00']);
        expect(phone.planned, isEmpty);
        type('biscuits');
        await read();
        await inbox();
        expect(phone.planned, [DateTime(2026, 12, 13, 11)]);
      },
    );
  });
}
