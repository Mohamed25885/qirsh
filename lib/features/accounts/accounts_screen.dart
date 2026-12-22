import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/rows.dart';
import '../../core/widgets/widgets.dart';
import '../../data/accounts_repository.dart';
import '../../data/providers.dart';
import '../../domain/account.dart';
import '../../domain/goal.dart';
import '../../domain/installment_plan.dart';
import '../../domain/money.dart';
import '../goals/goal_form_screen.dart';
import '../goals/goal_widgets.dart';
import '../goals/goals_providers.dart';
import '../goals/goals_screen.dart';
import '../installments/installment_plan_screen.dart';
import '../installments/installment_widgets.dart';
import '../installments/installments_providers.dart';
import '../installments/new_installment_screen.dart';
import 'account_display.dart';
import 'account_form_screen.dart';
import 'account_type_screen.dart';
import 'accounts_providers.dart';
import 'cash_wallet_sheet.dart';

/// The Accounts tab: Bank Accounts (with their Debit Cards), Credit Cards and
/// Cash Wallets, each with its balance, and buttons to add more.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(balancesProvider).value ?? [];
    final plans = ref.watch(installmentPlansProvider).value ?? const [];
    final planPayments =
        ref.watch(installmentPaymentsProvider).value ?? const [];
    final goals = ref.watch(goalProgressProvider);
    // A Goal under an Account that is gone is listed with the rest.
    final homes = {for (final b in balances) b.account.id};
    Widget section(String caption, AccountType type) {
      final rows = [
        for (final b in balances)
          if (b.account.type == type) b,
      ];
      if (rows.isEmpty) return const SizedBox.shrink();
      final theme = Theme.of(context);
      // Installment Plans show under the Credit Card they are charged to
      // (canvas row 19 `AccountsPlans`).
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionCaption(context.tr(caption)),
          InsetGroupedRows(children: [
            for (final b in rows) ...[
              _AccountTile(b),
              if (type == AccountType.creditCard)
                for (final p in plans)
                  if (p.accountId == b.account.id)
                    _PlanUnderCard(plan: p, payments: planPayments),
              for (final g in goals)
                if (g.goal.parentId == b.account.id) _GoalUnderAccount(g),
            ],
          ]),
          if (type == AccountType.cashWallet)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 10, 4, 0),
              child: Text(
                context.tr('walletsNote'),
                style: theme.textTheme.bodySmall!.copyWith(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('nav.accounts'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          section('bankAccounts', AccountType.bankAccount),
          section('creditCards', AccountType.creditCard),
          SectionCaption(context.tr('installmentPlans')),
          InsetGroupedRows(
            children: [
              for (final plan in plans) _PlanRow(plan),
              _NewRow(
                key: const Key('accountsNewInstallmentPlan'),
                label: context.tr('newInstallmentPlan'),
                onTap: () => Navigator.of(context).push(
                  MotionPageRoute<void>(
                    builder: (_) => const NewInstallmentScreen(),
                  ),
                ),
              ),
            ],
          ),
          section('cashWallets', AccountType.cashWallet),
          Row(
            children: [
              Expanded(child: SectionCaption(context.tr('goals'))),
              if (goals.isNotEmpty) const AllGoalsLink(),
            ],
          ),
          InsetGroupedRows(
            children: [
              for (final g in goals)
                if (!homes.contains(g.goal.parentId)) _GoalRow(g),
              _NewRow(
                key: const Key('accountsNewGoal'),
                label: context.tr('newGoal'),
                onTap: () => Navigator.of(context).push(
                  MotionPageRoute<void>(builder: (_) => const GoalFormScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Adding is a second action here, not the screen's one.
          PillButton(
            kind: PillKind.outlined,
            icon: Icons.add,
            onPressed: () => Navigator.of(context).push(
              MotionPageRoute<void>(builder: (_) => const AccountTypeScreen()),
            ),
            label: context.tr('addAccount'),
          ),
          ],
        ),
      ),
    );
  }
}

/// "+ New Installment Plan" and "+ New Goal", the last row of their section
/// (canvas `AccountsPlans`, `AccountsGoals`).
class _NewRow extends StatelessWidget {
  const _NewRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.add, color: primary, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge!.copyWith(
                    color: primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountTile extends ConsumerWidget {
  const _AccountTile(this.item);

  final AccountBalance item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = item.account;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final say = GoalText(context, ref);
    final isCredit = account.type == AccountType.creditCard;
    final isWallet = account.type == AccountType.cashWallet;
    final warn = account.type.warnsBelowZero(item.balance);
    return NavRow(
      key: Key('accountRow.${account.id}'),
      icon: accountIcon(account.type),
      title: accountName(context, account),
      titleTrailing: isWallet && account.isDefault
          ? const WalletDefaultTag()
          : null,
      // The balance sits under the name, not beside it, so a long amount never
      // squeezes the name on a small phone.
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MoneyText(
            item.balance,
            owed: account.type.owesBelowZero,
            style: theme.textTheme.bodyLarge,
          ),
          if (ref.watch(goalsUnderProvider)[account.id] case final held?) ...[
            Text(
              context.tr('goalsInAccount', args: [say.money(held)]),
              style: muted.copyWith(fontSize: 12),
            ),
            // What the bank says is there.
            Text(
              context.tr(
                'goalsTotal',
                args: [
                  say.money(
                    Money(
                      item.balance.minorUnits + held.minorUnits,
                      account.currency,
                    ),
                  ),
                ],
              ),
              style: muted.copyWith(fontSize: 12),
            ),
          ],
          if (warn)
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    context.tr('belowZeroWarning'),
                    style: muted.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
          if (isCredit) ...[
            Wrap(
              spacing: 4,
              children: [
                Text(context.tr('creditLimit'), style: muted),
                MoneyText(
                  Money(account.creditLimit!, account.currency),
                  style: muted,
                ),
              ],
            ),
            Text(
              '${context.tr('statementDay')} ${ref.digits('${account.statementDay}')}'
              ' · ${context.tr('dueDay')} ${ref.digits('${account.dueDay}')}',
              style: muted,
            ),
          ],
          for (final d in ref.watch(debitCardsFor(account.id)))
            Text(
              '${context.tr('debitCard')}: ${d.name} '
              '$ltrIsolateStart•••• ${ref.digits(d.last4)}$ltrIsolateEnd',
              style: muted,
            ),
        ],
      ),
      chevron: true,
      onTap: isWallet
          ? () => showCashWalletSheet(context, wallet: account)
          : () => Navigator.of(context).push(
              MotionPageRoute<void>(
                builder: (_) =>
                    AccountFormScreen(type: account.type, account: account),
              ),
            ),
    );
  }
}

/// One Installment Plan in the Accounts tab's Installment Plans section
/// (canvas row 19 `AccountsPlans`): its name and True Cost.
class _PlanRow extends ConsumerWidget {
  const _PlanRow(this.plan);

  final InstallmentPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final percent = percentText(
      ref.watch(plansTrueCostProvider)[plan.id]?.nominalPercent ?? 0,
    );
    return NavRow(
      key: Key('planRow.${plan.id}'),
      icon: Icons.percent,
      title: isolate(plan.name),
      subtitle: context.tr('trueCostLine', args: [percent]),
      chevron: true,
      onTap: () => Navigator.of(context).push(
        MotionPageRoute<void>(
          builder: (_) => InstallmentPlanScreen(planId: plan.id),
        ),
      ),
    );
  }
}

