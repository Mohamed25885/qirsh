import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/motion/page_route.dart';
import '../../core/receipt_photos.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/receipt_reading.dart';
import '../inbox/bank_messages.dart';
import '../inbox/inbox_providers.dart';
import '../inbox/inbox_screen.dart';
import '../inbox/quick_lines_reader.dart';
import '../reading/reading_card.dart';
import '../models/model_controller.dart';
import '../reading/reading_queue.dart';
import '../reminders/reminders_providers.dart';
import '../accounts/accounts_screen.dart';
import '../entries/edit_entry_screen.dart';
import '../entries/entries_providers.dart';
import '../entries/entries_screen.dart';
import '../entries/suggested_currency.dart';
import '../goals/goal_screen.dart';
import '../goals/goal_use.dart';
import '../goals/goals_providers.dart';
import '../home/home_screen.dart';
import '../budgets/budgets_providers.dart';
import '../reports/reports_screen.dart';
import '../trips/trip_mode.dart';
import '../trips/trip_mode_screen.dart';

/// The app's places and the floating navigation between them.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  NavTab _tab = NavTab.home;

  @override
  void initState() {
    super.initState();
    _start();
    WidgetsBinding.instance.addObserver(this);
    ref
        .read(reminderSchedulerProvider)
        .onTapped(goal: _openGoal, reading: _openReading)
        .catchError((Object e) {
          debugPrint('Listening for notification taps failed: $e');
        });
  }

  /// A tapped notification opens its Goal, unless it is gone by now. The App
  /// Lock lies over it all the same.
  Future<void> _openGoal(String id) async {
    if (!mounted) return;
    final goals = await ref.read(goalsProvider.future);
    if (!mounted || !goals.any((g) => g.goal.id == id)) return;
    await Navigator.of(context)
        .push(MotionPageRoute<void>(builder: (_) => GoalScreen(goalId: id)));
  }

  /// "Your receipt is ready" opens its Entry in the full form, to check and
  /// correct; one that needs filling in opens the Add form (ADR 0061).
  Future<void> _openReading(String id) async {
    if (!mounted) return;
    // Asked of the database: a provider no screen is watching answers with
    // what it knew before, or never.
    final entry =
        (await ref.read(entriesRepositoryProvider).watchPending().first)
            .where((e) => e.id == id)
            .firstOrNull;
    final job = (await ref.read(readingJobsRepositoryProvider).watch().first)
        .where((j) => j.id == id)
        .firstOrNull;
    if (!mounted) return;
    if (job != null && job.state == ReadingState.partial) {
      return openReadJob(context, ref, job);
    }
    await Navigator.of(context).push(
      MotionPageRoute<void>(
        builder: (_) =>
            entry == null ? const InboxScreen() : EditEntryScreen(entry: entry),
      ),
    );
  }

  /// Android may close Qirsh while its camera is open. The photo then waits
  /// here, or it would stay behind unencrypted.
  Future<void> _keepLostPhoto() async {
    final queue = ref.read(readingQueueProvider);
    try {
      final photo = await ref.read(receiptPhotosProvider).lost();
      if (photo != null) await queue.add(photo);
    } on Object catch (e) {
      debugPrint('Getting back a photo failed: ${e.runtimeType}');
    }
  }

  Future<void> _start() async {
    final entries = ref.read(entriesRepositoryProvider);
    final catchUp = ref.read(catchUpProvider);
    try {
      // First, so that no change made from here on is older than the data,
      // whatever the phone's clock says (ADR 0044).
      await ref.read(mergeRepositoryProvider).observeNewest();
      // Entries deleted over 30 days ago are removed for good at each start
      // (ADR 0019). A failure leaves them for the next start.
      await entries.purgeExpired();
    } on Object catch (e) {
      debugPrint('Purge failed: $e');
    }
    await catchUp();
    // A model that arrived while Qirsh was closed is checked now (ADR 0063).
    if (mounted && await ref.read(modelBetaProvider.future) && mounted) {
      ref.read(modelProvider);
    }
    // Receipts the app was closed on are read now (ADR 0061).
    if (mounted) await _keepLostPhoto();
    if (mounted) ref.read(readingQueueProvider).run();
    if (mounted) await ref.read(quickLinesReaderProvider).readNew(context.tr);
    if (mounted) await ref.read(bankMessagesProvider).readNew(context.tr);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref.read(catchUpProvider)();
    // The lines typed outside Qirsh (ADR 0067).
    ref.read(quickLinesReaderProvider).readNew(context.tr);
    // The bank SMS that came while Qirsh was away (ADR 0058).
    ref.read(bankMessagesProvider).readNew(context.tr);
    ref.read(readingQueueProvider).run();
    // A Pending Entry dated ahead joins the Inbox once its day comes (ADR 0023).
    ref.invalidate(pendingEntriesProvider);
    ref.invalidate(pendingCountProvider);
    // The day, and with it the month and the Trip, may have changed; and the
    // country.
    ref.invalidate(currentMonthDayProvider);
    ref.invalidate(suggestedCurrencyProvider);
    // A new day, or a network at last: the currency list's rates.
    ref.invalidate(dailyRatesProvider);
    // Plan again from the new day (ADR 0024); an unchanged plan isn't resent.
    ref.invalidate(reminderPlanProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the phone's Reminders equal to what is due (ADR 0024).
    ref.watch(reminderSyncProvider);
    ref.watch(readingSweepProvider);
    // Kept alive, so an Entry made on Home is still new when Entries opens.
    ref.listen(entryChangesProvider, (_, _) {});
    ref.listen(dailyRatesProvider, (_, _) {});
    return TripStartListener(child: _scaffold(context));
  }

  Widget _scaffold(BuildContext context) {
    // Trip Mode takes Home's place, with no way into home life but its Home
    // button (canvas Trip).
    final trip = _tab == NavTab.home ? ref.watch(tripModeProvider) : null;
    return Scaffold(
      // The tab's content fades through when the tab changes.
      body: FadeThroughSwitcher(
        id: trip != null ? trip.id : _tab,
        child: switch (_tab) {
          NavTab.accounts => const AccountsScreen(),
          NavTab.entries => const EntriesScreen(),
          NavTab.reports => const ReportsScreen(),
          _ when trip != null => TripModeScreen(trip: trip),
          _ => const HomeScreen(),
        },
      ),
      bottomNavigationBar: trip != null
          ? null
          : SafeArea(
              top: false,
              child: FloatingNavBar(
                selected: _tab,
                onSelected: (tab) => setState(() => _tab = tab),
              ),
            ),
    );
  }
}
