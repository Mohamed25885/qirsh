import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/restore_window.dart';

void main() {
  final deleted = DateTime.utc(2026, 12, 1, 9);
  int left(Duration after) => daysLeftToRestore(deleted, deleted.add(after));

  test('30 days just after the delete, counting down by whole days', () {
    expect(left(Duration.zero), 30);
    expect(left(const Duration(seconds: 1)), 29);
    expect(left(const Duration(days: 7, hours: 1)), 22);
    expect(left(const Duration(days: 6, hours: 12)), 23);
    expect(left(const Duration(days: 28)), 2);
  });

  test('1 day, then 0 (today) in the last 24 hours', () {
    expect(left(const Duration(days: 29)), 1);
    expect(left(const Duration(days: 29, hours: 1)), 0);
    expect(left(const Duration(days: 30)), 0);
  });

  test('never negative', () {
    expect(left(const Duration(days: 45)), 0);
  });
}
