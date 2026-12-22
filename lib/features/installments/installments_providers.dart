import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/entries_repository.dart';
import '../../data/providers.dart';
import '../../domain/installment.dart';
import '../../domain/installment_fee.dart';
import '../../domain/installment_plan.dart';
import '../../domain/money.dart';
import '../../domain/obligation.dart';

/// Every live Installment Plan, oldest first (ADR 0038).
final installmentPlansProvider = StreamProvider<List<InstallmentPlan>>(
  (ref) => ref.watch(installmentsRepositoryProvider).watchPlans(),
);

/// Every live Installment payment (ADR 0038).
final installmentPaymentsProvider = StreamProvider<List<InstallmentPayment>>(
  (ref) => ref.watch(installmentsRepositoryProvider).watchPayments(),
);

/// What each plan still owes, by plan id: its Installments, its commission and
/// its fees, less everything paid (ADR 0038, 0041).
final plansOwedProvider = Provider<Map<String, Money>>((ref) {
  final plans = ref.watch(installmentPlansProvider).value ?? const [];
  final payments = ref.watch(installmentPaymentsProvider).value ?? const [];
  final fees = ref.watch(installmentFeesProvider).value ?? const [];
  final feePayments =
      ref.watch(installmentFeePaymentsProvider).value ?? const [];
  return {
    for (final p in plans)
      p.id: installmentPlanOwed(
        p,
        payments,
        fees: fees,
        feePayments: feePayments,
      ),
  };
});

/// The True Cost of each plan over its real due dates, by plan id (ADR 0038).
final plansTrueCostProvider = Provider<Map<String, TrueCost>>((ref) {
  final accounts = ref.watch(balancesProvider).value ?? const [];
  final dueDays = {for (final b in accounts) b.account.id: b.account.dueDay};
  return {
    for (final p in ref.watch(installmentPlansProvider).value ?? const [])
      p.id: planTrueCost(p, cardDueDay: dueDays[p.accountId]),
  };
});

/// The plan with [id], or null when it isn't loaded or was deleted.
final installmentPlanProvider = Provider.family<InstallmentPlan?, String>(
  (ref, id) => (ref.watch(installmentPlansProvider).value ?? const [])
      .where((p) => p.id == id)
      .firstOrNull,
);

/// The plan each waiting charge belongs to, by the id of its Pending Entry:
/// an Installment's Entry names its plan, a fee's or commission's doesn't.
final chargePlansProvider = Provider<Map<String, InstallmentPlan>>((ref) {
  final fees = ref.watch(installmentFeesProvider).value ?? const [];
  return {
    for (final p in ref.watch(installmentPlansProvider).value ?? const [])
      for (final charge in planCharges(
        plan: p,
        fees: fees,
        cardDueDay: null,
        payments: const [],
      ))
        EntriesRepository.chargeEntryId(p.id, charge): p,
  };
});

/// The plan that an Entry pays a charge of, or would once confirmed; null for
/// any other Entry.
final planPaidByProvider =
    Provider.family<InstallmentPlan?, ({String entryId, String? planId})>((
      ref,
      e,
    ) {
      final planId =
          e.planId ??
          (ref.watch(installmentFeePaymentsProvider).value ?? const [])
              .where((p) => p.entryId == e.entryId)
              .firstOrNull
              ?.planId;
      return planId == null
          ? ref.watch(chargePlansProvider)[e.entryId]
          : ref.watch(installmentPlanProvider(planId));
    });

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
