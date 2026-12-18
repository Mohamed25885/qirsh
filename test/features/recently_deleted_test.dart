import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/data/accounts_repository.dart';
import 'package:qirsh/data/providers.dart';
import 'package:qirsh/domain/calendar_day.dart';
import 'package:qirsh/domain/money.dart';
import 'package:qirsh/features/entries/entries_providers.dart';

import '../helpers.dart';
import '../widget_helpers.dart';

void main() {
  late ProviderContainer c;
  late FakeClock clock;

  Future<void> open(WidgetTester tester, String locale) async {
    clock = FakeClock();
    c = makeContainer(clock: clock);
    await tester.runAsync(() async {
      await c
          .read(settingsRepositoryProvider)
          .completeOnboarding(defaultCurrency: 'EGP');
      final repo = c.read(entriesRepositoryProvider);
      final categories = await latest(c, categoriesProvider.future);
      final id = await repo.logExpense(
        title: 'Lunch',
        accountId: AccountsRepository.cashWalletId('EGP'),
        amount: Money(8500, 'EGP'),
        categoryId: categories.first.id,
        paidDate: CalendarDay(2026, 12, 12),
      );
      await repo.delete(id);
    });
  }

  Future<void> show(
    WidgetTester tester,
    String locale,
    Duration later, {
    bool indic = false,
  }) async {
    clock.now = clock.now.add(later);
    await pumpQirsh(
      tester,
      c,
      textScale: 1.3,
      phoneStorage: {'locale': locale, 'arabicIndicDigits': indic},
    );
    await tester.tap(find.byTooltip(locale == 'en' ? 'Entries' : 'القيود'));
    await settle(tester);
    await tester.tap(
      find.byTooltip(locale == 'en' ? 'Recently deleted' : 'المحذوفة مؤخرًا'),
    );
    await settle(tester);
  }

  testWidgets('each row says how many days are left, in English', (
    tester,
  ) async {
    await open(tester, 'en');
    await show(tester, 'en', const Duration(days: 7, hours: 1));
    expect(find.text('Deleted for good in 22 days'), findsOneWidget);
  });

  testWidgets('1 day reads singular and the last 24 hours read today', (
    tester,
  ) async {
    await open(tester, 'en');
    await show(tester, 'en', const Duration(days: 28, hours: 12));
    expect(find.text('Deleted for good in 1 day'), findsOneWidget);
  });

  testWidgets('0 days left says today', (tester) async {
    await open(tester, 'en');
    await show(tester, 'en', const Duration(days: 29, hours: 6));
    expect(find.text('Deleted for good today'), findsOneWidget);
  });

  testWidgets('in Arabic the count follows the phone digits', (tester) async {
    await open(tester, 'ar');
    await show(tester, 'ar', const Duration(days: 7, hours: 1), indic: true);
    expect(find.textContaining('بعد ٢٢'), findsOneWidget);
  });
}
