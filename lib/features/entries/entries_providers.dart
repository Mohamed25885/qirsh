import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';
import '../../data/rates_repository.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/ledger.dart';
import '../../domain/rate.dart';

/// Every Category, live, for the Expense form.
final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(categoriesRepositoryProvider).watchAll(),
);

/// Every Tag, live, for the Entry forms and the Entries filters.
final tagsProvider = StreamProvider<List<Tag>>(
  (ref) => ref.watch(tagsRepositoryProvider).watchAll(),
);

/// Every live Entry, live, newest Paid Date first.
final entryItemsProvider = StreamProvider<List<EntryItem>>(
  (ref) => ref.watch(entriesRepositoryProvider).watchEntries(),
);

/// Entries deleted within the last 30 days, which can be restored.
final deletedEntriesProvider = StreamProvider<List<EntryItem>>(
  (ref) => ref.watch(entriesRepositoryProvider).watchDeleted(),
);

/// What the Entries tab is narrowed to: the filters, and the search text.
class EntriesQuery {
  const EntriesQuery({this.filter = const EntryFilter(), this.text = ''});

  final EntryFilter filter;
  final String text;

  EntriesQuery copyWith({EntryFilter? filter, String? text}) =>
      EntriesQuery(filter: filter ?? this.filter, text: text ?? this.text);
}

class EntriesQueryNotifier extends Notifier<EntriesQuery> {
  @override
  EntriesQuery build() => const EntriesQuery();

  void setFilter(EntryFilter filter) => state = state.copyWith(filter: filter);

  void setText(String text) => state = state.copyWith(text: text);
}

/// The Entries tab's filters and search, kept while the user moves between
/// tabs.
final entriesQueryProvider =
    NotifierProvider<EntriesQueryNotifier, EntriesQuery>(
      EntriesQueryNotifier.new,
    );

/// Home's money in, money out and External inflows for the current calendar
/// month, in the Default Currency. Empty until onboarding is done.
// shortcut: this calendar month only; Home's Today / Week / Month chips and
// other currencies come with Reports.
final thisMonthCashFlowProvider = StreamProvider<CashFlow?>((ref) {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  if (currency == null) return Stream.value(null);
  final today = CalendarDay.of(ref.watch(clockProvider)());
  return ref
      .watch(entriesRepositoryProvider)
      .watchCashFlow(currency, today.firstOfMonth, today.firstOfNextMonth);
});

/// The latest Expenses in one currency, to link a Refund to.
final recentExpensesProvider =
    StreamProvider.family<List<ExpenseSummary>, String>(
      (ref, currency) =>
          ref.watch(entriesRepositoryProvider).watchRecentExpenses(currency),
    );

/// The latest rate from the Default Currency to the Display Currency, for the
/// equivalent shown next to Home's totals (ADR 0004). Null when no Display
/// Currency is set or no rate is known.
final displayRateProvider = FutureProvider<RateLookup?>((ref) {
  final settings = ref.watch(settingsProvider).value;
  final display = settings?.displayCurrency;
  if (display == null) return null;
  return ref
      .watch(ratesRepositoryProvider)
      .latest(settings!.defaultCurrency, display);
});

/// What the Add Entry form asks for: the Day's Rate that converts [from] into
/// [to] on [day].
typedef DayRateKey = ({String from, String to, CalendarDay day});

/// The Day's Rate for an Entry being added: fetched, or the closest cached
/// rate marked stale. Null when there is none and the user must type one.
final dayRateProvider = FutureProvider.autoDispose.family<DayRate?, DayRateKey>(
  (ref, key) =>
      ref.watch(ratesRepositoryProvider).dayRate(key.from, key.to, key.day),
);
