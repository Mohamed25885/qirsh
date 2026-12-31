import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import 'package:uuid/uuid.dart';

import '../core/location_source.dart';
import '../core/time_zones.dart';
import '../domain/account.dart';
import '../domain/bill_split.dart';
import '../domain/calendar_day.dart';
import '../domain/coverage.dart';
import '../domain/default_title.dart';
import '../domain/entry.dart';
import '../domain/entry_item.dart';
import '../domain/hlc.dart';
import '../domain/local_time.dart';
import '../domain/installment.dart';
import '../domain/installment_fee.dart';
import '../domain/installment_plan.dart';
import '../domain/obligation.dart';
import '../domain/receipt_reading.dart';
import '../domain/restore_window.dart';
import '../domain/ledger.dart';
import '../domain/money.dart';
import '../domain/rate.dart';
import '../domain/trip.dart';
import '../domain/recurrence.dart';
import 'accounts_repository.dart';
import 'goals_repository.dart';
import 'database.dart';
import 'installment_rows.dart';
import 'people_repository.dart';
import 'rate_source.dart';
import 'reading_jobs_repository.dart';
import 'rates_repository.dart';
import 'tables.dart';

/// A live Expense, for linking a Refund to it.
typedef ExpenseSummary = ({
  String id,
  String categoryId,
  CalendarDay paidDate,
  Money amount,
});

/// Why an Entry can't be restored.
enum RestoreBlock {
  /// One of its Accounts was deleted.
  accountDeleted,

  /// What it paid toward an Installment Plan was paid again since.
  alreadyPaid,

  /// Its Recurring Rule has a live Entry in the same Period.
  periodTaken,
}

/// An Entry can't be restored, for [reason].
class RestoreBlockedException implements Exception {
  const RestoreBlockedException(this.reason);

  final RestoreBlock reason;

  @override
  String toString() => 'RestoreBlockedException(${reason.name})';
}

/// A Pending Entry can't be confirmed because one of its Accounts is deleted.
class ConfirmBlockedException implements Exception {
  const ConfirmBlockedException();

  @override
  String toString() => 'ConfirmBlockedException';
}

/// An estimated Pending Entry can't be confirmed without the real amount.
class AmountRequiredException implements Exception {
  const AmountRequiredException();

  @override
  String toString() => 'AmountRequiredException';
}

/// The two currencies of a rate: from the first into the second.
typedef RatePair = (String, String);

class EntriesRepository {
  EntriesRepository(this._db, this._hlc, this._rates, this._location);

  final AppDatabase _db;
  final HlcClock _hlc;
  final LocationSource _location;
  final RatesRepository _rates;

  static const _uuid = Uuid();

  /// Records a Confirmed Expense of [amount] paid from [accountId], and
  /// returns its id. An amount in another currency than the Account's is
  /// converted at [conversion] if the user typed a rate, else at the Day's
  /// Rate, and may have a foreign transaction [fee] in the Account's currency:
  /// its own Expense in Fees, titled [feeTitle], saved together with this one
  /// or not at all (ADR 0025). [debitCardId], if given, is one of that Bank
  /// Account's cards: a detail only, the Legs are the same.
  Future<String> logExpense({
    required String title,
    String? description,
    required String accountId,
    required Money amount,
    required String categoryId,
    required CalendarDay paidDate,
    LocalTime? localTime,
    bool timeNow = true,
    Value<String?> trip = const Value.absent(),
    bool oneOff = false,
    DayRate? dayRate,
    DayRate? conversion,
    Money? fee,
    String? feeTitle,
    Set<String> tagIds = const {},
    Coverage? coverage,
    String? debitCardId,
  }) async {
    final draft = await _draft(
      EntryType.expense,
      expenseLegs(from: accountId, amount: amount),
      paidDate,
      localTime: localTime,
      timeNow: timeNow,
      trip: trip,
      oneOff: oneOff,
      categoryId: categoryId,
      dayRate: dayRate,
      conversion: conversion,
      tagIds: tagIds,
      coverage: coverage,
      title: title,
      description: description,
      debitCardId: debitCardId,
    );
    final feeDraft = await _foreignFee(draft, fee, feeTitle);
    await _db.transaction(() async {
      await _insert(draft);
      if (feeDraft != null) await _insert(feeDraft);
    });
    return draft.id;
  }

  /// The Expense in Fees for the foreign transaction [fee] on [spend], in the
  /// currency of the Account that paid it; null when there is no fee.
  Future<_Draft?> _foreignFee(_Draft spend, Money? fee, String? title) async =>
      fee == null
      ? null
      : _foreignFeeOn(
          spend.legs.single,
          spend.paidDate,
          fee,
          title,
          converted: spend.original != null,
          localTime: spend.localTime,
          tripId: spend.tripId,
          oneOff: spend.oneOff,
          dayRate: spend.dayRate,
        );

  Future<_Draft> _foreignFeeOn(
    LegDraft leg,
    CalendarDay paidDate,
    Money fee,
    String? title, {
    required bool converted,
    required LocalTime? localTime,
    required String? tripId,
    required bool oneOff,
    required DayRate? dayRate,
  }) async {
    final trip = await _liveTrip(tripId);
    if (!converted || fee.minorUnits <= 0) {
      throw ArgumentError.value(fee, 'fee', 'Only on a foreign amount');
    }
    if (fee.currency != leg.amount.currency) {
      throw ArgumentError.value(fee, 'fee', 'Must be in the Account currency');
    }
    return _draft(
      EntryType.expense,
      expenseLegs(from: leg.accountId, amount: fee),
      paidDate,
      localTime: localTime,
      timeNow: false,
      // It follows what it was charged for, onto a Trip or off it.
      trip: Value(trip),
      oneOff: oneOff && trip != null,
      categoryId: stableId('category/fees'),
      dayRate: dayRate,
      title: title ?? defaultTitle(type: EntryType.expense, fee: true),
    );
  }

