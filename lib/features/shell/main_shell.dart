import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../accounts/accounts_screen.dart';
import '../entries/entries_screen.dart';
import '../home/home_screen.dart';
import '../inbox/import_listener.dart';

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
  }

  @override
  Widget build(BuildContext context) => ImportListener(
    child: Scaffold(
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
    ),
  );
}
