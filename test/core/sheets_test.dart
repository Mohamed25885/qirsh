import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/action_sheet.dart';
import 'package:qirsh/core/widgets/picker_sheet.dart';
import 'package:qirsh/core/widgets/qirsh_sheet.dart';

import '../widget_helpers.dart';

/// QirshSheet, ActionSheet and PickerSheet in English (LTR) and Arabic (RTL)
/// at text scale 1.3. Overflow anywhere fails the test.
void main() {
  for (final language in ['en', 'ar']) {
    group(language, () {
      Future<void> pump(WidgetTester tester, Widget child) =>
          pumpInLocale(tester, child, language: language);

      testWidgets('a QirshSheet has a handle and a title, and drags shut', (
        tester,
      ) async {
        await pump(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showQirshSheet<void>(
                context,
                title: 'Hello sheet',
                builder: (_) => const Text('body'),
              ),
              child: const Text('open'),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Hello sheet'), findsOneWidget);
        expect(find.text('body'), findsOneWidget);
        final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
        final scheme = Theme.of(tester.element(find.byType(BottomSheet)))
            .colorScheme;
        expect(
          sheet.shape,
          RoundedRectangleBorder(
            side: BorderSide(color: scheme.outlineVariant),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
        );
        expect(
          tester.widget<Text>(find.text('Hello sheet')).style!.fontSize,
          17,
        );
        await tester.drag(
          find.byKey(const Key('sheetHandle')),
          const Offset(0, 400),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hello sheet'), findsNothing);
      });

      testWidgets('a PickerSheet closes on a pick and returns it', (
        tester,
      ) async {
        ({String? value})? result;
        await pump(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showPickerSheet<String?>(
                context,
                title: 'Remind me',
                selected: 'a',
                options: [
                  (value: null, label: 'Off', leading: null),
                  (value: 'a', label: 'On the day', leading: null),
                  (value: 'b', label: '1 day before', leading: null),
                ],
              ),
              child: const Text('open'),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Remind me'), findsOneWidget);
        await tester.tap(find.text('1 day before'));
        await tester.pumpAndSettle();
        expect(find.byType(PickerSheet<String?>), findsNothing);
        expect(result!.value, 'b');

        // "Off" is a pick of null, not a dismissal.
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Off'));
        await tester.pumpAndSettle();
        expect(result, isNotNull);
        expect(result!.value, isNull);
      });

      testWidgets('an expanding PickerSheet opens at half height, grows as it '
          'scrolls, and the x closes it', (tester) async {
        ({int value})? result;
        await pump(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showPickerSheet<int>(
                context,
                title: 'Statement Day',
                selected: 5,
                expanding: true,
                options: [
                  for (var d = 1; d <= 31; d++)
                    (value: d, label: 'Day $d', leading: null),
                ],
              ),
              child: const Text('open'),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final body = find.byKey(const Key('expandingSheet'));
        final screen = tester.view.physicalSize.height;
        expect(tester.getSize(body).height, closeTo(screen / 2, 1));
        expect(find.text('Statement Day'), findsOneWidget);
        expect(find.byKey(const Key('sheetClose')), findsOneWidget);

        // Dragging the list up pulls the sheet taller before the list moves.
        await tester.drag(find.text('Day 3'), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.getSize(body).height, greaterThan(screen * 0.8));

        await tester.tap(find.byKey(const Key('sheetClose')));
        await tester.pumpAndSettle();
        expect(body, findsNothing);
        expect(result, isNull);

        // Dragging it down past its half height closes it too.
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.drag(find.text('Day 3'), const Offset(0, 400));
        await tester.pumpAndSettle();
        expect(body, findsNothing);

        // A pick still returns the day.
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Day 2'));
        await tester.pumpAndSettle();
        expect(result!.value, 2);
      });

      testWidgets('an ActionSheet lists Edit, Duplicate, Move to Trip, then '
          'Delete, last and amber', (tester) async {
        EntryAction? picked;
        await pump(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  picked = await showEntryActionSheet(context, title: 'Uber'),
              child: const Text('open'),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final tops = [
          for (final a in EntryAction.values)
            tester.getTopLeft(find.byKey(Key('action:${a.name}'))).dy,
        ];
        expect(tops, [...tops]..sort());
        final scheme = Theme.of(tester.element(find.byType(ActionSheet)));
        final delete = tester.widget<Text>(
          find.descendant(
            of: find.byKey(const Key('action:delete')),
            matching: find.byType(Text),
          ),
        );
        expect(delete.style!.color, scheme.colorScheme.error);
        expect(find.byType(Divider), findsOneWidget);
        // Move to Trip waits for Trips (#12): tapping it does nothing.
        await tester.tap(find.byKey(const Key('action:moveToTrip')));
        await tester.pumpAndSettle();
        expect(find.byType(ActionSheet), findsOneWidget);
        await tester.tap(find.byKey(const Key('action:duplicate')));
        await tester.pumpAndSettle();
        expect(picked, EntryAction.duplicate);
      });

      testWidgets('a sheet opens at once under Reduce motion', (tester) async {
        await pump(
          tester,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showQirshSheet<void>(
                    context,
                    title: 'Hello sheet',
                    builder: (_) => const Text('body'),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pump();
        await tester.pump();
        final top = tester.getTopLeft(find.byType(BottomSheet)).dy;
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byType(BottomSheet)).dy, top);
      });
    });
  }
}
