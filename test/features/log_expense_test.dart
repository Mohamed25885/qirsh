import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/rate_source.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';

void main() {
  late FakeClock clock;
  late ProviderContainer c;
  late String walletId;
  late String foodId;

  setUp(() async {
    clock = FakeClock();
    c = makeContainer(clock: clock);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    walletId = (await latest(c, balancesProvider.future)).single.account.id;
    foodId = (await latest(c, categoriesProvider.future)).first.id;
  });

  Future<String> logExpense(int minorUnits) => c
      .read(entriesRepositoryProvider)
      .logExpense(
        title: 'Test',
        accountId: walletId,
        amount: Money(minorUnits, 'EGP'),
        categoryId: foodId,
        paidDate: CalendarDay(2026, 12, 12),
      );

  Future<Money> walletBalance() async =>
      (await latest(c, balancesProvider.future)).single.balance;

  test('logging Expenses lowers the Cash Wallet balance', () async {
    await logExpense(1250);
    expect(await walletBalance(), Money(-1250, 'EGP'));

    await logExpense(300);
    expect(await walletBalance(), Money(-1550, 'EGP'));
  });

  test(
    'an Expense in another currency than its Cash Wallet needs a rate',
    () async {
      await expectLater(
        c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Test',
              accountId: walletId,
              amount: Money(500, 'USD'),
              categoryId: foodId,
              paidDate: CalendarDay(2026, 12, 12),
            ),
        throwsA(isA<RateUnavailableException>()),
      );
      expect(await walletBalance(), Money(0, 'EGP'));
    },
  );

  // The checks below read the stored rows: what the acceptance criteria ask
  // for is about storage itself (ADR 0003).
  final uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  test('every record has a UUID and an HLC stamp from the clock', () async {
    clock.now = DateTime.utc(2026, 12, 12, 10, 30);
    await logExpense(1250);

    final db = c.read(databaseProvider);
    final rows = <({String id, String hlc})>[
      for (final r in await db.select(db.appSettings).get())
        (id: r.id, hlc: r.hlc),
      for (final r in await db.select(db.accounts).get())
        (id: r.id, hlc: r.hlc),
      for (final r in await db.select(db.categories).get())
        (id: r.id, hlc: r.hlc),
      for (final r in await db.select(db.entries).get()) (id: r.id, hlc: r.hlc),
    ];
    for (final r in rows) {
      expect(r.id, matches(uuid));
      expect(r.hlc, matches(RegExp(r'^\d{4}-.*Z-[0-9a-f]{4}-.+$')));
    }
    final entry = (await db.select(db.entries).get()).single;
    expect(entry.hlc, startsWith('2026-12-12T10:30:00.000Z-'));
    expect(entry.hlc, endsWith('-test-node'));
    expect((await db.select(db.legs).get()).single.id, matches(uuid));
  });

  test(
    'deleting an Expense restores the balance and leaves a delete marker',
    () async {
      final id = await logExpense(1250);
      clock.now = DateTime.utc(2026, 12, 13, 8);

      await c.read(entriesRepositoryProvider).delete(id);

      expect(await walletBalance(), Money(0, 'EGP'));
      final db = c.read(databaseProvider);
      final Entry row = await (db.select(
        db.entries,
      )..where((e) => e.id.equals(id))).getSingle();
      expect(row.deleted, isTrue);
      expect(row.hlc, startsWith('2026-12-13T08:00:00.000Z-'));
    },
  );
}
