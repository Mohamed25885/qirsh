import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/device_preferences.dart';
import 'package:qirsh/core/digits.dart';
import 'package:qirsh/core/number_marks.dart';
import 'package:qirsh/domain/number_marks.dart';
import 'package:qirsh/core/widgets/segmented_control.dart';
import 'package:qirsh/data/database.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/features/manage/manage_categories_screen.dart';
import 'package:qirsh/features/manage/manage_tags_screen.dart';
import 'package:qirsh/features/recurring/recurring_rules_screen.dart';
import 'package:qirsh/features/settings/security_screen.dart';
import 'package:qirsh/features/settings/settings_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';
import 'manage_screens_test.dart' show drain;

/// A sample number label: one left-to-right run.
String isolated(String number) => '\u2066$number\u2069';

void main() {
  late ProviderContainer c;
  late FakeReminderScheduler scheduler;

  Future<void> start(
    WidgetTester tester, {
    bool arabic = false,
    double textScale = 1,
    Map<String, Object> phone = const {},
  }) async {
    scheduler = FakeReminderScheduler();
    c = makeContainer(reminders: scheduler);
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
    });
    await pumpQirsh(
      tester,
      c,
      textScale: textScale,
      phoneStorage: {'locale': arabic ? 'ar' : 'en', ...phone},
    );
    await tester.tap(find.byKey(const Key('openSettings')));
    await drain(tester);
  }

  /// The synced settings record as saved (real database I/O).
  Future<AppSetting?> saved(WidgetTester tester) =>
      tester.runAsync(() => latest(c, settingsProvider.future)).then((v) => v);

  Future<void> tap(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) await tester.scrollUntilVisible(f, 150);
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await drain(tester);
  }

  Future<void> pickCurrency(WidgetTester tester, String code) async {
    final sheet = find.byType(BottomSheet);
    await tester.enterText(
      find.descendant(of: sheet, matching: find.byType(TextField)),
      code,
    );
    await settle(tester);
    await tester.tap(find.byKey(Key('currency.$code')));
    await drain(tester);
  }

  testWidgets(
    'the gear in Home opens Settings, and the overflow menu is gone',
    (tester) async {
      await start(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
      await tester.pageBack();
      await drain(tester);
      expect(find.byKey(const Key('homeMenu')), findsNothing);
    },
  );

  testWidgets('every row of the canvas is there', (tester) async {
    await start(tester);
    for (final t in [
      'MONEY SETTINGS',
      'Default Currency',
      'Display Currency',
      'Location-Based Currency',
      'MANAGE',
      'Categories',
      'Tags',
      'Recurring Rules',
      'THIS PHONE',
      'Language',
      'Digits',
      'Number format',
      'Theme',
      'Reminders',
      'Upcoming Trip on Home',
      'SECURITY AND BACKUP',
      'App Lock',
      'Backup',
      'About Qirsh',
    ]) {
      await tester.scrollUntilVisible(find.text(t), 150);
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('changing the Default Currency: pick first, then the sheet '
      'names it, and it is saved only on confirm', (tester) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('settingsDefaultCurrency')));
    await pickCurrency(tester, 'USD');
    expect(find.text('Change the Default Currency?'), findsOneWidget);
    expect(
      find.text('Totals switch to USD. Old Entries keep their stored rate.'),
      findsOneWidget,
    );
    // Cancel leaves it alone.
    await tester.tap(find.text('Cancel'));
    await drain(tester);
    expect((await saved(tester))!.defaultCurrency, 'EGP');

    await tap(tester, find.byKey(const Key('settingsDefaultCurrency')));
    await pickCurrency(tester, 'USD');
    await tester.tap(find.text('Change to USD'));
    await drain(tester);
    expect((await saved(tester))!.defaultCurrency, 'USD');
  });

  testWidgets('the sheet says when the Display Currency will be cleared', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('settingsDisplayCurrency')));
    await pickCurrency(tester, 'USD');
    await tap(tester, find.byKey(const Key('settingsDefaultCurrency')));
    await pickCurrency(tester, 'USD');
    expect(find.textContaining('Display Currency is cleared'), findsOneWidget);
    await tester.tap(find.text('Change to USD'));
    await drain(tester);
    expect((await saved(tester))!.displayCurrency, isNull);
  });

  testWidgets('the Display Currency picker leaves the Default Currency out', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('settingsDisplayCurrency')));
    final sheet = find.byType(BottomSheet);
    await tester.enterText(
      find.descendant(of: sheet, matching: find.byType(TextField)),
      'EGP',
    );
    await settle(tester);
    expect(find.byKey(const Key('currency.EGP')), findsNothing);
    await tester.enterText(
      find.descendant(of: sheet, matching: find.byType(TextField)),
      'EUR',
    );
    await settle(tester);
    expect(find.byKey(const Key('currency.EUR')), findsOneWidget);
  });

  testWidgets('the Display Currency is chosen, and cleared with None', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('settingsDisplayCurrency')));
    await pickCurrency(tester, 'EUR');
    expect((await saved(tester))!.displayCurrency, 'EUR');
    await tap(tester, find.byKey(const Key('settingsDisplayCurrency')));
    await tester.tap(find.text('None'));
    await drain(tester);
    expect((await saved(tester))!.displayCurrency, isNull);
  });

  testWidgets('Location-Based Currency is saved in the synced settings', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.byKey(const Key('settingsLocation')));
    expect((await saved(tester))!.locationBasedCurrency, isFalse);
  });

  testWidgets('Manage rows open the existing screens', (tester) async {
    await start(tester);
    for (final (key, screen) in [
      ('settingsCategories', ManageCategoriesScreen),
      ('settingsTags', ManageTagsScreen),
      ('settingsRecurring', RecurringRulesScreen),
    ]) {
      await tap(tester, find.byKey(Key(key)));
      expect(find.byType(screen), findsOneWidget);
      await tester.pageBack();
      await drain(tester);
    }
  });

  testWidgets('the theme switch takes effect at once and is kept on the '
      'phone', (tester) async {
    await start(tester);
    ThemeMode mode() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode!;
    expect(mode(), ThemeMode.system);
    await tap(tester, find.text('Dark'));
    expect(mode(), ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.dark,
    );
    await tap(tester, find.text('Light'));
    expect(mode(), ThemeMode.light);
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.light,
    );
    expect(c.read(themeModeProvider).value, ThemeMode.light);
  });

  /// Settings at [size] with the real fonts.
  Future<void> startAt(WidgetTester tester, Size size) async {
    await start(tester);
    await tester.runAsync(loadRealFonts);
    tester.view.physicalSize = size;
    await settle(tester);
  }

  for (final (label, row, size, sameLine) in [
    ('Digits', 'settingsDigits', const Size(390, 844), true),
    ('Theme', 'settingsTheme', const Size(390, 844), true),
    ('Digits', 'settingsDigits', const Size(320, 568), true),
    ('Theme', 'settingsTheme', const Size(320, 568), false),
    ('Number format', 'settingsNumberFormat', const Size(320, 568), false),
  ]) {
    testWidgets('$label is ${sameLine ? 'on one line' : 'stacked'} at '
        '${size.width.toInt()} wide', (tester) async {
      await startAt(tester, size);
      await tester.scrollUntilVisible(find.byKey(Key(row)), 150);
      final title = tester.getRect(
        find.descendant(of: find.byKey(Key(row)), matching: find.text(label)),
      );
      final control = tester.getRect(
        find.descendant(
          of: find.byKey(Key(row)),
          matching: find.byWidgetPredicate((w) => w is SegmentedControl),
        ),
      );
      expect(
        title.center.dy > control.top && title.center.dy < control.bottom,
        sameLine,
      );
      if (!sameLine) expect(control.top, greaterThanOrEqualTo(title.bottom));
    });
  }

  // iPhone's Bold Text setting makes every label wider.
  for (final width in [360.0, 375.0, 390.0, 393.0, 402.0, 430.0]) {
    for (final bold in [false, true]) {
      testWidgets('the theme choice never breaks a word at $width, '
          'bold $bold', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(boldText: bold);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await startAt(tester, Size(width, 844));
        await tester.scrollUntilVisible(
          find.byKey(const Key('settingsTheme')),
          150,
        );
        final heights = [
          for (final word in ['System', 'Dark', 'Light'])
            tester.getSize(find.text(word)).height,
        ];
        expect(heights.toSet(), hasLength(1));
      });
    }
  }

  for (final arabic in [false, true]) {
    testWidgets('nor does it at a large text size '
        '(${arabic ? 'RTL' : 'LTR'})', (tester) async {
      await start(tester, arabic: arabic, textScale: 2);
      await tester.runAsync(loadRealFonts);
      tester.view.physicalSize = const Size(390, 844);
      await settle(tester);
      final control = find.descendant(
        of: find.byKey(const Key('settingsTheme')),
        matching: find.byType(InkWell),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('settingsTheme')),
        150,
      );
      for (final label in tester.widgetList<Text>(
        find.descendant(of: control, matching: find.byType(Text)),
      )) {
        final words = find.text(label.data!);
        final box = tester.renderObject<RenderParagraph>(
          find.descendant(of: words, matching: find.byType(RichText)),
        );
        expect(
          box.size.height,
          lessThan(box.getMaxIntrinsicHeight(double.infinity) * 1.5),
          reason: label.data,
        );
      }
    });

    testWidgets('the Number format row fits at 320 wide, text scale 1.3 '
        '(${arabic ? 'RTL' : 'LTR'})', (tester) async {
      await start(tester, arabic: arabic, textScale: 1.3);
      await tester.runAsync(loadRealFonts);
      await settle(tester);
      final row = find.byKey(const Key('settingsNumberFormat'));
      await tester.scrollUntilVisible(row, 150);
      final control = tester.getRect(
        find.descendant(
          of: row,
          matching: find.byType(SegmentedControl<NumberMarks>),
        ),
      );
      expect(control.left, greaterThanOrEqualTo(0));
      expect(control.right, lessThanOrEqualTo(320));
      // On its own line, under the title, with all three samples and the
      // caption showing.
      final title = tester.getRect(
        find.descendant(of: row, matching: find.byType(Text)).first,
      );
      expect(control.top, greaterThanOrEqualTo(title.bottom));
      expect(find.text(isolated('1,000.50')), findsOneWidget);
      expect(find.text(isolated('1.000,50')), findsOneWidget);
      expect(
        find.text(arabic ? 'لكل عملة طريقتها' : 'Each currency its own way'),
        findsOneWidget,
      );
    });
  }

  testWidgets('Money setting titles stay on one line at 320 wide, in Arabic '
      'at text scale 1.3', (tester) async {
    await start(tester, arabic: true, textScale: 1.3);
    await tester.runAsync(loadRealFonts);
    await settle(tester);
    for (final key in [
      'settingsDefaultCurrency',
      'settingsDisplayCurrency',
      'settingsLocation',
    ]) {
      final title = find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(Text),
      );
      // One 16/24 line at 1.3 is about 31 high; two lines are about 62.
      final height = tester.getSize(title.first).height;
      expect(height, lessThan(40), reason: key);
    }
  });

  testWidgets('digits and language are Device preferences', (tester) async {
    await start(tester);
    await tap(tester, find.text('١٢٣'));
    expect(c.read(arabicIndicDigitsProvider).value, isTrue);
    await tap(tester, find.byKey(const Key('settingsLanguage')));
    await tester.tap(find.text('العربية'));
    await drain(tester);
    expectRtl(tester, SettingsScreen);
    expect(find.text('الإعدادات'), findsOneWidget);
    expect((await saved(tester))!.hlc, isNotEmpty);
  });

  testWidgets(
    'Number format is a Device preference: Default, 1,000.50 and 1.000,50',
    (tester) async {
      await start(tester);
      expect(c.read(numberMarksProvider).value, NumberMarks.standard);
      await tester.scrollUntilVisible(
        find.byKey(const Key('settingsNumberFormat')),
        150,
      );
      expect(find.text('Each currency its own way'), findsOneWidget);
      await tap(tester, find.text(isolated('1.000,50')));
      expect(c.read(numberMarksProvider).value, NumberMarks.dot);
      // The caption is only for Default.
      expect(find.text('Each currency its own way'), findsNothing);
      await tap(tester, find.text(isolated('1,000.50')));
      expect(c.read(numberMarksProvider).value, NumberMarks.comma);
      await tap(tester, find.text('Default'));
      expect(c.read(numberMarksProvider).value, NumberMarks.standard);
      // Never part of the synced settings record (ADR 0011).
      expect((await saved(tester))!.hlc, isNotEmpty);
    },
  );

  testWidgets(
    'the Number format samples stay Western whatever the digits setting',
    (tester) async {
      await start(tester, phone: {'arabicIndicDigits': true});
      await tester.scrollUntilVisible(
        find.byKey(const Key('settingsNumberFormat')),
        150,
      );
      expect(find.text(isolated('1,000.50')), findsOneWidget);
      expect(find.text(isolated('1.000,50')), findsOneWidget);
    },
  );

  testWidgets('Reminders off clears them; on asks for permission once', (
    tester,
  ) async {
    await start(tester);
    expect(c.read(remindersEnabledProvider).value, isTrue);
    await tap(tester, find.byKey(const Key('settingsReminders')));
    expect(c.read(remindersEnabledProvider).value, isFalse);
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.permissionAsks, 0);
    await tap(tester, find.byKey(const Key('settingsReminders')));
    expect(c.read(remindersEnabledProvider).value, isTrue);
    expect(scheduler.permissionAsks, 1);
    // Off and on again: never asked a second time.
    await tap(tester, find.byKey(const Key('settingsReminders')));
    await tap(tester, find.byKey(const Key('settingsReminders')));
    expect(c.read(remindersEnabledProvider).value, isTrue);
    expect(scheduler.permissionAsks, 1);
  });

  testWidgets('each Inbox Reminder has a switch, and a time while it is on', (
    tester,
  ) async {
    await start(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('inboxMorningTime')),
      150,
    );
    expect(find.text('21:00'), findsOneWidget);
    expect(find.text('11:00'), findsOneWidget);
    await tap(tester, find.byKey(const Key('inboxMorning')));
    expect(find.byKey(const Key('inboxMorningTime')), findsNothing);
    expect(c.read(inboxMorningProvider).value, (hour: 11, minute: 0, on: false));

    await tap(tester, find.byKey(const Key('inboxEveningTime')));
    await tap(tester, find.text('OK'));
    expect(c.read(inboxEveningProvider).value, (hour: 21, minute: 0, on: true));

    // With Reminders off there is nothing to set.
    await tap(tester, find.byKey(const Key('settingsReminders')));
    expect(find.byKey(const Key('inboxEvening')), findsNothing);
  });

  testWidgets('Backup opens Security and backup', (tester) async {
    await start(tester);
    final row = find.byKey(const Key('settingsBackup'));
    await tester.scrollUntilVisible(row, 150);
    await tester.ensureVisible(row);
    await settle(tester);
    await tester.tap(row);
    await settle(tester);
    expect(find.byType(SecurityScreen), findsOneWidget);
  });

  testWidgets('About shows the version and opens the licence page', (
    tester,
  ) async {
    await start(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('settingsAbout')),
      150,
    );
    expect(find.textContaining('Version 1.0.0'), findsOneWidget);
    await tap(tester, find.byKey(const Key('settingsAbout')));
    expect(find.byType(LicensePage), findsOneWidget);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('Arabic, right-to-left, 320x568 at text scale $scale, light', (
      tester,
    ) async {
      await start(
        tester,
        arabic: true,
        textScale: scale,
        phone: {'themeMode': 'light'},
      );
      expectRtl(tester, SettingsScreen);
      // Scroll to the end: overflow anywhere fails the test.
      await tester.scrollUntilVisible(
        find.byKey(const Key('settingsAbout')),
        150,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
