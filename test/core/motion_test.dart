import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/motion/motion.dart';
import 'package:qirsh/core/motion/page_route.dart';

/// The motion layer in left-to-right and right-to-left, at text scale 1.3,
/// with and without the system's Reduce motion.
Widget _app(
  Widget home, {
  TextDirection direction = TextDirection.ltr,
  bool reduce = false,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: reduce,
      textScaler: const TextScaler.linear(1.3),
    ),
    child: Directionality(textDirection: direction, child: child!),
  ),
  home: home,
);

const _pageKey = Key('page');

/// Opens [_pageKey]'s screen with a MotionPageRoute.
Widget _opener() => Builder(
  builder: (context) => Scaffold(
    body: TextButton(
      onPressed: () => Navigator.of(context).push(
        MotionPageRoute<void>(
          builder: (_) => const Scaffold(
            body: Align(
              alignment: AlignmentDirectional.topStart,
              child: SizedBox(key: _pageKey, width: 50, height: 50),
            ),
          ),
        ),
      ),
      child: const Text('open'),
    ),
  ),
);

void main() {
  group('Motion', () {
    testWidgets('durations are the board\'s, and zero under Reduce motion', (
      tester,
    ) async {
      late BuildContext ctx;
      Widget probe({bool reduce = false}) => _app(
        reduce: reduce,
        Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      );
      await tester.pumpWidget(probe());
      expect(Motion.off(ctx), isFalse);
      expect(Motion.duration(ctx, Motion.long), Motion.long);
      expect(Motion.sheet(ctx).duration, Motion.long);
      expect(Motion.sheet(ctx).reverseDuration, Motion.short);
      // Screens and sheets are "emphasized": decelerate in, accelerate out.
      expect(Motion.sheet(ctx).curve, Easing.emphasizedDecelerate);
      expect(Motion.sheet(ctx).reverseCurve, Easing.emphasizedAccelerate);
      await tester.pumpWidget(probe(reduce: true));
      expect(Motion.short.inMilliseconds, 200);
      expect(Motion.medium.inMilliseconds, 250);
      expect(Motion.long.inMilliseconds, 300);
      expect(Motion.fill.inMilliseconds, 600);
      expect(Motion.recentEntryWindow.inSeconds, 2);
      expect(Motion.lift.inMilliseconds, 150);
      expect(Motion.reorderMove.inMilliseconds, 200);
      expect(Motion.off(ctx), isTrue);
      expect(Motion.duration(ctx, Motion.long), Duration.zero);
      expect(Motion.sheet(ctx), AnimationStyle.noAnimation);
    });
  });

  group('Motion.endSign', () {
    for (final (d, sign) in [
      (TextDirection.ltr, 1.0),
      (TextDirection.rtl, -1.0),
    ]) {
      testWidgets('is $sign in $d', (tester) async {
        late double got;
        await tester.pumpWidget(
          _app(
            direction: d,
            Builder(
              builder: (c) {
                got = Motion.endSign(c);
                return const SizedBox();
              },
            ),
          ),
        );
        expect(got, sign);
      });
    }
  });

  group('MotionPageRoute', () {
    // The page's left edge, where it started and where it settles.
    Future<(double, double)> openAndMeasure(
      WidgetTester tester, {
      required TextDirection direction,
    }) async {
      await tester.pumpWidget(_app(_opener(), direction: direction));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = tester.getTopLeft(find.byKey(_pageKey)).dx;
      await tester.pumpAndSettle();
      return (mid, tester.getTopLeft(find.byKey(_pageKey)).dx);
    }

    testWidgets('slides in from the right in LTR, 300 ms', (tester) async {
      final (mid, end) = await openAndMeasure(
        tester,
        direction: TextDirection.ltr,
      );
      expect(mid - end, greaterThan(0));
      expect(mid - end, lessThanOrEqualTo(Motion.shift));
      expect(end, 0);
    });

    testWidgets('slides in from the left in RTL (mirrored)', (tester) async {
      final (mid, end) = await openAndMeasure(
        tester,
        direction: TextDirection.rtl,
      );
      // In RTL the start edge is the right; the page starts left of rest.
      expect(mid - end, lessThan(0));
      expect(end - mid, lessThanOrEqualTo(Motion.shift));
    });

    testWidgets('Back reverses it', (tester) async {
      await tester.pumpWidget(_app(_opener()));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byKey(_pageKey))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.getTopLeft(find.byKey(_pageKey)).dx, greaterThan(0));
      await tester.pumpAndSettle();
      expect(find.byKey(_pageKey), findsNothing);
    });

    testWidgets('keeps the native back swipe on iOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      await tester.pumpWidget(_app(_opener()));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final route =
          ModalRoute.of(tester.element(find.byKey(_pageKey)))!
              as MotionPageRoute<void>;
      expect(route.popGestureEnabled, isTrue);
      // cupertino_ui is only a transitive dependency, so match by name.
      expect(
        find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == 'CupertinoPageTransition',
        ),
        findsOneWidget,
      );
    });

    testWidgets('opens and closes at once under Reduce motion', (tester) async {
      await tester.pumpWidget(_app(_opener(), reduce: true));
      await tester.tap(find.text('open'));
      await tester.pump();
      // One frame is all it takes: no transition, no offset.
      await tester.pump();
      expect(tester.getTopLeft(find.byKey(_pageKey)).dx, 0);
      final route =
          ModalRoute.of(tester.element(find.byKey(_pageKey)))!
              as MotionPageRoute<void>;
      expect(route.transitionDuration, Duration.zero);
      expect(route.reverseTransitionDuration, Duration.zero);
    });
  });

  group('Fold, CrossFade and FadeThroughSwitcher', () {
    Widget host(bool show, {bool reduce = false}) => _app(
      reduce: reduce,
      Scaffold(
        body: Column(
          children: [
            Fold(
              show: show,
              child: const SizedBox(key: _pageKey, height: 100),
            ),
            const Text('below'),
          ],
        ),
      ),
    );

    testWidgets('a section folds over 200 ms, then is gone', (tester) async {
      await tester.pumpWidget(host(true));
      final top = tester.getTopLeft(find.text('below')).dy;
      await tester.pumpWidget(host(false));
      await tester.pump(const Duration(milliseconds: 100));
      final mid = tester.getTopLeft(find.text('below')).dy;
      await tester.pumpAndSettle();
      final end = tester.getTopLeft(find.text('below')).dy;
      expect(mid, lessThan(top));
      expect(mid, greaterThan(end));
      expect(find.byKey(_pageKey), findsNothing);
    });

    testWidgets('a section folds at once under Reduce motion', (tester) async {
      await tester.pumpWidget(host(true, reduce: true));
      final top = tester.getTopLeft(find.text('below')).dy;
      await tester.pumpWidget(host(false, reduce: true));
      await tester.pump();
      expect(tester.getTopLeft(find.text('below')).dy, lessThan(top));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a hero number cross-fades, and stays one number at rest', (
      tester,
    ) async {
      Widget n(String v, {bool reduce = false}) => _app(
        reduce: reduce,
        Scaffold(
          body: CrossFade(value: v, child: Text(v)),
        ),
      );
      await tester.pumpWidget(n('10'));
      await tester.pumpWidget(n('20'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('10'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('10'), findsNothing);
      expect(find.text('20'), findsOneWidget);
    });

    testWidgets('a hero number changes at once under Reduce motion', (
      tester,
    ) async {
      Widget n(String v) => _app(
        reduce: true,
        Scaffold(
          body: CrossFade(value: v, child: Text(v)),
        ),
      );
      await tester.pumpWidget(n('10'));
      await tester.pumpWidget(n('20'));
      await tester.pump();
      expect(find.text('10'), findsNothing);
      expect(find.text('20'), findsOneWidget);
    });

    testWidgets('tab content fades through, and not under Reduce motion', (
      tester,
    ) async {
      Widget tab(int i, {bool reduce = false}) => _app(
        reduce: reduce,
        Scaffold(
          body: FadeThroughSwitcher(id: i, child: Text('tab$i')),
        ),
      );
      await tester.pumpWidget(tab(0));
      await tester.pumpWidget(tab(1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(find.text('tab0'), findsOneWidget);
      // The new tab grows from 0.98 (the board), not the package's 0.92.
      final scale = tester
          .widgetList<ScaleTransition>(
            find.ancestor(
              of: find.text('tab1'),
              matching: find.byType(ScaleTransition),
            ),
          )
          .first
          .scale
          .value;
      expect(scale, closeTo(0.98, 0.002));
      await tester.pumpAndSettle();
      expect(find.text('tab0'), findsNothing);
      expect(find.text('tab1'), findsOneWidget);

      await tester.pumpWidget(tab(0, reduce: true));
      await tester.pumpWidget(tab(1, reduce: true));
      await tester.pump();
      expect(find.text('tab0'), findsNothing);
    });
  });

  group('SlidingFill', () {
    Widget fill(
      int i, {
      TextDirection d = TextDirection.ltr,
      bool reduce = false,
    }) => _app(
      direction: d,
      reduce: reduce,
      Scaffold(
        body: SizedBox(
          width: 300,
          height: 40,
          child: SlidingFill(
            index: i,
            count: 3,
            duration: Motion.short,
            decoration: const BoxDecoration(color: Colors.blue),
          ),
        ),
      ),
    );

    double left(WidgetTester t) =>
        t.getTopLeft(find.byType(DecoratedBox).last).dx;

    testWidgets('slides to the next slot, mirrored in RTL', (tester) async {
      await tester.pumpWidget(fill(0));
      expect(left(tester), 0);
      await tester.pumpWidget(fill(1));
      await tester.pump(const Duration(milliseconds: 100));
      expect(left(tester), inExclusiveRange(0, 100));
      await tester.pumpAndSettle();
      expect(left(tester), 100);

      await tester.pumpWidget(fill(0, d: TextDirection.rtl));
      await tester.pumpAndSettle();
      // Slot 0 is the right-hand third in RTL.
      expect(left(tester), 200);
    });

    testWidgets('jumps under Reduce motion', (tester) async {
      await tester.pumpWidget(fill(0, reduce: true));
      await tester.pumpWidget(fill(2, reduce: true));
      await tester.pump();
      expect(left(tester), 200);
    });
  });

  group('dialog and sheet', () {
    Widget opener({bool reduce = false}) => _app(
      reduce: reduce,
      Builder(
        builder: (context) => Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () => showMotionDialog<void>(
                  context: context,
                  builder: (_) => const AlertDialog(title: Text('hello')),
                ),
                child: const Text('dialog'),
              ),
              TextButton(
                onPressed: () => showMotionSheet<void>(
                  context: context,
                  builder: (_) =>
                      const SizedBox(height: 100, child: Text('sheet')),
                ),
                child: const Text('sheet'),
              ),
            ],
          ),
        ),
      ),
    );

    testWidgets('a dialog fades in from 94% scale', (tester) async {
      await tester.pumpWidget(opener());
      await tester.tap(find.text('dialog'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      final scale = tester.widget<ScaleTransition>(
        find
            .ancestor(
              of: find.byType(AlertDialog),
              matching: find.byType(ScaleTransition),
            )
            .first,
      );
      expect(scale.scale.value, inExclusiveRange(0.94, 1));
      await tester.pumpAndSettle();
      expect(scale.scale.value, 1);
      expect(find.text('hello'), findsOneWidget);
    });

    testWidgets('a dialog has no transform under Reduce motion', (
      tester,
    ) async {
      await tester.pumpWidget(opener(reduce: true));
      await tester.tap(find.text('dialog'));
      await tester.pump();
      await tester.pump();
      expect(find.text('hello'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byType(AlertDialog),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
    });

    testWidgets('a sheet opens at once under Reduce motion', (tester) async {
      await tester.pumpWidget(opener(reduce: true));
      await tester.tap(find.text('sheet').first);
      await tester.pump();
      await tester.pump();
      expect(find.text('sheet'), findsNWidgets(2));
      final top = tester.getTopLeft(find.byType(BottomSheet)).dy;
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(BottomSheet)).dy, top);
    });
  });
}
