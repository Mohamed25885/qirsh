import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/widgets.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/domain/rate.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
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
}
