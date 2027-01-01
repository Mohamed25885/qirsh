import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/domain/installment.dart';
import 'package:qirsh/core/widgets/day_field.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/entries/local_time_row.dart';
import 'package:qirsh/features/inbox/incoming.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/inbox/inbox_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

class FakeIncoming implements IncomingSource {
  final text = StreamController<String>.broadcast();
  final link = StreamController<Uri>.broadcast();
  @override
  Stream<String> get sharedText => text.stream;
  @override
  Stream<Uri> get links => link.stream;
  @override
  Stream<Uint8List?> get openedFiles => const Stream.empty();
  final photo = StreamController<Uint8List?>.broadcast();
  @override
  Stream<Uint8List?> get sharedPhotos => photo.stream;
}

Future<(ProviderContainer, FakeIncoming)> start(
  WidgetTester tester, {
  bool arabic = false,
  double textScale = 1,
  bool onboarded = true,
  Future<void> Function(ProviderContainer c)? seed,
}) async {
  final incoming = FakeIncoming();
  addTearDown(() async {
    await incoming.text.close();
    await incoming.link.close();
    await incoming.photo.close();
  });
  final c = makeContainer(incoming: incoming);
  await tester.runAsync(() async {
    if (onboarded) {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
    }
    await seed?.call(c);
  });
  await pumpQirsh(
    tester,
    c,
    textScale: textScale,
    phoneStorage: {'locale': arabic ? 'ar' : 'en'},
  );
  return (c, incoming);
}

/// Lets the importer's database reads (real I/O) finish.
Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await settle(tester);
}

Future<List<Money>> pendingAmounts(
  WidgetTester tester,
  ProviderContainer c,
) async {
  final items = await tester.runAsync(
    () => latest(c, pendingEntriesProvider.future),
  );
  return [for (final e in items!) e.amount];
}

