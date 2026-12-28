import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/bill_split.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/receipt_rules.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

/// Every shop and message here is invented.
void main() {
  const answer = LineAnswer(shape: '<>>', total: 0, quantity: 2);

  test('a layout is learned after three matching answers in a row', () async {
    final repo = makeContainer().read(savedAnswersRepositoryProvider);
    Future<int> matches() async =>
        (await repo.layoutsOf('Nile Grill')).single.matches;
    await repo.rememberLayout('Nile Grill', answer);
    expect(await matches(), 1);
    await repo.rememberLayout(' nile grill ', answer);
    await repo.rememberLayout('Nile Grill', answer);
    expect(await matches(), 3);
    // One correction starts it again.
    await repo.doubtLayout((await repo.layoutsOf('Nile Grill')).single.id);
    expect(await matches(), 0);
    await repo.rememberLayout('Nile Grill', answer);
    const other = LineAnswer(shape: '<>>', total: 0, quantity: 1);
    await repo.rememberLayout('Nile Grill', other);
    final saved = (await repo.layoutsOf('Nile Grill')).single;
    expect((saved.quantity, saved.matches), (1, 1));
  });

  test('a learned layout settles only what the maths could not', () async {
    final repo = makeContainer().read(savedAnswersRepositoryProvider);
    final bill = formSplit(
      BillSplit.start(
        currency: 'EGP',
        day: CalendarDay(2026, 12, 28),
      ).copyWith(description: '40 Kofta 12 2\n2 Tea 5.00 10.00'),
      0,
      name: 'Bill',
      rest: 'Rest',
    );
    for (var i = 0; i < 2; i++) {
      await repo.rememberLayout('Nile Grill', answer);
    }
    expect((await repo.settled(bill, 'Nile Grill', '')).unclear, hasLength(1));
    await repo.rememberLayout('Nile Grill', answer);
    expect((await repo.settled(bill, 'Delta Cafe', '')).unclear, hasLength(1));
    final filled = await repo.settled(bill, 'Nile Grill', '');
    expect(filled.unclear, isEmpty);
    expect(
      [for (final d in filled.dishes) (d.name, d.quantity, d.price)],
      [('Kofta', 2, 4000), ('Tea', 2, 1000)],
    );
    // Marked, so correcting it is noticed, also in an unfinished split.
    final again = BillSplit.fromJson(filled.toJson());
    expect(again.dishes.first.layout, isNotNull);
    expect(again.dishes.last.layout, isNull);
  });

  test('a learned layout that fits no line is not used', () async {
    final repo = makeContainer().read(savedAnswersRepositoryProvider);
    for (var i = 0; i < 3; i++) {
      await repo.rememberLayout(
        'Nile Grill',
        const LineAnswer(shape: '<>>', total: 2, quantity: 1),
      );
    }
    final bill = formSplit(
      BillSplit.start(
        currency: 'EGP',
        day: CalendarDay(2026, 12, 28),
      ).copyWith(description: '40 Kofta 12.50 2'),
      0,
      name: 'Bill',
      rest: 'Rest',
    );
    expect(bill.unclear, hasLength(1));
    expect((await repo.settled(bill, 'Nile Grill', '')).unclear, hasLength(1));
  });

  test('a phone number in the name is not kept', () async {
    final repo = makeContainer().read(savedAnswersRepositoryProvider);
    await repo.rememberLayout('Nile Grill 010 0123 4567', answer);
    expect((await repo.watchLayouts().first).single.shop, 'Nile Grill');
    await repo.rememberLayout('Cafe 25', answer);
    expect(await repo.layoutsOf('Cafe 25'), hasLength(1));
  });

  test('another shop, or a shop with no name, has none', () async {
    final repo = makeContainer().read(savedAnswersRepositoryProvider);
    await repo.rememberLayout('Nile Grill', answer);
    await repo.rememberLayout('  ', answer);
    expect(await repo.layoutsOf('Delta Cafe'), isEmpty);
    expect(await repo.layoutsOf(''), isEmpty);
    expect(await repo.watchLayouts().first, hasLength(1));
  });

  test(
    'forgetting leaves no name behind, and it can be taught again',
    () async {
      final c = makeContainer();
      final repo = c.read(savedAnswersRepositoryProvider);
      await repo.rememberLayout('Nile Grill', answer);
      await repo.rememberLayout('Delta Cafe', answer);
      final first = (await repo.layoutsOf('Nile Grill')).single;
      await repo.forget(first.id);
      expect(await repo.layoutsOf('Nile Grill'), isEmpty);
      expect(await repo.watchLayouts().first, hasLength(1));
      await repo.rememberWording('w', MessageKind.income);
      await repo.forgetAll();
      expect(await repo.watchLayouts().first, isEmpty);
      expect(await repo.watchWordings().first, isEmpty);
      expect(
        await everythingIn(c.read(databaseProvider)),
        isNot(contains('Nile')),
      );
      await repo.rememberLayout('Nile Grill', answer);
      expect((await repo.layoutsOf('Nile Grill')).single.matches, 1);
    },
  );

  group('a bank wording', () {
    late ProviderContainer c;
    late String card;
    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      c = makeContainer();
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      card = await c
          .read(accountsRepositoryProvider)
          .createCreditCard(
            name: 'Visa',
            terms: CreditCardTerms(
              limit: Money(1000000, 'EGP'),
              statementDay: 1,
              dueDay: 20,
              last4: '2222',
            ),
          );
    });
    Future<ImportResult> arrive(int amount, {String sender = 'BANK'}) => c
        .read(textImporterProvider)
        .importMessage(
          'A hold of EGP $amount on card 2222 is pending at Zamzam$amount',
          (key) => key,
          sender: sender,
        );
    Future<String> wording() async =>
        (await latest(c, reviewItemsProvider.future)).last.wording!;
    Future<void> teach(MessageKind? kind, int times) async {
      for (var i = 0; i < times; i++) {
        await arrive(100 + i);
        final item =
            (await c.read(reviewItemsRepositoryProvider).watch().first).first;
        await c
            .read(savedAnswersRepositoryProvider)
            .rememberWording(item.wording!, kind, accountId: card);
        await c.read(reviewItemsRepositoryProvider).remove(item.id);
      }
    }

    test(
      'stops being asked about at the third answer, still Pending',
      () async {
        await teach(MessageKind.expense, 2);
        expect(await arrive(300), ImportResult.review);
        await c
            .read(savedAnswersRepositoryProvider)
            .rememberWording(await wording(), MessageKind.expense);
        expect(await arrive(400), ImportResult.added);
        final made = (await latest(c, pendingEntriesProvider.future)).single;
        expect(
          (made.type, made.paid),
          (EntryType.expense, Money(40000, 'EGP')),
        );
        expect(await latest(c, entryItemsProvider.future), isEmpty);
      },
    );

    test('of another sender is another wording', () async {
      await teach(MessageKind.expense, 3);
      expect(await arrive(400, sender: 'OTHER'), ImportResult.review);
    });

    test('is asked about again once what it made was thrown away', () async {
      await teach(MessageKind.expense, 3);
      expect(await arrive(400), ImportResult.added);
      final made = (await latest(c, pendingEntriesProvider.future)).single;
      await c.read(entriesRepositoryProvider).delete(made.id);
      expect(await arrive(500), ImportResult.review);
    });

    test('is asked about again once the money went the other way', () async {
      await teach(MessageKind.transferIn, 3);
      expect(await arrive(400), ImportResult.added);
      final made = (await latest(c, pendingEntriesProvider.future)).single;
      final db = c.read(databaseProvider);
      final leg = await (db.select(
        db.legs,
      )..where((l) => l.entryId.equals(made.id))).getSingle();
      expect(leg.amount, 40000);
      await (db.update(db.legs)..where((l) => l.id.equals(leg.id))).write(
        const LegsCompanion(amount: Value(-40000)),
      );
      expect(await arrive(500), ImportResult.review);
    });

    test('of a card paid off is always asked about: from where?', () async {
      await teach(MessageKind.cardPayment, 3);
      expect(await arrive(400), ImportResult.review);
    });

    test('stays learned while what it made is kept', () async {
      await teach(MessageKind.expense, 3);
      expect(await arrive(400), ImportResult.added);
      final made = (await latest(c, pendingEntriesProvider.future)).single;
      await c.read(entriesRepositoryProvider).confirm(made.id);
      expect(await arrive(500), ImportResult.added);
    });

    test('learned as no transaction is still shown', () async {
      await teach(null, 4);
      expect(await arrive(400), ImportResult.review);
    });

    test('keeps no text, name, number or sender', () async {
      await teach(MessageKind.expense, 2);
      final all = await everythingIn(c.read(databaseProvider));
      for (final said in ['hold', 'pending at', 'Zamzam', 'BANK']) {
        expect(all, isNot(contains(said)), reason: said);
      }
    });
  });
}

/// Every value of every table, as one text.
Future<String> everythingIn(AppDatabase db) async => [
  for (final t in db.allTables)
    for (final row
        in await db
            .customSelect(
              'SELECT * FROM "${t.actualTableName}"',
              variables: const <Variable>[],
            )
            .get())
      row.data.toString(),
].join('\n');