/// An Installment Plan indented under its Credit Card: its name, how many
/// Installments are left and what is still owed (canvas `AccountsPlans`).
class _PlanUnderCard extends ConsumerWidget {
  const _PlanUnderCard({required this.plan, required this.payments});

  final InstallmentPlan plan;
  final List<InstallmentPayment> payments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(
      fontSize: 12,
      color: scheme.onSurfaceVariant,
    );
    final left = installmentsLeft(plan, payments);
    final owed =
        ref.watch(plansOwedProvider)[plan.id] ?? Money(0, plan.currency);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final owedText = moneyShortLine(
      owed,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    return InkWell(
      key: Key('planUnderCard.${plan.id}'),
      onTap: () => Navigator.of(context).push(
        MotionPageRoute<void>(
          builder: (_) => InstallmentPlanScreen(planId: plan.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(52, 12, 16, 12),
        child: Row(
          children: [
            Icon(Icons.percent, size: 18, color: scheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isolate(plan.name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium!.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr(
                      'installmentPlanSub',
                      args: [ref.digits('$left'), ref.digits('${plan.months}')],
                    ),
                    style: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  '$owedText ${context.tr('owed')}',
                  style: theme.textTheme.bodyMedium!.copyWith(fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A Goal that sits under no Account: its name, what it holds, and what that
/// is in the target's currency when that is another.
class _GoalRow extends ConsumerWidget {
  const _GoalRow(this.progress);

  final GoalProgress progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = progress.converted ? progress.check?.saved : null;
    return NavRow(
      key: Key('goalRow.${progress.goal.id}'),
      icon: accountIcon(AccountType.goalAccount),
      title: isolate(progress.goal.name),
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MoneyText(
            progress.balance,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (saved != null)
            Text(GoalText(context, ref).money(saved, about: true)),
        ],
      ),
      onTap: () => openGoal(context, progress.goal.id),
    );
  }
}

/// A Goal indented under the Account it is kept in (canvas `AccountsGoals`).
class _GoalUnderAccount extends StatelessWidget {
  const _GoalUnderAccount(this.progress);

  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyMedium!.copyWith(fontSize: 14);
    return InkWell(
      key: Key('goalUnder.${progress.goal.id}'),
      onTap: () => openGoal(context, progress.goal.id),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(52, 12, 16, 12),
        child: Row(
          children: [
            Icon(
              accountIcon(AccountType.goalAccount),
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isolate(progress.goal.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: MoneyText(progress.balance, style: style),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
