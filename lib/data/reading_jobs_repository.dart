import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../domain/calendar_day.dart';
import '../domain/local_time.dart';
import '../domain/money.dart';
import '../domain/receipt_reading.dart';
import 'database.dart';

/// A receipt handed over to be read, without its photo.
typedef ReadingJob = ({String id, ReadingState state, ReceiptDraft draft});

/// The receipts being read (ADR 0061). They stay on this phone: a Backup and a
/// Merge leave them out. A job's id is the id its Entry will have, so one job
/// can only ever make one.
class ReadingJobsRepository {
  ReadingJobsRepository(this._db);

  final AppDatabase _db;

  $ReadingJobsTable get _jobs => _db.readingJobs;

  Future<String> add(Uint8List photo, DateTime now) async {
    final id = const Uuid().v4();
    await _db
        .into(_jobs)
        .insert(
          ReadingJobsCompanion.insert(
            id: id,
            createdAt: now.millisecondsSinceEpoch,
            state: ReadingState.waiting,
            photo: photo,
          ),
        );
    return id;
  }

  /// Those not in the Inbox as an Entry yet, oldest first. Their photos stay
  /// in the database.
  Stream<List<ReadingJob>> watch() {
    final query = _db.selectOnly(_jobs)
      ..addColumns([
        for (final c in _jobs.$columns)
          if (c != _jobs.photo) c,
      ])
      ..where(_jobs.state.equalsValue(ReadingState.done).not())
      ..orderBy([OrderingTerm.asc(_jobs.createdAt)]);
    return query.watch().map((rows) => [for (final r in rows) _job(r)]);
  }

  ReadingJob _job(TypedResult r) {
    final amount = r.read(_jobs.amount), day = r.read(_jobs.day);
    final otherAmount = r.read(_jobs.otherAmount);
    final otherDay = r.read(_jobs.otherDay);
    final other = ReceiptDraft(
      title: r.read(_jobs.otherTitle),
      amount: otherAmount == null
          ? null
          : Money(otherAmount, r.read(_jobs.otherCurrency)!),
      day: otherDay == null ? null : CalendarDay.parse(otherDay),
    );
    return (
      id: r.read(_jobs.id)!,
      state: r.readWithConverter(_jobs.state)!,
      draft: ReceiptDraft(
        title: r.read(_jobs.title),
        description: r.read(_jobs.description),
        amount: amount == null ? null : Money(amount, r.read(_jobs.currency)!),
        currency: r.read(_jobs.currency),
        day: day == null ? null : CalendarDay.parse(day),
        time: LocalTime.tryParse(
          r.read(_jobs.localTime),
          r.read(_jobs.timeZone),
        ),
        other: other.isEmpty ? null : other,
      ),
    );
  }

  /// The oldest one waiting, now counted as tried once more; null if none.
  Future<({String id, int tries, Uint8List photo})?> takeNext() =>
      _db.transaction(() async {
        final next =
            await (_db.select(_jobs)
                  ..where((j) => j.state.equalsValue(ReadingState.waiting))
                  ..orderBy([(j) => OrderingTerm.asc(j.createdAt)])
                  ..limit(1))
                .getSingleOrNull();
        if (next == null) return null;
        final tries = next.tries + 1;
        await (_db.update(_jobs)..where((j) => j.id.equals(next.id))).write(
          ReadingJobsCompanion(tries: Value(tries)),
        );
        return (id: next.id, tries: tries, photo: next.photo);
      });

  /// Keeps what was read. False when the user cancelled it meanwhile.
  Future<bool> finish(
    String id,
    ReadingState state,
    ReceiptDraft? draft,
  ) async =>
      await (_db.update(_jobs)..where((j) => j.id.equals(id))).write(
        ReadingJobsCompanion(
          state: Value(state),
          title: Value(draft?.title),
          description: Value(draft?.description),
          amount: Value(draft?.amount?.minorUnits),
          currency: Value(draft?.currency),
          day: Value(draft?.day?.toString()),
          localTime: Value(draft?.time?.clock),
          timeZone: Value(draft?.time?.zone),
          otherTitle: Value(draft?.other?.title),
          otherAmount: Value(draft?.other?.amount?.minorUnits),
          otherCurrency: Value(draft?.other?.amount?.currency),
          otherDay: Value(draft?.other?.day?.toString()),
        ),
      ) >
      0;

  Future<Uint8List?> photoOf(String id) =>
      (_db.selectOnly(_jobs)
            ..addColumns([_jobs.photo])
            ..where(_jobs.id.equals(id)))
          .map((r) => r.read(_jobs.photo))
          .getSingleOrNull();

  /// Reads it again from the start.
  Future<void> retry(String id) =>
      (_db.update(_jobs)..where((j) => j.id.equals(id))).write(
        const ReadingJobsCompanion(
          state: Value(ReadingState.waiting),
          tries: Value(0),
        ),
      );

  /// Cancels or drops it, photo and all.
  Future<void> remove(String id) =>
      (_db.delete(_jobs)..where((j) => j.id.equals(id))).go();

  /// Drops the photos whose Entry was confirmed, discarded or replaced.
  Future<void> sweep() => _db.customUpdate(
    "DELETE FROM reading_jobs WHERE state = 'done' AND id NOT IN "
    "(SELECT id FROM entries WHERE status = 'pending' AND deleted = 0)",
    updates: {_jobs},
    updateKind: UpdateKind.delete,
  );

  /// Tells of every change to the Entries, which may leave a photo to [sweep].
  Stream<void> entriesChanged() =>
      _db.tableUpdates(TableUpdateQuery.onTable(_db.entries));
}
