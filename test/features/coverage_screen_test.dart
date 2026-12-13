import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/coverage.dart';
import 'package:qirsh/domain/entry_item.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<ProviderContainer> start(WidgetTester tester, String locale) async {
  final c = makeContainer();
  await tester.runAsync(
    () => c
        .read(settingsRepositoryProvider)
        .completeOnboarding(defaultCurrency: 'EGP'),
  );
  await pumpQirsh(tester, c, textScale: 1.3, phoneStorage: {'locale': locale});
  return c;
}

Future<void> show(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await settle(tester);
}

/// Scrolls the Category grid clear of the pinned Save button.
Future<void> pickCategory(WidgetTester tester, String name) async {
  await show(tester, find.text(name));
  while (tester.getCenter(find.text(name)).dy > 380) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -60));
    await settle(tester);
  }
  await tester.tap(find.text(name));
  await settle(tester);
}

void main() {
  testWidgets('lodging starts in Nights, can switch to Days, and is saved', (
    tester,
  ) async {
    final c = await start(tester, 'en');
    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).first, '400');
    await pickCategory(tester, 'Lodging');
    await show(tester, find.byKey(const Key('coverage')));
    expect(find.text('Just the Paid Date'), findsOneWidget);

    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    // Lodging counts Nights: Paid Date 12 Dec to 13 Dec is one night.
    expect(find.text('1 night'), findsOneWidget);
    await tester.tap(find.text('Days'));
    await settle(tester);
    expect(find.text('2 days'), findsOneWidget);
    await tester.tap(find.text('Nights'));
    await settle(tester);
    expect(find.text('1 night'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.textContaining('1 night'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await settle(tester);
    final items = await tester.runAsync(
      () => latest<List<EntryItem>>(c, entryItemsProvider.future),
    );
    expect(
      items!.single.coverage,
      Coverage(
        CalendarDay(2026, 12, 12),
        CalendarDay(2026, 12, 13),
        CoverageUnit.nights,
      ),
    );
  });

  testWidgets('another Category starts in Days', (tester) async {
    await start(tester, 'en');
    await tester.tap(find.byTooltip('Log Expense'));
    await settle(tester);
    await show(tester, find.byKey(const Key('coverage')));
    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    expect(find.text('2 days'), findsOneWidget);
  });

  testWidgets('the Coverage sheet works in Arabic at 320x568, 1.3x text', (
    tester,
  ) async {
    await start(tester, 'ar');
    await tester.tap(find.byTooltip('تسجيل مصروف'));
    await settle(tester);
    await pickCategory(tester, 'سكن');
    await show(tester, find.byKey(const Key('coverage')));
    await tester.tap(find.byKey(const Key('coverage')));
    await settle(tester);
    expect(find.text('ليلة'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byKey(const Key('coverageUnit')))),
      TextDirection.rtl,
    );
    await tester.tap(find.text('أيام'));
    await settle(tester);
    expect(find.text('يومان'), findsOneWidget);
  });
}
