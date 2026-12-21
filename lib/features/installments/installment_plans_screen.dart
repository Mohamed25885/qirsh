import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/digits.dart';
import '../../core/format_money.dart';
import '../../core/motion/page_route.dart';
import '../../core/number_marks.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/installment_plan.dart';
import '../../domain/money.dart';
import '../entries/entries_feed.dart';
import 'installment_plan_screen.dart';
import 'installment_widgets.dart';
import 'installments_providers.dart';
import 'new_installment_screen.dart';

/// Settings → Manage → Installment Plans: every live plan with what is still
/// owed and its True Cost, and a pill to add one (ADR 0038).
class InstallmentPlansScreen extends ConsumerWidget {
  const InstallmentPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(installmentPlansProvider).value ?? const [];
    final payments = ref.watch(installmentPaymentsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('installmentPlans'))),
      body: Column(
        children: [
          Expanded(
            child: plans.isEmpty
                ? emptyNote(context, 'noInstallmentPlans')
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    children: [
                      InsetGroupedRows(
                        children: [
                          for (final p in plans)
                            _PlanListRow(plan: p, payments: payments),
                        ],
                      ),
                    ],
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: PillButton(
                key: const Key('addInstallmentPlan'),
                label: context.tr('newInstallmentPlan'),
                onPressed: () => Navigator.of(context).push(
                  MotionPageRoute<void>(
                    builder: (_) => const NewInstallmentScreen(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanListRow extends ConsumerWidget {
  const _PlanListRow({required this.plan, required this.payments});

  final InstallmentPlan plan;
  final List<InstallmentPayment> payments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall!.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final owed =
        ref.watch(plansOwedProvider)[plan.id] ?? Money(0, plan.currency);
    final left = installmentsLeft(plan, payments);
    final percent = percentText(
      ref.watch(plansTrueCostProvider)[plan.id]?.nominalPercent ?? 0,
    );
    final locale = Localizations.localeOf(context).toLanguageTag();
    final owedText = moneyShortLine(
      owed,
      locale,
      arabicIndic: ref.arabicIndic,
      marks: ref.marks,
    );
    return InkWell(
      key: Key('planListRow.${plan.id}'),
      onTap: () => Navigator.of(context).push(
        MotionPageRoute<void>(
          builder: (_) => InstallmentPlanScreen(planId: plan.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.percent, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isolate(plan.name),
                    style: theme.textTheme.bodyLarge!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr(
                      'installmentPlanSub',
                      args: [ref.digits('$left'), ref.digits('${plan.months}')],
                    ),
                    style: muted,
                  ),
                  Text(
                    context.tr('trueCostLine', args: [percent]),
                    style: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  '$owedText ${context.tr('owed')}',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
