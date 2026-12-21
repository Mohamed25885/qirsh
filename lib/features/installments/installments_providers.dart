import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../domain/installment_fee.dart';
import '../../domain/installment_plan.dart';
import '../../domain/money.dart';

/// Every live Installment Plan, oldest first (ADR 0038).
final installmentPlansProvider = StreamProvider<List<InstallmentPlan>>(
  (ref) => ref.watch(installmentsRepositoryProvider).watchPlans(),
);

/// Every live Installment payment (ADR 0038).
final installmentPaymentsProvider = StreamProvider<List<InstallmentPayment>>(
  (ref) => ref.watch(installmentsRepositoryProvider).watchPayments(),
);

/// What each plan still owes, by plan id: its schedule's total less
/// everything paid, never below zero (ADR 0038).
final plansOwedProvider = Provider<Map<String, Money>>((ref) {
  final plans = ref.watch(installmentPlansProvider).value ?? const [];
  final payments = ref.watch(installmentPaymentsProvider).value ?? const [];
  return {
    for (final p in plans) p.id: installmentPlanOwed(p, payments),
  };
});

/// The plan with [id], or null when it isn't loaded or was deleted.
final installmentPlanProvider = Provider.family<InstallmentPlan?, String>(
  (ref, id) => (ref.watch(installmentPlansProvider).value ?? const [])
      .where((p) => p.id == id)
      .firstOrNull,
);

/// The payments toward the plan [id].
final planPaymentsProvider = Provider.family<List<InstallmentPayment>, String>(
  (ref, id) => [
    for (final p in ref.watch(installmentPaymentsProvider).value ?? const [])
      if (p.planId == id) p,
  ],
);

/// Every live fee (ADR 0041).
final installmentFeesProvider = StreamProvider<List<InstallmentFee>>(
  (ref) => ref.watch(installmentsRepositoryProvider).watchFees(),
);

/// Every live fee payment (ADR 0041).
final installmentFeePaymentsProvider = StreamProvider<List<FeePayment>>(
  (ref) => ref.watch(installmentsRepositoryProvider).watchFeePayments(),
);

/// The fees of the plan [id].
final planFeesProvider = Provider.family<List<InstallmentFee>, String>(
  (ref, id) => [
    for (final f in ref.watch(installmentFeesProvider).value ?? const [])
      if (f.planId == id) f,
  ],
);

/// The fee payments of the plan [id].
final planFeePaymentsProvider = Provider.family<List<FeePayment>, String>(
  (ref, id) => [
    for (final p in ref.watch(installmentFeePaymentsProvider).value ?? const [])
      if (p.planId == id) p,
  ],
);