  /// Saves the finished [split] of a bill the user is in, called [title], and
  /// ends it as the unfinished one (ADR 0034, ADR 0056). All of it, or none.
  ///
  /// The user's share is an Expense from the Account they paid with. When the
  /// user paid the whole bill, each other share leaves that Account as a
  /// Transfer to External, and comes back as a Payback: a Pending Transfer
  /// from External. A deposit the user paid was logged then, so it is taken
  /// off their share, and what is over comes back as a Refund. [rates] are
  /// those the user typed; the others are looked up for the bill's day.
  Future<void> logBill(
    BillSplit split, {
    required String title,
    Map<RatePair, DayRate> rates = const {},
  }) async {
    if (!split.saves || !SplitStep.values.every(split.isDone)) {
      throw ArgumentError.value(split.step, 'split', 'Not finished');
    }
    final home = (await _db.select(_db.appSettings).getSingleOrNull())
        ?.defaultCurrency;
    final bill = _uuid.v4();
    final shares = split.shares;
    // Food, or what is left when the user deleted that Category.
    final live = {
      for (final row
          in await (_db.select(_db.categories)
                ..where((c) => c.deleted.not())
                ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]))
              .get())
        row.id,
    };
    final category = [
      ?split.category,
      stableId('category/food'),
      stableId('category/other'),
    ].firstWhere(live.contains, orElse: () => live.last);
    // A Trip deleted since counts as not picked.
    final onTrip = await _liveTrip(split.trip);
    final trip = split.trip == '' || onTrip != null
        ? Value(onTrip)
        : const Value<String?>.absent();
    Future<_Draft> draft(
      EntryType type,
      String accountId,
      Money amount, {
      String? person,
      bool pending = false,
    }) async {
      final to = (await _liveOrNewWallet(LegDraft(accountId, amount))).currency;
      return _draft(
        type,
        [LegDraft(accountId, amount)],
        split.day,
        title: title,
        trip: trip,
        description: person == null ? split.description : null,
        tagIds: person == null ? split.tags : const {},
        categoryId: person == null ? category : null,
        conversion: to == split.currency ? null : rates[(split.currency, to)],
        dayRate: to == home ? null : rates[(to, home ?? to)],
        converts: true,
        status: pending ? EntryStatus.pending : EntryStatus.confirmed,
        // A Payback comes at another time.
        timeNow: !pending,
        personId: person,
        billId: bill,
      );
    }

    final paidWith = split.account!;
    final mine = shares.toPay(splitMe);
    final drafts = [
      if (mine.minorUnits > 0) await draft(EntryType.expense, paidWith, -mine),
      if (mine.minorUnits < 0) await draft(EntryType.refund, paidWith, -mine),
      for (final id in split.owing) ...[
        await draft(
          EntryType.transfer,
          paidWith,
          -shares.toPay(id),
          person: id,
        ),
        await draft(
          EntryType.transfer,
          split.into[id]!,
          shares.toPay(id),
          person: id,
          pending: true,
        ),
      ],
    ];
    await _db.transaction(() async {
      for (final d in drafts) {
        await _insert(d);
      }
      await PeopleRepository(_db, _hlc).splitWith([
        for (final p in split.people) p.id,
      ]);
      await BillDraftRepository(_db).discard();
      if (split.source case final source?) await _settle(source);
    });
  }

  /// Takes away what a saved split was read from: a Pending Entry, a Reading
  /// Job or a Review Item.
  Future<void> _settle(String source) async {
    final pending =
        await (_db.select(_db.entries)..where(
              (e) =>
                  e.id.equals(source) &
                  e.deleted.not() &
                  e.status.equalsValue(EntryStatus.pending),
            ))
            .getSingleOrNull();
    if (pending != null) await delete(source);
    await (_db.delete(
      _db.readingJobs,
    )..where((j) => j.id.equals(source))).go();
    await (_db.delete(
      _db.reviewItems,
    )..where((r) => r.id.equals(source))).go();
  }

  /// Records a Pending Expense, which an import made: it waits in the Inbox
  /// and counts toward nothing until [confirm]ed (ADR 0022). One in
  /// another currency than its Account's needs a rate to convert it; one with
  /// no rate into the Default Currency is saved, and asks when confirmed.
  ///
  /// With an [id], one that is there already is left as it is. It then was
  /// typed by hand, so it joins the Trip of its day.
  Future<String> logPendingExpense({
    String? id,
    required String title,
    String? description,
    required String accountId,
    required Money amount,
    required String categoryId,
    required CalendarDay paidDate,
    LocalTime? localTime,
  }) async {
    final draft = await _draft(
      EntryType.expense,
      expenseLegs(from: accountId, amount: amount),
      paidDate,
      localTime: localTime,
      trip: id == null ? const Value.absent() : Value(await _tripOn(paidDate)),
      categoryId: categoryId,
      status: EntryStatus.pending,
      id: id,
      title: title,
      description: description,
    );
    return _db.transaction(() async {
      final there =
          id != null &&
          await (_db.select(
                _db.entries,
              )..where((e) => e.id.equals(id))).getSingleOrNull() !=
              null;
      if (!there) await _insert(draft);
      return draft.id;
    });
  }

  /// Records the Pending Expense read from a receipt under its job's [id], and
  /// marks the job done, both or neither (ADR 0061). False, and nothing
  /// written, when the user cancelled the job meanwhile.
  Future<bool> logRead({
    required String id,
    required String title,
    String? description,
    required String accountId,
    required Money amount,
    required String categoryId,
    required CalendarDay paidDate,
    LocalTime? localTime,
  }) async {
    final draft = await _draft(
      EntryType.expense,
      expenseLegs(from: accountId, amount: amount),
      paidDate,
      localTime: localTime,
      // The user handed it over by hand, so it joins the Trip of its day.
      trip: Value(await _tripOn(paidDate)),
      categoryId: categoryId,
      status: EntryStatus.pending,
      id: id,
      title: title,
      description: description,
    );
    return _db.transaction(() async {
      final jobs = ReadingJobsRepository(_db);
      if (!await jobs.finish(id, ReadingState.done, null)) return false;
      await _insert(draft);
      return true;
    });
  }

  /// Records the Pending Expense or Income a Recurring Rule makes for [paidDate]
  /// under the fixed [id] (ADR 0023). False, and nothing written, when that Entry
  /// already exists or ever did: confirmed, discarded or purged. This is what
  /// makes a rule safe to run twice.
  Future<bool> logPendingOccurrence({
    required String title,
    required String id,
    required String ruleId,
    required EntryType type,
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    String? categoryId,
    bool estimated = false,
  }) async {
    if (await _occurrenceExists(id)) return false;
    final draft = await _draft(
      type,
      type == EntryType.income
          ? incomeLegs(into: accountId, amount: amount)
          : expenseLegs(from: accountId, amount: amount),
      paidDate,
      categoryId: categoryId,
      status: EntryStatus.pending,
      id: id,
      recurringRuleId: ruleId,
      estimated: estimated,
      title: title,
    );
    return _db.transaction(() async {
      // Checked again inside the transaction, so two runs can't both insert.
      if (await _occurrenceExists(id)) return false;
      await _insert(draft, hlc: Hlc.seed);
      return true;
    });
  }

  /// The fixed id of the Pending Entry for Installment [index] of plan
  /// [planId] (ADR 0038). Every phone works it out the same way.
  static String installmentEntryId(String planId, int index) =>
      stableId('installment/$planId/$index');

  /// Records the Pending payment for Installment [installmentIndex] of plan
  /// [planId] under the fixed [id] (ADR 0038), from [accountId] (null:
  /// External). False, and nothing written, when that Entry already exists or
  /// ever did: confirmed, discarded or purged. The money has not moved yet:
  /// Confirm records the payment. Safe to run twice.
  Future<bool> logPendingInstallment({
    required String id,
    required String planId,
    required int installmentIndex,
    required String title,
    required String? accountId,
    required Money amount,
    required CalendarDay paidDate,
  }) => _logPending(
    id: id,
    type: EntryType.installment,
    title: title,
    accountId: accountId,
    amount: amount,
    paidDate: paidDate,
    installmentPlanId: planId,
    installmentIndex: installmentIndex,
  );

  /// Records a Confirmed payment of an Installment (ADR 0038) under [id]: a
  /// Leg from [accountId] and its payment record, saved together. The payment
  /// is always in the plan's currency; an Account in another one is charged
  /// the converted amount, as an Expense is (ADR 0025).
  Future<void> logInstallmentPayment({
    required String id,
    required String planId,
    required int installmentIndex,
    required String title,
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    DayRate? dayRate,
    DayRate? conversion,
    Money? fee,
    String? feeTitle,
  }) async {
    final draft = await _draft(
      EntryType.installment,
      [LegDraft(accountId, -amount)],
      paidDate,
      id: id,
      title: title,
      dayRate: dayRate,
      conversion: conversion,
      installmentPlanId: planId,
      installmentIndex: installmentIndex,
    );
    final feeDraft = await _foreignFee(draft, fee, feeTitle);
    await _db.transaction(() async {
      await _insert(draft);
      if (feeDraft != null) await _insert(feeDraft);
      await _insertPayment(
        entryId: id,
        planId: planId,
        installmentIndex: installmentIndex,
        amount: amount,
        accountId: accountId,
        paidDate: paidDate,
      );
      await syncPendingInstallment(planId, installmentIndex);
    });
  }

  /// Makes the Pending projection of a posted fee occurrence (ADR 0022,
  /// 0041): a Pending `expense` in the Fees Category under the fixed id
  /// [id], counting toward nothing and showing in the Inbox. Safe to run
  /// twice. Returns whether it was made.
  Future<bool> logPendingFee({
    required String id,
    required String title,
    required String? accountId,
    required Money amount,
    required CalendarDay paidDate,
  }) => _logPending(
    id: id,
    type: EntryType.expense,
    title: title,
    accountId: accountId,
    amount: amount,
    paidDate: paidDate,
    categoryId: stableId('category/fees'),
  );

  /// Makes a fixed-id Pending Entry once (ADR 0022): it counts toward
  /// nothing until it is confirmed. Shared by a Pending Installment and a
  /// Pending fee projection (ADR 0038, 0041). Safe to run twice.
  Future<bool> _logPending({
    required String id,
    required EntryType type,
    required String title,
    required String? accountId,
    required Money amount,
    required CalendarDay paidDate,
    String? categoryId,
    String? installmentPlanId,
    int? installmentIndex,
  }) async {
    if (await _occurrenceExists(id)) return false;
    if (amount.minorUnits <= 0) {
      throw ArgumentError.value(amount, 'amount');
    }
    final draft = await _draft(
      type,
      accountId == null ? const [] : [LegDraft(accountId, -amount)],
      paidDate,
      status: EntryStatus.pending,
      id: id,
      title: title,
      categoryId: categoryId,
      installmentPlanId: installmentPlanId,
      installmentIndex: installmentIndex,
    );
    return _db.transaction(() async {
      if (await _occurrenceExists(id)) return false;
      await _insert(draft, hlc: Hlc.seed);
      return true;
    });
  }

  /// Records a Confirmed payment of [charge] of plan [planId] (ADR 0041) under
  /// [id]: a Confirmed `expense` in the Fees Category, titled [title], paid
  /// from [accountId], with its payment record. The payment is in the charge's
  /// currency; an Account in another one is charged the converted amount
  /// (ADR 0025).
  Future<void> logFeePayment({
    required String id,
    required String planId,
    required PaymentObligation charge,
    required String title,
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    DayRate? dayRate,
    DayRate? conversion,
    Money? fee,
    String? feeTitle,
  }) async {
    final draft = await _draft(
      EntryType.expense,
      [LegDraft(accountId, -amount)],
      paidDate,
      id: id,
      title: title,
      dayRate: dayRate,
      conversion: conversion,
      categoryId: stableId('category/fees'),
    );
    final feeDraft = await _foreignFee(draft, fee, feeTitle);
    await _db.transaction(() async {
      await _insert(draft);
      if (feeDraft != null) await _insert(feeDraft);
      await insertFeePayment(
        planId: planId,
        charge: charge,
        amount: amount,
        accountId: accountId,
        paidDate: paidDate,
        entryId: id,
      );
      await syncChargesOf(planId);
    });
  }

  /// Rewrites the Pending fee projection [id] to [amount], keeping its id,
  /// Title, Category and Account (ADR 0041). Used when a partial payment
  /// leaves a remainder, so the same projection is never duplicated.
  Future<void> rewritePendingFee({
    required String id,
    required Money amount,
  }) => _db.transaction(() async {
    await requirePending(id);
    final old = await (_db.select(
      _db.legs,
    )..where((l) => l.entryId.equals(id))).get();
    final accountId = old.isEmpty ? null : old.first.accountId;
    // No new stamp: every phone works the amount out from the payments.
    await (_db.delete(_db.legs)..where((l) => l.entryId.equals(id))).go();
    if (accountId != null) {
      await _db
          .into(_db.legs)
          .insert(
            LegsCompanion.insert(
              id: _uuid.v4(),
              entryId: id,
              accountId: accountId,
              amount: -amount.minorUnits,
              currency: amount.currency,
            ),
          );
    }
  });

  /// The fixed id of the Pending projection of [charge], a fee occurrence or
  /// the own commission of plan [planId] (ADR 0040, 0041): the same on every
  /// phone.
  static String chargeEntryId(String planId, PaymentObligation charge) =>
      stableId(
        charge.feeId == null
            ? 'installment-fee/commission/$planId'
            : 'installment-fee/${charge.feeId}/${charge.index}',
      );

  /// The Title of a [charge]'s Entries: `<plan> · <label>` (ADR 0041).
  static String chargeTitle(InstallmentPlan plan, PaymentObligation charge) =>
      '${plan.name} · ${charge.label}';

  /// Everything [plan] charges beside its Installments, its commission and
  /// its live fees, with what has been paid toward each (ADR 0041).
  Future<List<PaymentObligation>> chargesOf(InstallmentPlan plan) async {
    final fees = await (_db.select(
      _db.installmentFees,
    )..where((f) => f.planId.equals(plan.id) & f.deleted.not())).get();
    final payments = await (_db.select(
      _db.installmentFeePayments,
    )..where((p) => p.planId.equals(plan.id) & p.deleted.not())).get();
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(plan.accountId))).getSingleOrNull();
    return planCharges(
      plan: plan,
      fees: [for (final f in fees) feeOfRow(f)],
      cardDueDay: account?.dueDay,
      payments: [for (final p in payments) feePaymentOfRow(p)],
    );
  }

  /// A payment is never from before its plan started (ADR 0050).
  void checkPaidOn(InstallmentPlan plan, CalendarDay day) {
    final start = plan.start;
    if (start != null && day < start) {
      throw ArgumentError.value(day, 'paidDate');
    }
  }

  /// The live plan that [entry] pays an Installment, commission or fee of, or
  /// would once confirmed; null for any other Entry.
  Future<InstallmentPlan?> _planPaidBy(Entry entry) async {
    var id = entry.installmentPlanId;
    if (id == null && entry.type == EntryType.expense) {
      if (entry.status == EntryStatus.pending) {
        return (await _projectedCharge(entry.id))?.plan;
      }
      id = (await (_db.select(
        _db.installmentFeePayments,
      )..where((p) => p.entryId.equals(entry.id))).getSingleOrNull())?.planId;
    }
    if (id == null) return null;
    final row = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.id.equals(id!) & p.deleted.not())).getSingleOrNull();
    return row == null ? null : planOfRow(row);
  }

  /// The live plan and charge whose Pending projection is Entry [entryId], or
  /// null when it is no projection.
  Future<({InstallmentPlan plan, PaymentObligation charge})?> _projectedCharge(
    String entryId,
  ) async {
    final rows = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.deleted.not())).get();
    for (final row in rows) {
      final plan = planOfRow(row);
      for (final charge in await chargesOf(plan)) {
        if (chargeEntryId(plan.id, charge) == entryId) {
          return (plan: plan, charge: charge);
        }
      }
    }
    return null;
  }

  /// Records [amount] paid toward [charge] of plan [planId]; [entryId] is the
  /// Entry that moved the money, null from External (ADR 0041).
  Future<void> insertFeePayment({
    required String planId,
    required PaymentObligation charge,
    required Money amount,
    required String? accountId,
    required CalendarDay paidDate,
    required String? entryId,
  }) => _db
      .into(_db.installmentFeePayments)
      .insert(
        InstallmentFeePaymentsCompanion.insert(
          id: _uuid.v4(),
          hlc: _hlc.stamp(),
          planId: planId,
          feeId: Value(charge.feeId),
          occurrenceIndex: charge.index,
          amount: amount.minorUnits,
          currency: amount.currency,
          accountId: Value(accountId),
          paidDate: paidDate.toString(),
          entryId: Value(entryId),
        ),
      );

  /// Brings the projection of every charge of plan [planId] in step with what
  /// is still owed on it. Nothing when the plan was deleted.
  Future<void> syncChargesOf(String planId) async {
    final row = await (_db.select(
      _db.installmentPlans,
    )..where((p) => p.id.equals(planId) & p.deleted.not())).getSingleOrNull();
    if (row == null) return;
    final plan = planOfRow(row);
    final today = CalendarDay.of(_hlc.now);
    for (final charge in await chargesOf(plan)) {
      await syncPendingCharge(plan, charge, today);
    }
  }

  /// Keeps the Pending projection of [charge] equal to what is still owed on
  /// it (ADR 0041): made once it is posted by [today], rewritten to the rest
  /// after a partial payment, removed when paid, and never brought back once
  /// discarded. Returns whether it was made.
  Future<bool> syncPendingCharge(
    InstallmentPlan plan,
    PaymentObligation charge,
    CalendarDay today,
  ) async {
    final id = chargeEntryId(plan.id, charge);
    final entry = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    if (entry == null) {
      if (charge.postingDate > today || charge.isPaid) return false;
      if (!await _accountIsLive(plan.accountId)) return false;
      return logPendingFee(
        id: id,
        title: chargeTitle(plan, charge),
        accountId: plan.accountId,
        amount: charge.remaining,
        paidDate: charge.postingDate,
      );
    }
    if (entry.deleted) return false;
    if (entry.status == EntryStatus.confirmed) {
      await _payConfirmedCharge(plan, charge, entry);
    } else if (charge.isPaid) {
      await discard(id);
    } else {
      final legs = await (_db.select(
        _db.legs,
      )..where((l) => l.entryId.equals(id))).get();
      if (legs.length == 1 &&
          legs.single.amount != -charge.remaining.minorUnits) {
        await rewritePendingFee(id: id, amount: charge.remaining);
      }
    }
    return false;
  }

  /// A projection confirmed before confirming recorded a payment (#112) gets
  /// its payment now, so the charge isn't owed twice.
  Future<void> _payConfirmedCharge(
    InstallmentPlan plan,
    PaymentObligation charge,
    Entry entry,
  ) async {
    final known = await (_db.select(_db.installmentFeePayments)
          ..where((p) => p.entryId.equals(entry.id))
          ..limit(1))
        .getSingleOrNull();
    if (known != null) return;
    final legs = await (_db.select(
      _db.legs,
    )..where((l) => l.entryId.equals(entry.id))).get();
    if (legs.length != 1) return;
    await insertFeePayment(
      planId: plan.id,
      charge: charge,
      amount: Money(legs.single.amount.abs(), legs.single.currency),
      accountId: legs.single.accountId,
      paidDate: CalendarDay.parse(entry.paidDate),
      entryId: entry.id,
    );
  }

  /// Discards the projections [entryIds] that are still Pending.
  Future<void> discardPendingCharges(List<String> entryIds) async {
    final live =
        await (_db.select(_db.entries)..where(
              (e) =>
                  e.id.isIn(entryIds) &
                  e.deleted.not() &
                  e.status.equalsValue(EntryStatus.pending),
            ))
            .get();
    for (final e in live) {
      await discard(e.id);
    }
  }

  /// Keeps the fixed-id Entry of Installment [index] of [planId] equal to
  /// what is still owed on it (ADR 0038): rewritten to the remaining amount
  /// while Pending, made when it is due and missing, left alone once
  /// Confirmed, and never brought back once discarded.
  Future<void> syncPendingInstallment(String planId, int index) async {
    final row = await (_db.select(_db.installmentPlans)..where(
          (p) => p.id.equals(planId) & p.deleted.not(),
        )).getSingleOrNull();
    if (row == null) return;
    final schedule = installmentScheduleFor(
      InstallmentTerms(
        principal: Money(row.principal, row.currency),
        method: row.rateType,
        rateBp: row.rateBp,
        rateBasis: row.rateBasis,
        months: row.months,
      ),
    );
    if (index < 0 || index >= row.months) return;
    final payments = await (_db.select(_db.installmentPayments)..where(
          (p) =>
              p.planId.equals(planId) &
              p.installmentIndex.equals(index) &
              p.deleted.not(),
        )).get();
    final paid = payments.fold(0, (sum, p) => sum + p.amount);
    final remaining = schedule.amounts[index].minorUnits - paid;
    final id = installmentEntryId(planId, index);
    final entry = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    final marker = await (_db.select(
      _db.deleteMarkers,
    )..where((m) => m.id.equals(id))).getSingleOrNull();
    if (entry == null) {
      if (marker != null || remaining <= 0) return;
      final due = installmentDueDate(
        CalendarDay.parse(row.firstDue),
        index,
      );
      if (due > CalendarDay.of(_hlc.now)) return;
      if (!await _accountIsLive(row.accountId)) return;
      await logPendingInstallment(
        id: id,
        planId: planId,
        installmentIndex: index,
        title: row.name,
        accountId: row.accountId,
        amount: Money(remaining, row.currency),
        paidDate: due,
      );
      return;
    }
    // A Confirmed one moved real money, so it stays whatever is left: the rest
    // is paid from the plan (ADR 0038).
    if (entry.deleted || entry.status == EntryStatus.confirmed) return;
    if (remaining <= 0) {
      // Paid by other payments: nothing left to wait for.
      await delete(id);
      return;
    }
    final leg = await (_db.select(
      _db.legs,
    )..where((l) => l.entryId.equals(id))).getSingleOrNull();
    if (leg != null) {
      await (_db.update(_db.legs)..where((l) => l.id.equals(leg.id))).write(
        LegsCompanion(amount: Value(-remaining)),
      );
    }
  }

  Future<void> _insertPayment({
    required String entryId,
    required String planId,
    required int installmentIndex,
    required Money amount,
    required String? accountId,
    required CalendarDay paidDate,
  }) => _db
      .into(_db.installmentPayments)
      .insert(
        InstallmentPaymentsCompanion.insert(
          id: _uuid.v4(),
          hlc: _hlc.stamp(),
          planId: planId,
          installmentIndex: installmentIndex,
          amount: amount.minorUnits,
          currency: amount.currency,
          accountId: Value(accountId),
          paidDate: paidDate.toString(),
          entryId: Value(entryId),
        ),
      );

  /// Gives the Pending occurrence [id] its Recurring Rule's new values, the
  /// Paid Date [paidDate] and a new stamp, keeping its id and Tags
  /// (ADR 0023). Its Legs are
  /// written again. A Day's Rate it has stays only while the currency does;
  /// otherwise Confirm settles a new one.
  /// [untouched] keeps the stamp: the app corrects what it made, and the user
  /// changed nothing.
  Future<void> rewritePendingOccurrence(
    String id, {
    required EntryType type,
    required String title,
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    String? categoryId,
    bool estimated = false,
    bool untouched = false,
  }) => _db.transaction(() async {
    final entry = await requirePending(id);
    final legs = type == EntryType.income
        ? incomeLegs(into: accountId, amount: amount)
        : expenseLegs(from: accountId, amount: amount);
    final old = await (_db.select(
      _db.legs,
    )..where((l) => l.entryId.equals(id))).get();
    final sameCurrency = old.every((l) => l.currency == amount.currency);
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(
        hlc: untouched ? const Value.absent() : Value(_hlc.stamp()),
        type: Value(type),
        title: Value(_requireTitle(title)),
        categoryId: Value(categoryId),
        estimated: Value(estimated),
        paidDate: Value(paidDate.toString()),
        dayRate: sameCurrency ? Value(entry.dayRate) : const Value(null),
        dayRateTo: sameCurrency ? Value(entry.dayRateTo) : const Value(null),
        dayRateKind: sameCurrency
            ? Value(entry.dayRateKind)
            : const Value(null),
      ),
    );
    await (_db.delete(_db.legs)..where((l) => l.entryId.equals(id))).go();
    for (final leg in legs) {
      await _db
          .into(_db.legs)
          .insert(
            LegsCompanion.insert(
              id: _uuid.v4(),
              entryId: id,
              accountId: leg.accountId,
              amount: leg.amount.minorUnits,
              currency: leg.amount.currency,
            ),
          );
    }
  });

  Future<bool> _occurrenceExists(String id) async =>
      (await _db
              .customSelect(
                'SELECT 1 FROM entries WHERE id = ?1 '
                'UNION ALL SELECT 1 FROM delete_markers WHERE id = ?1',
                variables: [Variable.withString(id)],
                readsFrom: {_db.entries, _db.deleteMarkers},
              )
              .get())
          .isNotEmpty;

  /// Makes a Pending Entry count. A foreign one that has no Day's Rate takes
  /// [dayRate], else the fetched or cached one, else this throws
  /// [RateUnavailableException] and it stays Pending. An estimated one needs
  /// the real [amount], else this throws [AmountRequiredException]. Throws
  /// [ConfirmBlockedException] when one of its Accounts has been deleted.
  /// A converted one may have a foreign transaction [fee], saved with it as
  /// its own Expense (ADR 0025). [paidDate] is the day a plan's charge was
  /// really paid, when it isn't its due date; its Day's Rate is then that
  /// day's (ADR 0050).
  Future<void> confirm(
    String id, {
    CalendarDay? paidDate,
    DayRate? dayRate,
    Money? amount,
    Money? fee,
    String? feeTitle,
  }) async {
    final entry = await requirePending(id);
    final legs = await (_db.select(
      _db.legs,
    )..where((l) => l.entryId.equals(id))).get();
    if (await _usesDeletedAccount(id)) throw const ConfirmBlockedException();
    if (entry.estimated && amount == null) {
      throw const AmountRequiredException();
    }
    if (amount != null &&
        (amount.minorUnits <= 0 ||
            legs.length != 1 ||
            amount.currency != legs.first.currency)) {
      throw ArgumentError.value(amount, 'amount');
    }
    final due = CalendarDay.parse(entry.paidDate);
    final paidOn = paidDate ?? due;
    final moved = paidOn != due;
    // A Payback counts from the day the money came, at the rate of its bill.
    final payback = entry.personId != null;
    if (moved && !payback) {
      final plan = await _planPaidBy(entry);
      if (plan == null || _storedOriginal(entry) != null) {
        throw ArgumentError.value(paidDate, 'paidDate', 'Only for a charge');
      }
      checkPaidOn(plan, paidOn);
    }
    // The same rate rules as saving a Confirmed Entry.
    final rate = entry.dayRate != null && (!moved || payback) || legs.isEmpty
        ? null
        : await _settleRate(
            entry.type,
            legs.first.currency,
            legs.length,
            paidOn,
            dayRate,
            EntryStatus.confirmed,
          );
    final stored = _storedRate(entry);
    final home = (await _db.select(_db.appSettings).getSingleOrNull())
        ?.defaultCurrency;
    final feeDraft = fee == null
        ? null
        : await _foreignFeeOn(
            LegDraft(
              legs.single.accountId,
              Money(legs.single.amount, legs.single.currency),
            ),
            paidOn,
            fee,
            feeTitle,
            converted: _storedOriginal(entry) != null,
            localTime: LocalTime.tryParse(entry.localTime, entry.timeZone),
            tripId: entry.tripId,
            oneOff: entry.oneOff,
            // One into a former Default Currency says nothing now.
            dayRate: rate ?? (stored?.to == home ? stored : null),
          );
    await _db.transaction(() async {
      // Again, now that nothing can come between: a second tap must not
      // record the fee or an Installment's payment twice.
      await requirePending(id);
      if (feeDraft != null) await _insert(feeDraft);
      await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(
          status: const Value(EntryStatus.confirmed),
          estimated: const Value(false),
          paidDate: Value(paidOn.toString()),
          hlc: Value(_hlc.stamp()),
          dayRate: rate == null
              ? const Value.absent()
              : Value(rate.rate.toString()),
          dayRateTo: rate == null ? const Value.absent() : Value(rate.to),
          dayRateKind: rate == null ? const Value.absent() : Value(rate.kind),
        ),
      );
      if (amount != null) {
        final leg = legs.single;
        await (_db.update(_db.legs)..where((l) => l.id.equals(leg.id))).write(
          LegsCompanion(
            amount: Value(
              leg.amount < 0 ? -amount.minorUnits : amount.minorUnits,
            ),
          ),
        );
      }
      // An Installment payment (ADR 0038): the money has now moved, so it is
      // recorded as a payment toward its Installment.
      if (entry.type == EntryType.installment &&
          entry.installmentPlanId != null &&
          entry.installmentIndex != null) {
        final leg = legs.length == 1 ? legs.first : null;
        final paidAmount = leg == null
            ? 0
            : amount?.minorUnits ?? leg.amount.abs();
        if (paidAmount > 0) {
          await _insertPayment(
            entryId: id,
            planId: entry.installmentPlanId!,
            installmentIndex: entry.installmentIndex!,
            amount: Money(paidAmount, leg!.currency),
            accountId: leg.accountId,
            paidDate: paidOn,
          );
        }
        // Paid in part: what is left stays Pending for the Installment.
        await syncPendingInstallment(
          entry.installmentPlanId!,
          entry.installmentIndex!,
        );
        return;
      }
      // A plan's fee or commission: confirming it pays it (ADR 0041).
      if (entry.type == EntryType.expense && legs.length == 1) {
        final target = await _projectedCharge(id);
        if (target == null) return;
        final leg = legs.single;
        await insertFeePayment(
          planId: target.plan.id,
          charge: target.charge,
          amount: Money(amount?.minorUnits ?? leg.amount.abs(), leg.currency),
          accountId: leg.accountId,
          paidDate: paidOn,
          entryId: id,
        );
      }
    });
  }

  /// Removes a Pending Entry. It never counted, and like any delete it can
  /// be brought back from Recently deleted (ADR 0019).
  Future<void> discard(String id) async {
    await requirePending(id);
    await delete(id);
  }

  Future<Entry> requirePending(String id) async {
    final entry =
        await (_db.select(_db.entries)..where(
              (e) =>
                  e.id.equals(id) &
                  e.deleted.not() &
                  e.status.equalsValue(EntryStatus.pending),
            ))
            .getSingleOrNull();
    if (entry == null) throw ArgumentError.value(id, 'id', 'Not Pending');
    return entry;
  }

  /// Records Income of [amount] into [accountId].
  Future<String> logIncome({
    required String title,
    String? description,
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    LocalTime? localTime,
    Value<String?> trip = const Value.absent(),
    DayRate? dayRate,
    Set<String> tagIds = const {},
    EntryStatus status = EntryStatus.confirmed,
  }) => _record(
    EntryType.income,
    incomeLegs(into: accountId, amount: amount),
    paidDate,
    localTime: localTime,
    trip: trip,
    dayRate: dayRate,
    tagIds: tagIds,
    status: status,
    title: title,
    description: description,
  );

  /// Records a Refund into [accountId], either linked to the Expense
  /// [refundOfEntryId] or assigned to [categoryId]. A linked Refund takes the
  /// Expense's Category (ADR 0016).
  // shortcut: a Refund may exceed its Expense and may be in another
  // currency, until Reports need the two to match.
  Future<String> logRefund({
    required String title,
    String? description,
    required String accountId,
    required Money amount,
    required CalendarDay paidDate,
    LocalTime? localTime,
    Value<String?> trip = const Value.absent(),
    String? refundOfEntryId,
    String? categoryId,
    DayRate? dayRate,
    Set<String> tagIds = const {},
    EntryStatus status = EntryStatus.confirmed,
  }) async {
    if ((refundOfEntryId == null) == (categoryId == null)) {
      throw ArgumentError('A Refund needs an Expense or a Category, not both');
    }
    var category = categoryId;
    if (refundOfEntryId != null) {
      final expense =
          await (_db.select(_db.entries)..where(
                (e) =>
                    e.id.equals(refundOfEntryId) &
                    e.deleted.not() &
                    e.type.equalsValue(EntryType.expense),
              ))
              .getSingleOrNull();
      if (expense == null) {
        throw ArgumentError.value(refundOfEntryId, 'refundOfEntryId');
      }
      category = expense.categoryId;
    }
    return _record(
      EntryType.refund,
      refundLegs(into: accountId, amount: amount),
      paidDate,
      localTime: localTime,
      trip: trip,
      categoryId: category,
      refundOfEntryId: refundOfEntryId,
      dayRate: dayRate,
      tagIds: tagIds,
      status: status,
      title: title,
      description: description,
    );
  }

  /// Moves [amount] from [fromAccountId] to [toAccountId]; null is External.
  /// Into a Credit Card it is stored as a Card Payment (ADR 0016), which may
  /// be any amount at any time.
  Future<String> logTransfer({
    required String title,
    String? description,
    required String? fromAccountId,
    required String? toAccountId,
    required Money amount,
    required CalendarDay paidDate,
    LocalTime? localTime,
    Value<String?> trip = const Value.absent(),
    DayRate? dayRate,
    Set<String> tagIds = const {},
    EntryStatus status = EntryStatus.confirmed,
  }) async {
    final legs = transferLegs(
      from: fromAccountId,
      to: toAccountId,
      amount: amount,
    );
    final to = toAccountId == null ? null : await _live(toAccountId);
    return _record(
      to?.type == AccountType.creditCard
          ? EntryType.cardPayment
          : EntryType.transfer,
      legs,
      paidDate,
      localTime: localTime,
      trip: trip,
      dayRate: dayRate,
      tagIds: tagIds,
      status: status,
      title: title,
      description: description,
    );
  }

  /// A Card Payment of [amount] into the Credit Card [cardId].
  Future<String> logCardPayment({
    required String title,
    String? description,
    required String cardId,
    required String? fromAccountId,
    required Money amount,
    required CalendarDay paidDate,
    LocalTime? localTime,
    Value<String?> trip = const Value.absent(),
    DayRate? dayRate,
    Set<String> tagIds = const {},
  }) async {
    final card = await _live(cardId);
    if (card.type != AccountType.creditCard) {
      throw ArgumentError.value(cardId, 'cardId', 'Not a Credit Card');
    }
    return logTransfer(
      title: title,
      description: description,
      fromAccountId: fromAccountId,
      toAccountId: cardId,
      amount: amount,
      paidDate: paidDate,
      localTime: localTime,
      trip: trip,
      dayRate: dayRate,
      tagIds: tagIds,
    );
  }

  /// Moves [sent] out of [fromAccountId] and [received] into [toAccountId], in
  /// two currencies: an ATM withdrawal abroad, or an exchange booth. It keeps
  /// the rate it implies. A [fee], if given, is saved as its own Expense in
  /// the Fees Category, paid from [fromAccountId] (ADR 0017), in the sending
  /// Account's currency. When that is not the Default Currency the Fee needs a
  /// rate: [feeRate] if the user typed one, else the cached or fetched one.
  /// Both are saved together or not at all. The Fee is titled [feeTitle], or
  /// "Fee" when none is given (ADR 0027).
  Future<String> logExchange({
    required String title,
    String? description,
    String? feeTitle,
    required String fromAccountId,
    required String toAccountId,
    required Money sent,
    required Money received,
    required CalendarDay paidDate,
    LocalTime? localTime,
    Value<String?> trip = const Value.absent(),
    Money? fee,
    DayRate? feeRate,
    Set<String> tagIds = const {},
  }) async {
    final exchange = await _draft(
      EntryType.exchange,
      exchangeLegs(
        from: fromAccountId,
        to: toAccountId,
        sent: sent,
        received: received,
      ),
      paidDate,
      localTime: localTime,
      trip: trip,
      dayRate: DayRate(
        Rate.implied(sent, received),
        received.currency,
        RateKind.implied,
      ),
      tagIds: tagIds,
      title: title,
      description: description,
    );
    final feeEntry = fee == null
        ? null
        : await _draft(
            EntryType.expense,
            expenseLegs(from: fromAccountId, amount: fee),
            paidDate,
            localTime: exchange.localTime,
            trip: Value(exchange.tripId),
            categoryId: stableId('category/fees'),
            dayRate: feeRate,
            title: feeTitle ?? defaultTitle(type: EntryType.expense, fee: true),
          );
    await _db.transaction(() async {
      await _insert(exchange);
      if (feeEntry != null) await _insert(feeEntry);
    });
    return exchange.id;
  }

  Future<Account> _live(String id) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(id) & a.deleted.not())).getSingleOrNull();
    if (account == null) throw ArgumentError.value(id, 'accountId');
    return account;
  }

  /// Carries the whole balance of [fromId], a Cash Wallet or a Goal Account, to
  /// [toAccountId] and deletes it, in one transaction (ADR 0036, 0051); the
  /// Goal is then closed, [reached] or not. A Goal's money may also go to
  /// External (null). In the
  /// same currency it is a Transfer. In another currency it is an Exchange at [rate] (the
  /// destination's currency against its own), with an optional [fee] taken from
  /// a wallet first, so the wallet ends at exactly zero. A fee in a wallet that
  /// isn't the Default Currency needs [feeRate].
  Future<void> moveAllAndDelete({
    required String title,
    String? feeTitle,
    required String fromId,
    required String? toAccountId,
    required CalendarDay paidDate,
    Rate? rate,
    Money? fee,
    DayRate? feeRate,
    bool reached = false,
  }) async {
    final from = await _live(fromId);
    final goal = from.type == AccountType.goalAccount;
    if (!goal && from.type != AccountType.cashWallet) {
      throw ArgumentError.value(fromId, 'fromId');
    }
    final to = toAccountId == null ? null : await _live(toAccountId);
    if (to == null ? !goal : to.type == AccountType.creditCard) {
      throw ArgumentError.value(
        toAccountId,
        'toAccountId',
        'Not a Cash Wallet or Bank Account',
      );
    }
    if (to?.id == fromId) {
      throw ArgumentError.value(toAccountId, 'toAccountId');
    }
    final accounts = AccountsRepository(_db, _hlc);
    final balance = await accounts.balanceOf(fromId);
    if (balance.minorUnits <= 0) {
      throw ArgumentError.value(fromId, 'fromId', 'It is empty');
    }
    final same = to == null || from.currency == to.currency;
    final feeAmount = same || fee == null || fee.minorUnits == 0 ? null : fee;
    final sent = feeAmount == null
        ? balance
        : Money(balance.minorUnits - feeAmount.minorUnits, from.currency);
    if (!same) {
      if (rate == null) throw ArgumentError.value(rate, 'rate');
      if (sent.minorUnits <= 0) throw ArgumentError.value(fee, 'fee');
    }
    await _db.transaction(() async {
      final String entryId;
      if (same) {
        entryId = await logTransfer(
          title: title,
          fromAccountId: fromId,
          toAccountId: toAccountId,
          amount: balance,
          paidDate: paidDate,
        );
      } else {
        final received = rate!.inverse().convert(sent, to.currency);
        if (received.minorUnits <= 0) {
          throw ArgumentError.value(rate, 'rate', 'Too small to convert');
        }
        entryId = await logExchange(
          title: title,
          feeTitle: feeTitle,
          fromAccountId: fromId,
          toAccountId: to.id,
          sent: sent,
          received: received,
          paidDate: paidDate,
          fee: feeAmount,
          feeRate: feeRate,
        );
      }
      goal
          ? await GoalsRepository(
              _db,
              _hlc,
            ).close(fromId, paidDate, entryId: entryId, reached: reached)
          : await accounts.deleteCashWallet(fromId);
    });
  }

  /// The Leg's Account, or the Cash Wallet it would create: a wallet exists
  /// only once an Entry in its currency is saved ([_insert] creates it).
  Future<Account> _liveOrNewWallet(LegDraft leg) async {
    final currency = leg.amount.currency;
    if (leg.accountId != AccountsRepository.cashWalletId(currency)) {
      return _live(leg.accountId);
    }
    return AccountsRepository(_db, _hlc).pendingCashWallet(currency);
  }

  Future<String> _record(
    EntryType type,
    List<LegDraft> legs,
    CalendarDay paidDate, {
    LocalTime? localTime,
    Value<String?> trip = const Value.absent(),
    required String title,
    String? description,
    String? categoryId,
    String? refundOfEntryId,
    DayRate? dayRate,
    Set<String> tagIds = const {},
    Coverage? coverage,
    EntryStatus status = EntryStatus.confirmed,
    String? debitCardId,
    bool? converts,
  }) async {
    final draft = await _draft(
      type,
      legs,
      paidDate,
      localTime: localTime,
      trip: trip,
      title: title,
      description: description,
      categoryId: categoryId,
      refundOfEntryId: refundOfEntryId,
      dayRate: dayRate,
      tagIds: tagIds,
      coverage: coverage,
      status: status,
      debitCardId: debitCardId,
      converts: converts,
    );
    await _db.transaction(() => _insert(draft));
    return draft.id;
  }

  /// Refuses anything but a Transfer or Exchange on a Goal Account (ADR 0026).
  static void _checkMoves(Account account, EntryType type) {
    if (account.type.onlyMoves &&
        !const [
          EntryType.transfer,
          EntryType.cardPayment,
          EntryType.exchange,
        ].contains(type)) {
      throw ArgumentError.value(account.id, 'accountId', 'A Goal Account');
    }
  }

  /// The Day's Rate an Entry is saved with: none for an Exchange (its own
  /// rate is [dayRate]), for the home currency or for an Entry with two Legs;
  /// otherwise [dayRate] if given, else the cached or fetched one. With none
  /// to use, a Confirmed Entry throws [RateUnavailableException] and the user
  /// has to type one; a Pending one waits for its rate (ADR 0022).
  Future<DayRate?> _settleRate(
    EntryType type,
    String currency,
    int legCount,
    CalendarDay paidDate,
    DayRate? dayRate,
    EntryStatus status,
  ) async {
    if (type == EntryType.exchange) return dayRate;
    final home =
        (await _db.select(_db.appSettings).getSingleOrNull())?.defaultCurrency;
    if (home == null || currency == home || legCount > 1) return null;
    if (dayRate != null && dayRate.to != home) {
      throw ArgumentError.value(dayRate.to, 'dayRate', 'Must convert to $home');
    }
    final rate = dayRate ?? await _rates.dayRate(currency, home, paidDate);
    if (rate == null && status == EntryStatus.confirmed) {
      throw RateUnavailableException(from: currency, to: home);
    }
    return rate;
  }

  /// Checks an Entry and settles its Day's Rate, before anything is written
  /// (the network is never used inside a transaction). Every Leg's Account
  /// must exist. A single Leg in another currency than its Account's is
  /// converted into it, at [conversion] if given, else at the rate for the
  /// Paid Date, and the original amount is kept (ADR 0025). An Entry in a
  /// foreign currency
  /// keeps [dayRate] if given, otherwise the rate for its Paid Date, or this
  /// throws [RateUnavailableException] when there is none to use and the user
  /// has to type one. An Entry with two Legs needs none for its totals.
  Future<_Draft> _draft(
    EntryType type,
    List<LegDraft> legs,
    CalendarDay paidDate, {
    LocalTime? localTime,
    bool timeNow = true,
    Value<String?> trip = const Value.absent(),
    bool oneOff = false,
    required String title,
    String? description,
    String? categoryId,
    String? refundOfEntryId,
    DayRate? dayRate,
    DayRate? conversion,
    Set<String> tagIds = const {},
    Coverage? coverage,
    EntryStatus status = EntryStatus.confirmed,
    String? id,
    String? recurringRuleId,
    bool estimated = false,
    String? debitCardId,
    String? installmentPlanId,
    int? installmentIndex,
    bool? converts,
    String? personId,
    String? billId,
  }) async {
    final cleanTitle = _requireTitle(title);
    if (debitCardId != null) {
      await _checkCardBelongsTo(debitCardId, legs.first.accountId, type);
    }
    if (type == EntryType.installment && installmentPlanId == null) {
      throw ArgumentError.value(installmentPlanId, 'installmentPlanId');
    }
    Money? original;
    DayRate? originalRate;
    for (final leg in legs) {
      final account = await _liveOrNewWallet(leg);
      _checkMoves(account, type);
      if (account.currency == leg.amount.currency) continue;
      if (!(converts ??
          type == EntryType.expense || type == EntryType.installment)) {
        throw ArgumentError.value(
          leg.amount,
          'amount',
          'Must be in the Account currency, ${account.currency}',
        );
      }
      original = leg.amount.minorUnits < 0 ? -leg.amount : leg.amount;
      originalRate = await _conversion(
        original.currency,
        account.currency,
        paidDate,
        conversion,
      );
    }
    if (original != null) {
      final LegDraft(:accountId, :amount) = legs.single;
      final charged = _converted(original, originalRate!);
      legs = [LegDraft(accountId, amount.minorUnits < 0 ? -charged : charged)];
      dayRate =
          await _homeRateOf(original.currency, originalRate) ?? dayRate;
    } else if (conversion != null) {
      throw ArgumentError.value(conversion, 'conversion', 'Nothing to convert');
    }
    final rate = legs.isEmpty
        ? null
        : await _settleRate(
            type,
            legs.first.amount.currency,
            legs.length,
            paidDate,
            dayRate,
            status,
          );
    // Only what the user adds by hand joins the Trip of its day: a Recurring
    // Rule's or a plan's Entry has a fixed id and never does (ADR 0023).
    final tripId = trip.present
        ? trip.value
        : id == null
        ? refundOfEntryId == null
              ? await _tripOn(paidDate)
              : await _liveTripOf(refundOfEntryId)
        : null;
    await _checkTrip(type, tripId, oneOff, given: trip.present);
    return _Draft(
      id ?? _uuid.v4(),
      type,
      legs,
      paidDate,
      categoryId,
      refundOfEntryId,
      rate,
      tagIds,
      coverage,
      status,
      recurringRuleId,
      estimated,
      cleanTitle,
      _blankToNull(description),
      debitCardId,
      installmentPlanId,
      installmentIndex,
      original,
      originalRate,
      tripId,
      oneOff,
      // One the app makes ahead of time hasn't happened yet.
      personId,
      billId,
      localTime ??
          (!timeNow || status == EntryStatus.pending && id != null
              ? null
              : await _timeNow(paidDate)),
    );
  }

  /// The Trip whose days include [day], if any.
  Future<String?> _tripOn(CalendarDay day) async {
    final rows = await liveTrips(_db).get();
    return tripOn([for (final r in rows) tripOfRow(r)], day)?.id;
  }

  /// The live Trip Entry [entryId] is on, if any.
  Future<String?> _liveTripOf(String entryId) async {
    final entry = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(entryId))).getSingleOrNull();
    return _liveTrip(entry?.tripId);
  }

  /// [tripId], unless that Trip was deleted.
  Future<String?> _liveTrip(String? tripId) async =>
      (await liveTrips(_db).get()).any((t) => t.id == tripId) ? tripId : null;

  Future<void> _checkTrip(
    EntryType type,
    String? tripId,
    bool oneOff, {
    required bool given,
  }) async {
    if (oneOff && (tripId == null || type != EntryType.expense)) {
      throw ArgumentError.value(oneOff, 'oneOff', 'Only an Expense on a Trip');
    }
    if (given &&
        tripId != null &&
        await _liveTrip(tripId) == null) {
      throw ArgumentError.value(tripId, 'trip', 'Unknown Trip');
    }
  }

  /// The time it is where the phone is, for an Entry paid [day]. Null for
  /// another day than today, whose time nobody told, and when the phone
  /// doesn't know its time zone.
  Future<LocalTime?> _timeNow(CalendarDay day) async {
    final zone = await _location.timeZone();
    if (zone == null) return null;
    final now = LocalMoment.at(_hlc.now, zone);
    return now.day == day ? now.time : null;
  }

  /// The rate that turns [from] into the Account's currency [to]: [typed] if
  /// the user typed one, else the cached or fetched one for [day]. Throws
  /// [RateUnavailableException] with none, so the user is asked to type it.
  Future<DayRate> _conversion(
    String from,
    String to,
    CalendarDay day,
    DayRate? typed,
  ) async {
    if (typed != null && typed.to != to) {
      throw ArgumentError.value(typed.to, 'conversion', 'Must convert to $to');
    }
    final rate = typed ?? await _rates.dayRate(from, to, day);
    if (rate == null) throw RateUnavailableException(from: from, to: to);
    return rate;
  }

  /// What [original] is in the Account's currency at [rate].
  static Money _converted(Money original, DayRate rate) {
    final charged = rate.rate.convert(original, rate.to);
    if (charged.minorUnits <= 0) {
      throw ArgumentError.value(rate.rate, 'conversion', 'Too small');
    }
    return charged;
  }

  /// The Day's Rate of an Entry whose original is in the Default Currency: the
  /// same rate the other way round, so its value there is what was paid. Null
  /// for any other original.
  Future<DayRate?> _homeRateOf(String original, DayRate rate) async {
    final home = (await _db.select(_db.appSettings).getSingleOrNull())
        ?.defaultCurrency;
    return original == home
        ? DayRate(rate.rate.inverse(), original, rate.kind)
        : null;
  }

  /// Whether [cardId] is a live Debit Card of the Bank Account [accountId].
  Future<bool> _isLiveCardOf(String cardId, String accountId) async =>
      await (_db.select(_db.debitCards)..where(
            (d) =>
                d.id.equals(cardId) &
                d.bankAccountId.equals(accountId) &
                d.deleted.not(),
          ))
          .getSingleOrNull() !=
      null;

  /// A Debit Card goes on an Expense, and is one of its Bank Account's live
  /// cards. Throws [ArgumentError] otherwise.
  Future<void> _checkCardBelongsTo(
    String cardId,
    String accountId,
    EntryType type,
  ) async {
    if (type != EntryType.expense) {
      throw ArgumentError('Only an Expense has a Debit Card');
    }
    if (!await _isLiveCardOf(cardId, accountId)) {
      throw ArgumentError.value(cardId, 'debitCardId', 'Not a card of it');
    }
  }

  /// [title] trimmed; an Entry is never saved without one (ADR 0027).
  static String _requireTitle(String title) {
    final clean = title.trim();
    if (clean.isEmpty) throw ArgumentError.value(title, 'title', 'Required');
    return clean;
  }

  static String? _blankToNull(String? text) {
    final clean = text?.trim();
    return clean == null || clean.isEmpty ? null : clean;
  }

  /// Stores a checked Entry and its Legs. Call inside a transaction.
  /// [hlc] is [Hlc.seed] for one the app makes by itself: any change the user
  /// makes to it, on any phone, is newer (ADR 0044).
  Future<void> _insert(_Draft d, {String? hlc}) async {
    await _db
        .into(_db.entries)
        .insert(
          EntriesCompanion.insert(
            id: d.id,
            hlc: hlc ?? _hlc.stamp(),
            type: d.type,
            title: Value(d.title),
            description: Value(d.description),
            status: Value(d.status),
            recurringRuleId: Value(d.recurringRuleId),
            estimated: Value(d.estimated),
            debitCardId: Value(d.debitCardId),
            installmentPlanId: Value(d.installmentPlanId),
            installmentIndex: Value(d.installmentIndex),
            categoryId: Value(d.categoryId),
            refundOfEntryId: Value(d.refundOfEntryId),
            paidDate: d.paidDate.toString(),
            coverageStart: Value(d.coverage?.start.toString()),
            coverageEnd: Value(d.coverage?.end.toString()),
            coverageUnit: Value(d.coverage?.unit),
            dayRate: Value(d.dayRate?.rate.toString()),
            dayRateTo: Value(d.dayRate?.to),
            dayRateKind: Value(d.dayRate?.kind),
            originalAmount: Value(d.original?.minorUnits),
            originalCurrency: Value(d.original?.currency),
            originalRate: Value(d.originalRate?.rate.toString()),
            originalRateKind: Value(d.originalRate?.kind),
            localTime: Value(d.localTime?.clock),
            timeZone: Value(d.localTime?.zone),
            tripId: Value(d.tripId),
            oneOff: Value(d.oneOff),
            personId: Value(d.personId),
            billId: Value(d.billId),
          ),
        );
    for (final tag in d.tagIds) {
      await _db
          .into(_db.entryTags)
          .insert(EntryTagsCompanion.insert(entryId: d.id, tagId: tag));
    }
    for (final leg in d.legs) {
      // Insert-or-ignore: a wallet made for the first Entry in a currency.
      if (leg.accountId ==
          AccountsRepository.cashWalletId(leg.amount.currency)) {
        await AccountsRepository(
          _db,
          _hlc,
        ).ensureCashWallet(leg.amount.currency);
      }
      await _db
          .into(_db.legs)
          .insert(
            LegsCompanion.insert(
              id: _uuid.v4(),
              entryId: d.id,
              accountId: leg.accountId,
              amount: leg.amount.minorUnits,
              currency: leg.amount.currency,
            ),
          );
    }
    // The stable-id wallet may be deleted while another is the default.
    await _bringBackAccounts();
  }

  /// How long a deleted Entry can be restored (ADR 0019).
  static const undeleteWindow = restoreWindow;

  /// The stamp every Entry deleted before now less [undeleteWindow] sorts
  /// below. Stamps start with their time, so text order is time order
  /// (ADR 0009).
  String get _purgeCutoff => Hlc(
    _hlc.now.subtract(undeleteWindow).millisecondsSinceEpoch,
    0,
    '',
  ).toString();

  /// Deletes an Entry by marking it, so Merge can pass the delete on and it
  /// can be undone (ADR 0003). Its legs stop counting toward balances. It
  /// can be restored for 30 days (ADR 0019). A payment toward an Installment
  /// stops counting too (ADR 0038). A deleted Account that holds money again
  /// comes back (ADR 0015).
  Future<void> delete(String id) => _db.transaction(() async {
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(deleted: const Value(true), hlc: Value(_hlc.stamp())),
    );
    await _setPaymentDeleted(id, true);
    await _syncInstallmentOf(id);
    await _bringBackAccounts();
  });

  /// Brings back an Entry deleted less than 30 days ago. False when it
  /// isn't deleted, doesn't exist, or its time has passed. Throws
  /// [RestoreBlockedException] when one of its Accounts has been deleted
  /// since (its Legs would count in an Account that is gone), or when the
  /// Installment or fee it paid was paid again meanwhile (ADR 0041), or when
  /// it was discarded and its Period has another by now (ADR 0023).
  Future<bool> restore(String id) => _db.transaction(() async {
    // First, so an Account an older version left deleted with money in it
    // doesn't refuse the Undo that would put it right.
    await _bringBackAccounts();
    if (await _usesDeletedAccount(id)) {
      throw const RestoreBlockedException(RestoreBlock.accountDeleted);
    }
    if (await _wouldOverpay(id)) {
      throw const RestoreBlockedException(RestoreBlock.alreadyPaid);
    }
    if (await _periodTaken(id)) {
      throw const RestoreBlockedException(RestoreBlock.periodTaken);
    }
    final restored =
        await (_db.update(_db.entries)..where(
              (e) =>
                  e.id.equals(id) &
                  e.deleted &
                  e.hlc.isBiggerOrEqualValue(_purgeCutoff),
            ))
            .write(
              EntriesCompanion(
                deleted: const Value(false),
                hlc: Value(_hlc.stamp()),
              ),
            ) >
        0;
    if (restored) {
      await _followExpense(id);
      await _setPaymentDeleted(id, false);
      await _syncInstallmentOf(id);
    }
    return restored;
  });

  Future<void> _bringBackAccounts() =>
      AccountsRepository(_db, _hlc).bringBackWithMoney();

  /// Puts a linked Refund on the Trip its Expense is on now: that may have
  /// moved while the Refund was deleted (ADR 0045).
  Future<void> _followExpense(String id) async {
    final entry = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id))).getSingle();
    final of = entry.refundOfEntryId;
    if (of == null) return;
    final expense = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(of))).getSingleOrNull();
    if (expense == null || expense.tripId == entry.tripId) return;
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(tripId: Value(expense.tripId)),
    );
  }

  /// Marks the Installment or fee payment Entry [entryId] made as deleted or
  /// not.
  Future<void> _setPaymentDeleted(String entryId, bool deleted) async {
    await (_db.update(
      _db.installmentPayments,
    )..where((p) => p.entryId.equals(entryId))).write(
      InstallmentPaymentsCompanion(
        deleted: Value(deleted),
        hlc: Value(_hlc.stamp()),
      ),
    );
    await (_db.update(
      _db.installmentFeePayments,
    )..where((p) => p.entryId.equals(entryId))).write(
      InstallmentFeePaymentsCompanion(
        deleted: Value(deleted),
        hlc: Value(_hlc.stamp()),
      ),
    );
  }

  /// Brings the Pending Entry of the Installment or fee that Entry [entryId]
  /// was for in step, after that Entry changed (ADR 0038, 0041).
  Future<void> _syncInstallmentOf(String entryId) async {
    final e = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(entryId))).getSingleOrNull();
    final plan = e?.installmentPlanId, index = e?.installmentIndex;
    if (plan != null && index != null) {
      await syncPendingInstallment(plan, index);
      return;
    }
    if (e?.type != EntryType.expense) return;
    final payment =
        await (_db.select(_db.installmentFeePayments)
              ..where((p) => p.entryId.equals(entryId))
              ..limit(1))
            .getSingleOrNull();
    final planId =
        payment?.planId ?? (await _projectedCharge(entryId))?.plan.id;
    if (planId != null) await syncChargesOf(planId);
  }

  /// Whether bringing back the plan payment Entry [entryId] made would pay
  /// more than is left on its Installment or fee.
  Future<bool> _wouldOverpay(String entryId) async {
    Future<InstallmentPlan?> livePlan(String id) async {
      final row = await (_db.select(
        _db.installmentPlans,
      )..where((p) => p.id.equals(id) & p.deleted.not())).getSingleOrNull();
      return row == null ? null : planOfRow(row);
    }

    final fee =
        await (_db.select(_db.installmentFeePayments)
              ..where((p) => p.entryId.equals(entryId) & p.deleted)
              ..limit(1))
            .getSingleOrNull();
    if (fee != null) {
      final plan = await livePlan(fee.planId);
      if (plan == null) return false;
      final charge = (await chargesOf(plan))
          .where((o) => o.feeId == fee.feeId && o.index == fee.occurrenceIndex)
          .firstOrNull;
      return charge != null && fee.amount > charge.remaining.minorUnits;
    }
    final payment =
        await (_db.select(_db.installmentPayments)
              ..where((p) => p.entryId.equals(entryId) & p.deleted)
              ..limit(1))
            .getSingleOrNull();
    final plan = payment == null ? null : await livePlan(payment.planId);
    if (payment == null || plan == null) return false;
    final others =
        await (_db.select(_db.installmentPayments)..where(
              (p) =>
                  p.planId.equals(plan.id) &
                  p.installmentIndex.equals(payment.installmentIndex) &
                  p.deleted.not(),
            ))
            .get();
    final paid = others.fold(0, (sum, p) => sum + p.amount);
    return paid + payment.amount >
        plan.schedule.amounts[payment.installmentIndex].minorUnits;
  }

  /// Whether Account [id] is there to charge. A plan outlives its Account:
  /// it is then paid from others and makes no more Pending Entries.
  Future<bool> _accountIsLive(String id) async =>
      await (_db.select(
        _db.accounts,
      )..where((a) => a.id.equals(id) & a.deleted.not())).getSingleOrNull() !=
      null;

  Future<bool> _usesDeletedAccount(String id) async =>
      (await _db
              .customSelect(
                'SELECT 1 FROM legs l JOIN accounts a ON a.id = l.account_id '
                'WHERE l.entry_id = ? AND a.deleted = 1 LIMIT 1',
                variables: [Variable.withString(id)],
                readsFrom: {_db.legs, _db.accounts},
              )
              .get())
          .isNotEmpty;

  /// Whether the discarded occurrence [id] has a live Entry of its Recurring
  /// Rule in its Period. One that was confirmed is a real payment, so it
  /// always comes back.
  Future<bool> _periodTaken(String id) async {
    final e =
        await (_db.select(_db.entries)..where(
              (e) =>
                  e.id.equals(id) &
                  e.deleted &
                  e.status.equalsValue(EntryStatus.pending) &
                  e.recurringRuleId.isNotNull(),
            ))
            .getSingleOrNull();
    if (e == null) return false;
    final rule = await (_db.select(
      _db.recurringRules,
    )..where((r) => r.id.equals(e.recurringRuleId!))).getSingleOrNull();
    if (rule == null) return false;
    final start = CalendarDay.parse(rule.startDate);
    int period(Entry e) => Recurrence(
      rule.unit,
      rule.every,
    ).periodOf(start, CalendarDay.parse(e.paidDate));
    final live = await (_db.select(
      _db.entries,
    )..where((o) => o.recurringRuleId.equals(rule.id) & o.deleted.not())).get();
    return live.any((o) => period(o) == period(e));
  }

  /// Removes the content of every Entry deleted over 30 days ago, its Legs
  /// and Tag links, and returns how many (ADR 0019). A bare Delete Marker (id
  /// and stamp) stays, so Merge still passes the delete on. A Refund of a
  /// purged Expense keeps its Category and loses only the link.
  Future<int> purgeExpired() => _db.transaction(() async {
    Expression<bool> expired($EntriesTable e) =>
        e.deleted & e.hlc.isSmallerThanValue(_purgeCutoff);
    final old = await (_db.select(_db.entries)..where(expired)).get();
    if (old.isEmpty) return 0;
    // The ids stay in the database as a subquery, so no list of them grows
    // past SQLite's limit on variables.
    final oldIds = _db.selectOnly(_db.entries)
      ..addColumns([_db.entries.id])
      ..where(expired(_db.entries));
    final refunds = await (_db.select(
      _db.entries,
    )..where((e) => e.refundOfEntryId.isInQuery(oldIds))).get();
    final purged = {for (final e in old) e.id};
    for (final r in refunds) {
      if (purged.contains(r.id)) continue; // goes too
      // A change to a synced record, so it gets a new stamp.
      await (_db.update(_db.entries)..where((e) => e.id.equals(r.id))).write(
        EntriesCompanion(
          refundOfEntryId: const Value(null),
          hlc: Value(_hlc.stamp()),
        ),
      );
    }
    await (_db.delete(
      _db.legs,
    )..where((l) => l.entryId.isInQuery(oldIds))).go();
    await (_db.delete(
      _db.entryTags,
    )..where((t) => t.entryId.isInQuery(oldIds))).go();
    await (_db.delete(
      _db.installmentPayments,
    )..where((p) => p.entryId.isInQuery(oldIds))).go();
    await (_db.delete(
      _db.installmentFeePayments,
    )..where((p) => p.entryId.isInQuery(oldIds))).go();
    await _db.customStatement(
      'INSERT OR REPLACE INTO delete_markers (id, hlc, deleted) '
      'SELECT id, hlc, 1 FROM entries WHERE deleted = 1 AND hlc < ?',
      [_purgeCutoff],
    );
    await (_db.delete(_db.entries)..where(expired)).go();
    return old.length;
  });

  /// Corrects what a Pending Expense was paid: [amount] in any currency, from
  /// [accountId]. An import may have read the wrong one. It is converted as a
  /// new one is, at [conversion] if given (ADR 0025); what its old amount was
  /// worth is forgotten. [then] is what else changes: both are saved, or none.
  Future<void> repay(
    String id, {
    required Money amount,
    required String accountId,
    required CalendarDay paidDate,
    DayRate? conversion,
    Future<void> Function()? then,
  }) async {
    final entry = await requirePending(id);
    if (entry.type != EntryType.expense ||
        entry.personId != null ||
        await _planPaidBy(entry) != null) {
      throw ArgumentError.value(id, 'id', 'Keeps its currency');
    }
    final draft = await _draft(
      EntryType.expense,
      expenseLegs(from: accountId, amount: amount),
      paidDate,
      conversion: conversion,
      status: EntryStatus.pending,
      id: id,
      title: entry.title,
    );
    await _db.transaction(() async {
      await requirePending(id);
      final leg = draft.legs.single;
      if (leg.accountId ==
          AccountsRepository.cashWalletId(leg.amount.currency)) {
        await AccountsRepository(
          _db,
          _hlc,
        ).ensureCashWallet(leg.amount.currency);
      }
      await (_db.update(_db.legs)..where((l) => l.entryId.equals(id))).write(
        LegsCompanion(
          accountId: Value(leg.accountId),
          amount: Value(leg.amount.minorUnits),
          currency: Value(leg.amount.currency),
        ),
      );
      await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
        EntriesCompanion(
          hlc: Value(_hlc.stamp()),
          paidDate: Value(paidDate.toString()),
          debitCardId: const Value(null),
          dayRate: Value(draft.dayRate?.rate.toString()),
          dayRateTo: Value(draft.dayRate?.to),
          dayRateKind: Value(draft.dayRate?.kind),
          originalAmount: Value(draft.original?.minorUnits),
          originalCurrency: Value(draft.original?.currency),
          originalRate: Value(draft.originalRate?.rate.toString()),
          originalRateKind: Value(draft.originalRate?.kind),
        ),
      );
      await _bringBackAccounts();
      await then?.call();
    });
  }

  /// Changes an Entry and gives it a new HLC stamp, leaving what isn't given
  /// as it was (ADR 0019). It keeps its stored Day's Rate unless [dayRate] is
  /// given (ADR 0004). Refuses what the Entry's type can't change: [amount]
  /// on an Exchange, [categoryId] on anything but an Expense or an unlinked
  /// Refund, [accountId] on anything but a one-Leg Expense, Income or Refund
  /// (and then only to an Account in the same currency), and [dayRate] on an
  /// Entry that has none. [coverage] sets an Expense's Coverage and
  /// [clearCoverage] removes it (ADR 0020); other types have none.
  /// [debitCard] sets an Expense's Debit Card (`Value(id)`) or removes it
  /// (`Value(null)`); absent leaves it. Moving the Expense to another Account
  /// removes it too. On a converted Entry (ADR 0025) [amount] is what was
  /// really paid, in its own currency, and [conversion] is a new rate into the
  /// Account's currency; either one converts it again.
  Future<void> update(
    String id, {
    String? title,
    String? description,
    Money? amount,
    String? accountId,
    String? categoryId,
    CalendarDay? paidDate,
    LocalTime? localTime,
    Value<String?> trip = const Value.absent(),
    bool? oneOff,
    Set<String>? tagIds,
    DayRate? dayRate,
    DayRate? conversion,
    Coverage? coverage,
    bool clearCoverage = false,
    Value<String?> debitCard = const Value.absent(),
  }) => _db.transaction(() async {
    final newTitle = title == null ? null : _requireTitle(title);
    final entry = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id) & e.deleted.not())).getSingleOrNull();
    if (entry == null) throw ArgumentError.value(id, 'id');
    if (paidDate != null && paidDate.toString() != entry.paidDate) {
      final plan = await _planPaidBy(entry);
      if (plan != null) checkPaidOn(plan, paidDate);
    }
    final legs = await (_db.select(
      _db.legs,
    )..where((l) => l.entryId.equals(id))).get();
    if (legs.isEmpty) throw ArgumentError.value(id, 'id', 'Has no Legs');
    final currency = legs.first.currency;
    final original = _storedOriginal(entry);
    final oldRate = _storedOriginalRate(entry, currency);
    if (conversion != null && (original == null || conversion.to != currency)) {
      throw ArgumentError.value(conversion, 'conversion', 'Nothing to convert');
    }
    final paidCurrency = original?.currency ?? currency;
    final single =
        legs.length == 1 &&
        // Whose money went into another Account than planned.
        (entry.personId != null || const [
          EntryType.expense,
          EntryType.income,
          EntryType.refund,
          EntryType.installment,
        ].contains(entry.type));
    if (amount != null) {
      if (entry.type == EntryType.exchange) {
        throw ArgumentError('An Exchange keeps its amounts');
      }
      if (amount.minorUnits <= 0 || amount.currency != paidCurrency) {
        throw ArgumentError.value(
          amount,
          'amount',
          'Must be above zero, in $paidCurrency',
        );
      }
    }
    if (accountId != null) {
      if (!single) throw ArgumentError('This Entry keeps its Account');
      final account = await _live(accountId);
      _checkMoves(account, entry.type);
      if (account.currency != currency) {
        throw ArgumentError.value(accountId, 'accountId', 'Not in $currency');
      }
      if (entry.personId != null &&
          legs.single.amount > 0 &&
          account.type == AccountType.creditCard) {
        throw ArgumentError('A Payback never goes into a Credit Card');
      }
    }
    if (categoryId != null &&
        await (_db.select(_db.categories)
                  ..where((c) => c.id.equals(categoryId) & c.deleted.not()))
                .getSingleOrNull() ==
            null) {
      throw ArgumentError.value(categoryId, 'categoryId', 'Unknown Category');
    }
    if (tagIds != null) {
      final known = await (_db.select(
        _db.tags,
      )..where((t) => t.id.isIn(tagIds) & t.deleted.not())).get();
      if (known.length != tagIds.length) {
        throw ArgumentError.value(tagIds, 'tagIds', 'Unknown Tag');
      }
    }
    if (categoryId != null &&
        !(entry.type == EntryType.expense ||
            (entry.type == EntryType.refund &&
                entry.refundOfEntryId == null))) {
      throw ArgumentError('This Entry has no Category of its own');
    }
    if ((coverage != null || clearCoverage) &&
        entry.type != EntryType.expense) {
      throw ArgumentError('Only an Expense has Coverage');
    }
    final newTrip = trip.present ? trip.value : await _liveTrip(entry.tripId);
    // Off its Trip, nothing is a One-off.
    final newOneOff = oneOff ?? (newTrip != null && entry.oneOff);
    if (trip.present || oneOff != null) {
      await _checkTrip(entry.type, newTrip, newOneOff, given: trip.present);
    }
    // The card stays only on the Account it was picked for.
    final newAccount = accountId ?? legs.first.accountId;
    final newCard = debitCard.present ? debitCard.value : null;
    if (newCard != null) {
      await _checkCardBelongsTo(newCard, newAccount, entry.type);
    }
    final movedAway = newAccount != legs.first.accountId;
    if (dayRate != null) {
      // A Pending foreign Entry may have none yet: typing one gives it its
      // first (ADR 0022). Any other Entry keeps the rate it has.
      final home = (await _db.select(_db.appSettings).getSingleOrNull())
          ?.defaultCurrency;
      final firstRate =
          entry.dayRate == null &&
          entry.status == EntryStatus.pending &&
          single &&
          currency != home &&
          dayRate.to == home;
      if (!firstRate &&
          (entry.dayRate == null || dayRate.to != entry.dayRateTo)) {
        throw ArgumentError.value(dayRate, 'dayRate', 'This Entry has no rate');
      }
    }
    // A converted Entry is converted again when its amount or rate changes.
    final converts =
        original != null && (amount != null || conversion != null);
    final newOriginal = amount ?? original;
    final charged = converts
        ? _converted(newOriginal!, conversion ?? oldRate!)
        : amount;
    final homeRate =
        (conversion == null
            ? null
            : await _homeRateOf(original!.currency, conversion)) ??
        dayRate;
    // A Coverage column is set, cleared to null, or left alone.
    Value<T?> change<T>(T? set) => set != null
        ? Value(set)
        : clearCoverage
        ? Value<T?>(null)
        : const Value.absent();
    await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
      EntriesCompanion(
        hlc: Value(_hlc.stamp()),
        title: newTitle == null ? const Value.absent() : Value(newTitle),
        // An empty text clears the Description.
        description: description == null
            ? const Value.absent()
            : Value(_blankToNull(description)),
        categoryId: categoryId == null
            ? const Value.absent()
            : Value(categoryId),
        paidDate: paidDate == null
            ? const Value.absent()
            : Value(paidDate.toString()),
        coverageStart: change(coverage?.start.toString()),
        coverageEnd: change(coverage?.end.toString()),
        coverageUnit: change(coverage?.unit),
        debitCardId: debitCard.present
            ? debitCard
            : movedAway
            ? const Value(null)
            : const Value.absent(),
        dayRate: homeRate == null
            ? const Value.absent()
            : Value(homeRate.rate.toString()),
        dayRateTo: homeRate == null ? const Value.absent() : Value(homeRate.to),
        dayRateKind: homeRate == null
            ? const Value.absent()
            : Value(homeRate.kind),
        localTime: localTime == null
            ? const Value.absent()
            : Value(localTime.clock),
        timeZone: localTime == null
            ? const Value.absent()
            : Value(localTime.zone),
        tripId: trip,
        // Untouched, so a Trip deleted and brought back finds it as it was.
        oneOff: trip.present || oneOff != null
            ? Value(newOneOff)
            : const Value.absent(),
        originalAmount: converts
            ? Value(newOriginal!.minorUnits)
            : const Value.absent(),
        originalRate: conversion == null
            ? const Value.absent()
            : Value(conversion.rate.toString()),
        originalRateKind: conversion == null
            ? const Value.absent()
            : Value(conversion.kind),
      ),
    );
    if (trip.present && entry.type == EntryType.expense) {
      // Its Refunds go where it goes (ADR 0045).
      await (_db.update(
        _db.entries,
      )..where((e) => e.refundOfEntryId.equals(id) & e.deleted.not())).write(
        EntriesCompanion(tripId: trip, hlc: Value(_hlc.stamp())),
      );
    }
    for (final leg in legs) {
      if (charged == null && accountId == null) break;
      await (_db.update(_db.legs)..where((l) => l.id.equals(leg.id))).write(
        LegsCompanion(
          amount: charged == null
              ? const Value.absent()
              : Value(
                  leg.amount < 0 ? -charged.minorUnits : charged.minorUnits,
                ),
          accountId: accountId == null
              ? const Value.absent()
              : Value(accountId),
        ),
      );
    }
    if (tagIds != null) {
      await (_db.delete(
        _db.entryTags,
      )..where((t) => t.entryId.equals(id))).go();
      for (final tag in tagIds) {
        await _db
            .into(_db.entryTags)
            .insert(EntryTagsCompanion.insert(entryId: id, tagId: tag));
      }
    }
    // An Installment payment keeps its payment record in step (ADR 0038).
    if (entry.type == EntryType.installment &&
        entry.installmentPlanId != null &&
        entry.installmentIndex != null) {
      // In the plan's currency, whatever the Account's is.
      final paid = newOriginal ?? Money(
        legs.length == 1
            ? (legs.first.amount < 0 ? -legs.first.amount : legs.first.amount)
            : 0,
        currency,
      );
      if (paid.minorUnits > 0 && legs.length == 1) {
        final paymentDate = paidDate ?? CalendarDay.parse(entry.paidDate);
        await (_db.update(_db.installmentPayments)..where(
              (p) => p.entryId.equals(id),
            ))
            .write(
              InstallmentPaymentsCompanion(
                amount: Value(paid.minorUnits),
                accountId: Value(newAccount),
                paidDate: Value(paymentDate.toString()),
                hlc: Value(_hlc.stamp()),
              ),
            );
      }
      await syncPendingInstallment(
        entry.installmentPlanId!,
        entry.installmentIndex!,
      );
    } else if (entry.type == EntryType.expense && legs.length == 1) {
      // So does a payment of a plan's fee or commission (ADR 0041).
      final followed =
          await (_db.update(
            _db.installmentFeePayments,
          )..where((p) => p.entryId.equals(id))).write(
            InstallmentFeePaymentsCompanion(
              amount: Value(
                newOriginal?.minorUnits ?? legs.first.amount.abs(),
              ),
              accountId: Value(newAccount),
              paidDate: Value(paidDate?.toString() ?? entry.paidDate),
              hlc: Value(_hlc.stamp()),
            ),
          );
      if (followed > 0) await _syncInstallmentOf(id);
    }
    await _bringBackAccounts();
  });

  /// Copies the live Entry [id] as a new Confirmed one paid today: a fresh id
  /// and stamp, the same title, description, amount, Category, Tags, Accounts
  /// and Coverage. A foreign one gets today's Day's Rate (an Exchange keeps
  /// its own). A Refund's link to its Expense is not copied.
  /// Returns the new id.
  Future<String> duplicate(String id) async {
    final e = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id) & e.deleted.not())).getSingleOrNull();
    if (e == null) throw ArgumentError.value(id, 'id');
    if (e.type == EntryType.installment) {
      throw ArgumentError('An Installment payment is not duplicated');
    }
    final legs = [
      for (final l in await (_db.select(
        _db.legs,
      )..where((l) => l.entryId.equals(id))).get())
        LegDraft(l.accountId, Money(l.amount, l.currency)),
    ];
    final tags = {
      for (final t in await (_db.select(
        _db.entryTags,
      )..where((t) => t.entryId.equals(id))).get())
        t.tagId,
    };
    // A card since deleted isn't copied.
    final card = e.debitCardId;
    final keepCard =
        card != null && await _isLiveCardOf(card, legs.first.accountId);
    final original = _storedOriginal(e);
    return _record(
      e.type,
      // Spent again, so converted again.
      original == null ? legs : [
              LegDraft(
                legs.single.accountId,
                legs.single.amount.minorUnits < 0 ? -original : original,
              ),
            ],
      converts: original != null,
      CalendarDay.of(_hlc.now),
      debitCardId: keepCard ? card : null,
      title: e.title,
      description: e.description,
      categoryId: e.categoryId,
      dayRate: e.type == EntryType.exchange ? _storedRate(e) : null,
      tagIds: tags,
      coverage: _storedCoverage(e),
    );
  }

  /// Every live Confirmed Entry, newest Paid Date first. Pending ones are in
  /// [watchPending].
  // shortcut: loads every Entry into memory and filters there; page it (and
  // filter in SQL) when a list gets long enough to be slow.
  Stream<List<EntryItem>> watchEntries() => _watchItems(deleted: false);

  /// The Inbox: live Pending Entries, newest Paid Date first (ADR 0022).
  Stream<List<EntryItem>> watchPending() =>
      _watchItems(deleted: false, status: EntryStatus.pending);

  /// Entries deleted in the last 30 days, the latest first (ADR 0019).
  Stream<List<EntryItem>> watchDeleted() => _watchItems(deleted: true);

  Stream<List<EntryItem>> _watchItems({
    required bool deleted,
    EntryStatus status = EntryStatus.confirmed,
  }) => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.entries,
          _db.legs,
          _db.entryTags,
          _db.trips,
          _db.people,
        },
      )
      .watch()
      .asyncMap((_) async {
        Expression<bool> shown($EntriesTable e) => deleted
            ? e.deleted & e.hlc.isBiggerOrEqualValue(_purgeCutoff)
            : e.deleted.not() & e.status.equalsValue(status);
        final rows =
            await (_db.select(_db.entries)
                  ..where(shown)
                  ..orderBy([
                    (e) => OrderingTerm.desc(e.paidDate),
                    (e) => OrderingTerm.desc(e.hlc),
                  ]))
                .get();
        // A subquery, not a list of ids, which SQLite would cap.
        final ids = _db.selectOnly(_db.entries)
          ..addColumns([_db.entries.id])
          ..where(shown(_db.entries));
        final legs = <String, List<LegDraft>>{};
        for (final l in await (_db.select(
          _db.legs,
        )..where((l) => l.entryId.isInQuery(ids))).get()) {
          (legs[l.entryId] ??= []).add(
            LegDraft(l.accountId, Money(l.amount, l.currency)),
          );
        }
        // A deleted Trip keeps its Entries, on none (ADR 0045).
        final trips = {for (final t in await liveTrips(_db).get()) t.id};
        final people = {
          for (final p in await _db.select(_db.people).get())
            p.id: SplitPerson(p.id, p.name),
        };
        final tags = <String, Set<String>>{};
        for (final t in await (_db.select(
          _db.entryTags,
        )..where((t) => t.entryId.isInQuery(ids))).get()) {
          (tags[t.entryId] ??= {}).add(t.tagId);
        }
        return [
          for (final e in rows)
            EntryItem(
              id: e.id,
              type: e.type,
              paidDate: CalendarDay.parse(e.paidDate),
              legs: legs[e.id] ?? const [],
              pending: e.status == EntryStatus.pending,
              categoryId: e.categoryId,
              refundOfEntryId: e.refundOfEntryId,
              tagIds: tags[e.id] ?? const {},
              localTime: LocalTime.tryParse(e.localTime, e.timeZone),
              dayRate: _storedRate(e),
              original: _storedOriginal(e),
              originalRate: _storedOriginalRate(
                e,
                legs[e.id]?.firstOrNull?.amount.currency,
              ),
              coverage: _storedCoverage(e),
              tripId: trips.contains(e.tripId) ? e.tripId : null,
              oneOff: e.oneOff && trips.contains(e.tripId),
              estimated: e.estimated,
              debitCardId: e.debitCardId,
              installmentPlanId: e.installmentPlanId,
              installmentIndex: e.installmentIndex,
              person: people[e.personId],
              billId: e.billId,
              deletedAt: e.deleted ? Hlc.timeOf(e.hlc) : null,
              title: e.title,
              description: e.description,
            ),
        ];
      });

  /// A bad stored row reads as no Coverage and is logged, rather than
  /// taking the whole list down.
  static Coverage? _storedCoverage(Entry e) {
    final start = e.coverageStart, end = e.coverageEnd;
    final unit = e.coverageUnit;
    if (start == null || end == null || unit == null) return null;
    try {
      return Coverage(CalendarDay.parse(start), CalendarDay.parse(end), unit);
    } on Object catch (error) {
      debugPrint('Entry ${e.id} has a bad Coverage ($start, $end): $error');
      return null;
    }
  }

  static DayRate? _storedRate(Entry e) {
    final rate = Rate.tryParse(e.dayRate ?? '');
    final to = e.dayRateTo, kind = e.dayRateKind;
    return rate == null || to == null || kind == null
        ? null
        : DayRate(rate, to, kind);
  }

  static Money? _storedOriginal(Entry e) {
    final amount = e.originalAmount, currency = e.originalCurrency;
    return amount == null || currency == null ? null : Money(amount, currency);
  }

  /// The rate that made the Leg, in [to], from the original.
  static DayRate? _storedOriginalRate(Entry e, String? to) {
    final rate = Rate.tryParse(e.originalRate ?? '');
    final kind = e.originalRateKind;
    return rate == null || kind == null || to == null
        ? null
        : DayRate(rate, to, kind);
  }

  /// The latest live Expenses in [currency], newest first, to pick one to
  /// link a Refund to.
  // shortcut: the latest 30 only, until Entries has a searchable list (#6).
  Stream<List<ExpenseSummary>> watchRecentExpenses(String currency) => _db
      .customSelect(
        'SELECT e.id, e.category_id, e.paid_date, SUM(l.amount) AS net '
        'FROM entries e JOIN legs l ON l.entry_id = e.id '
        "WHERE e.deleted = 0 AND e.status = $confirmedStatusSql "
        "AND e.type = 'expense' AND l.currency = ? "
        'GROUP BY e.id ORDER BY e.paid_date DESC, e.hlc DESC LIMIT 30',
        variables: [Variable.withString(currency)],
        readsFrom: {_db.entries, _db.legs},
      )
      .map((row) {
        return (
          id: row.read<String>('id'),
          categoryId: row.read<String>('category_id'),
          paidDate: CalendarDay.parse(row.read<String>('paid_date')),
          amount: Money(-row.read<int>('net'), currency),
        );
      })
      .watch();

  /// Money in, money out and External inflows for Paid Dates from [from] up
  /// to, not including, [before], in [currency] (ADR 0016). Entries in other
  /// currencies are converted with their own Day's Rate (ADR 0017). When that
  /// rate targets some other currency than [currency], the result goes a
  /// second hop at the latest rate (the CashFlow is then approximate); with
  /// no rate at all the Entry is counted in `uncounted`, not hidden.
  Stream<CashFlow> watchCashFlow(
    String currency,
    CalendarDay from,
    CalendarDay before,
  ) => _db
      .customSelect(
        'SELECT e.type, l.currency, SUM(l.amount) AS net, e.day_rate, '
        'e.day_rate_to, e.original_amount, e.original_currency '
        'FROM entries e JOIN legs l ON l.entry_id = e.id '
        "WHERE e.deleted = 0 AND e.status = $confirmedStatusSql AND e.paid_date >= ? "
        'AND e.paid_date < ? GROUP BY e.id, l.currency',
        variables: [
          Variable.withString(from.toString()),
          Variable.withString(before.toString()),
        ],
        readsFrom: {_db.entries, _db.legs},
      )
      .watch()
      .asyncMap((rows) async {
        final hops = <String, RateLookup?>{};
        var approximate = false;
        final entries = <FlowEntry>[];
        for (final row in rows) {
          final own = row.read<String>('currency');
          var net = Money(row.read<int>('net'), own);
          final rate = Rate.tryParse(
            row.readNullable<String>('day_rate') ?? '',
          );
          final to = row.readNullable<String>('day_rate_to');
          if (row.readNullable<String>('original_currency') == currency) {
            // Paid in this very currency: no rate comes into it.
            final paid = row.read<int>('original_amount');
            net = Money(net.minorUnits < 0 ? -paid : paid, currency);
          } else if (own != currency && rate != null && to != null) {
            net = rate.convert(net, to);
            if (to != currency) {
              final hop = hops[to] ??= await _rates.latest(to, currency);
              if (hop != null) {
                net = hop.rate.convert(net, currency);
                approximate = true;
              }
            }
          }
          entries.add((
            type: EntryType.values.byName(row.read<String>('type')),
            net: net,
          ));
        }
        return CashFlow.of(entries, currency, approximate: approximate);
      });
}

