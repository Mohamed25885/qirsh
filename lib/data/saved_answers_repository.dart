import 'package:drift/drift.dart';

import '../domain/bank_wording.dart';
import '../domain/bill_split.dart';
import '../domain/entry.dart';
import '../domain/hlc.dart';
import '../domain/message_reader.dart';
import '../domain/money.dart';
import '../domain/quick_entry_parser.dart';
import '../domain/receipt_rules.dart';
import 'database.dart';
import 'tables.dart';

extension SavedLayout on ReceiptLayout {
  LineAnswer get answer =>
      LineAnswer(shape: shape, total: total, quantity: quantity);

  /// Whether [bill] has an unclear line printed this way.
  bool fits(BillSplit bill) => bill.unclear.any(
    (d) =>
        ReceiptLine.of(d.line!, Money.decimalsOf(bill.currency)).shape == shape,
  );
}

/// The answers Qirsh remembers so it asks less (ADR 0066): how a shop prints
/// its receipt lines, and what a bank's wording means.
class SavedAnswersRepository {
  SavedAnswersRepository(this._db, this._hlc);

  final AppDatabase _db;
  final HlcClock _hlc;

  /// By shop.
  Stream<List<ReceiptLayout>> watchLayouts() =>
      (_db.select(_db.receiptLayouts)
            ..where((l) => l.deleted.not())
            ..orderBy([(l) => OrderingTerm.asc(l.shop.lower())]))
          .watch();

  /// By their id, which is all a Review Item knows of its wording.
  Stream<Map<String, BankWording>> watchWordings() =>
      (_db.select(_db.bankWordings)..where((w) => w.deleted.not())).watch().map(
        (all) => {for (final w in all) w.id: w},
      );

  static String _layoutId(String shop, String shape) =>
      stableId('receiptLayout/${normaliseKeyword(shop.trim())}/$shape');

  /// How [shop] prints its lines: one for each shape it was asked about.
  Future<List<ReceiptLayout>> layoutsOf(String shop) async {
    final name = normaliseKeyword(shop.trim());
    return [
      for (final l in await (_db.select(
        _db.receiptLayouts,
      )..where((l) => l.deleted.not())).get())
        if (name.isNotEmpty && normaliseKeyword(l.shop) == name) l,
    ];
  }

  /// Counts [answer] when it is the same as the last one, else starts again.
  /// A receipt with no shop on it teaches nothing.
  Future<void> rememberLayout(String shop, LineAnswer answer) async {
    if (shop.trim().isEmpty) return;
    final id = _layoutId(shop, answer.shape);
    await _db.transaction(() async {
      final old = await (_db.select(
        _db.receiptLayouts,
      )..where((l) => l.id.equals(id) & l.deleted.not())).getSingleOrNull();
      final same =
          old?.total == answer.total && old?.quantity == answer.quantity;
      await _db
          .into(_db.receiptLayouts)
          .insertOnConflictUpdate(
            ReceiptLayoutsCompanion.insert(
              id: id,
              hlc: _hlc.stamp(),
              deleted: const Value(false),
              shop: shop.trim(),
              shape: answer.shape,
              total: answer.total,
              quantity: Value(answer.quantity),
              matches: same ? old!.matches + 1 : 1,
            ),
          );
    });
  }

  /// [bill], read from a receipt of [shop], with its unclear lines settled the
  /// way that shop is known to print them. [rest] is as in [withAnswer].
  Future<BillSplit> settled(BillSplit bill, String shop, String rest) async {
    var known = bill;
    if (bill.unclear.isEmpty) return bill;
    for (final l in await layoutsOf(shop)) {
      if (l.matches >= answersToLearn && l.fits(known)) {
        known = withAnswer(known, l.answer, rest: rest, layout: l.id);
      }
    }
    return known;
  }