void main() {
  Future<int> receipts(WidgetTester tester, ProviderContainer c) async {
    final db = c.read(databaseProvider);
    return (await tester.runAsync(() => db.select(db.readingJobs).get()))!
        .length;
  }

  testWidgets('a shared photo waits for the set-up, then is read as a '
      'receipt', (tester) async {
    final (c, incoming) = await start(tester, onboarded: false);
    incoming.photo.add(Uint8List.fromList([1, 2, 3]));
    await drain(tester);
    expect(await receipts(tester, c), 0);
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await drain(tester);
    expect(await receipts(tester, c), 1);
    expect(find.textContaining('Reading your receipt'), findsOneWidget);
  });

  testWidgets('a photo an iPhone hands over as a link is read once, and a '
      'bad one is told', (tester) async {
    final (c, incoming) = await start(tester);
    incoming.link
      ..add(Uri.parse('qirsh://receipt?photo=AQID'))
      ..add(Uri.parse('qirsh://receipt?photo=AQID'));
    await drain(tester);
    expect(await receipts(tester, c), 1);
    expect(find.textContaining('Reading your receipt'), findsOneWidget);
    incoming.link.add(Uri.parse('qirsh://receipt?photo=%zz'));
    await drain(tester);
    expect(await receipts(tester, c), 1);
    expect(find.textContaining("Couldn't get a photo"), findsOneWidget);
  });

  testWidgets('shared text becomes a Pending Entry, never a Confirmed one', (
    tester,
  ) async {
    final (c, incoming) = await start(tester);
    incoming.text.add('Paid 85 EGP at coffee shop');
    await drain(tester);
    expect(await pendingAmounts(tester, c), [Money(8500, 'EGP')]);
    // Not counted anywhere.
    final entries = await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    );
    expect(entries, isEmpty);
    final balances = await tester.runAsync(
      () => latest(c, balancesProvider.future),
    );
    expect(
      balances!
          .firstWhere(
            (b) => b.account.id == AccountsRepository.cashWalletId('EGP'),
          )
          .balance,
      Money(0, 'EGP'),
    );
    // Home says so.
    expect(find.byType(InboxBanner), findsOneWidget);
    expect(find.text('1 Pending'), findsOneWidget);
  });

  testWidgets('text shared before onboarding is done is imported after it', (
    tester,
  ) async {
    final (c, incoming) = await start(tester, onboarded: false);
    incoming.text.add('Paid 85 EGP at coffee shop');
    incoming.link.add(Uri.parse('qirsh://import?text=150%20pho'));
    await drain(tester);
    await tester.runAsync(
      () => c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP'),
    );
    await drain(tester);
    expect(
      await pendingAmounts(tester, c),
      unorderedEquals([Money(8500, 'EGP'), Money(15000, 'EGP')]),
    );
  });

  testWidgets('the same share delivered twice imports once', (tester) async {
    final (c, incoming) = await start(tester);
    incoming.text
      ..add('85 coffee')
      ..add('85 coffee');
    incoming.link
      ..add(Uri.parse('qirsh://import?text=150%20pho'))
      ..add(Uri.parse('qirsh://import?text=150%20pho'));
    await drain(tester);
    expect(
      await pendingAmounts(tester, c),
      unorderedEquals([Money(8500, 'EGP'), Money(15000, 'EGP')]),
    );
  });

  testWidgets('a qirsh://import link becomes a Pending Entry', (tester) async {
    final (c, incoming) = await start(tester);
    incoming.link.add(Uri.parse('qirsh://import?text=150%20pho'));
    await drain(tester);
    expect(await pendingAmounts(tester, c), [Money(15000, 'EGP')]);
  });

  testWidgets('garbage in either way saves nothing and does not crash', (
    tester,
  ) async {
    final (c, incoming) = await start(tester);
    incoming.link
      ..add(Uri.parse('qirsh://import'))
      ..add(Uri.parse('qirsh://import?text=a&text=b'))
      ..add(Uri.parse('qirsh://import?text=%FF%FE'))
      ..add(Uri.parse('qirsh://evil?text=85%20coffee'))
      ..add(Uri.parse('qirsh://import?text=${'9' * 600}'))
      ..add(Uri.parse('qirsh://import?text=12%2034%20coffee'));
    incoming.text
      ..add('')
      ..add('no amount here')
      ..add('1 usd 2 egp 3 eur')
      ..add('a\u0000b 5')
      ..add('x' * 100000);
    await drain(tester);
    expect(await pendingAmounts(tester, c), isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.byType(InboxBanner), findsNothing);
  });

  testWidgets('the Inbox lists Pending Entries; Confirm makes one count', (
    tester,
  ) async {
    final (c, incoming) = await start(tester);
    incoming.text.add('85 coffee');
    await drain(tester);
    await tester.tap(find.byType(InboxBanner));
    await settle(tester);
    expect(find.byType(InboxScreen), findsOneWidget);
    expect(find.text('Coffee'), findsNothing); // titled by Category
    await tester.tap(find.byKey(const Key('confirmPending')));
    await drain(tester);
    expect(await pendingAmounts(tester, c), isEmpty);
    final entries = await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    );
    expect(entries!.single.amount, Money(8500, 'EGP'));
    expect(find.text('Nothing is waiting'), findsOneWidget);
  });

  testWidgets(
    'a Pending foreign Entry with no rate is confirmed with a typed one',
    (tester) async {
      final (c, _) = await start(
        tester,
        seed: (c) async {
          await c
              .read(entriesRepositoryProvider)
              .logPendingExpense(
                title: 'Test',
                accountId: AccountsRepository.cashWalletId('USD'),
                amount: Money(2000, 'USD'),
                categoryId: (await latest(
                  c,
                  categoriesProvider.future,
                )).first.id,
                paidDate: CalendarDay(2026, 12, 12),
              );
        },
      );
      await tester.tap(find.byType(InboxBanner));
      await settle(tester);
      expect(find.byKey(const Key('dayRate')), findsOneWidget);
      // No rate yet: Confirm asks for one and the Entry stays Pending.
      await tester.tap(find.byKey(const Key('confirmPending')));
      await drain(tester);
      expect(find.text('Type a rate to save'), findsOneWidget);
      expect(await pendingAmounts(tester, c), [Money(2000, 'USD')]);
      await tester.tap(find.byKey(const Key('dayRate')));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('rateField')), '50');
      await tester.tap(find.text('OK'));
      await settle(tester);
      await tester.tap(find.byKey(const Key('confirmPending')));
      await drain(tester);
      expect(await pendingAmounts(tester, c), isEmpty);
      final entries = await tester.runAsync(
        () => latest(c, entryItemsProvider.future),
      );
      expect(entries!.single.dayRate?.rate, Rate.tryParse('50'));
    },
  );

  testWidgets('Discard removes a Pending Entry', (tester) async {
    final (c, incoming) = await start(tester);
    incoming.text.add('85 coffee');
    await drain(tester);
    await tester.tap(find.byType(InboxBanner));
    await settle(tester);
    await tester.tap(find.byKey(const Key('discardPending')));
    await drain(tester);
    expect(await pendingAmounts(tester, c), isEmpty);
    final entries = await tester.runAsync(
      () => latest(c, entryItemsProvider.future),
    );
    expect(entries, isEmpty);
  });

  testWidgets('pasting in the Inbox adds a Pending Entry', (tester) async {
    final (c, _) = await start(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, dynamic>{'text': '40 taxi'}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.tap(find.byKey(const Key('openInbox')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('pasteIntoInbox')));
    await drain(tester);
    expect(await pendingAmounts(tester, c), [Money(4000, 'EGP')]);
  });

  testWidgets('the Inbox in Arabic at text scale 1.3 does not overflow', (
    tester,
  ) async {
    final (_, incoming) = await start(
      tester,
      arabic: true,
      textScale: 1.3,
      seed: (c) async {
        await c
            .read(accountsRepositoryProvider)
            .createBankAccount(name: 'البنك الأهلي', currency: 'EGP');
      },
    );
    incoming.text
      ..add('٨٥ قهوة')
      ..add('1200000 rent');
    await drain(tester);
    expect(find.byType(InboxBanner), findsOneWidget);
    await tester.tap(find.byType(InboxBanner));
    await settle(tester);
    expectRtl(tester, InboxScreen);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an Inbox row shows its Category under the Title', (
    tester,
  ) async {
    await start(
      tester,
      seed: (c) async {
        final food = (await latest(c, categoriesProvider.future)).first.id;
        await c
            .read(entriesRepositoryProvider)
            .logPendingExpense(
              title: 'Birthday cake',
              accountId: AccountsRepository.cashWalletId('EGP'),
              amount: Money(8500, 'EGP'),
              categoryId: food,
              paidDate: CalendarDay(2026, 12, 12),
            );
      },
    );
    await tester.tap(find.byType(InboxBanner));
    await settle(tester);
    final row = find.widgetWithText(EntryRow, 'Birthday cake');
    expect(
      find.descendant(of: row, matching: find.text('Food')),
      findsOneWidget,
    );
  });

  /// A plan whose first Installment waits in the Inbox since 5 December.
  Future<void> seedPlan(ProviderContainer c) async {
    final visa = await c
        .read(accountsRepositoryProvider)
        .createCreditCard(
          name: 'Visa',
          terms: CreditCardTerms(
            limit: Money(5000000, 'EGP'),
            statementDay: 5,
            dueDay: 20,
          ),
        );
    await c
        .read(installmentsRepositoryProvider)
        .addPlan(
          name: 'Laptop',
          principal: Money(90000, 'EGP'),
          rateBp: 0,
          method: FinancingMethod.flat,
          months: 3,
          firstDue: CalendarDay(2026, 12, 5),
          accountId: visa,
        );
  }

  testWidgets('a waiting Installment suggests its due date as Paid on, and '
      'can be another day (#132)', (tester) async {
    final (c, incoming) = await start(tester, seed: seedPlan);
    incoming.text.add('85 coffee');
    await drain(tester);
    await tester.tap(find.byType(InboxBanner));
    await settle(tester);
    // Only the plan's charge asks.
    final field = find.byKey(const Key('paidOn'));
    expect(field, findsOneWidget);
    expect(tester.widget<DayField>(field).day, CalendarDay(2026, 12, 5));
    await tester.ensureVisible(field);
    await settle(tester);
    await tester.tap(field);
    await settle(tester);
    await tester.tap(find.text('8').last);
    await tester.tap(find.text('OK'));
    await settle(tester);
    final confirm = find.descendant(
      of: find.ancestor(of: field, matching: find.byType(Card)),
      matching: find.byKey(const Key('confirmPending')),
    );
    await tester.ensureVisible(confirm);
    await settle(tester);
    await tester.tap(confirm);
    await settle(tester);
    final all = await tester.runAsync(
      () => c.read(entriesRepositoryProvider).watchEntries().first,
    );
    expect(all!.single.paidDate, CalendarDay(2026, 12, 8));
  });

  testWidgets('a day picked in the Inbox is dropped when the Entry\'s own day '
      'is edited (#132)', (tester) async {
    final (c, _) = await start(tester, seed: seedPlan);
    await tester.tap(find.byType(InboxBanner));
    await settle(tester);
    final field = find.byKey(const Key('paidOn'));
    tester.widget<DayField>(field).onPicked(CalendarDay(2026, 12, 8));
    await settle(tester);
    expect(tester.widget<DayField>(field).day, CalendarDay(2026, 12, 8));
    await tester.runAsync(() async {
      final repo = c.read(entriesRepositoryProvider);
      final waiting = (await repo.watchPending().first).single;
      await repo.update(waiting.id, paidDate: CalendarDay(2026, 12, 6));
    });
    await drain(tester);
    expect(tester.widget<DayField>(field).day, CalendarDay(2026, 12, 6));
  });

  testWidgets('Paid on fits a small phone in Arabic at 1.3, and the edit '
      'screen keeps to its days (#132)', (tester) async {
    await start(tester, arabic: true, textScale: 1.3, seed: seedPlan);
    await tester.tap(find.byType(InboxBanner));
    await settle(tester);
    expect(find.byKey(const Key('paidOn')), findsOneWidget);
    await tester.tap(find.text('Laptop'));
    await settle(tester);
    final row = find.byKey(const Key('paidDate'));
    await tester.scrollUntilVisible(
      row,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<LocalTimeRow>(
            find.ancestor(of: row, matching: find.byType(LocalTimeRow)),
          )
          .last,
      CalendarDay(2026, 12, 12),
    );
  });
}
