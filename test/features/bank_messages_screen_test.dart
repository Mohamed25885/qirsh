import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/sms.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/bank_messages.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:qirsh/features/inbox/inbox_screen.dart';
import 'package:qirsh/features/settings/bank_messages_screen.dart';
import 'package:qirsh/features/settings/iphone_bank_setup_screen.dart';
import 'package:qirsh/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<void> see(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .last,
  );
  // Clear of a pinned button.
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pump();
}

void main() {
  late ProviderContainer c;
  late FakeSms sms;
  late FakeNotifications phone;
  late String card;

  Future<void> start(
    WidgetTester tester,
    Widget screen, {
    bool arabic = false,
    double textScale = 1,
    List<String> messages = const [],
    Future<void> Function()? seed,
  }) async {
    SharedPreferences.setMockInitialValues({});
    sms = FakeSms();
    phone = FakeNotifications()
      ..installed = [
        (package: 'com.nile', name: 'Nile Bank', banking: true),
        (package: 'com.game', name: 'Game', banking: false),
      ];
    c = makeContainer(sms: sms, notifications: phone);
    final came = c.read(clockProvider)();
    await tester.runAsync(() async {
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
      await seed?.call();
      for (final m in messages) {
        await c.read(textImporterProvider).importMessage(m, (k) => k, at: came);
      }
    });
    await pumpQirsh(
      tester,
      c,
      textScale: textScale,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    await settle(tester);
  }

  Future<List<EntryItem>> entries(WidgetTester tester) async =>
      (await tester.runAsync(() => latest(c, entryItemsProvider.future)))!;
  Future<int> reviews(WidgetTester tester) async =>
      (await tester.runAsync(() => latest(c, reviewItemsProvider.future)))!
          .length;

  for (final arabic in [false, true]) {
    testWidgets('the review cards fit at 1.3 (${arabic ? 'RTL' : 'LTR'})', (
      tester,
    ) async {
      await start(
        tester,
        const InboxScreen(),
        arabic: arabic,
        textScale: 1.3,
        messages: [
          'EGP 1,234,567.89 was charged to card 9999 at Shop',
          'Payment of EGP 700 failed but the amount was debited from card 2222',
          'Purchase of EGP 70 with card 2222 was reversed',
          'Card 2222 was charged USD 20 at Shop',
        ],
      );
      expect(tester.takeException(), isNull);
      expect(find.text(arabic ? 'للمراجعة' : 'TO CHECK'), findsOneWidget);
    });

    testWidgets('a banking app is picked (${arabic ? 'RTL' : 'LTR'})', (
      tester,
    ) async {
      await start(
        tester,
        const BankMessagesScreen(),
        arabic: arabic,
        textScale: 1.3,
      );
      final onOff = find.byKey(const Key('bankNotifications'));
      bool isOn() => tester
          .widget<Switch>(
            find.descendant(of: onOff, matching: find.byType(Switch)),
          )
          .value;
      await see(tester, onOff);
      await tester.tap(onOff);
      await settle(tester);
      expect((phone.opened, isOn()), (true, false));
      // The user allows it, and comes back.
      phone.granted = true;
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await settle(tester);
      expect(isOn(), isTrue);
      await see(tester, find.byKey(const Key('watchedSenders')));
      await tester.tap(find.byKey(const Key('watchedSenders')));
      await settle(tester);
      expect(find.text('Game'), findsNothing);
      await tester.enterText(find.byKey(const Key('senderSearch')), 'ga');
      await settle(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -80));
      await tester.pump();
      expect(find.byKey(const Key('sender:app:com.game')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('senderSearch')), '');
      await settle(tester);
      await see(tester, find.byKey(const Key('sender:app:com.nile')));
      await tester.tap(find.byKey(const Key('sender:app:com.nile')));
      await tester.tap(find.byKey(const Key('sendersDone')));
      await settle(tester);
      expect(phone.watched, {'com.nile'});
      expect(find.textContaining('Nile Bank'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'Bank Messages and its senders fit (${arabic ? 'RTL' : 'LTR'})',
      (tester) async {
        await start(
          tester,
          const BankMessagesScreen(),
          arabic: arabic,
          textScale: 1.3,
        );
        sms.messages.addAll([
          for (final s in ['CIB', 'CIB', 'NBE'])
            Sms(sender: s, text: 'x', at: c.read(clockProvider)()),
        ]);
        await tester.tap(find.byKey(const Key('bankSms')));
        await settle(tester);
        await see(tester, find.byKey(const Key('watchedSenders')));
        await tester.tap(find.byKey(const Key('watchedSenders')));
        await settle(tester);
        expect(tester.takeException(), isNull);
        await see(tester, find.byKey(const Key('sender:NBE')));
        await tester.tap(find.byKey(const Key('sender:NBE')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('sendersDone')));
        await settle(tester);
        expect(c.read(watchedSendersProvider).value, {'NBE'});
        expect(find.textContaining('NBE'), findsOneWidget);
      },
    );
  }

  testWidgets('a sender whose SMS comes while the list is open joins it', (
    tester,
  ) async {
    await start(tester, const WatchedSendersScreen());
    expect(find.byKey(const Key('sender:CIB')), findsNothing);
    sms.messages.add(
      Sms(sender: 'CIB', text: 'Hello', at: c.read(clockProvider)()),
    );
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.byKey(const Key('sender:CIB')), findsOneWidget);
  });

  testWidgets('refusing the permission leaves the switch off and says why', (
    tester,
  ) async {
    await start(tester, const BankMessagesScreen());
    sms.granted = false;
    await tester.tap(find.byKey(const Key('bankSms')));
    await settle(tester);
    expect(find.textContaining("Android's settings"), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
  });

  testWidgets('Add Entry opens the form filled in, and saving settles it', (
    tester,
  ) async {
    await start(
      tester,
      const InboxScreen(),
      messages: ['Purchase of EGP 90 at Shop with card 2222 is pending'],
    );
    expect(find.text('Possible payment'), findsOneWidget);
    await tester.tap(find.byKey(const Key('addFromReview')));
    await settle(tester);
    expect(find.text('90.00'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('title')), 'Shop');
    await tester.tap(find.text('Save'));
    await settle(tester);
    final entry = (await entries(tester)).single;
    expect(
      (entry.amount, entry.legs.single.accountId),
      (Money(9000, 'EGP'), card),
    );
    expect(await reviews(tester), 0);
  });

  for (final arabic in [false, true]) {
    testWidgets(
      'a line typed outside Qirsh opens filled in (${arabic ? 'RTL' : 'LTR'})',
      (tester) async {
        await start(
          tester,
          const InboxScreen(),
          arabic: arabic,
          textScale: 1.3,
          seed: () async {
            for (final (id, line) in [('one', '20'), ('two', 'biscuits')]) {
              await c
                  .read(textImporterProvider)
                  .importTyped(
                    line,
                    (key) => key,
                    id: id,
                    at: DateTime(2026, 12, 12, 19, 30),
                  );
            }
          },
        );
        expect(
          find.text(arabic ? 'إدخال سريع لم يكتمل' : 'Unfinished quick entry'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('modelSuggestion')), findsNothing);
        await see(tester, find.text('biscuits'));
        await tester.tap(find.text('biscuits'));
        await settle(tester);
        await tester.enterText(find.byKey(const Key('amount')), '20');
        await tester.tap(find.text(arabic ? 'حفظ' : 'Save'));
        await settle(tester);
        await settle(tester);
        final entry = (await entries(tester)).single;
        final cash = await tester.runAsync(
          () => c.read(accountsRepositoryProvider).cashFor('EGP'),
        );
        expect(
          (entry.title, entry.amount, entry.paidDate),
          ('biscuits', Money(2000, 'EGP'), CalendarDay(2026, 12, 12)),
        );
        expect(entry.legs.single.accountId, cash);
        expect(await reviews(tester), 1);
      },
    );
  }

  testWidgets('a card paid off opens as a Card Payment', (tester) async {
    await start(
      tester,
      const InboxScreen(),
      messages: [
        'We received your credit card payment of EGP 300 on card 2222',
      ],
    );
    expect(find.text('Card Payment'), findsOneWidget);
    await tester.tap(find.byKey(const Key('addFromReview')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('title')), 'Visa');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await entries(tester)).single.type, EntryType.cardPayment);
  });

  testWidgets(
    'a withdrawal from an unknown card fills in the right way round',
    (tester) async {
      await start(
        tester,
        const InboxScreen(),
        messages: ['ATM withdrawal of EGP 500 from card 9999'],
      );
      await tester.tap(find.byKey(const Key('addFromReview')));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('title')), 'Cash');
      await tester.tap(find.text('Save'));
      await settle(tester);
      final legs = (await entries(tester)).single.legs;
      expect(
        {for (final l in legs) l.accountId: l.amount.minorUnits},
        {card: -50000, AccountsRepository.cashWalletId('EGP'): 50000},
      );
      expect(await reviews(tester), 0);
    },
  );

  for (final arabic in [false, true]) {
    testWidgets('a Possible Duplicate is flagged (${arabic ? 'RTL' : 'LTR'})', (
      tester,
    ) async {
      await start(
        tester,
        const InboxScreen(),
        arabic: arabic,
        textScale: 1.3,
        messages: [
          for (final shop in ['Noon', 'Noon Cairo', 'Noon Giza'])
            'Card 2222 was charged EGP 640 at $shop',
        ],
      );
      Future<List<EntryItem>> waiting() async => (await tester.runAsync(
        () => latest(c, pendingEntriesProvider.future),
      ))!;
      final drop = find.byKey(const Key('dropDuplicate'));
      final keep = find.byKey(const Key('keepBoth'));
      // Of three alike the first is left alone.
      expect(c.read(duplicatesProvider), hasLength(2));
      await see(tester, drop.first);
      expect(tester.takeException(), isNull);
      await tester.tap(drop.first);
      await settle(tester);
      expect(await waiting(), hasLength(2));
      await see(tester, keep);
      await tester.tap(keep);
      await settle(tester);
      expect(await waiting(), hasLength(2));
      expect(keep, findsNothing);
      // Confirming either one doesn't bring the flag back on the other.
      final confirm = find.byKey(const Key('confirmPending'));
      await see(tester, confirm.first);
      await tester.tap(confirm.first);
      await settle(tester);
      expect(await waiting(), hasLength(1));
      expect(c.read(duplicatesProvider), isEmpty);
      expect(confirm, findsOneWidget);
    });
  }

  testWidgets('a reversal asks about the payment, and cancels it', (
    tester,
  ) async {
    await start(
      tester,
      const InboxScreen(),
      seed: () async {
        final category = (await latest(c, categoriesProvider.future)).first.id;
        await c
            .read(entriesRepositoryProvider)
            .logExpense(
              title: 'Carrefour',
              accountId: card,
              amount: Money(25000, 'EGP'),
              categoryId: category,
              paidDate: CalendarDay(2026, 12, 11),
            );
      },
      messages: ['Purchase of EGP 250 with card 2222 was reversed'],
    );
    expect(find.textContaining('Carrefour'), findsOneWidget);
    await tester.tap(find.byKey(const Key('cancelPayment')));
    await settle(tester);
    expect(await entries(tester), isEmpty);
    expect(await reviews(tester), 0);
  });

  testWidgets('with no payment like it, a reversal can only be dismissed', (
    tester,
  ) async {
    await start(
      tester,
      const InboxScreen(),
      messages: ['Purchase of EGP 250 with card 2222 was reversed'],
    );
    expect(find.byKey(const Key('cancelPayment')), findsNothing);
    await tester.tap(find.byKey(const Key('dismissReview')));
    await settle(tester);
    expect(await reviews(tester), 0);
    expect(find.text('Nothing is waiting'), findsOneWidget);
  });

  const held = 'A hold of EGP 90 on card 2222 is pending at Zamzam';

  testWidgets('an answer is suggested next time, and dismissing is one too', (
    tester,
  ) async {
    await start(tester, const InboxScreen(), messages: [held]);
    expect(find.byKey(const Key('lastTime')), findsNothing);
    await tester.tap(find.byKey(const Key('addFromReview')));
    await settle(tester);
    await tester.tap(find.text('Income'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('title')), 'Zamzam');
    await tester.tap(find.text('Save'));
    await settle(tester);

    Future<void> again() async {
      await tester.runAsync(
        () => c.read(textImporterProvider).importMessage(held, (k) => k),
      );
      await settle(tester);
    }

    await again();
    expect(find.text('Last time: Income.'), findsOneWidget);
    // The form starts with it.
    await tester.tap(find.byKey(const Key('addFromReview')));
    await settle(tester);
    expect(find.text('Add Income'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);

    await tester.tap(find.byKey(const Key('dismissReview')));
    await settle(tester);
    await again();
    expect(find.textContaining('not a transaction'), findsOneWidget);
    expect(await reviews(tester), 1);
  });

  testWidgets('Home says how many to check; opening Qirsh reads the SMS', (
    tester,
  ) async {
    sms = FakeSms();
    c = makeContainer(sms: sms);
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
    });
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});
    await tester.runAsync(c.read(bankMessagesProvider).turnOn);
    sms.messages.add(
      Sms(
        sender: 'CIB',
        text: 'Card 9999 was charged EGP 5 at Shop',
        at: c.read(clockProvider)().add(const Duration(minutes: 1)),
      ),
    );
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await settle(tester);
    expect(find.text('1 to check'), findsOneWidget);
  });

  testWidgets('Settings leads there on Android', (tester) async {
    await start(tester, const SettingsScreen());
    await see(tester, find.byKey(const Key('settingsBankMessages')));
    expect(find.byKey(const Key('settingsBankMessages')), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final arabic in [false, true]) {
    testWidgets('on an iPhone it leads to the steps for Shortcuts '
        '(${arabic ? 'RTL' : 'LTR'})', (tester) async {
      final calls = <String>[];
      var opens = true;
      const channel = MethodChannel('qirsh/phone');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call.method);
        return opens;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await start(tester, const SettingsScreen(), arabic: arabic);
      await see(tester, find.byKey(const Key('settingsBankMessages')));
      await tester.tap(find.byKey(const Key('settingsBankMessages')));
      await settle(tester);
      expect(find.byType(IphoneBankSetupScreen), findsOneWidget);
      calls.clear();
      await tester.tap(find.byKey(const Key('openShortcuts')));
      await settle(tester);
      expect(calls, ['openShortcuts']);
      expect(find.byType(SnackBar), findsNothing);
      opens = false;
      await tester.tap(find.byKey(const Key('openShortcuts')));
      await settle(tester);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }
}
