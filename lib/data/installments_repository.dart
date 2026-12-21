import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/exchange_rate_snapshot.dart';
import '../domain/hlc.dart';
import '../domain/installment.dart';
import '../domain/installment_fee.dart';
import '../domain/installment_plan.dart';
import '../domain/money.dart';
import '../domain/obligation.dart';
import '../domain/rate.dart';
import '../domain/recurrence.dart';
import 'database.dart';
import 'accounts_repository.dart';
import 'entries_repository.dart';
import 'tables.dart';

/// Installment Plans, their payments and the Pending Entries their
/// Installments make (ADR 0038).
class InstallmentsRepository {
  InstallmentsRepository(this._db, this._hlc, this._entries);

  final AppDatabase _db;
  final HlcClock _hlc;
  final EntriesRepository _entries;

  static const _uuid = Uuid();

  /// The fixed id of the Pending Entry for Installment [index] of [planId]:
  /// the same on every phone, so Merge sees one Entry (ADR 0009, 0038).
  static String pendingEntryId(String planId, int index) =>
      stableId('installment/$planId/$index');

  /// Saves a new plan and returns its id. [principal] must be in the charged
  /// Account's currency. Installments already due are made Pending at once.
  Future<String> addPlan({
    required String name,
    required Money principal,
    required int rateBp,
    required FinancingMethod method,
    required int months,
    required CalendarDay firstDue,
    required String accountId,
    RateBasis rateBasis = RateBasis.annual,
    Money? purchase,
    CalendarDay? purchaseDate,
    ExchangeRateSnapshot? exchangeRate,
    SchedulePolicy policy = SchedulePolicy.simple,
  }) async {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError.value(name, 'name');
    // Throws ArgumentError for impossible terms.
    installmentScheduleFor(
      InstallmentTerms(
        principal: principal,
        method: method,
        rateBp: rateBp,
        rateBasis: rateBasis,
        months: months,
      ),
    );
    // A plan charged to a currency's Cash Wallet: make the wallet if this is
    // the first time the currency is used, as an Entry does (ADR 0036).
    if (accountId == AccountsRepository.cashWalletId(principal.currency)) {
      await AccountsRepository(_db, _hlc).ensureCashWallet(principal.currency);
    }
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId) & a.deleted.not())).getSingleOrNull();
    if (account == null || account.currency != principal.currency) {
      throw ArgumentError.value(accountId, 'accountId');
    }
    // A cross-currency plan needs the purchase, its date and its rate; a
    // same-currency one has none of them (ADR 0039).
    if (purchase != null) {
      if (purchase.currency == principal.currency) {
        throw ArgumentError.value(
          purchase,
          'purchase',
          'Same as the repayment currency',
        );
      }
      if (purchaseDate == null) throw ArgumentError.notNull('purchaseDate');
      if (exchangeRate == null) {
        throw ArgumentError.notNull('exchangeRate');
      }
    } else if (exchangeRate != null || purchaseDate != null) {
      throw ArgumentError('A same-currency plan has no purchase or rate');
    }
    final id = _uuid.v4();
    await _db
        .into(_db.installmentPlans)
        .insert(
          InstallmentPlansCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            name: clean,
            principal: principal.minorUnits,
            currency: principal.currency,
            rateBp: rateBp,
            rateType: method,
            rateBasis: Value(rateBasis),
            months: months,
            firstDue: firstDue.toString(),
            accountId: accountId,
            purchaseAmount: Value(purchase?.minorUnits),
            purchaseCurrency: Value(purchase?.currency),
            purchaseDate: Value(purchaseDate?.toString()),
            exchangeRate: Value(exchangeRate?.rate.toString()),
            exchangeRateKind: Value(exchangeRate?.kind),
            exchangeRateEffectiveDate: Value(
              exchangeRate?.effectiveDate.toString(),
            ),
            exchangeRateRecordedDate: Value(
              exchangeRate?.recordedDate.toString(),
            ),
            policyKind: Value(policy.kind),
            requestDate: Value(policy.requestDate?.toString()),
            graceDaysPrincipal: Value(policy.graceDaysPrincipal),
            graceDaysCommission: Value(policy.graceDaysCommission),
          ),
        );
    await generateDue(CalendarDay.of(_hlc.now));
    await generateFeeDue(CalendarDay.of(_hlc.now));
    return id;
  }

  /// Every live fee, updating live.
  Stream<List<InstallmentFee>> watchFees() =>
      (_db.select(_db.installmentFees)..where((f) => f.deleted.not()))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                InstallmentFee(
                  id: r.id,
                  planId: r.planId,
                  kind: r.kind,
                  label: r.label,
                  amount: Money(r.amount, r.currency),
                  timing: r.timing,
                  recurrence: r.unit == null
                      ? null
                      : Recurrence(r.unit!, r.every ?? 1),
                ),
            ],
          );

  /// Every live fee payment, updating live.
  Stream<List<FeePayment>> watchFeePayments() =>
      (_db.select(_db.installmentFeePayments)..where((p) => p.deleted.not()))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                FeePayment(
                  id: r.id,
                  planId: r.planId,
                  feeId: r.feeId,
                  occurrenceIndex: r.occurrenceIndex,
                  amount: Money(r.amount, r.currency),
                  accountId: r.accountId,
                  paidDate: CalendarDay.parse(r.paidDate),
                  entryId: r.entryId,
                ),
            ],
          );

  /// Adds a fee to a plan. Throws [ArgumentError] for a recurring fee with no
  /// recurrence, or an amount that is not above zero.
  Future<String> addFee({
    required String planId,
    required FeeKind kind,
    required String label,
    required Money amount,
    required PaymentTiming timing,
    Recurrence? recurrence,
  }) async {
    final clean = label.trim();
    if (clean.isEmpty) throw ArgumentError.value(label, 'label');
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    if (timing == PaymentTiming.recurring && recurrence == null) {
      throw ArgumentError.notNull('recurrence');
    }
    final id = _uuid.v4();
    await _db
        .into(_db.installmentFees)
        .insert(
          InstallmentFeesCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            planId: planId,
            kind: kind,
            label: clean,
            amount: amount.minorUnits,
            currency: amount.currency,
            timing: timing,
            unit: Value(recurrence?.unit),
            every: Value(recurrence?.every),
          ),
        );
    return id;
  }

  /// The fixed id of the Pending projection for occurrence [index] of fee
  /// [feeId] (ADR 0041): the same on every phone.
  static String feeProjectionEntryId(String feeId, int index) =>
      stableId('installment-fee/$feeId/$index');

  /// The fixed id of the Pending projection of a plan's own commission
  /// (ADR 0040, 0041).
  static String commissionProjectionEntryId(String planId) =>
      stableId('installment-fee/commission/$planId');

  /// Posts every fee occurrence **and the plan's own commission** of every
  /// live plan that has come due by [today]: it makes a Pending projection
  /// (ADR 0022) on the charged Account that shows in the Inbox as projected
  /// and counts toward nothing. Safe to run twice. Returns how many it made.
  Future<int> generateFeeDue(CalendarDay today) async {
    var made = 0;
    final plans = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.deleted.not())).get();
    for (final row in plans) {
      final plan = _plan(row);
      final fees = await (_db.select(
        _db.installmentFees,
      )..where((f) => f.planId.equals(plan.id) & f.deleted.not())).get();
      final card = await _cardDueDay(plan.accountId);
      final payments = await _feePayments(plan.id);
      final commission = _commissionPayment(plan.id, payments);
      // The plan's own commission, then every fee occurrence.
      final obligations = <PaymentObligation>[
        ...planObligations(
          plan: plan,
          cardDueDay: card,
          commissionPaidMinorUnits: commission.paid,
          commissionPaidDate: commission.paidDate,
        ).where((o) => o.kind == ObligationKind.commission),
        ...feeObligations(
          plan: plan,
          fees: [for (final f in fees) _fee(f)],
          cardDueDay: card,
          payments: payments,
        ),
      ];
      for (final o in obligations) {
        if (o.postingDate > today) continue;
        if (o.isPaid || o.cancelled) continue;
        final id = o.kind == ObligationKind.commission
            ? commissionProjectionEntryId(plan.id)
            : feeProjectionEntryId(o.feeId!, o.index);
        final title = o.kind == ObligationKind.commission
            ? '${plan.name} · ${o.label}'
            : feeEntryTitle(
                plan.name,
                _fee(fees.firstWhere((f) => f.id == o.feeId)),
              );
        final entry = await (_db.select(
          _db.entries,
        )..where((e) => e.id.equals(id))).getSingleOrNull();
        if (entry != null) {
          // Rewrite an existing projection to the remainder (ADR 0041).
          if (!entry.deleted && entry.status == EntryStatus.pending) {
            final left = o.remaining.minorUnits;
            if (left <= 0) {
              await _entries.discard(id);
            } else {
              await _entries.rewritePendingFee(
                id: id,
                amount: Money(left, o.currency),
              );
            }
          }
          continue;
        }
        final ok = await _entries.logPendingFee(
          id: id,
          title: title,
          accountId: plan.accountId,
          amount: o.remaining,
          paidDate: o.postingDate,
        );
        if (ok) made++;
      }
    }
    return made;
  }

  /// Pays [amount] toward occurrence [index] of fee [feeId] of [planId], from
  /// [accountId] (null: External), on [paidDate]. A payment from an Account
  /// records a Confirmed `expense` in the Fees Category titled
  /// `<plan> · <fee label>` and confirms the projection; a payment from
  /// External records only the payment row, with no Entry (ADR 0041). Throws
  /// [ArgumentError] for an amount that is not above zero or is more than what
  /// is left, so the same charge is never paid twice.
  Future<void> payFee({
    required String planId,
    required String? feeId,
    required int index,
    required Money amount,
    required String? accountId,
    required CalendarDay paidDate,
  }) async {
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    final planRow = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.id.equals(planId) & p.deleted.not())).getSingleOrNull();
    if (planRow == null) throw ArgumentError.value(planId, 'planId');
    final plan = _plan(planRow);
    final card = await _cardDueDay(plan.accountId);
    final payments = await _feePayments(planId);
    // The obligation this pays: the plan's own commission, or a fee
    // occurrence.
    final PaymentObligation obligation;
    final String title;
    if (feeId == null) {
      final commission = _commissionPayment(planId, payments);
      final list = planObligations(
        plan: plan,
        cardDueDay: card,
        commissionPaidMinorUnits: commission.paid,
        commissionPaidDate: commission.paidDate,
      ).where((o) => o.kind == ObligationKind.commission).toList();
      if (list.isEmpty) throw ArgumentError.value(feeId, 'feeId');
      obligation = list.single;
      title = '${plan.name} · ${obligation.label}';
    } else {
      final feeRow = await (_db.select(_db.installmentFees)..where(
            (f) => f.id.equals(feeId) & f.deleted.not(),
          )).getSingleOrNull();
      if (feeRow == null || feeRow.planId != planId) {
        throw ArgumentError.value(feeId, 'feeId');
      }
      final list = feeObligations(
        plan: plan,
        fees: [_fee(feeRow)],
        cardDueDay: card,
        payments: payments,
      );
      if (index < 0 || index >= list.length) {
        throw ArgumentError.value(index, 'index');
      }
      obligation = list[index];
      title = feeEntryTitle(plan.name, _fee(feeRow));
    }
    if (amount.currency != obligation.currency) {
      throw ArgumentError.value(amount, 'amount');
    }
    if (amount.minorUnits > obligation.remaining.minorUnits) {
      throw ArgumentError.value(amount, 'amount', 'More than is left');
    }
    if (accountId != null) {
      final account = await (_db.select(
        _db.accounts,
      )..where((a) => a.id.equals(accountId) & a.deleted.not())).getSingleOrNull();
      if (account == null || account.currency != obligation.currency) {
        throw ArgumentError.value(accountId, 'accountId');
      }
    }
    final entryId = accountId == null ? null : _uuid.v4();
    await _db.transaction(() async {
      if (entryId != null) {
        await _entries.logFeePayment(
          id: entryId,
          title: title,
          accountId: accountId!,
          amount: amount,
          paidDate: paidDate,
        );
      }
      await _db
          .into(_db.installmentFeePayments)
          .insert(
            InstallmentFeePaymentsCompanion.insert(
              id: _uuid.v4(),
              hlc: _hlc.stamp(),
              planId: planId,
              feeId: Value(feeId),
              occurrenceIndex: index,
              amount: amount.minorUnits,
              currency: obligation.currency,
              accountId: Value(accountId),
              paidDate: paidDate.toString(),
              entryId: Value(entryId),
            ),
          );
      // Keep the Pending projection in step: rewritten to the remainder, or
      // removed when the occurrence is paid in full (ADR 0041).
      final left = obligation.remaining.minorUnits - amount.minorUnits;
      final projectionId = feeId == null
          ? commissionProjectionEntryId(planId)
          : feeProjectionEntryId(feeId, index);
      final entry = await (_db.select(
        _db.entries,
      )..where((e) => e.id.equals(projectionId))).getSingleOrNull();
      if (entry != null && !entry.deleted && entry.status == EntryStatus.pending) {
        if (left <= 0) {
          await _entries.discard(projectionId);
        } else {
          await _entries.rewritePendingFee(
            id: projectionId,
            amount: Money(left, obligation.currency),
          );
        }
      }
    });
  }

  /// Every live fee payment of [planId] (a fee occurrence or the plan's own
  /// commission), updating in one query.
  Future<List<FeePayment>> _feePayments(String planId) async {
    final rows = await (_db.select(_db.installmentFeePayments)
          ..where((p) => p.planId.equals(planId) & p.deleted.not()))
        .get();
    return [
      for (final r in rows)
        FeePayment(
          id: r.id,
          planId: r.planId,
          feeId: r.feeId,
          occurrenceIndex: r.occurrenceIndex,
          amount: Money(r.amount, r.currency),
          accountId: r.accountId,
          paidDate: CalendarDay.parse(r.paidDate),
          entryId: r.entryId,
        ),
    ];
  }

  /// The plan's own commission payments: how much has been paid and when.
  ({int paid, CalendarDay? paidDate}) _commissionPayment(
    String planId,
    List<FeePayment> payments,
  ) {
    var paid = 0;
    CalendarDay? paidDate;
    for (final p in payments) {
      if (p.feeId != null) continue;
      paid += p.amount.minorUnits;
      paidDate = p.paidDate;
    }
    return (paid: paid, paidDate: paidDate);
  }

  Future<int?> _cardDueDay(String accountId) async {
    final row = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId) & a.deleted.not())).getSingleOrNull();
    return row?.dueDay;
  }

  static InstallmentFee _fee(InstallmentFeeRow r) => InstallmentFee(
    id: r.id,
    planId: r.planId,
    kind: r.kind,
    label: r.label,
    amount: Money(r.amount, r.currency),
    timing: r.timing,
    recurrence: r.unit == null ? null : Recurrence(r.unit!, r.every ?? 1),
  );

  /// Stops a plan: its live Pending Installments are discarded (to Recently
  /// deleted) and it makes none again. Its Confirmed payments stay.
  Future<void> deletePlan(String id) => _db.transaction(() async {
    await (_db.update(_db.installmentPlans)..where((p) => p.id.equals(id))).write(
      InstallmentPlansCompanion(
        deleted: const Value(true),
        hlc: Value(_hlc.stamp()),
      ),
    );
    final pending = await (_db.select(_db.entries)..where(
          (e) =>
              e.installmentPlanId.equals(id) &
              e.deleted.not() &
              e.status.equalsValue(EntryStatus.pending),
        )).get();
    for (final e in pending) {
      await _entries.discard(e.id);
    }
  });

  /// Every live plan, oldest first, updating live.
  Stream<List<InstallmentPlan>> watchPlans() => _db
      .select(_db.installmentPlans)
      .watch()
      .map((rows) {
        final live = [
          for (final r in rows)
            if (!r.deleted) _plan(r),
        ];
        // Oldest first: by first due date, then by id for a stable order.
        live.sort((a, b) {
          final byDay = a.firstDue.daysUntil(b.firstDue);
          return byDay != 0 ? byDay : a.id.compareTo(b.id);
        });
        return live;
      });

  static InstallmentPlan _plan(InstallmentPlanRow r) => InstallmentPlan(
    id: r.id,
    name: r.name,
    principal: Money(r.principal, r.currency),
    rateBp: r.rateBp,
    method: r.rateType,
    rateBasis: r.rateBasis,
    months: r.months,
    firstDue: CalendarDay.parse(r.firstDue),
    accountId: r.accountId,
    purchase: r.purchaseAmount == null || r.purchaseCurrency == null
        ? null
        : Money(r.purchaseAmount!, r.purchaseCurrency!),
    purchaseDate: r.purchaseDate == null
        ? null
        : CalendarDay.parse(r.purchaseDate!),
    exchangeRate: r.exchangeRate == null
        ? null
        : ExchangeRateSnapshot(
            rate: Rate.tryParse(r.exchangeRate!)!,
            kind: r.exchangeRateKind!,
            effectiveDate: CalendarDay.parse(r.exchangeRateEffectiveDate!),
            recordedDate: CalendarDay.parse(r.exchangeRateRecordedDate!),
          ),
    policy: SchedulePolicy(
      kind: r.policyKind,
      requestDate: r.requestDate == null
          ? null
          : CalendarDay.parse(r.requestDate!),
      graceDaysPrincipal: r.graceDaysPrincipal,
      graceDaysCommission: r.graceDaysCommission,
    ),
  );

  /// Every live payment, updating live.
  Stream<List<InstallmentPayment>> watchPayments() =>
      (_db.select(_db.installmentPayments)..where((p) => p.deleted.not()))
          .watch()
          .map(
            (rows) => [
              for (final r in rows)
                InstallmentPayment(
                  id: r.id,
                  planId: r.planId,
                  installmentIndex: r.installmentIndex,
                  amount: Money(r.amount, r.currency),
                  accountId: r.accountId,
                  paidDate: CalendarDay.parse(r.paidDate),
                  entryId: r.entryId,
                ),
            ],
          );

  /// Makes a Pending Entry for every Installment of every live plan that has
  /// come due by [today] and is not paid in full, and returns how many it
  /// made. Safe to run twice: an Installment's Entry has a fixed id, so each
  /// is made once. One the user discarded is not made again.
  Future<int> generateDue(CalendarDay today) async {
    var made = 0;
    final plans = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.deleted.not())).get();
    for (final row in plans) {
      final plan = _plan(row);
      final schedule = plan.schedule;
      final paid = await _paidByIndex(plan.id);
      for (var i = 0; i < plan.months; i++) {
        final due = plan.dueDate(i);
        if (due > today) continue;
        final remaining = schedule.amounts[i].minorUnits - (paid[i] ?? 0);
        if (remaining <= 0) continue;
        final id = pendingEntryId(plan.id, i);
        try {
          final ok = await _entries.logPendingInstallment(
            id: id,
            planId: plan.id,
            installmentIndex: i,
            title: plan.name,
            accountId: plan.accountId,
            amount: Money(remaining, plan.currency),
            paidDate: due,
          );
          if (ok) made++;
        } on Object catch (error) {
          debugPrint('Installment ${plan.id} #$i failed: $error');
        }
      }
    }
    return made;
  }

  Future<Map<int, int>> _paidByIndex(String planId) async {
    final rows = await (_db.select(
      _db.installmentPayments,
    )..where((p) => p.planId.equals(planId) & p.deleted.not())).get();
    final paid = <int, int>{};
    for (final p in rows) {
      paid[p.installmentIndex] = (paid[p.installmentIndex] ?? 0) + p.amount;
    }
    return paid;
  }

  /// Pays [amount] toward Installment [index] of [planId], from [accountId]
  /// (null: External), on [paidDate]. Records a Confirmed Installment Entry
  /// (and a Transfer's Leg from the Account) and keeps the Installment's
  /// Pending Entry in step: rewritten to what is left, or removed when the
  /// Installment is paid in full. Throws [ArgumentError] for an amount that
  /// isn't above zero or is more than what is left.
  Future<String> payInstallment({
    required String planId,
    required int index,
    required Money amount,
    required String? accountId,
    required CalendarDay paidDate,
    required CalendarDay today,
  }) async {
    final row = await (_db.select(_db.installmentPlans)..where(
          (p) => p.id.equals(planId) & p.deleted.not(),
        )).getSingleOrNull();
    if (row == null) throw ArgumentError.value(planId, 'planId');
    final plan = _plan(row);
    if (index < 0 || index >= plan.months) {
      throw ArgumentError.value(index, 'index');
    }
    if (amount.currency != plan.currency) {
      throw ArgumentError.value(amount, 'amount', 'Must be in ${plan.currency}');
    }
    final paid = await _paidByIndex(planId);
    final remaining =
        plan.schedule.amounts[index].minorUnits - (paid[index] ?? 0);
    if (amount.minorUnits <= 0 || amount.minorUnits > remaining) {
      throw ArgumentError.value(amount, 'amount', 'More than is left');
    }
    if (accountId != null) {
      final account = await (_db.select(
        _db.accounts,
      )..where((a) => a.id.equals(accountId) & a.deleted.not())).getSingleOrNull();
      if (account == null || account.currency != plan.currency) {
        throw ArgumentError.value(accountId, 'accountId');
      }
    }
    final entryId = accountId == null ? null : _uuid.v4();
    await _db.transaction(() async {
      if (entryId != null) {
        // Money left an Account: a Confirmed Entry records it (ADR 0038).
        await _entries.logInstallmentPayment(
          id: entryId,
          planId: planId,
          installmentIndex: index,
          title: plan.name,
          accountId: accountId!,
          amount: amount,
          paidDate: paidDate,
        );
      } else {
        // From External: no Account moves, so only the payment is recorded.
        await _db
            .into(_db.installmentPayments)
            .insert(
              InstallmentPaymentsCompanion.insert(
                id: _uuid.v4(),
                hlc: _hlc.stamp(),
                planId: planId,
                installmentIndex: index,
                amount: amount.minorUnits,
                currency: plan.currency,
                paidDate: paidDate.toString(),
              ),
            );
      }
      await _entries.syncPendingInstallment(planId, index);
    });
    return entryId ?? '';
  }
}
