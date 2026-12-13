import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calendar_day.dart';
import '../reminders/reminders_providers.dart';
import '../accounts/accounts_screen.dart';
import '../entries/entries_screen.dart';
import '../home/home_screen.dart';

/// The app's places and the floating navigation between them. Reports joins
/// when it is built.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  NavTab _tab = NavTab.home;

  @override
  void initState() {
    super.initState();
    // Entries deleted over 30 days ago are removed for good at each start
    // (ADR 0019). A failure leaves them for the next start.
    ref.read(entriesRepositoryProvider).purgeExpired().catchError((Object e) {
      debugPrint('Purge failed: $e');
      return 0;
    });
    // Occurrences that came round since the last start become Pending Entries
    // (ADR 0023). Idempotent, so a failure or a repeat does no harm.
    ref
        .read(recurringRepositoryProvider)
        .generateDue(CalendarDay.of(ref.read(clockProvider)()))
        .catchError((Object e) {
          debugPrint('Recurring Rules failed: $e');
          return 0;
        });
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the phone's Reminders equal to what is due (ADR 0024).
    ref.watch(reminderSyncProvider);
    return _scaffold(context);
  }

  Widget _scaffold(BuildContext context) => Scaffold(
    body: switch (_tab) {
      NavTab.accounts => const AccountsScreen(),
      NavTab.entries => const EntriesScreen(),
      _ => const HomeScreen(),
    },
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
