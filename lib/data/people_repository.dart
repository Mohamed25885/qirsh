import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../domain/bill_split.dart';
import '../domain/entry.dart';
import '../domain/hlc.dart';
import 'database.dart';
import 'tags_repository.dart' show tagNameKey;

/// The People the user splits bills with (ADR 0034).
class PeopleRepository {
  PeopleRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// Everyone, who was split with last first.
  Stream<List<SplitPerson>> watchAll() =>
      (_db.select(_db.people)
            ..where((p) => p.deleted.not())
            ..orderBy([(p) => OrderingTerm.desc(p.hlc)]))
          .watch()
          .map((rows) => [for (final r in rows) SplitPerson(r.id, r.name)]);

  /// The Person called [name], added when there is none yet. Two phones that
  /// add the same name have two People.
  Future<SplitPerson> named(String name) async {
    final trimmed = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    final live = await (_db.select(
      _db.people,
    )..where((p) => p.deleted.not())).get();
    for (final p in live) {
      if (tagNameKey(p.name) == tagNameKey(trimmed)) {
        return SplitPerson(p.id, p.name);
      }
    }
    final id = const Uuid().v4();
    await _db
        .into(_db.people)
        .insert(
          PeopleCompanion.insert(id: id, hlc: _hlc.stamp(), name: trimmed),
        );
    return SplitPerson(id, trimmed);
  }

  /// Puts [ids] first from now on: a bill was split with them.
  Future<void> splitWith(Iterable<String> ids) =>
      (_db.update(_db.people)..where((p) => p.id.isIn(ids))).write(
        PeopleCompanion(hlc: Value(_hlc.stamp())),
      );
}

/// The Bill Split the user hasn't finished (ADR 0055).
class BillDraftRepository {
  BillDraftRepository(this._db);

  final AppDatabase _db;

  Future<BillSplit?> read() async {
    final row = await _db.select(_db.billDrafts).getSingleOrNull();
    if (row == null) return null;
    try {
      // Its sums too: what they can't take must not reach a screen.
      final split = BillSplit.fromJson(row.draft)..shares;
      if (split.source case final source? when await _settled(source)) {
        await discard();
        return null;
      }
      return split;
    } on Object catch (e) {
      // From another version of Qirsh: it must not block a new one.
      debugPrint('Unreadable Bill Split draft: ${e.runtimeType}');
      return null;
    }
  }

  /// Whether the receipt or message [id] was saved another way since: a split
  /// of it would count the bill twice.
  Future<bool> _settled(String id) async {
    final entry = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    if (entry != null) return entry.status == EntryStatus.confirmed;
    final job = await (_db.select(
      _db.readingJobs,
    )..where((j) => j.id.equals(id))).getSingleOrNull();
    final review = await (_db.select(
      _db.reviewItems,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return job == null && review == null;
  }

  Future<void> save(BillSplit split) => _db
      .into(_db.billDrafts)
      .insertOnConflictUpdate(
        BillDraftsCompanion.insert(id: const Value(0), draft: split.toJson()),
      );

  Future<void> discard() => _db.delete(_db.billDrafts).go();
}
