/// How long a deleted Entry can be restored (ADR 0019).
const restoreWindow = Duration(days: 30);

/// Whole days left before an Entry [deletedAt] is deleted for good, rounded
/// down: 30 only at the instant of the delete, 29 right after it, 1 with
/// between one and two days to go, and 0 in the last 24 hours ("today").
/// Never below 0.
int daysLeftToRestore(DateTime deletedAt, DateTime now) {
  final left = deletedAt.add(restoreWindow).difference(now).inHours ~/ 24;
  return left < 0 ? 0 : left;
}
