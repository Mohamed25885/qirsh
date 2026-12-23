import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/time_zones.dart';
import '../domain/message_reader.dart';
import '../domain/money.dart';
import 'database.dart';

extension ReviewItemMoney on ReviewItem {
  /// What its message said was paid, when it was certain.
  Money? get money => amount == null ? null : Money(amount!, currency!);
}

/// The Bank Messages that need the user (ADR 0052). They stay on this phone:
/// a Merge never passes one on, and one that is dealt with is gone for good.
class ReviewItemsRepository {
  ReviewItemsRepository(this._db);

  final AppDatabase _db;

  /// All of them, newest first.
  Stream<List<ReviewItem>> watch() =>
      (_db.select(_db.reviewItems)..orderBy([
            (r) => OrderingTerm.desc(r.day),
            (r) => OrderingTerm.desc(r.localTime),
          ]))
          .watch();

  /// Keeps what [message] was sure of. [at] is when it came.
  Future<void> add(UnclearMessage message, LocalMoment at) => _db
      .into(_db.reviewItems)
      .insert(
        ReviewItemsCompanion.insert(
          id: const Uuid().v4(),
          reason: message.reason,
          kind: Value(message.kind),
          amount: Value(message.amount?.minorUnits),
          currency: Value(message.amount?.currency),
          accountId: Value(message.accountId),
          day: message.day.toString(),
          localTime: Value(message.day == at.day ? at.time?.clock : null),
          timeZone: Value(message.day == at.day ? at.time?.zone : null),
        ),
      );

  Future<void> remove(String id) =>
      (_db.delete(_db.reviewItems)..where((r) => r.id.equals(id))).go();
}
