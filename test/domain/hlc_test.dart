import 'package:flutter_test/flutter_test.dart';
import 'package:qirsh/domain/hlc.dart';

void main() {
  late DateTime wall;
  late HlcClock clock;

  setUp(() {
    wall = DateTime.utc(2026, 12, 12, 9);
    clock = HlcClock(node: 'node-a', now: () => wall);
  });

  test('stamps carry the wall time, a counter and the node', () {
    expect(clock.tick().toString(), '2026-12-12T09:00:00.000Z-0000-node-a');
  });

  test('stamps taken within the same millisecond still increase', () {
    final first = clock.tick().toString();
    final second = clock.tick().toString();
    expect(second, '2026-12-12T09:00:00.000Z-0001-node-a');
    expect(second.compareTo(first), greaterThan(0));
  });

  test('a wall clock that moves backwards never makes stamps go back', () {
    final first = clock.tick().toString();
    wall = DateTime.utc(2026, 12, 11);
    final second = clock.tick().toString();
    expect(second, '2026-12-12T09:00:00.000Z-0001-node-a');
    expect(second.compareTo(first), greaterThan(0));
  });

  test('a wall clock that moves forward resets the counter', () {
    clock.tick();
    wall = wall.add(const Duration(seconds: 1));
    expect(clock.tick().toString(), '2026-12-12T09:00:01.000Z-0000-node-a');
  });

  test('stamp() gives the text form to store', () {
    expect(clock.stamp(), '2026-12-12T09:00:00.000Z-0000-node-a');
    expect(clock.stamp(), '2026-12-12T09:00:00.000Z-0001-node-a');
  });
}
