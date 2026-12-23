import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion/motion.dart';
import '../../data/accounts_repository.dart';
import '../../data/database.dart';
import '../../data/entries_repository.dart';
import '../../data/providers.dart';
import '../../data/rates_repository.dart';
import '../../domain/account.dart';
import '../../domain/calendar_day.dart';
import '../../domain/entry_item.dart';
import '../../domain/ledger.dart';
import '../../domain/rate.dart';
import '../budgets/budgets_providers.dart';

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

/// The Entries that just came or went, and when, for the feed's motion: a new
/// one drops in and glows, a deleted one slides out. The first load is not a
/// change, and a change is forgotten after a few seconds.
class EntryChanges {
  const EntryChanges({this.added = const {}, this.removed = const {}});

  final Map<String, DateTime> added;
  final Map<String, DateTime> removed;

  // Outlives the window, so a change is still known while it is news.
  static final _memory = Motion.recentEntryWindow * 2.5;

  /// Whether [id] is in [at] from within [Motion.recentEntryWindow]: still news.
  static bool recent(Map<String, DateTime> at, String id, DateTime now) {
    final t = at[id];
    return t != null && now.difference(t) < Motion.recentEntryWindow;
  }
}

class EntryChangesNotifier extends Notifier<EntryChanges> {
  Set<String>? _seen;
  EntryChanges _last = const EntryChanges();

  @override
  EntryChanges build() {
    final items = ref.watch(entryItemsProvider).value;
    if (items == null) return _last;
    final ids = {for (final e in items) e.id};
    final seen = _seen;
    _seen = ids;
    if (seen == null) return _last;
    final came = ids.difference(seen);
    final went = seen.difference(ids);
    if (came.isEmpty && went.isEmpty) return _last;
    final now = ref.read(clockProvider)();
    Map<String, DateTime> keep(Map<String, DateTime> at, Set<String> ids) => {
      for (final MapEntry(:key, :value) in at.entries)
        if (now.difference(value) < EntryChanges._memory) key: value,
      for (final id in ids) id: now,
    };
    return _last = EntryChanges(
      added: keep(_last.added, came),
      removed: keep(_last.removed, went),
    );
  }
}

final entryChangesProvider =
    NotifierProvider<EntryChangesNotifier, EntryChanges>(
      EntryChangesNotifier.new,
    );

/// Entries deleted within the last 30 days, which can be restored.
final deletedEntriesProvider = StreamProvider<List<EntryItem>>(
  (ref) => ref.watch(entriesRepositoryProvider).watchDeleted(),
);

/// The Entries tab's views.
enum EntriesView { daily, calendar, monthly }

/// What the Entries tab shows: the view, the filters and the search text, and
/// the Calendar's month and picked day.
class EntriesQuery {
  const EntriesQuery({
    this.view = EntriesView.daily,
    this.filter = const EntryFilter(),
    this.text = '',
    this.month,
    this.day,
  });

  final EntriesView view;
  final EntryFilter filter;
  final String text;

  /// The Calendar's month by its first day. Null: this month.
  final CalendarDay? month;

  /// The day picked in the Calendar. Null: the whole month.
  final CalendarDay? day;
}

class EntriesQueryNotifier extends Notifier<EntriesQuery> {
  @override
  EntriesQuery build() => const EntriesQuery();

  void _set({
    EntriesView? view,
    EntryFilter? filter,
    String? text,
    CalendarDay? Function()? month,
    CalendarDay? Function()? day,
  }) => state = EntriesQuery(
    view: view ?? state.view,
    filter: filter ?? state.filter,
    text: text ?? state.text,
    month: month == null ? state.month : month(),
    day: day == null ? state.day : day(),
  );

  void setView(EntriesView view) => _set(view: view);

  void setFilter(EntryFilter filter) => _set(filter: filter);

  void setText(String text) => _set(text: text);

  /// Opens [month] in the Calendar, with no day picked. This month is kept as
  /// "this month", so the Calendar moves on with the date.
  void openMonth(CalendarDay month) {
    final now = ref.read(currentMonthDayProvider).firstOfMonth;
    _set(
      view: EntriesView.calendar,
      month: () => month == now ? null : month,
      day: () => null,
    );
  }

  /// Picks [day] in the Calendar, or lets it go when it was picked already.
  void toggleDay(CalendarDay day) =>
      _set(day: () => state.day == day ? null : day);

  /// Shows every Entry with Tag [id], whatever the tab was narrowed to.
  void showTag(String id) =>
      state = EntriesQuery(filter: EntryFilter(tagId: id));
}

/// The Entries tab's view, filters and search, kept while the user moves between
/// tabs.
final entriesQueryProvider =
    NotifierProvider<EntriesQueryNotifier, EntriesQuery>(
      EntriesQueryNotifier.new,
    );

/// Home's money in, money out and External inflows for the current calendar
/// month, in the Default Currency. Empty until onboarding is done.
// shortcut: this calendar month only; Home's Today / Week / Month chips have
// no ticket yet.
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

/// The default Cash Wallet of the Default Currency: Expenses are logged from
/// it (ADR 0036).
final homeWalletProvider = Provider<AccountBalance?>((ref) {
  final currency = ref.watch(settingsProvider).value?.defaultCurrency;
  final wallets = [
    for (final b in ref.watch(balancesProvider).value ?? <AccountBalance>[])
      if (b.account.type == AccountType.cashWallet &&
          b.account.currency == currency)
        b,
  ];
  return wallets.where((b) => b.account.isDefault).firstOrNull ??
      wallets.firstOrNull;
});

/// The Accounts the others' money can come into: nobody pays a friend onto
/// their Credit Card.
List<AccountBalance> paybackAccounts(List<AccountBalance> accounts) => [
  for (final b in accounts)
    if (b.account.type != AccountType.creditCard) b,
];
