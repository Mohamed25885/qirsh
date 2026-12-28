import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/message_reader.dart';
import 'package:qirsh/domain/receipt_rules.dart';
import 'package:qirsh/features/settings/saved_answers_screen.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

Future<void> see(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find.byType(Scrollable).last,
  );
  await settle(tester);
}

void main() {
  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool arabic = false,
    bool taught = true,
  }) async {
    final c = makeContainer();
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      if (!taught) return;
      final repo = c.read(savedAnswersRepositoryProvider);
      await repo.rememberLayout(
        'Nile Grill',
        const LineAnswer(shape: '<>>', total: 0, quantity: 2),
      );
      for (var i = 0; i < 3; i++) {
        await repo.rememberWording('w', MessageKind.withdrawal);
      }
      for (var i = 0; i < 3; i++) {
        await repo.rememberWording('n', null);
      }
    });
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: {'locale': arabic ? 'ar' : 'en'},
    );
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(builder: (_) => const SavedAnswersScreen()),
        );
    await settle(tester);
    return c;
  }

  for (final arabic in [false, true]) {
    testWidgets('lists what was taught (${arabic ? 'RTL' : 'LTR'})', (
      tester,
    ) async {
      await start(tester, arabic: arabic);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Nile Grill'), findsOneWidget);
      if (arabic) {
        expect(
          find.text('الإجمالي، الاسم، السعر، الكمية · اقتراح، 1 من 3'),
          findsOneWidget,
        );
        return;
      }
      expect(
        find.text('total, name, price, quantity · suggested, 1 of 3'),
        findsOneWidget,
      );
      await see(tester, find.textContaining('· learned'));
      await see(
        tester,
        find.text('Not a transaction · still shown to you'),
      );
    });
  }

  testWidgets('one is forgotten, then all', (tester) async {
    await start(tester);
    await see(tester, find.byKey(const Key('forget.w')));
    await tester.tap(find.byKey(const Key('forget.w')));
    await settle(tester);
    expect(find.byKey(const Key('answer.w')), findsNothing);
    expect(find.byKey(const Key('answer.n')), findsOneWidget);
    await see(tester, find.byKey(const Key('forgetAll')));
    await tester.tap(find.byKey(const Key('forgetAll')));
    await settle(tester);
    // It asks first.
    expect(find.byKey(const Key('answer.n')), findsOneWidget);
    await tester.tap(find.text('Forget everything').last);
    await settle(tester);
    expect(find.byKey(const Key('answer.n')), findsNothing);
    expect(find.textContaining('Nothing yet'), findsOneWidget);
    expect(find.byKey(const Key('forgetAll')), findsNothing);
  });

  testWidgets('says so when there is nothing', (tester) async {
    await start(tester, taught: false);
    expect(find.textContaining('Nothing yet'), findsOneWidget);
  });
}
