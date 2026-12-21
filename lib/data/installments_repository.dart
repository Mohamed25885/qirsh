import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/entry.dart';
import '../domain/exchange_rate_snapshot.dart';
import '../domain/hlc.dart';
import '../domain/installment.dart';
import '../domain/installment_plan.dart';
import '../domain/money.dart';
import '../domain/obligation.dart';
import '../domain/rate.dart';
import 'database.dart';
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
    return id;
  }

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
