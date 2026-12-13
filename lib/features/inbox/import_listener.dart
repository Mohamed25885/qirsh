import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'incoming.dart';
import 'inbox_providers.dart';

/// Says what an import did. Nothing for [ImportResult.notReady].
void showImportResult(BuildContext context, ImportResult result) {
  final key = switch (result) {
    ImportResult.added => 'importAdded',
    ImportResult.unreadable => 'quickEntryUnreadable',
    ImportResult.failed => 'saveFailed',
    ImportResult.notReady => null,
  };
  if (key == null) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.tr(key))));
}

/// Runs [import] and says what came of it: the one path for text that is
/// pasted, shared or opened as a link.
Future<void> importAndReport(
  BuildContext context,
  WidgetRef ref,
  Future<ImportResult> Function(TextImporter) import,
) async {
  final result = await import(ref.read(textImporterProvider));
  if (context.mounted) showImportResult(context, result);
}

/// Imports everything that is shared to Qirsh or opened as a `qirsh://`
/// link, for as long as it is on screen, one at a time and in order.
///
/// // shortcut: this lives in the main shell, so text shared before onboarding
/// is finished is dropped; keep it and import after onboarding if real use
/// shows people sharing first.
class ImportListener extends ConsumerStatefulWidget {
  const ImportListener({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ImportListener> createState() => _ImportListenerState();
}

class _ImportListenerState extends ConsumerState<ImportListener> {
  final _subs = <StreamSubscription<Object?>>[];
  Future<void> _queue = Future.value();

  @override
  void initState() {
    super.initState();
    final source = ref.read(incomingSourceProvider);
    _subs.add(
      source.sharedText.listen(
        (text) => _run((i) => i.importText(text)),
        onError: (Object _) {},
      ),
    );
    _subs.add(
      source.links.listen(
        (link) => _run((i) => i.importLink(link)),
        onError: (Object _) {},
      ),
    );
  }

  void _run(Future<ImportResult> Function(TextImporter) import) {
    _queue = _queue.then((_) async {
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
  Widget build(BuildContext context) => widget.child;
}
