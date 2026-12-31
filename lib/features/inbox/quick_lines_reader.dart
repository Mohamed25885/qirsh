import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/quick_lines.dart';
import '../../data/tables.dart' show stableId;
import '../reminders/reminders_providers.dart';
import 'inbox_providers.dart';

/// Reads the lines typed without opening Qirsh, each time it opens, and those
/// typed in the box over it (ADR 0067).
class QuickLinesReader {
  QuickLinesReader(this._ref) {
    _ref.read(quickLinesProvider).onTyped(readNew);
  }

  final Ref _ref;
  Future<void>? _running;

  /// Safe to call again while it runs. It never throws.
  Future<void> readNew() => _running ??= _read()
      .catchError(
        // Never the line itself.
        (Object e) => debugPrint('Reading lines failed: ${e.runtimeType}'),
      )
      .whenComplete(() => _running = null);

  Future<void> _read() async {
    final phone = _ref.read(quickLinesProvider);
    for (final line in await phone.waiting()) {
      // The same each time, so a line is never added twice.
      final id = stableId('quickLine/${line.id}');
      await noteArrival(_ref, id, line.at);
      final result = await _ref
          .read(textImporterProvider)
          .importTyped(line.text, id: id, at: line.at);
      // Not saved: it still waits, for the next time.
      if (result == ImportResult.failed || result == ImportResult.notReady) {
        continue;
      }
      await phone.remove(line.id);
    }
  }
}

final quickLinesReaderProvider = Provider(QuickLinesReader.new);
