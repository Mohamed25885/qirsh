import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/core/bank_notifications.dart';
import 'package:qirsh/core/shortcut_messages.dart';
import 'package:qirsh/core/sms.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/entry.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/inbox/bank_messages.dart';
import 'package:qirsh/features/inbox/inbox_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

final now = DateTime(2026, 12, 23, 18);

/// What an iPhone's Shortcuts left, made up.
class FakeShortcutMessages implements ShortcutMessages {
  final kept = <ShortcutMessage>[];

  @override
  Future<List<ShortcutMessage>> waiting() async => [...kept];
  @override
  Future<void> remove(String id) async => kept.removeWhere((m) => m.id == id);
}

void main() {
  late FakeShortcutMessages shortcuts;
  late ProviderContainer c;
  late FakeSms sms;
  late FakeNotifications phone;
  late String card;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    sms = FakeSms();
    phone = FakeNotifications()..granted = true;
    shortcuts = FakeShortcutMessages();
    c = makeContainer(
      clock: FakeClock()..now = now,
      sms: sms,
      notifications: phone,
      overrides: [shortcutMessagesProvider.overrideWithValue(shortcuts)],
    );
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
    await c.read(bankMessagesProvider).turnOn();
  });

  void arrive(String text, {String sender = 'BANK', int minute = 1}) =>
      sms.messages.add(
        Sms(sender: sender, text: text, at: DateTime(2026, 12, 23, 18, minute)),
      );
  Future<void> read() => c.read(bankMessagesProvider).readNew((key) => key);
  Future<List<EntryItem>> pending() =>
      latest(c, pendingEntriesProvider.future);
  Future<List<ReviewItem>> reviews() => latest(c, reviewItemsProvider.future);

  test("an iPhone's messages are read when Qirsh opens, then deleted", () async {
    for (final (i, text) in [
      'Card **2222 was charged EGP 250.75 at Zahra Market',
      // The automation ran twice.
      'Card **2222 was charged EGP 250.75 at Zahra Market',
      'Your payment of EGP 500 at Green Shop failed',
      'Get EGP 100 off at Green Shop',
      'Your code is 123456. Do not share it.',
      // Too long to trust, but not lost.
      'Your card was charged EGP 640.00 at Green Shop. ${'More. ' * 100}',
    ].indexed) {
      shortcuts.kept.add((
        id: '$i',
        text: text,
        at: DateTime(2026, 12, 23, 18, 1, i),
      ));
    }
    await read();
    final entry = (await pending()).single;
    expect((entry.title, entry.localTime?.clock), ('Zahra Market', '18:01'));
    expect(await reviews(), hasLength(1));
    expect(shortcuts.kept, isEmpty);
  });

  test('a clear message becomes a Pending Entry with its time', () async {
    arrive('Card **2222 was charged EGP 250.75 at Zahra Market');
    await read();
    final entry = (await pending()).single;
    expect(
      (entry.title, entry.amount, entry.legs.single.accountId, entry.paidDate),
      ('Zahra Market', Money(25075, 'EGP'), card, CalendarDay(2026, 12, 23)),
    );
    expect(entry.localTime?.clock, '18:01');
    expect(await latest(c, entryItemsProvider.future), isEmpty);
  });

  test('a withdrawal is a Transfer to the Cash Wallet, a refund a Refund',
      () async {
    arrive('ATM withdrawal of EGP 500 with card 2222');
    arrive('Refund of EGP 80 from Shop to card 2222', minute: 2);
    await read();
    final items = await pending();
    expect({for (final e in items) e.type}, {
      EntryType.transfer,
      EntryType.refund,
    });
    final moved = items.firstWhere((e) => e.type == EntryType.transfer);
    expect(moved.legs, hasLength(2));
  });

  test('an unclear message becomes a Review Item; codes leave nothing',
      () async {
    arrive('EGP 90 was charged to card 9999 at Shop');
    arrive('482913 is your verification code', minute: 2);
    arrive('Card 2222 purchase of EGP 700 was declined', minute: 3);
    await read();
    expect(await pending(), isEmpty);
    final item = (await reviews()).single;
    expect(
      (item.reason, item.kind, item.amount, item.currency, item.accountId),
      (ReviewReason.account, MessageKind.expense, 9000, 'EGP', null),
    );
    expect((item.day, item.localTime), ('2026-12-23', '18:01'));
  });

  test('a foreign amount with no rate to hand asks, it is not lost', () async {
    arrive('Card 2222 was charged USD 20 at Shop');
    await read();
    expect((await reviews()).single.reason, ReviewReason.currency);
  });

  test('no message text is left in the database', () async {
    arrive('Card **2222 was charged EGP 250 at Zahra Market. Secretword one');
    arrive('Secretword EGP 90 was credited to card 2222', minute: 2);
    arrive('Secretword code 482913', minute: 3);
    await read();
    final db = c.read(databaseProvider);
    for (final t in db.allTables) {
      final rows = await db
          .customSelect('SELECT * FROM ${t.actualTableName}')
          .get();
      for (final r in rows) {
        expect(
          r.data.values.join(' ').toLowerCase(),
          isNot(contains('secretword')),
          reason: t.actualTableName,
        );
      }
    }
    final phone = await SharedPreferences.getInstance();
    for (final k in phone.getKeys()) {
      expect('${phone.get(k)}'.toLowerCase(), isNot(contains('secretword')));
    }
  });

  test('each message is read once, and only from when it was turned on',
      () async {
    sms.messages.add(
      Sms(
        sender: 'BANK',
        text: 'Card 2222 was charged EGP 1 at Old',
        at: DateTime(2026, 12, 23, 17, 59),
      ),
    );
    arrive('Card 2222 was charged EGP 2 at New');
    await Future.wait([read(), read()]);
    await read();
    expect([for (final e in await pending()) e.title], ['New']);
  });

  test('the same text from the same sender within 2 minutes is one', () async {
    const text = 'Card 2222 was charged EGP 2 at Shop';
    arrive(text, minute: 1);
    await read();
    arrive(text, minute: 2); // the same, sent again
    await read();
    arrive(text, minute: 9); // another purchase
    arrive(text, minute: 9, sender: 'OTHER');
    await read();
    expect(await pending(), hasLength(3));
  });

  test('a cut-off copy is dropped for the whole one, whichever came first',
      () async {
    const whole = 'Card 2222 was charged EGP 2 at Zahra Market';
    arrive('Card 2222 was charged EGP 2 at Zah…', minute: 1);
    arrive(whole, minute: 2);
    arrive('Card 2222 was charged EGP 2 at Zah...', minute: 3);
    await read();
    expect([for (final e in await pending()) e.title], ['Zahra Market']);
  });

  test('only a message that was read stands for its copies', () async {
    const text = 'Card 2222 was charged EGP 2 at Zahra Market';
    // Within 2 minutes of the one before, but not of the one that was read.
    sms.messages.addAll([
      for (final second in [60, 150, 240])
        Sms(
          sender: 'BANK',
          text: text,
          at: DateTime(2026, 12, 23, 18).add(Duration(seconds: second)),
        ),
    ]);
    await read();
    expect(await pending(), hasLength(2));
  });

  test('only Watched Senders are read when any are picked', () async {
    await c.read(watchedSendersProvider.notifier).set({'BANK'});
    arrive('Card 2222 was charged EGP 2 at Friend', sender: '+20100');
    arrive('Card 2222 was charged EGP 3 at Bank', minute: 2);
    await read();
    expect([for (final e in await pending()) e.title], ['Bank']);
  });

  test('off, or without the permission, nothing is read', () async {
    arrive('Card 2222 was charged EGP 2 at Shop');
    sms.granted = false;
    await read();
    expect(await pending(), isEmpty);
    // Allowed again in Android's settings: what came meanwhile stays unread.
    sms.granted = true;
    await read();
    expect(c.read(bankSmsProvider).value, isFalse);
    expect(await pending(), isEmpty);
  });

  group('notifications', () {
    void notify(String text, {String? app = 'com.nile', int minute = 1}) =>
        phone.kept.add(
          WaitingNotification(
            id: '${phone.kept.length}$minute',
            app: app,
            message: Sms(
              sender: app == null ? 'BANK' : 'Nile Mobile Banking',
              text: text,
              at: DateTime(2026, 12, 23, 18, minute),
            ),
          ),
        );
    BankMessages messages() => c.read(bankMessagesProvider);

    test('are read as an SMS is, and deleted at once', () async {
      await messages().turnOnNotifications();
      notify('Card **2222 was charged EGP 250 at Zahra Market');
      notify('EGP 90 was charged to card 9999 at Shop', minute: 2);
      notify('482913 is your verification code', minute: 3);
      await read();
      expect([for (final e in await pending()) e.title], ['Zahra Market']);
      expect((await reviews()).single.reason, ReviewReason.account);
      expect(phone.kept, isEmpty);
    });

    test("an app's name finds the Account whose name it holds", () async {
      final bank = await c
          .read(accountsRepositoryProvider)
          .createBankAccount(name: 'Nile', currency: 'EGP');
      await messages().turnOnNotifications();
      notify('EGP 90 spent at Noon');
      await read();
      expect((await pending()).single.legs.single.accountId, bank);
    });

    test('off, none is read, and those waiting are forgotten', () async {
      notify('Card 2222 was charged EGP 2 at Shop');
      await read();
      expect(await pending(), isEmpty);
      await messages().turnOnNotifications();
      await messages().turnOffNotifications();
      expect((phone.on, phone.kept.length), (false, 0));
    });

    test('taken back in Android, it turns off', () async {
      await messages().turnOnNotifications();
      phone.granted = false;
      notify('Card 2222 was charged EGP 2 at Shop');
      await read();
      expect(await pending(), isEmpty);
      expect((phone.on, phone.kept.length), (false, 0));
      expect(c.read(bankNotificationsOnProvider).value, isFalse);
    });

    test('picking an app says nothing about SMS', () async {
      await messages().turnOnNotifications();
      await messages().setWatched({watchedApp('com.nile')});
      arrive('Card 2222 was charged EGP 4 at Sms');
      await read();
      expect([for (final e in await pending()) e.title], ['Sms']);
    });

    test('the Messages app is ignored when SMS can be read', () async {
      await messages().turnOnNotifications();
      notify('Card 2222 was charged EGP 2 at Shop', app: null);
      await read();
      expect(await pending(), isEmpty);
      expect(phone.kept, isEmpty);
      sms.granted = false;
      notify('Card 2222 was charged EGP 2 at Shop', app: null);
      await read();
      expect(await pending(), hasLength(1));
    });

    test('an SMS that waits as a notification survives turning SMS on',
        () async {
      await messages().turnOnNotifications();
      sms.granted = false;
      await read(); // SMS turns off
      const text = 'Card 2222 was charged EGP 2 at Shop';
      notify(text, app: null);
      arrive(text);
      sms.granted = true;
      await messages().turnOn();
      await read();
      expect([for (final e in await pending()) e.title], ['Shop']);
      expect(phone.kept, isEmpty);
    });

    test('an app that two Accounts could mean is asked about', () async {
      final accounts = c.read(accountsRepositoryProvider);
      await accounts.createBankAccount(name: 'Nile', currency: 'EGP');
      await accounts.createBankAccount(name: 'Nile Credit', currency: 'EGP');
      await messages().turnOnNotifications();
      notify('EGP 90 spent at Noon');
      await read();
      expect((await reviews()).single.reason, ReviewReason.account);
    });

    test('left on in the phone, it is turned off again', () async {
      phone.on = true;
      await read();
      expect(phone.on, isFalse);
    });

    test('without access, Android is opened to allow it', () async {
      phone.granted = false;
      expect(await messages().turnOnNotifications(), isTrue);
      expect(phone.opened, isTrue);
    });

    test('only the picked apps and senders are kept and read', () async {
      await messages().turnOnNotifications();
      expect((phone.on, phone.watched), (true, null));
      await messages().setWatched({'OTHER', watchedApp('com.nile')});
      expect(phone.watched, {'com.nile'});
      notify('Card 2222 was charged EGP 2 at Picked');
      notify('Card 2222 was charged EGP 3 at Not', app: 'com.other', minute: 2);
      arrive('Card 2222 was charged EGP 4 at Sms', minute: 3);
      arrive('Card 2222 was charged EGP 5 at Sms two', sender: 'OTHER', minute: 4);
      await read();
      expect(
        {for (final e in await pending()) e.title},
        {'Picked', 'Sms two'},
      );
      expect(phone.kept, isEmpty);
    });
  });

  test('pasted and shared bank text goes through the same reader', () async {
    final importer = c.read(textImporterProvider);
    expect(
      await importer.importText('EGP 90 was credited to card 2222', (k) => k),
      ImportResult.review,
    );
    expect(
      await importer.importText('Your OTP is 482913 for EGP 90', (k) => k),
      ImportResult.unreadable,
    );
    expect((await reviews()).single.reason, ReviewReason.kind);
  });

  test('a reversal finds the payment it cancels', () async {
    final repo = c.read(entriesRepositoryProvider);
    final category = (await latest(c, categoriesProvider.future)).first.id;
    Future<String> spend(int amount, int day) => repo.logExpense(
      title: 'E$amount/$day',
      accountId: card,
      amount: Money(amount, 'EGP'),
      categoryId: category,
      paidDate: CalendarDay(2026, 12, day),
    );
    await spend(25000, 10);
    final last = await spend(25000, 20);
    await spend(9000, 21);
    final entries = await latest(c, entryItemsProvider.future);
    EntryItem? find(int amount, [String? account]) => paymentLike(
      entries,
      Money(amount, 'EGP'),
      accountId: account,
      by: CalendarDay(2026, 12, 23),
    );
    expect(find(25000, card)?.id, last);
    expect(find(25000)?.id, last);
    expect(find(25000, 'other'), isNull);
    expect(find(100), isNull);
    final cash = await repo.logTransfer(
      title: 'ATM',
      fromAccountId: card,
      toAccountId: null,
      amount: Money(7000, 'EGP'),
      paidDate: CalendarDay(2026, 12, 22),
    );
    expect(
      paymentLike(
        await latest(c, entryItemsProvider.future),
        Money(7000, 'EGP'),
        by: CalendarDay(2026, 12, 23),
      )?.id,
      cash,
    );
  });
}
