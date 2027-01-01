import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../onboarding/setting_up.dart';
import '../../core/widgets/snackbars.dart';
import '../../data/providers.dart';
import '../../domain/default_title.dart';
import '../../domain/import_link.dart';
import '../app_lock/app_lock_providers.dart';
import '../backup/import_flow.dart';
import '../reading/reading_queue.dart';
import '../splash/splash_screen.dart';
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

/// Hands a [photo] from another app to the reading queue, and says so. Null:
/// it couldn't be read.
Future<void> _readReceipt(
  BuildContext context,
  WidgetRef ref,
  Uint8List? photo,
) async {
  var key = 'scan.failed';
  try {
    if (photo != null) {
      await ref.read(readingQueueProvider).add(photo);
      key = 'scan.added';
    }
  } on Object catch (e) {
    debugPrint('Taking a shared photo failed: ${e.runtimeType}');
  }
  if (context.mounted) {
    showInfoSnackbar(ScaffoldMessenger.of(context), context.tr(key));
  }
}

/// Whether a sheet may open: Qirsh is set up and unlocked, the splash is gone,
/// and the Security screen isn't importing.
final _canAskProvider = Provider(
  (ref) =>
      ref.watch(settingsProvider).value != null &&
      !ref.watch(settingUpProvider) &&
      !ref.watch(appLockProvider.select((s) => s.locked)) &&
      !ref.watch(splashPendingProvider) &&
      !ref.watch(importingProvider),
);

/// Imports everything that is shared to Qirsh or opened with it, text and
/// `qirsh://` links into the Inbox, photos into the reading queue, and a Backup file after asking, for as long
/// as it is on screen, one at a time and in order.
///
/// It sits above onboarding, so nothing arriving at start-up is missed. What
/// arrives before the app is ready (no settings yet) is held and imported once
/// it is. The same text or link arriving twice within [_window] (the plugin
/// reports the one that started the app both as initial and as streamed)
/// imports once.
///
/// A file waits longer: also for the splash and App Lock, as it opens a sheet
/// on [navigator] (ADR 0043).
///
// shortcut: held in memory only; a share waiting when the app is killed during
// onboarding is lost. Persist the queue if that is ever seen.
class ImportListener extends ConsumerStatefulWidget {
  const ImportListener({
    super.key,
    required this.navigator,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigator;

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
  Future<void> _files = Future.value();

  /// Completed when a file may be asked about.
  Completer<void>? _open;

  @override
  void initState() {
    super.initState();
    final source = ref.read(incomingSourceProvider);
    _subs.add(
      source.sharedText.listen(
        (text) => _once(
          't$text',
          () =>
              importAndReport(context, ref, (i, tr) => i.importText(text, tr)),
        ),
        onError: (Object _) {},
      ),
    );
    _subs.add(
      source.links.listen(
        (link) => _once(
          'l$link',
          () => isReceiptLink(link)
              ? _readReceipt(context, ref, receiptPhotoFromLink(link))
              : importAndReport(
                  context,
                  ref,
                  (i, tr) => i.importLink(link, tr),
                ),
        ),
        onError: (Object _) {},
      ),
    );
    _subs.add(
      source.sharedPhotos.listen(
        (photo) => _whenReady(() => _readReceipt(context, ref, photo)),
        onError: (Object _) {},
      ),
    );
    _subs.add(
      source.openedFiles.listen((file) {
        _files = _files.then((_) => _askAbout(file));
      }, onError: (Object _) {}),
    );
  }

  Future<void> _askAbout(Uint8List? file) async {
    while (mounted && !ref.read(_canAskProvider)) {
      await (_open ??= Completer()).future;
      // The first screen replaces onboarding in the frame that says so.
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    final context = widget.navigator.currentContext;
    if (context == null || !context.mounted) return;
    await importOpenedFile(context, ref, file);
  }

  void _once(String key, Future<void> Function() import) {
    final now = ref.read(clockProvider)();
    _seen.removeWhere((_, at) => now.difference(at) > _window);
    if (_seen.containsKey(key)) return;
    _seen[key] = now;
    _whenReady(import);
  }

  void _whenReady(Future<void> Function() import) {
    _queue = _queue.then((_) async {
      await _ready.future;
      if (mounted) await import();
    });
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _open?.complete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(settingsProvider).value != null &&
        !ref.watch(settingUpProvider) &&
        !_ready.isCompleted) {
      _ready.complete();
    }
    ref.listen(_canAskProvider, (_, can) {
      if (!can) return;
      _open?.complete();
      _open = null;
    });
    return widget.child;
  }
}
