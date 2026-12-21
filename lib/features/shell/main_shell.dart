import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/motion.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../inbox/inbox_providers.dart';
import '../reminders/reminders_providers.dart';
import '../accounts/accounts_screen.dart';
import '../entries/entries_providers.dart';
import '../entries/entries_screen.dart';
import '../home/home_screen.dart';

/// The app's places and the floating navigation between them. Reports joins
/// when it is built.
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
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    ref.read(catchUpProvider)();
    // A Pending Entry dated ahead joins the Inbox once its day comes (ADR 0023).
    ref.invalidate(pendingEntriesProvider);
    ref.invalidate(pendingCountProvider);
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
    // Kept alive, so an Entry made on Home is still new when Entries opens.
    ref.listen(entryChangesProvider, (_, _) {});
    return _scaffold(context);
  }

  Widget _scaffold(BuildContext context) => Scaffold(
    // The tab's content fades through when the tab changes.
    body: FadeThroughSwitcher(
      id: _tab,
      child: switch (_tab) {
        NavTab.accounts => const AccountsScreen(),
        NavTab.entries => const EntriesScreen(),
        _ => const HomeScreen(),
      },
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: FloatingNavBar(
        tabs: const [NavTab.home, NavTab.entries, NavTab.accounts],
        selected: _tab,
        onSelected: (tab) => setState(() => _tab = tab),
      ),
    ),
  );
}
