import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/time_zones.dart';
import '../domain/calendar_day.dart';
import '../domain/message_reader.dart';
import '../domain/money.dart';
import 'database.dart';

extension ReviewItemMoney on ReviewItem {
  /// What its message said was paid, when it was certain.
  Money? get money => amount == null ? null : Money(amount!, currency!);

  /// What the on-device model made of it (ADR 0063).
  MessageSuggestion? get suggestion =>
      suggestedKind == null && suggestedAmount == null && suggestedTitle == null
      ? null
      : (
          kind: suggestedKind,
          amount: suggestedAmount == null
              ? null
              : Money(suggestedAmount!, suggestedCurrency!),
          title: suggestedTitle,
        );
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

  /// Keeps what [message] was sure of. [at] is when it came. Its [text] is
  /// kept only for the on-device model to read, and [wording] is the id of how
  /// it was written.
  Future<void> add(
    UnclearMessage message,
    LocalMoment at, {
    String? text,
    String? wording,
  }) => _db
      .into(_db.reviewItems)
      .insert(
        ReviewItemsCompanion.insert(
          id: const Uuid().v4(),
          reason: message.reason,
          message: Value(text),
          wording: Value(wording),
          kind: Value(message.kind),
          amount: Value(message.amount?.minorUnits),
          currency: Value(message.amount?.currency),
          accountId: Value(message.accountId),
          day: message.day.toString(),
          localTime: Value(message.day == at.day ? at.time?.clock : null),
          timeZone: Value(message.day == at.day ? at.time?.zone : null),
        ),
      );

  /// One whose text waits for the model, now counted as asked once more.
  Future<({String id, int tries, String text})?> takeMessage() =>
      _db.transaction(() async {
        final next =
            await (_db.select(_db.reviewItems)
                  ..where((r) => r.message.isNotNull())
                  ..limit(1))
                .getSingleOrNull();
        if (next == null) return null;
        final tries = next.tries + 1;
        await (_db.update(_db.reviewItems)..where((r) => r.id.equals(next.id)))
            .write(ReviewItemsCompanion(tries: Value(tries)));
        return (id: next.id, tries: tries, text: next.message!);
      });

  /// Deletes its text, and keeps what the model made of it.
  Future<void> settle(String id, MessageSuggestion? suggestion) =>
      (_db.update(_db.reviewItems)..where((r) => r.id.equals(id))).write(
        ReviewItemsCompanion(
          message: const Value(null),
          suggestedKind: Value(suggestion?.kind),
          suggestedAmount: Value(suggestion?.amount?.minorUnits),
          suggestedCurrency: Value(suggestion?.amount?.currency),
          suggestedTitle: Value(suggestion?.title),
        ),
      );

  /// Deletes every text that waits: there is no model to read them.
  Future<void> dropMessages() =>
      (_db.update(_db.reviewItems)..where((r) => r.message.isNotNull())).write(
        const ReviewItemsCompanion(message: Value(null)),
      );

  /// Keeps a line typed outside Qirsh that needs finishing (ADR 0067): its
  /// [words], or the [amount] read from it. One that is there already is left.
  Future<void> addTyped(
    String id,
    LocalMoment at, {
    required CalendarDay day,
    String? words,
    Money? amount,
    String? accountId,
  }) => _db
      .into(_db.reviewItems)
      .insert(
        ReviewItemsCompanion.insert(
          id: id,
          reason: ReviewReason.typed,
          amount: Value(amount?.minorUnits),
          currency: Value(amount?.currency),
          accountId: Value(accountId),
          suggestedTitle: Value(words),
          day: day.toString(),
          localTime: Value(day == at.day ? at.time?.clock : null),
          timeZone: Value(day == at.day ? at.time?.zone : null),
        ),
        mode: InsertMode.insertOrIgnore,
      );

  Future<void> remove(String id) =>
      (_db.delete(_db.reviewItems)..where((r) => r.id.equals(id))).go();
}
