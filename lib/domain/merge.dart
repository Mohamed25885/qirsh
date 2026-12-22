import 'hlc.dart';

/// What a Merge does with a Conflict (ADR 0007).
enum ConflictPolicy { newerWins, askMe }

/// What happens to one record of this phone when the other phone's version of
/// it comes in.
enum MergeChoice {
  /// This phone's version stays.
  keep,

  /// The other version replaces it.
  take,

  /// A Conflict for the user: this phone's version stays until they pick.
  ask,
}

/// One phone's whole version of a record, as [mergeRecord] compares it.
class RecordVersion {
  const RecordVersion({
    required this.hlc,
    required this.content,
    this.deleted = false,
    this.confirmed,
  });

  /// When it last changed, as stored.
  final String hlc;

  /// Everything the user would see differ; equal text is the same version.
  final String content;
  final bool deleted;

  /// Whether an Entry is Confirmed; null for any other record.
  final bool? confirmed;

  bool _same(RecordVersion other) =>
      deleted ? other.deleted : !other.deleted && content == other.content;
}

/// The newest stamp of each phone whose changes a phone has: its own, and
/// those that came with a Merge. It has every change up to that stamp.
extension type SeenStamps(Map<String, String> newest) {
  /// Whether the phone had the change stamped [hlc].
  bool has(String hlc) {
    final node = Hlc.nodeOf(hlc);
    if (node == Hlc.seedNode) return true;
    final seen = newest[node];
    return seen != null && seen.compareTo(hlc) >= 0;
  }

  /// Both phones' changes, as this phone has after a Merge.
  SeenStamps operator +(SeenStamps other) => SeenStamps({
    ...newest,
    for (final MapEntry(key: node, value: hlc) in other.newest.entries)
      if ((newest[node] ?? '').compareTo(hlc) < 0) node: hlc,
  });
}

/// Settles one record both phones have, the same way on either phone, so two
/// phones that import each other end up equal (ADR 0007, 0044).
///
/// The newer version wins. It is a Conflict only when each phone changed it
/// without having the other's change; [policy] then says whether to ask.
/// [canAsk] is false for a record the user never sees. [waitsThere]: the other
/// phone has this phone's version only as a Conflict it hasn't settled, so its
/// own version was not made knowing it.
MergeChoice mergeRecord({
  required RecordVersion here,
  required RecordVersion there,
  required SeenStamps seenHere,
  required SeenStamps seenThere,
  required ConflictPolicy policy,
  bool canAsk = true,
  bool waitsThere = false,
}) {
  // Confirming can't be taken back, so a Pending version is always an earlier
  // state, however late something else about it changed (ADR 0044).
  if (here.confirmed != there.confirmed &&
      here.confirmed != null &&
      there.confirmed != null) {
    return here.confirmed! ? MergeChoice.keep : MergeChoice.take;
  }
  final order = there.hlc.compareTo(here.hlc);
  if (order == 0) {
    if (here._same(there)) return MergeChoice.keep;
    // The same change, which the phones then repaired differently. Any choice
    // does, if it is the same on both; a live one, as the repair runs again.
    final other = here.deleted != there.deleted
        ? here.deleted
        : there.content.compareTo(here.content) > 0;
    return other ? MergeChoice.take : MergeChoice.keep;
  }
  final newer = order > 0 ? MergeChoice.take : MergeChoice.keep;
  if (here._same(there)) return newer;
  final conflict =
      !seenHere.has(there.hlc) && (waitsThere || !seenThere.has(here.hlc));
  if (!conflict) return newer;
  return policy == ConflictPolicy.askMe && canAsk ? MergeChoice.ask : newer;
}
