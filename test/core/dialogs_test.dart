import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/widgets/delete_button.dart';
import 'package:qirsh/core/widgets/dialogs.dart';
import 'package:qirsh/core/widgets/snackbars.dart';
import 'package:qirsh/domain/money.dart';

import '../widget_helpers.dart';

/// The delete and dialog components (canvas board CompDialogs), in English
/// (LTR) and Arabic (RTL) at text scale 1.3. Overflow fails the test.
void main() {
  for (final (language, dir) in [
    ('en', TextDirection.ltr),
    ('ar', TextDirection.rtl),
  ]) {
    group('$language $dir', () {
      final rtl = dir == TextDirection.rtl;
      Future<void> pump(WidgetTester tester, Widget child) =>
          pumpInLocale(tester, child, language: language);

      ColorScheme schemeOf(WidgetTester tester, Finder at) =>
          Theme.of(tester.element(at)).colorScheme;

      // A button that opens [open] and keeps what it returns.
      Future<void> pumpOpener<T>(
        WidgetTester tester,
        Future<T> Function(BuildContext) open,
        void Function(T) got,
      ) => pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => got(await open(context)),
            child: const Text('open'),
          ),
        ),
      );

      testWidgets('ConfirmDialog: Cancel then an amber Delete', (tester) async {
        bool? result;
        await pumpOpener<bool>(
          tester,
          (c) => showConfirmDialog(c, title: 'Delete CIB?', message: 'Gone.'),
          (r) => result = r,
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Delete CIB?'), findsOneWidget);
        expect(find.text('Gone.'), findsOneWidget);
        final cancel = find.byType(DialogAction).first;
        final del = find.byType(DialogAction).last;
        // Reading order: Cancel, then Delete (a big text may wrap Delete
        // under it).
        final c = tester.getCenter(cancel);
        final d = tester.getCenter(del);
        expect(
          c.dy < d.dy || (c.dy == d.dy && (rtl ? c.dx > d.dx : c.dx < d.dx)),
          isTrue,
        );
        final style = tester.widget<TextButton>(
          find.descendant(of: del, matching: find.byType(TextButton)),
        );
        expect(
          style.style!.foregroundColor!.resolve({}),
          schemeOf(tester, del).error,
        );
        await tester.tap(del);
        await tester.pumpAndSettle();
        expect(result, isTrue);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(DialogAction).first);
        await tester.pumpAndSettle();
        expect(result, isFalse);
      });

      testWidgets('BlockedDialog: Move money and OK, no Delete', (
        tester,
      ) async {
        bool? result;
        await pumpOpener<bool>(
          tester,
          (c) => showBlockedDialog(
            c,
            title: 'Settle CIB first',
            message: 'CIB still holds EGP 38,900.00.',
            actionLabel: 'Move money',
          ),
          (r) => result = r,
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.text('Move money'), findsOneWidget);
        expect(find.byType(DialogAction), findsNWidgets(2));
        expect(find.text('Delete'), findsNothing);
        expect(find.text('حذف'), findsNothing);
        await tester.tap(find.text('Move money'));
        await tester.pumpAndSettle();
        expect(result, isTrue);
      });

      testWidgets('BlockedDialog has a 48 round amber-tint warning icon', (
        tester,
      ) async {
        await pumpOpener<bool>(
          tester,
          (c) => showBlockedDialog(
            c,
            title: 'Settle CIB first',
            message: 'Move it.',
            actionLabel: 'Move money',
          ),
          (_) {},
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final icon = find.byIcon(Icons.warning_amber_rounded);
        expect(icon, findsOneWidget);
        final disc = tester.widget<Container>(
          find.ancestor(of: icon, matching: find.byType(Container)).first,
        );
        final box = disc.decoration! as BoxDecoration;
        expect(box.shape, BoxShape.circle);
        expect(
          tester.getSize(
            find.ancestor(of: icon, matching: find.byType(Container)).first,
          ),
          const Size(48, 48),
        );
        expect(
          box.color,
          schemeOf(tester, icon).errorContainer.withAlpha(0x2E),
        );
      });

      testWidgets('InputDialog: stays open on bad text, returns the parse', (
        tester,
      ) async {
        Money? result;
        await pumpOpener<Money?>(
          tester,
          (c) => showInputDialog<Money>(
            c,
            title: 'Enter the real amount',
            line: 'Electricity bill',
            parse: (t) => Money.tryParse(t, 'EGP'),
            invalidText: 'Bad amount',
            prefix: 'EGP ',
            numeric: true,
            fieldKey: const Key('f'),
            confirmKey: const Key('go'),
          ),
          (r) => result = r,
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('f')), 'abc');
        await tester.tap(find.byKey(const Key('go')));
        await tester.pumpAndSettle();
        expect(find.text('Bad amount'), findsOneWidget);
        await tester.enterText(find.byKey(const Key('f')), '1042.50');
        await tester.tap(find.byKey(const Key('go')));
        await tester.pumpAndSettle();
        expect(result, Money(104250, 'EGP'));
      });

      testWidgets('UndoSnackbar: 5 s, Undo calls back', (tester) async {
        var undone = false;
        await pump(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showUndoSnackbar(
                ScaffoldMessenger.of(context),
                message: 'Entry deleted',
                undoLabel: 'Undo',
                onUndo: () => undone = true,
              ),
              child: const Text('open'),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pump();
        final bar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(bar.duration, const Duration(seconds: 5));
        expect(
          bar.padding,
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        );
        await tester.pump(const Duration(milliseconds: 750));
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(undone, isTrue);
      });

      testWidgets('DeleteButton: an amber bin and an outlined amber pill', (
        tester,
      ) async {
        var taps = 0;
        await pump(
          tester,
          Column(
            children: [
              DeleteBinButton(onPressed: () => taps++),
              DeletePillButton(
                label: 'Delete Account',
                onPressed: () => taps++,
              ),
            ],
          ),
        );
        final amber = schemeOf(tester, find.byType(DeleteBinButton)).error;
        final bin = tester.widget<IconButton>(find.byType(IconButton));
        expect(bin.color, amber);
        final pill = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
        expect(pill.style!.foregroundColor!.resolve({}), amber);
        expect(pill.style!.side!.resolve({})!.color, amber);
        await tester.tap(find.byType(IconButton));
        await tester.tap(find.text('Delete Account'));
        expect(taps, 2);
      });

      testWidgets('SwipeToDelete: a screen reader gets a Delete action', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        var deleted = 0;
        await pump(
          tester,
          SwipeToDelete(
            dismissKey: 'a',
            onDelete: () async => deleted++,
            child: const SizedBox(
              height: 60,
              width: double.infinity,
              child: Text('row'),
            ),
          ),
        );
        final node = tester.getSemantics(find.text('row'));
        final ids = node.getSemanticsData().customSemanticsActionIds!;
        final action = CustomSemanticsAction.getAction(ids.single)!;
        expect(action.label, language == 'en' ? 'Delete' : 'حذف');
        tester.binding.platformDispatcher.onSemanticsActionEvent!(
          SemanticsActionEvent(
            type: SemanticsAction.customAction,
            viewId: tester.view.viewId,
            nodeId: node.id,
            arguments: ids.single,
          ),
        );
        await tester.pumpAndSettle();
        expect(deleted, 1);
        handle.dispose();
      });

      testWidgets('SwipeToDelete: toward the start only', (tester) async {
        var deleted = 0;
        await pump(
          tester,
          SwipeToDelete(
            dismissKey: 'a',
            onDelete: () async => deleted++,
            child: const SizedBox(
              height: 60,
              width: double.infinity,
              child: Text('row'),
            ),
          ),
        );
        final toward = Offset(rtl ? 300 : -300, 0);
        // Toward the end does nothing.
        await tester.drag(find.text('row'), -toward);
        await tester.pumpAndSettle();
        expect(deleted, 0);
        await tester.drag(find.text('row'), toward);
        await tester.pumpAndSettle();
        expect(deleted, 1);
        // The row is still there: the list decides when it goes.
        expect(find.text('row'), findsOneWidget);
      });
    });
  }
}
