import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/hlc.dart';
import 'package:qirsh/domain/merge.dart';

/// A stamp made at [minute] by phone [node].
String at(int minute, String node) => Hlc(
  DateTime.utc(2026, 12, 12, 9, minute).millisecondsSinceEpoch,
  0,
  node,
).toString();

RecordVersion v(
  int minute,
  String node, [
  String content = '',
  bool deleted = false,
]) => RecordVersion(
  hlc: at(minute, node),
  content: content.isEmpty ? '$node$minute' : content,
  deleted: deleted,
);

void main() {
  const newerWins = ConflictPolicy.newerWins, askMe = ConflictPolicy.askMe;
  final nothing = SeenStamps({});

  /// Phone a imports b, and phone b imports a: the version each ends with.
  ({RecordVersion? a, RecordVersion? b}) both(
    RecordVersion a,
    RecordVersion b, {
    ConflictPolicy policy = newerWins,
    SeenStamps? seenA,
    SeenStamps? seenB,
  }) {
    RecordVersion? pick(
      RecordVersion here,
      RecordVersion there,
      SeenStamps seenHere,
      SeenStamps seenThere,
    ) => switch (mergeRecord(
      here: here,
      there: there,
      seenHere: seenHere,
      seenThere: seenThere,
      policy: policy,
    )) {
      MergeChoice.keep => here,
      MergeChoice.take => there,
      MergeChoice.ask => null,
    };
    final sA = seenA ?? nothing, sB = seenB ?? nothing;
    return (a: pick(a, b, sA, sB), b: pick(b, a, sB, sA));
  }

  void bothEndWith(
    RecordVersion winner,
    RecordVersion a,
    RecordVersion b, {
    ConflictPolicy policy = newerWins,
    SeenStamps? seenA,
    SeenStamps? seenB,
  }) {
    final ends = both(a, b, policy: policy, seenA: seenA, seenB: seenB);
    expect(ends.a?.hlc, winner.hlc);
    expect(ends.b?.hlc, winner.hlc);
  }

  test('the newer whole record wins, whichever phone imports', () {
    final old = v(1, 'a'), late = v(2, 'b');
    bothEndWith(late, old, late);
    bothEndWith(late, late, old);
  });

  test('stamps of the same moment are settled by the phone, both ways', () {
    final a = v(1, 'a'), b = v(1, 'b');
    bothEndWith(b, a, b);
  });

  test('a newer delete beats an edit, and a newer edit beats a delete', () {
    final edit = v(1, 'a'), delete = v(2, 'b', 'x', true);
    bothEndWith(delete, edit, delete);
    final laterEdit = v(3, 'a');
    bothEndWith(laterEdit, laterEdit, delete);
  });

  test('Ask me asks on both phones when both changed it', () {
    final ends = both(v(1, 'a'), v(2, 'b'), policy: askMe);
    expect(ends.a, isNull);
    expect(ends.b, isNull);
    // A delete against an edit is a Conflict too.
    expect(both(v(1, 'a'), v(2, 'b', '', true), policy: askMe).a, isNull);
  });

  test('Ask me does not ask when one phone had the other change already', () {
    // b had a's version of minute 1 and then changed it.
    final a = v(1, 'a'), b = v(2, 'b');
    bothEndWith(b, a, b, policy: askMe, seenB: SeenStamps({'a': at(1, 'a')}));
    // But a changed it again since.
    expect(
      both(v(3, 'a'), b, policy: askMe, seenB: SeenStamps({'a': at(1, 'a')})).a,
      isNull,
    );
  });

  test('Ask me does not ask about the same content, two deletes, or a record '
      'as the app first made it', () {
    bothEndWith(v(2, 'b', 'x'), v(1, 'a', 'x'), v(2, 'b', 'x'), policy: askMe);
    final deleted = v(2, 'b', 'y', true);
    bothEndWith(deleted, v(1, 'a', 'x', true), deleted, policy: askMe);
    final seed = RecordVersion(
      hlc: Hlc.seed,
      content: 'food',
    );
    bothEndWith(v(1, 'a'), v(1, 'a'), seed, policy: askMe);
  });

  test('what the app made by itself loses to anything the user did', () {
    final made = RecordVersion(hlc: Hlc.seed, content: 'pending');
    for (final decided in [
      v(1, 'a', 'confirmed'),
      v(1, 'a', 'pending', true),
      v(1, 'a', 'pending, another amount'),
    ]) {
      for (final policy in ConflictPolicy.values) {
        bothEndWith(decided, decided, made, policy: policy);
      }
    }
  });

  test('Confirmed beats Pending, whatever the stamps and who saw what', () {
    RecordVersion entry(int minute, String node, bool confirmed, bool gone) =>
        RecordVersion(
          hlc: at(minute, node),
          content: '$confirmed',
          deleted: gone,
          confirmed: confirmed,
        );
    for (final gone in [false, true]) {
      final paid = entry(1, 'a', true, gone);
      for (final waiting in [
        entry(2, 'b', false, false),
        entry(2, 'b', false, true),
      ]) {
        for (final policy in ConflictPolicy.values) {
          bothEndWith(paid, paid, waiting, policy: policy);
          bothEndWith(
            paid,
            paid,
            waiting,
            policy: policy,
            seenA: SeenStamps({'b': at(2, 'b')}),
          );
        }
      }
    }
  });

  test('two contents under one stamp end as the same one on both phones', () {
    String? ends(RecordVersion here, RecordVersion there) => switch (mergeRecord(
      here: here,
      there: there,
      seenHere: nothing,
      seenThere: nothing,
      policy: askMe,
    )) {
      MergeChoice.keep => here.content,
      MergeChoice.take => there.content,
      MergeChoice.ask => null,
    };
    final x = v(1, 'a', 'x'), y = v(1, 'a', 'y');
    expect(ends(x, y), isNotNull);
    expect(ends(x, y), ends(y, x));
    // One a repair deleted comes back; the repair decides again.
    final gone = v(1, 'a', 'z', true);
    expect(ends(gone, x), 'x');
    expect(ends(x, gone), 'x');
  });

  test('a version the other phone only has waiting was not settled there', () {
    final a = v(1, 'a'), b = v(2, 'b');
    MergeChoice choose({required bool waits}) => mergeRecord(
      here: a,
      there: b,
      seenHere: nothing,
      seenThere: SeenStamps({'a': at(1, 'a')}),
      policy: askMe,
      waitsThere: waits,
    );
    expect(choose(waits: false), MergeChoice.take);
    expect(choose(waits: true), MergeChoice.ask);
  });

  test('a record the user never sees does not ask', () {
    expect(
      mergeRecord(
        here: v(1, 'a'),
        there: v(2, 'b'),
        seenHere: nothing,
        seenThere: nothing,
        policy: askMe,
        canAsk: false,
      ),
      MergeChoice.take,
    );
  });

  test('after a Merge a phone has both phones\' changes', () {
    final sum =
        SeenStamps({'a': at(3, 'a'), 'b': at(1, 'b')}) +
        SeenStamps({'b': at(2, 'b'), 'c': at(1, 'c')});
    expect(sum.newest, {'a': at(3, 'a'), 'b': at(2, 'b'), 'c': at(1, 'c')});
    expect(sum.has(at(2, 'b')), isTrue);
    expect(sum.has(at(3, 'b')), isFalse);
    expect(sum.has(at(1, 'd')), isFalse);
  });
}