/// An Entry that has been checked and has its Day's Rate, ready to store.
class _Draft {
  _Draft(
    this.id,
    this.type,
    this.legs,
    this.paidDate,
    this.categoryId,
    this.refundOfEntryId,
    this.dayRate,
    this.tagIds,
    this.coverage,
    this.status,
    this.recurringRuleId,
    this.estimated,
    this.title,
    this.description,
    this.debitCardId,
    this.installmentPlanId,
    this.installmentIndex,
    this.original,
    this.originalRate,
    this.tripId,
    this.oneOff,
    this.personId,
    this.billId,
    this.localTime,
  );

  final String id;
  final EntryType type;
  final List<LegDraft> legs;
  final CalendarDay paidDate;
  final String? categoryId;
  final String? refundOfEntryId;
  final DayRate? dayRate;
  final Set<String> tagIds;
  final Coverage? coverage;
  final EntryStatus status;
  final String? recurringRuleId;
  final bool estimated;
  final String title;
  final String? description;
  final String? debitCardId;
  final String? installmentPlanId;
  final int? installmentIndex;
  final Money? original;
  final DayRate? originalRate;
  final String? tripId;
  final bool oneOff;
  final String? personId;
  final String? billId;
  final LocalTime? localTime;
}

/// Every live Trip, the earliest first, and always in the same order.
SimpleSelectStatement<$TripsTable, TripRow> liveTrips(AppDatabase db) =>
    db.select(db.trips)
      ..where((t) => t.deleted.not())
      ..orderBy([
        (t) => OrderingTerm.asc(t.startDate),
        (t) => OrderingTerm.asc(t.id),
      ]);

Trip tripOfRow(TripRow r) => Trip(
  id: r.id,
  name: r.name,
  start: CalendarDay.parse(r.startDate),
  end: r.endDate == null ? null : CalendarDay.parse(r.endDate!),
  budget: r.amount == null ? null : Money(r.amount!, r.currency),
  dailyBudget: r.dailyAmount == null
      ? null
      : Money(r.dailyAmount!, r.currency),
  currencies: [
    for (final c in r.currencies.split(','))
      if (c.isNotEmpty) c,
  ],
  endedOn: r.endedOn == null ? null : CalendarDay.parse(r.endedOn!),
);
