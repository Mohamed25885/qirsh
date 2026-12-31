import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/core/device_preferences.dart';
import 'package:qirsh/core/digits.dart';
import 'package:qirsh/core/number_marks.dart';
import 'package:qirsh/domain/number_marks.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';
import 'package:qirsh/features/reminders/reminders_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the theme follows the system until chosen, and is saved on the phone '
      'only, surviving a restart', () async {
    final c = makeContainer();
    expect(await latest(c, themeModeProvider.future), ThemeMode.system);
    await c.read(themeModeProvider.notifier).set(ThemeMode.dark);
    expect(c.read(themeModeProvider).value, ThemeMode.dark);
    expect(
      (await SharedPreferences.getInstance()).getString('themeMode'),
      'dark',
    );

    // A restart: a new container on the same phone storage.
    final restarted = makeContainer();
    expect(await latest(restarted, themeModeProvider.future), ThemeMode.dark);
  });

  test('Reminders are on by default; off is saved on the phone and survives '
      'a restart', () async {
    final c = makeContainer();
    expect(await latest(c, remindersEnabledProvider.future), isTrue);
    await c.read(remindersEnabledProvider.notifier).set(false);
    final restarted = makeContainer();
    expect(await latest(restarted, remindersEnabledProvider.future), isFalse);
  });

  test('the Inbox Reminders are at 9 pm and 11 am until set, then survive a '
      'restart', () async {
    final c = makeContainer();
    expect(await latest(c, inboxEveningProvider.future), (
      hour: 21,
      minute: 0,
      on: true,
    ));
    expect(await latest(c, inboxMorningProvider.future), (
      hour: 11,
      minute: 0,
      on: true,
    ));
    const set = (hour: 8, minute: 5, on: false);
    await c.read(inboxMorningProvider.notifier).set(set);
    final restarted = makeContainer();
    expect(await latest(restarted, inboxMorningProvider.future), set);
  });

  test(
    'the Number format is Default until set, then survives a restart',
    () async {
      final c = makeContainer();
      expect(await latest(c, numberMarksProvider.future), NumberMarks.standard);
      await c.read(numberMarksProvider.notifier).set(NumberMarks.dot);
      final restarted = makeContainer();
      expect(
        await latest(restarted, numberMarksProvider.future),
        NumberMarks.dot,
      );
    },
  );

  test('Device preferences never enter the synced settings record', () async {
    final c = makeContainer();
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final before = (await latest(c, settingsProvider.future))!;
    await c.read(themeModeProvider.notifier).set(ThemeMode.light);
    await c.read(remindersEnabledProvider.notifier).set(false);
    await c.read(arabicIndicDigitsProvider.notifier).set(true);
    await c.read(numberMarksProvider.notifier).set(NumberMarks.dot);
    expect((await latest(c, settingsProvider.future))!.hlc, before.hlc);
  });

  test('turning Reminders off clears what is scheduled, and on schedules '
      'them again', () async {
    final scheduler = FakeReminderScheduler();
    final c = makeContainer(reminders: scheduler);
    await c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP');
    final card = await c
        .read(accountsRepositoryProvider)
        .createCreditCard(
          name: 'Visa',
          terms: CreditCardTerms(
            limit: Money(1000000, 'EGP'),
            statementDay: 5,
            dueDay: 20,
          ),
        );
    await c
        .read(entriesRepositoryProvider)
        .logExpense(
          title: 'T',
          accountId: card,
          amount: Money(320000, 'EGP'),
          categoryId: (await latest(c, categoriesProvider.future)).first.id,
          paidDate: CalendarDay(2026, 12, 3),
        );
    final sub = c.listen(reminderSyncProvider, (_, _) {});
    addTearDown(sub.close);
    await pumpEventQueue(times: 50);
    expect(scheduler.scheduled, isNotEmpty);

    await c.read(remindersEnabledProvider.notifier).set(false);
    await pumpEventQueue(times: 50);
    expect(scheduler.scheduled, isEmpty);

    await c.read(remindersEnabledProvider.notifier).set(true);
    await pumpEventQueue(times: 50);
    expect(scheduler.scheduled, isNotEmpty);
  });
}
