import 'dart:convert';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/app.dart';
import 'package:qirsh/core/theme.dart';
import 'package:qirsh/core/widgets/qirsh_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A small phone (320x568) at [textScale], with [phoneStorage] as its local
/// preferences, and translations ready to load.
Future<void> _smallPhone(
  WidgetTester tester,
  double textScale,
  Map<String, Object> phoneStorage,
) async {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues(phoneStorage);
  // Asset futures cached by an earlier test belong to its (finished) fake
  // clock and would never complete here.
  rootBundle.clear();
  await tester.runAsync(() async {
    await EasyLocalization.ensureInitialized();
    // Over 50 KB an asset is decoded on another isolate, which no fake clock
    // waits for: cached here, both are ready when the app asks.
    for (final language in ['en', 'ar']) {
      await rootBundle.loadString('assets/translations/$language.json');
    }
  });
  // As main() does.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
}

/// Starts the app like a fresh install on a small phone (320x568) at
/// [textScale]. Overflow anywhere is a Flutter error, which fails the test.
Future<void> pumpQirsh(
  WidgetTester tester,
  ProviderContainer container, {
  double textScale = 1,
  Map<String, Object> phoneStorage = const {},
  // False leaves time alone after the first frame (the splash's tests).
  bool settleAll = true,
}) async {
  await _smallPhone(tester, textScale, phoneStorage);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QirshApp()),
  );
  if (settleAll) {
    await settle(tester);
  } else {
    // Translations and settings load in real time; no fake time passes.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }
  }
}

/// Shows [child] on a page of the real dark theme, in Arabic (right-to-left)
/// on a small phone at text scale 1.3, as every shared widget must work.
/// Overflow anywhere is a Flutter error, which fails the test.
Future<void> pumpInArabic(
  WidgetTester tester,
  Widget child, {
  Map<String, Object> phoneStorage = const {},
  Brightness brightness = Brightness.dark,
}) => pumpInLocale(
  tester,
  child,
  language: 'ar',
  phoneStorage: phoneStorage,
  brightness: brightness,
);

/// As [pumpInArabic], in [language] ('en' is left to right).
Future<void> pumpInLocale(
  WidgetTester tester,
  Widget child, {
  required String language,
  Map<String, Object> phoneStorage = const {},
  Brightness brightness = Brightness.dark,
}) async {
  await _smallPhone(tester, 1.3, phoneStorage);
  await tester.pumpWidget(
    ProviderScope(
      child: EasyLocalization(
        supportedLocales: const [Locale('ar'), Locale('en')],
        path: 'assets/translations',
        startLocale: Locale(language),
        fallbackLocale: const Locale('en'),
        saveLocale: false,
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: [
              ...GlobalMaterialLocalizations.delegates,
              ...context.localizationDelegates,
            ],
            theme: qirshTheme(brightness),
            home: Scaffold(body: SafeArea(child: child)),
          ),
        ),
      ),
    ),
  );
  await settle(tester);
}

/// Lets real I/O (translation assets, the database) finish, then settles.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }
}

/// Opens the "+" Add menu from Home's quick-entry bar and picks Add Expense.
Future<void> openAddExpense(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('quickEntryAdd')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('addMenu.expense')));
  await settle(tester);
}

/// Picks [label] ("20th") in the [index]th day field of a Credit Card form
/// (0 Statement Day, 1 Due Day) through its sheet.
Future<void> pickDay(WidgetTester tester, int index, String label) async {
  final field = find.byIcon(Icons.calendar_today_outlined).at(index);
  await tester.ensureVisible(field);
  await tester.tap(field);
  await settle(tester);
  final row = find.byKey(Key('pick:$label'));
  await tester.scrollUntilVisible(
    row,
    100,
    scrollable: find.descendant(
      of: find.byType(QirshSheet),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.ensureVisible(row);
  await tester.pump();
  await tester.tap(row);
  await settle(tester);
}

void expectRtl(WidgetTester tester, Type screen) {
  expect(find.byType(screen), findsOneWidget);
  expect(
    Directionality.of(tester.element(find.byType(screen))),
    TextDirection.rtl,
  );
}

/// Real fonts instead of the test font (as wide as it is tall, so it wraps
/// everything): every family the app bundles. Run it in `tester.runAsync`.
Future<void> loadRealFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}
