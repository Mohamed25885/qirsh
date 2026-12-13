import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/core/save_or_show_error.dart';
import 'package:qirsh/data/rate_source.dart';

import '../widget_helpers.dart';

void main() {
  Future<void> failWith(WidgetTester tester, Object error) async {
    await pumpInArabic(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => saveOrShowError(context, () async => throw error),
          child: const Text('go'),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await settle(tester);
  }

  testWidgets('a missing rate says which one', (tester) async {
    await failWith(
      tester,
      const RateUnavailableException(from: 'USD', to: 'EGP'),
    );
    expect(find.textContaining('USD'), findsOneWidget);
    expect(find.textContaining('EGP'), findsOneWidget);
  });

  testWidgets('any other failure is the plain "couldn\'t save"', (
    tester,
  ) async {
    await failWith(tester, StateError('x'));
    expect(find.textContaining('USD'), findsNothing);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
