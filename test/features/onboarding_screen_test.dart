import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/data/settings_repository.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

/// The real repository, counting how often onboarding is finished.
class _CountingSettings extends SettingsRepository {
  _CountingSettings(super.db, super.hlc, super.accounts);
  int calls = 0;

  @override
  Future<void> completeOnboarding({required String defaultCurrency}) {
    calls++;
    return super.completeOnboarding(defaultCurrency: defaultCurrency);
  }
}

void main() {
  testWidgets('tapping Start twice finishes onboarding once', (tester) async {
    late _CountingSettings settings;
    final c = makeContainer(
      overrides: [
        settingsRepositoryProvider.overrideWith(
          (ref) => settings = _CountingSettings(
            ref.watch(databaseProvider),
            ref.watch(hlcClockProvider),
            ref.watch(accountsRepositoryProvider),
          ),
        ),
      ],
    );
    await pumpQirsh(tester, c, phoneStorage: {'locale': 'en'});

    await tester.tap(find.byKey(const Key('defaultCurrency')));
    await settle(tester);
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'EGP',
    );
    await settle(tester);
    await tester.tap(find.widgetWithText(ListTile, 'EGP'));
    await settle(tester);
    // Two taps before the screen can redraw.
    await tester.tap(find.text('Start'));
    await tester.tap(find.text('Start'), warnIfMissed: false);
    await settle(tester);

    expect(settings.calls, 1);
  });
}
