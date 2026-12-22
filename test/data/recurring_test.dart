import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/entries_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/recurring_repository.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';

import '../helpers.dart';

Money egp(int minor) => Money(minor, 'EGP');
CalendarDay d(int y, int m, int day) => CalendarDay(y, m, day);

void main() {
  late ProviderContainer c;
  late FakeClock clock;
  late String wallet, bills;

  setUp(() async {
    clock = FakeClock();
    c = makeContainer(clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    wallet = AccountsRepository.cashWalletId('EGP');
    await c.read(accountsRepositoryProvider).ensureCashWallet('EGP');
    bills = (await latest(
      c,
      categoriesProvider.future,
    )).firstWhere((x) => x.builtIn == 'bills_utilities').id;
  });

  RecurringRepository rules() => c.read(recurringRepositoryProvider);
  // Every Pending Entry, dated ahead or not; the Inbox hides those ahead.
  Future<List<EntryItem>> pending() =>
      c.read(entriesRepositoryProvider).watchPending().first;
  Future<List<EntryItem>> inbox() => latest(c, pendingEntriesProvider.future);
  Future<Money> balance() async => (await latest(
    c,
    balancesProvider.future,
  )).firstWhere((b) => b.account.id == wallet).balance;

  Future<String> monthly(
    CalendarDay start, {
    bool estimated = false,
    EntryType kind = EntryType.expense,
    int amount = 5000,
  }) => rules().add(
    RecurringRule.draft(
      kind: kind,
      name: 'Rent',
      accountId: wallet,
      amount: egp(amount),
      categoryId: kind == EntryType.expense ? bills : null,
      recurrence: const Recurrence(RecurrenceUnit.months),
      start: start,
      estimated: estimated,
    ),
  );

  test(
    'an occurrence becomes a Pending Expense that counts for nothing',
    () async {
      await monthly(d(2026, 12, 1));
      expect(await rules().generateDue(d(2026, 12, 12)), 1);
      final p = (await pending()).single;
      expect(p.type, EntryType.expense);
      expect(p.paidDate, d(2026, 12, 1));
      expect(p.amount, egp(5000));
      expect(p.estimated, isFalse);
      expect(await balance(), egp(0));
    },
  );

  test('salary is a recurring Income that waits as Pending', () async {
    await monthly(d(2026, 11, 25), kind: EntryType.income, amount: 2500000);
    await rules().generateDue(d(2026, 12, 26));
    final p = await pending();
    expect(p.map((e) => e.type), everyElement(EntryType.income));
    expect(p.map((e) => e.paidDate), [d(2026, 12, 25), d(2026, 11, 25)]);
  });

  test(
    'running twice, or after a restart, creates each occurrence once',
    () async {
      await monthly(d(2026, 10, 15));
      final today = d(2026, 12, 20);
      expect(await rules().generateDue(today), 3);
      expect(await rules().generateDue(today), 0);
      // A fresh repository, as after the app restarts.
      c.invalidate(recurringRepositoryProvider);
      expect(await rules().generateDue(today), 0);
      expect(await pending(), hasLength(3));
    },
  );

  test('after weeks closed, every missed occurrence appears once', () async {
    await rules().add(
      RecurringRule.draft(
        kind: EntryType.expense,
        name: 'Gym',
        accountId: wallet,
        amount: egp(300),
        categoryId: bills,
        recurrence: const Recurrence(RecurrenceUnit.weeks),
        start: d(2026, 11, 2),
      ),
    );
    await rules().generateDue(d(2026, 11, 3));
    expect(await pending(), hasLength(1));
    // Nothing runs for five weeks.
    await rules().generateDue(d(2026, 12, 8));
    final days = (await pending()).map((e) => e.paidDate.toString()).toSet();
    expect(days, {
      '2026-11-02',
      '2026-11-09',
      '2026-11-16',
      '2026-11-23',
      '2026-11-30',
      '2026-12-07',
    });
    expect(await pending(), hasLength(6));
  });

  test('nothing is made for a day that has not come yet', () async {
    await monthly(d(2026, 12, 25));
    expect(await rules().generateDue(d(2026, 12, 24)), 0);
    expect(await rules().generateDue(d(2026, 12, 25)), 1);
  });

  test('monthly on the 31st: February gets the 28th, March the 31st', () async {
    await monthly(d(2027, 1, 31));
    await rules().generateDue(d(2027, 3, 31));
    expect((await pending()).map((e) => e.paidDate.toString()).toList(), [
      '2027-03-31',
      '2027-02-28',
      '2027-01-31',
    ]);
  });

  test('a discarded occurrence is not made again, even once purged', () async {
    await monthly(d(2026, 12, 1));
    await rules().generateDue(d(2026, 12, 12));
    final entries = c.read(entriesRepositoryProvider);
    await entries.discard((await pending()).single.id);
    expect(await rules().generateDue(d(2026, 12, 12)), 0);
    // 31 days later it is purged down to a Delete Marker.
    clock.now = DateTime.utc(2027, 1, 20);
    expect(await entries.purgeExpired(), 1);
    expect(await rules().generateDue(d(2026, 12, 12)), 0);
    expect(await pending(), isEmpty);
  });

  test('an estimated occurrence asks for the real amount to confirm', () async {
    await monthly(d(2026, 12, 1), estimated: true, amount: 40000);
    await rules().generateDue(d(2026, 12, 12));
    final p = (await pending()).single;
    expect(p.estimated, isTrue);
    final entries = c.read(entriesRepositoryProvider);
    await expectLater(
      entries.confirm(p.id),
      throwsA(isA<AmountRequiredException>()),
    );
    expect(await pending(), hasLength(1));
    await entries.confirm(p.id, amount: egp(43210));
    expect(await pending(), isEmpty);
    expect(await balance(), egp(-43210));
  });

  test('a fixed occurrence confirms at once', () async {
    await monthly(d(2026, 12, 1));
    await rules().generateDue(d(2026, 12, 12));
    await c
        .read(entriesRepositoryProvider)
        .confirm((await pending()).single.id);
    expect(await balance(), egp(-5000));
  });

  test('a deleted rule makes no more, and keeps what it made', () async {
    final id = await monthly(d(2026, 11, 1));
    await rules().generateDue(d(2026, 11, 2));
    await rules().delete(id);
    expect(await rules().generateDue(d(2026, 12, 12)), 0);
    expect(await pending(), hasLength(1));
    expect(await latest(c, recurringRulesProvider.future), isEmpty);
  });

  test(
    'a rule whose Account is gone is skipped, the others still run',
    () async {
      final bank = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'Bank', currency: 'EGP');
      await rules().add(
        RecurringRule.draft(
          kind: EntryType.expense,
          name: 'Phone',
          accountId: bank,
          amount: egp(900),
          categoryId: bills,
          recurrence: const Recurrence(RecurrenceUnit.months),
          start: d(2026, 12, 1),
        ),
      );
      await monthly(d(2026, 12, 1));
      await c.read(accountsRepositoryProvider).delete(bank);
      expect(await rules().generateDue(d(2026, 12, 12)), 1);
    },
  );

  test('a rule is checked before it is saved', () async {
    Future<String> add({int amount = 100}) => rules().add(
      RecurringRule.draft(
        kind: EntryType.expense,
        name: 'x',
        accountId: wallet,
        amount: egp(amount),
        categoryId: bills,
        recurrence: Recurrence(RecurrenceUnit.days),
        start: d(2026, 12, 1),
      ),
    );
    await expectLater(add(amount: 0), throwsArgumentError);
    await expectLater(
      rules().add(
        RecurringRule.draft(
          kind: EntryType.expense,
          name: 'x',
          accountId: wallet,
          amount: egp(100),
          recurrence: const Recurrence(RecurrenceUnit.days),
          start: d(2026, 12, 1),
        ),
      ),
      throwsArgumentError,
    );
  });

  group('editing a rule', () {
    AppDatabase db() => c.read(databaseProvider);
    Future<Entry> row(String id) =>
        (db().select(db().entries)..where((e) => e.id.equals(id))).getSingle();
    Future<List<Entry>> live() =>
        (db().select(db().entries)..where((e) => e.deleted.not())).get();
    Future<List<Entry>> all() => db().select(db().entries).get();

    RecurringRule edited({
      CalendarDay? start,
      int amount = 7000,
      EntryType kind = EntryType.expense,
      RecurrenceUnit unit = RecurrenceUnit.months,
    }) => RecurringRule.draft(
      kind: kind,
      name: 'Flat',
      accountId: wallet,
      amount: egp(amount),
      categoryId: kind == EntryType.expense ? bills : null,
      recurrence: Recurrence(unit),
      start: start ?? d(2026, 12, 1),
    );

    Future<void> confirmAllBut(CalendarDay day) async {
      for (final e in await pending()) {
        if (e.paidDate != day) {
          await c.read(entriesRepositoryProvider).confirm(e.id);
        }
      }
    }

    test('never changes a confirmed occurrence', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      final entryId = (await pending()).single.id;
      await c.read(entriesRepositoryProvider).confirm(entryId);
      final before = await row(entryId);
      clock.now = DateTime.utc(2026, 12, 13);
      await rules().update(id, edited(), d(2026, 12, 13));
      final after = await row(entryId);
      expect(after.hlc, before.hlc);
      expect(after.title, 'Rent');
      expect(await balance(), egp(-5000));
    });

    test('gives a Pending occurrence the new values and a new stamp', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      final entryId = (await pending()).single.id;
      final before = await row(entryId);
      clock.now = DateTime.utc(2026, 12, 13);
      await rules().update(id, edited(), d(2026, 12, 13));
      final p = (await pending()).single;
      expect(p.id, entryId);
      expect(p.title, 'Flat');
      expect(p.amount, egp(7000));
      expect((await row(entryId)).hlc.compareTo(before.hlc), greaterThan(0));
    });

    test('turns a Pending Expense into Income when the kind changes', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      await rules().update(id, edited(kind: EntryType.income), d(2026, 12, 12));
      final p = (await pending()).single;
      expect(p.type, EntryType.income);
      expect(p.categoryId, isNull);
      await c.read(entriesRepositoryProvider).confirm(p.id);
      expect(await balance(), egp(7000));
    });

    test('makes the next occurrences with the new values', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      await rules().update(id, edited(), d(2026, 12, 12));
      await rules().generateDue(d(2027, 1, 12));
      final jan = (await pending()).firstWhere(
        (e) => e.paidDate == d(2027, 1, 1),
      );
      expect(jan.amount, egp(7000));
      expect(jan.title, 'Flat');
    });

    test('moved to the 28th: December\'s Pending moves, November is left '
        'alone', () async {
      final id = await monthly(d(2026, 11, 1));
      await rules().generateDue(d(2026, 12, 19));
      await confirmAllBut(d(2026, 12, 1));
      final nov = (await live()).firstWhere((e) => e.paidDate == '2026-11-01');
      final dec = (await pending()).single;
      final decStamp = (await row(dec.id)).hlc;
      clock.now = DateTime.utc(2026, 12, 19, 10);
      final discarded = await rules().update(
        id,
        edited(start: d(2026, 11, 28)),
        d(2026, 12, 19),
      );
      expect(discarded, 0);
      final moved = await row(dec.id);
      expect(moved.status, EntryStatus.pending);
      expect(moved.paidDate, '2026-12-28');
      expect((await row(dec.id)).hlc.compareTo(decStamp), greaterThan(0));
      expect((await row(nov.id)).hlc, nov.hlc);
      expect(await live(), hasLength(2));
      await rules().generateDue(d(2026, 12, 30));
      expect(await live(), hasLength(2));
    });

    test('start moved to 28 November with 1 November confirmed: no second '
        'November', () async {
      final id = await monthly(d(2026, 11, 1));
      await rules().generateDue(d(2026, 11, 30));
      await confirmAllBut(d(2000, 1, 1));
      await rules().update(id, edited(start: d(2026, 11, 28)), d(2026, 11, 30));
      expect(await live(), hasLength(1));
      await rules().generateDue(d(2026, 12, 28));
      expect((await pending()).single.paidDate, d(2026, 12, 28));
    });

    test('monthly to weekly makes no weeks before the current one', () async {
      final id = await monthly(d(2026, 10, 1));
      await rules().generateDue(d(2026, 12, 19));
      await confirmAllBut(d(2000, 1, 1));
      // Saturday 19 December; its week started on Monday the 14th.
      await rules().update(
        id,
        edited(start: d(2026, 10, 1), unit: RecurrenceUnit.weeks),
        d(2026, 12, 19),
      );
      await rules().generateDue(d(2026, 12, 19));
      // 1 October is a Thursday: this week's is the 17th.
      expect((await pending()).single.paidDate, d(2026, 12, 17));
      expect(await live(), hasLength(4));
    });

    test('moved and moved back blocks nothing', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      final dec = (await pending()).single.id;
      await rules().update(id, edited(start: d(2026, 12, 15)), d(2026, 12, 12));
      await rules().update(id, edited(start: d(2026, 12, 1)), d(2026, 12, 12));
      final back = (await pending()).single;
      expect(back.id, dec);
      expect(back.paidDate, d(2026, 12, 1));
      await rules().generateDue(d(2027, 1, 2));
      expect((await pending()).map((e) => e.paidDate), contains(d(2027, 1, 1)));
    });

    test('a discarded December is not made again after an edit', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      await c
          .read(entriesRepositoryProvider)
          .discard((await pending()).single.id);
      await rules().update(id, edited(start: d(2026, 12, 10)), d(2026, 12, 12));
      expect(await pending(), isEmpty);
    });

    test('daily to weekly: no marker, no duplicate', () async {
      final id = await rules().add(
        RecurringRule.draft(
          kind: EntryType.expense,
          name: 'Bus',
          accountId: wallet,
          amount: egp(100),
          categoryId: bills,
          recurrence: const Recurrence(RecurrenceUnit.days),
          start: d(2026, 12, 1),
        ),
      );
      await rules().generateDue(d(2026, 12, 7));
      final entries = c.read(entriesRepositoryProvider);
      final day5 = (await pending()).firstWhere(
        (e) => e.paidDate == d(2026, 12, 5),
      );
      await entries.confirm(day5.id);
      for (final e in await pending()) {
        if (e.paidDate != d(2026, 12, 7)) await entries.discard(e.id);
      }
      // Monday 7 December starts a new week, so day 7 waits there.
      await rules().update(
        id,
        edited(start: d(2026, 12, 1), unit: RecurrenceUnit.weeks),
        d(2026, 12, 7),
      );
      expect((await pending()).single.paidDate, d(2026, 12, 8));
      expect(await live(), hasLength(2));
      expect(await db().select(db().deleteMarkers).get(), isEmpty);
    });

    test('a second Pending in a period is discarded and counted', () async {
      final id = await rules().add(
        RecurringRule.draft(
          kind: EntryType.expense,
          name: 'Bus',
          accountId: wallet,
          amount: egp(100),
          categoryId: bills,
          recurrence: const Recurrence(RecurrenceUnit.days),
          start: d(2026, 12, 7),
        ),
      );
      await rules().generateDue(d(2026, 12, 9));
      final discarded = await rules().update(
        id,
        edited(start: d(2026, 12, 7), unit: RecurrenceUnit.weeks),
        d(2026, 12, 9),
      );
      expect(discarded, 2);
      expect((await pending()).single.paidDate, d(2026, 12, 7));
    });

    group('restoring a discarded one (#92)', () {
      /// A daily rule turned weekly: 7 December stays, the 8th and 9th are
      /// discarded.
      Future<List<String>> discarded() async {
        final id = await rules().add(
          RecurringRule.draft(
            kind: EntryType.expense,
            name: 'Bus',
            accountId: wallet,
            amount: egp(100),
            categoryId: bills,
            recurrence: const Recurrence(RecurrenceUnit.days),
            start: d(2026, 12, 7),
          ),
        );
        await rules().generateDue(d(2026, 12, 9));
        await rules().update(
          id,
          edited(start: d(2026, 12, 7), unit: RecurrenceUnit.weeks),
          d(2026, 12, 9),
        );
        return [
          for (final e in await all())
            if (e.deleted) e.id,
        ];
      }

      Matcher refused() => throwsA(
        isA<RestoreBlockedException>().having(
          (e) => e.reason,
          'reason',
          RestoreBlock.periodTaken,
        ),
      );

      test('is refused while its Period has a live one, Pending or '
          'confirmed', () async {
        final entries = c.read(entriesRepositoryProvider);
        final gone = await discarded();
        await expectLater(entries.restore(gone.first), refused());
        expect((await row(gone.first)).deleted, isTrue);
        await entries.confirm((await pending()).single.id);
        await expectLater(entries.restore(gone.first), refused());
      });

      test('works once the Period is free, for one of them', () async {
        final entries = c.read(entriesRepositoryProvider);
        final gone = await discarded();
        await entries.delete((await pending()).single.id);
        expect(await entries.restore(gone.first), isTrue);
        expect(await entries.restore(gone.first), isFalse, reason: 'live');
        await expectLater(entries.restore(gone.last), refused());
      });

      test('never keeps a confirmed one that was deleted from coming '
          'back', () async {
        final entries = c.read(entriesRepositoryProvider);
        final id = await rules().add(
          RecurringRule.draft(
            kind: EntryType.expense,
            name: 'Bus',
            accountId: wallet,
            amount: egp(100),
            categoryId: bills,
            recurrence: const Recurrence(RecurrenceUnit.days),
            start: d(2026, 12, 7),
          ),
        );
        await rules().generateDue(d(2026, 12, 9));
        for (final e in await pending()) {
          await entries.confirm(e.id);
        }
        await rules().update(
          id,
          edited(start: d(2026, 12, 7), unit: RecurrenceUnit.weeks),
          d(2026, 12, 9),
        );
        final one = (await live()).first.id;
        await entries.delete(one);
        expect(await entries.restore(one), isTrue);
      });

      test('a rule since deleted still holds its Periods', () async {
        final entries = c.read(entriesRepositoryProvider);
        final gone = await discarded();
        await rules().delete((await row(gone.first)).recurringRuleId!);
        await expectLater(entries.restore(gone.first), refused());
      });
    });

    test('an edit writes no Delete Markers', () async {
      final id = await monthly(d(2026, 10, 1));
      await rules().generateDue(d(2026, 12, 12));
      await confirmAllBut(d(2026, 12, 1));
      await rules().update(id, edited(start: d(2027, 1, 1)), d(2026, 12, 12));
      await rules().update(id, edited(start: d(2026, 10, 20)), d(2026, 12, 12));
      expect(await db().select(db().deleteMarkers).get(), isEmpty);
      expect((await all()).length, 3);
    });
  });

  test('an occurrence id reads back to its day', () {
    final ids = RecurringRepository.occurrenceIds(
      'rule',
      d(2026, 11, 25),
      d(2027, 1, 5),
    );
    expect(ids, hasLength(42));
    for (final day in [d(2026, 11, 25), d(2026, 12, 31), d(2027, 1, 5)]) {
      expect(ids[RecurringRepository.occurrenceId('rule', day)], day);
    }
    expect(
      ids[RecurringRepository.occurrenceId('other', d(2026, 12, 1))],
      isNull,
    );
  });

  group('a purged occurrence still holds its period', () {
    test('a discarded one', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      final entries = c.read(entriesRepositoryProvider);
      await entries.discard((await pending()).single.id);
      clock.now = DateTime.utc(2027, 1, 20);
      expect(await entries.purgeExpired(), 1);
      await rules().update(
        id,
        RecurringRule.draft(
          kind: EntryType.expense,
          name: 'Rent',
          accountId: wallet,
          amount: egp(5000),
          categoryId: bills,
          recurrence: const Recurrence(RecurrenceUnit.months),
          start: d(2026, 12, 10),
        ),
        d(2026, 12, 12),
      );
      expect(await pending(), isEmpty);
    });

    test('a moved one, whose id names its old day', () async {
      final id = await monthly(d(2026, 12, 1));
      await rules().generateDue(d(2026, 12, 12));
      RecurringRule on(int day) => RecurringRule.draft(
        kind: EntryType.expense,
        name: 'Rent',
        accountId: wallet,
        amount: egp(5000),
        categoryId: bills,
        recurrence: const Recurrence(RecurrenceUnit.months),
        start: d(2026, 12, day),
      );
      await rules().update(id, on(5), d(2026, 12, 12));
      final entries = c.read(entriesRepositoryProvider);
      await entries.discard((await pending()).single.id);
      clock.now = DateTime.utc(2027, 1, 20);
      expect(await entries.purgeExpired(), 1);
      expect(await rules().generateDue(d(2026, 12, 12)), 0);
      await rules().update(id, on(8), d(2026, 12, 12));
      expect(await pending(), isEmpty);
    });
  });

  test('a Pending one moved ahead of today waits out of the Inbox until its '
      'day', () async {
    final id = await monthly(d(2026, 12, 1));
    clock.now = DateTime(2026, 12, 19, 10);
    await rules().generateDue(d(2026, 12, 19));
    await rules().update(
      id,
      RecurringRule.draft(
        kind: EntryType.expense,
        name: 'Rent',
        accountId: wallet,
        amount: egp(5000),
        categoryId: bills,
        recurrence: const Recurrence(RecurrenceUnit.months),
        start: d(2026, 12, 28),
      ),
      d(2026, 12, 19),
    );
    expect(await pending(), hasLength(1));
    expect(await inbox(), isEmpty);
    expect(await latest(c, pendingCountProvider.future), 0);
    // The day comes; the app refreshes the Inbox as it comes back.
    clock.now = DateTime(2026, 12, 28, 8);
    c.invalidate(pendingEntriesProvider);
    c.invalidate(pendingCountProvider);
    expect((await inbox()).single.paidDate, d(2026, 12, 28));
    expect(await latest(c, pendingCountProvider.future), 1);
  });
}
