import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/motion/page_route.dart';
import '../../core/widgets/qirsh_sheet.dart';
import '../../data/database.dart';
import '../../core/widgets/account_sheet.dart';
import '../../domain/account.dart';
import '../entries/add_entry_screen.dart';
import '../goals/goal_form_screen.dart';
import '../installments/new_installment_screen.dart';
import '../reading/scan_sheet.dart';
import '../split/split_screen.dart';
import '../trips/trip_form_screen.dart';

/// The "+" Add menu (canvas row 19 `AddMenu`).
Future<void> showAddMenuSheet(BuildContext context, {required Account account}) =>
    showQirshSheet<void>(
      context,
      title: context.tr('add'),
      builder: (_) => AddMenuSheet(account: account),
    );

class AddMenuSheet extends ConsumerWidget {
  const AddMenuSheet({super.key, required this.account});

  /// The Account a new Expense starts on (the Default Currency's default
  /// Cash Wallet).
  final Account account;

  void _go(BuildContext context, Widget page) {
    final nav = Navigator.of(context);
    nav.pop();
    nav.push(MotionPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          _MenuRow(
            key: const Key('addMenu.expense'),
            icon: Icons.add,
            title: context.tr('addMenuExpense'),
            subtitle: context.tr('addMenuExpenseSub'),
            onTap: () => _go(context, AddEntryScreen(account: account)),
          ),
          _MenuRow(
            key: const Key('addMenu.scan'),
            icon: Icons.document_scanner_outlined,
            title: context.tr('scan.title'),
            subtitle: context.tr('scan.sub'),
            onTap: () {
              // The scan sheet takes this one's place.
              final under = Navigator.of(context)..pop();
              showScanSheet(under.context, ref);
            },
          ),
          _MenuRow(
            key: const Key('addMenu.split'),
            icon: Icons.group_outlined,
            title: context.tr('splitBill'),
            subtitle: context.tr('splitBillSub'),
            onTap: () => openSplit(context, ref),
          ),
          _MenuRow(
            key: const Key('addMenu.installment'),
            icon: Icons.percent,
            title: context.tr('newInstallmentPlan'),
            subtitle: context.tr('newInstallmentPlanSub'),
            onTap: () => _go(context, const NewInstallmentScreen()),
          ),
          _MenuRow(
            key: const Key('addMenu.goal'),
            icon: accountIcon(AccountType.goalAccount),
            title: context.tr('newGoal'),
            subtitle: context.tr('newGoalSub'),
            onTap: () => _go(context, const GoalFormScreen()),
          ),
          _MenuRow(
            key: const Key('addMenu.trip'),
            icon: Icons.flight_takeoff,
            title: context.tr('newTrip'),
            subtitle: context.tr('newTripSub'),
            onTap: () => _go(context, const TripFormScreen()),
          ),
          const SizedBox(height: 14),
          Text(
            context.tr('addMenuFooter'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall!.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              spacing: 12,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: scheme.primary),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall!.copyWith(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
