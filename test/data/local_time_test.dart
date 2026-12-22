import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/tables.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/local_time.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/recurrence.dart';
import 'package:qirsh/domain/recurring_rule.dart';

import '../helpers.dart';

/// Every new Entry knows when and where it happened (ADR 0012).
void main() {
  const cairo = 'Africa/Cairo', hanoi = 'Asia/Ho_Chi_Minh';
  late ProviderContainer c;
  late FakeClock clock;
  late FakeLocationSource location;
  final today = CalendarDay(2026, 12, 12);
  final wallet = AccountsRepository.cashWalletId('EGP');

  setUp(() async {
    clock = FakeClock()..now = DateTime.utc(2026, 12, 12, 9);
    location = FakeLocationSource();
    c = makeContainer(clock: clock, location: location);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
  });

  Future<String> spend({CalendarDay? on, LocalTime? at}) => c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: 'Tea',
        accountId: wallet,
        amount: Money(1000, 'EGP'),
        categoryId: stableId('category/food'),
        paidDate: on ?? today,
        localTime: at,
      );

  Future<EntryItem> entry(String id) async => (await c
      .read(entriesRepositoryProvider)
      .watchEntries()
      .first).singleWhere((e) => e.id == id);

  test('a new Entry gets the time now and the phone\'s time zone', () async {
    expect((await entry(await spend())).localTime, LocalTime(11, 0, cairo));
    location.zone = hanoi;
    expect((await entry(await spend())).localTime, LocalTime(16, 0, hanoi));
  });

  test('one for another day has no time nobody told', () async {
    final id = await spend(on: today.plusDays(-1));
    expect((await entry(id)).localTime, isNull);
  });

  test('a phone that can\'t tell its zone still saves', () async {
    location.zone = null;
    expect((await entry(await spend())).localTime, isNull);
  });

  test('a time that was given is kept, and can be edited', () async {
    final id = await spend(
      on: CalendarDay(2026, 12, 14),
      at: LocalTime(2, 14, hanoi),
    );
    expect((await entry(id)).localTime, LocalTime(2, 14, hanoi));
    final repo = c.read(entriesRepositoryProvider);
    await repo.update(id, title: 'Late tea');
    expect((await entry(id)).localTime, LocalTime(2, 14, hanoi));
    await repo.update(
      id,
      paidDate: CalendarDay(2026, 12, 13),
      localTime: LocalTime(21, 14, cairo),
    );
    final edited = await entry(id);
    expect(edited.localTime, LocalTime(21, 14, cairo));
    expect(edited.paidDate, CalendarDay(2026, 12, 13));
  });

  test('a fee has the time of what it was for', () async {
    final usd = await c
        .read(accountsRepositoryProvider)
        .createCashWallet(currency: 'USD');
    await c
        .read(entriesRepositoryProvider)
        .logExchange(
          title: 'ATM',
          fromAccountId: wallet,
          toAccountId: usd,
          sent: Money(5000, 'EGP'),
          received: Money(100, 'USD'),
          paidDate: CalendarDay(2026, 12, 14),
          localTime: LocalTime(2, 14, hanoi),
          fee: Money(500, 'EGP'),
        );
    final all = await c.read(entriesRepositoryProvider).watchEntries().first;
    expect(all, hasLength(2));
    for (final e in all) {
      expect(e.localTime, LocalTime(2, 14, hanoi));
    }
  });

  test('a copy gets the time now, not the original\'s', () async {
    final id = await spend(on: today.plusDays(-1), at: LocalTime(2, 0, hanoi));
    final copy = await c.read(entriesRepositoryProvider).duplicate(id);
    expect((await entry(copy)).localTime, LocalTime(11, 0, cairo));
  });

  test('an occurrence made ahead of its payment has no time', () async {
    await c
        .read(recurringRepositoryProvider)
        .add(
          RecurringRule.draft(
            kind: EntryType.expense,
            name: 'Gym',
            accountId: wallet,
            amount: Money(30000, 'EGP'),
            recurrence: Recurrence(RecurrenceUnit.months, 1),
            start: today,
            categoryId: stableId('category/health'),
          ),
        );
    await c.read(recurringRepositoryProvider).generateDue(today);
    final pending = await c
        .read(entriesRepositoryProvider)
        .watchPending()
        .first;
    expect(pending.single.localTime, isNull);
  });
}
