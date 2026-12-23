import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/snackbars.dart';
import '../../data/providers.dart';
import '../../domain/default_title.dart';
import 'incoming.dart';
import 'inbox_providers.dart';

/// Says what an import did. Text is never dropped without a word.
void showImportResult(BuildContext context, ImportResult result) {
  final key = switch (result) {
    ImportResult.added => 'importAdded',
    ImportResult.review => 'importReview',
    ImportResult.unreadable => 'quickEntryUnreadable',
    ImportResult.failed => 'saveFailed',
    ImportResult.notReady => 'saveFailed',
  };
  showInfoSnackbar(ScaffoldMessenger.of(context), context.tr(key));
}

/// Runs [import] and says what came of it: the one path for text that is
/// pasted, shared or opened as a link.
Future<void> importAndReport(
  BuildContext context,
  WidgetRef ref,
  Future<ImportResult> Function(TextImporter, Translate) import,
) async {
  final result = await import(ref.read(textImporterProvider), context.tr);
  if (context.mounted) showImportResult(context, result);
}

/// Imports everything that is shared to Qirsh or opened as a `qirsh://`
/// link, for as long as it is on screen, one at a time and in order.
///
/// It sits above onboarding, so nothing arriving at start-up is missed. What
/// arrives before the app is ready (no settings yet) is held and imported once
/// it is. The same text or link arriving twice within [_window] (the plugin
/// reports the one that started the app both as initial and as streamed)
/// imports once.
///
// shortcut: held in memory only; a share waiting when the app is killed during
// onboarding is lost. Persist the queue if that is ever seen.
class ImportListener extends ConsumerStatefulWidget {
  const ImportListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ImportListener> createState() => _ImportListenerState();
}

class _ImportListenerState extends ConsumerState<ImportListener> {
  static const _window = Duration(seconds: 5);

  final _subs = <StreamSubscription<Object?>>[];
  final _seen = <String, DateTime>{};
  final _ready = Completer<void>();
  Future<void> _queue = Future.value();

  @override
  void initState() {
    super.initState();
    final source = ref.read(incomingSourceProvider);
    _subs.add(
      source.sharedText.listen(
        (text) => _receive('t$text', (i, tr) => i.importText(text, tr)),
        onError: (Object _) {},
      ),
    );
    _subs.add(
      source.links.listen(
        (link) => _receive('l$link', (i, tr) => i.importLink(link, tr)),
        onError: (Object _) {},
      ),
    );
  }

  void _receive(
    String key,
    Future<ImportResult> Function(TextImporter, Translate) import,
  ) {
    final now = ref.read(clockProvider)();
    _seen.removeWhere((_, at) => now.difference(at) > _window);
    if (_seen.containsKey(key)) return;
    _seen[key] = now;
    _queue = _queue.then((_) async {
      await _ready.future;
      if (mounted) await importAndReport(context, ref, import);
    });
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(settingsProvider).value != null && !_ready.isCompleted) {
      _ready.complete();
    }
    return widget.child;
  }
}
