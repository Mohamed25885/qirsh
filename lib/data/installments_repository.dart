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
import 'installment_rows.dart';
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
  /// A [purchase] in another currency may have a foreign transaction fee,
  /// [foreignFee], in the Account's currency: an upfront fee of the plan
  /// called [foreignFeeLabel], saved with it or not at all (ADR 0025).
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
    Money? foreignFee,
    String? foreignFeeLabel,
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
    if (account == null ||
        account.type.onlyMoves ||
        account.currency != principal.currency) {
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
    if (foreignFee != null &&
        (purchase == null || foreignFee.currency != principal.currency)) {
      throw ArgumentError.value(foreignFee, 'foreignFee');
    }
    final id = _uuid.v4();
    await _db.transaction(() async {
      await _db.into(_db.installmentPlans).insert(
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
      if (foreignFee != null) {
        await addFee(
          planId: id,
          kind: FeeKind.other,
          label: foreignFeeLabel ?? 'Foreign transaction fee',
          amount: foreignFee,
          timing: PaymentTiming.upfront,
        );
      }
    });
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
              for (final r in rows) feeOfRow(r),
            ],
          );

  /// Every live fee payment, updating live.
  Stream<List<FeePayment>> watchFeePayments() =>
      (_db.select(_db.installmentFeePayments)..where((p) => p.deleted.not()))
          .watch()
          .map(
            (rows) => [
              for (final r in rows) feePaymentOfRow(r),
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
      final plan = planOfRow(row);
      for (final charge in await _entries.chargesOf(plan)) {
        try {
          if (await _entries.syncPendingCharge(plan, charge, today)) made++;
        } on Object catch (error) {
          debugPrint('Fee of ${plan.id} #${charge.index} failed: $error');
        }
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
  /// is left, so the same charge is never paid twice. An Account in another
  /// currency pays as in [payInstallment].
  Future<void> payFee({
    required String planId,
    required String? feeId,
    required int index,
    required Money amount,
    required String? accountId,
    required CalendarDay paidDate,
    DayRate? dayRate,
    DayRate? conversion,
    Money? fee,
    String? feeTitle,
  }) async {
    if (amount.minorUnits <= 0) throw ArgumentError.value(amount, 'amount');
    final planRow = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.id.equals(planId) & p.deleted.not())).getSingleOrNull();
    if (planRow == null) throw ArgumentError.value(planId, 'planId');
    final plan = planOfRow(planRow);
    _entries.checkPaidOn(plan, paidDate);
    // What this pays: the plan's own commission, or a fee occurrence.
    final obligation = (await _entries.chargesOf(plan))
        .where((o) => o.feeId == feeId && o.index == index)
        .firstOrNull;
    if (obligation == null) throw ArgumentError.value(feeId, 'feeId');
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
      if (account == null) throw ArgumentError.value(accountId, 'accountId');
    } else if (fee != null || conversion != null) {
      throw ArgumentError('External is never converted');
    }
    // Money left an Account: a Confirmed Entry records it. The projection is
    // rewritten to the remainder, or removed when paid in full (ADR 0041).
    if (accountId != null) {
      return _entries.logFeePayment(
        id: _uuid.v4(),
        planId: planId,
        charge: obligation,
        title: EntriesRepository.chargeTitle(plan, obligation),
        accountId: accountId,
        amount: amount,
        paidDate: paidDate,
        dayRate: dayRate,
        conversion: conversion,
        fee: fee,
        feeTitle: feeTitle,
      );
    }
    await _db.transaction(() async {
      await _entries.insertFeePayment(
        planId: planId,
        charge: obligation,
        amount: amount,
        accountId: null,
        paidDate: paidDate,
        entryId: null,
      );
      await _entries.syncChargesOf(planId);
    });
  }

  /// Brings every Pending Installment and fee in step with what is left to
  /// pay, after a Merge brought in the other phone's payments.
  Future<void> syncPending() async {
    final waiting = await (_db.select(
      _db.entries,
    )..where((e) => e.installmentPlanId.isNotNull() & e.deleted.not())).get();
    for (final e in waiting) {
      if (e.status != EntryStatus.pending) continue;
      await _entries.syncPendingInstallment(
        e.installmentPlanId!,
        e.installmentIndex!,
      );
    }
    for (final p in await _db.select(_db.installmentPlans).get()) {
      await _entries.syncChargesOf(p.id);
    }
  }

  /// Stops a plan: its live Pending Installments and fees are discarded (to Recently
  /// deleted) and it makes none again. Its Confirmed payments stay.
  Future<void> deletePlan(String id) => _db.transaction(() async {
    final row = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.id.equals(id))).getSingleOrNull();
    if (row == null) return;
    // Worked out while the plan still stands.
    final charges = [
      for (final o in await _entries.chargesOf(planOfRow(row)))
        EntriesRepository.chargeEntryId(id, o),
    ];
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
    await _entries.discardPendingCharges(charges);
  });

  /// Every live plan, oldest first, updating live.
  Stream<List<InstallmentPlan>> watchPlans() => _db
      .select(_db.installmentPlans)
      .watch()
      .map((rows) {
        final live = [
          for (final r in rows)
            if (!r.deleted) planOfRow(r),
        ];
        // Oldest first: by first due date, then by id for a stable order.
        live.sort((a, b) {
          final byDay = a.firstDue.daysUntil(b.firstDue);
          return byDay != 0 ? byDay : a.id.compareTo(b.id);
        });
        return live;
      });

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
      final plan = planOfRow(row);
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
  ///
  /// [amount] is in the plan's currency. An Account in another one is charged
  /// it at [conversion], if the user typed a rate, else at the Day's Rate, and
  /// may have a foreign transaction [fee] in its own currency, saved as an
  /// Expense in Fees with it (ADR 0025).
  Future<String> payInstallment({
    required String planId,
    required int index,
    required Money amount,
    required String? accountId,
    required CalendarDay paidDate,
    DayRate? dayRate,
    DayRate? conversion,
    Money? fee,
    String? feeTitle,
  }) async {
    final row = await (_db.select(_db.installmentPlans)..where(
          (p) => p.id.equals(planId) & p.deleted.not(),
        )).getSingleOrNull();
    if (row == null) throw ArgumentError.value(planId, 'planId');
    final plan = planOfRow(row);
    _entries.checkPaidOn(plan, paidDate);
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
      if (account == null) throw ArgumentError.value(accountId, 'accountId');
      final entryId = _uuid.v4();
      // Money left an Account: a Confirmed Entry records it (ADR 0038).
      await _entries.logInstallmentPayment(
        id: entryId,
        planId: planId,
        installmentIndex: index,
        title: plan.name,
        accountId: accountId,
        amount: amount,
        paidDate: paidDate,
        dayRate: dayRate,
        conversion: conversion,
        fee: fee,
        feeTitle: feeTitle,
      );
      return entryId;
    }
    if (fee != null || conversion != null) {
      throw ArgumentError('External is never converted');
    }
    await _db.transaction(() async {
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
      await _entries.syncPendingInstallment(planId, index);
    });
    return '';
  }
}
