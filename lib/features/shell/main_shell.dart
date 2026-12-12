import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../accounts/accounts_screen.dart';
import '../home/home_screen.dart';

/// The app's places and the floating navigation between them. Entries and
/// Reports join when they are built.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  NavTab _tab = NavTab.home;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: switch (_tab) {
      NavTab.accounts => const AccountsScreen(),
      _ => const HomeScreen(),
    },
    bottomNavigationBar: SafeArea(
      top: false,
      child: FloatingNavBar(
        tabs: const [NavTab.home, NavTab.accounts],
        selected: _tab,
        onSelected: (tab) => setState(() => _tab = tab),
      ),
    ),
  );
}