  /// The user corrected a dish that [id] filled in: it asks again.
  Future<void> doubtLayout(String id) =>
      (_db.update(
        _db.receiptLayouts,
      )..where((l) => l.id.equals(id) & l.deleted.not())).write(
        ReceiptLayoutsCompanion(
          matches: const Value(0),
          hlc: Value(_hlc.stamp()),
        ),
      );

  /// The wording [id] meant [kind], or no transaction at all when null.
  Future<void> rememberWording(
    String id,
    MessageKind? kind, {
    String? accountId,
  }) => _db.transaction(() async {
    final old = await (_db.select(
      _db.bankWordings,
    )..where((w) => w.id.equals(id) & w.deleted.not())).getSingleOrNull();
    await _db
        .into(_db.bankWordings)
        .insertOnConflictUpdate(
          BankWordingsCompanion.insert(
            id: id,
            hlc: _hlc.stamp(),
            deleted: const Value(false),
            kind: Value(kind),
            accountId: Value(accountId ?? old?.accountId),
            matches: old != null && old.kind == kind ? old.matches + 1 : 1,
          ),
        );
  });

  /// The wording [id] was something else this time: it asks again.
  Future<void> doubtWording(String id) =>
      (_db.update(
        _db.bankWordings,
      )..where((w) => w.id.equals(id) & w.deleted.not())).write(
        BankWordingsCompanion(
          matches: const Value(0),
          hlc: Value(_hlc.stamp()),
        ),
      );

  /// The wording [id] once it is learned. First it looks at what became of the
  /// Entries it made: one thrown away or turned into another type was wrong,
  /// so it is asked about again.
  Future<BankWording?> learnedWording(String id) => _db.transaction(() async {
    final made = await (_db.select(
      _db.wordingEntries,
    )..where((m) => m.wordingId.equals(id))).get();
    var wrong = false;
    for (final m in made) {
      final entry = await (_db.select(
        _db.entries,
      )..where((e) => e.id.equals(m.entryId))).getSingleOrNull();
      final isWrong = entry == null || entry.deleted || entry.type != m.type;
      wrong |= isWrong;
      if (isWrong || entry.status == EntryStatus.confirmed) {
        await (_db.delete(
          _db.wordingEntries,
        )..where((x) => x.entryId.equals(m.entryId))).go();
      }
    }
    if (wrong) await doubtWording(id);
    return (_db.select(_db.bankWordings)..where(
          (w) =>
              w.id.equals(id) &
              w.deleted.not() &
              w.matches.isBiggerOrEqualValue(answersToLearn),
        ))
        .getSingleOrNull();
  });

  /// The Pending Entry [entryId] was made because of the wording [id].
  Future<void> madeEntry(String id, String entryId) async {
    final entry = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(entryId))).getSingle();
    await _db
        .into(_db.wordingEntries)
        .insert(
          WordingEntriesCompanion.insert(
            entryId: entryId,
            wordingId: id,
            type: entry.type,
          ),
        );
  }

  /// Forgets one answer. Its row stays, emptied, so a Merge forgets it too.
  Future<void> forget(String id) => _forget(id);

  Future<void> forgetAll() => _forget(null);

  Future<void> _forget(String? id) => _db.transaction(() async {
    await (_db.update(_db.receiptLayouts)..where(
          (l) =>
              l.deleted.not() &
              (id == null ? const Constant(true) : l.id.equals(id)),
        ))
        .write(
          ReceiptLayoutsCompanion(
            deleted: const Value(true),
            hlc: Value(_hlc.stamp()),
            shop: const Value(''),
            shape: const Value(''),
            matches: const Value(0),
          ),
        );
    await (_db.update(_db.bankWordings)..where(
          (w) =>
              w.deleted.not() &
              (id == null ? const Constant(true) : w.id.equals(id)),
        ))
        .write(
          BankWordingsCompanion(
            deleted: const Value(true),
            hlc: Value(_hlc.stamp()),
            kind: const Value(null),
            accountId: const Value(null),
            matches: const Value(0),
          ),
        );
  });
}
