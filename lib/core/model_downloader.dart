import 'dart:async';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/model_store.dart';
import '../domain/on_device_model.dart';

enum TransferStep {
  waiting,
  running,
  paused,
  arrived,
  failed,

  /// Stopped for good from outside the app: the phone's own notification.
  cancelled,
}

/// How a download stands. [part] is from 0 to 1, null when it isn't known.
typedef Transfer = ({TransferStep step, double? part});

/// Fetches a model's file, also while Qirsh is closed. It knows nothing of
/// whether the file is right: `ModelStore` checks it.
abstract interface class ModelDownloader {
  /// The download that is going on, if there is one, and every change to it.
  /// [notice] is what the phone shows while it runs.
  Stream<Transfer> watch(OnDeviceModel model, {required String notice});

  /// For the download that is going on, too.
  Future<void> setWifiOnly(bool on);
  Future<bool> start(OnDeviceModel model);
  Future<void> pause(OnDeviceModel model);

  /// False when it can't go on from where it was.
  Future<bool> resume(OnDeviceModel model);
  Future<void> cancel(OnDeviceModel model);
}

/// The only file that knows `background_downloader` (ADR 0032).
class PhoneModelDownloader implements ModelDownloader {
  static const _group = 'models';

  FileDownloader get _downloads => FileDownloader();

  @override
  Stream<Transfer> watch(OnDeviceModel model, {required String notice}) {
    final changes = StreamController<Transfer>();
    void tell(TaskStatus status, double part) {
      final step = switch (status) {
        TaskStatus.enqueued ||
        TaskStatus.waitingToRetry => TransferStep.waiting,
        TaskStatus.running => TransferStep.running,
        TaskStatus.paused => TransferStep.paused,
        TaskStatus.complete => TransferStep.arrived,
        TaskStatus.failed || TaskStatus.notFound => TransferStep.failed,
        TaskStatus.canceled => TransferStep.cancelled,
      };
      // Below 0 it is a code, not a part.
      changes.add((step: step, part: part < 0 ? null : part));
    }

    _downloads.registerCallbacks(
      group: _group,
      taskStatusCallback: (u) {
        if (u.task.taskId != model.id) return;
        if (u.status != TaskStatus.canceled) return tell(u.status, -1);
        // It can come late, when the next download is on its way already.
        _active(model).then((on) => on ? null : tell(u.status, -1));
      },
      taskProgressCallback: (u) {
        if (u.task.taskId == model.id && u.progress >= 0 && u.progress < 1) {
          tell(TaskStatus.running, u.progress);
        }
      },
    );
    unawaited(() async {
      try {
        // Not kept with a task, so it is said again each time Qirsh opens.
        _downloads.configureNotificationForGroup(
          _group,
          running: TaskNotification(notice, model.name),
          progressBar: true,
        );
        final files = await getApplicationSupportDirectory();
        await _downloads.configure(
          // Where `ModelStore` finds half a file, and can delete it: the
          // package leaves some behind.
          androidConfig: (Config.tempFilePath, '${files.path}/$modelFolder'),
          iOSConfig: [
            (Config.excludeFromCloudBackup, Config.always),
            // Waiting for Wi-Fi counts too.
            (Config.resourceTimeout, const Duration(days: 7)),
          ],
        );
        final record = await _downloads.database.recordForId(model.id);
        if (record != null) tell(record.status, record.progress);
        // Takes up what went on, or was cut off, while Qirsh was closed.
        await _downloads.start();
      } on Object catch (e) {
        debugPrint('Taking up a download failed: ${e.runtimeType}');
      }
    }());
    return changes.stream;
  }

  Future<bool> _active(OnDeviceModel model) async =>
      (await _downloads.allTaskIds(group: _group)).contains(model.id);

  @override
  Future<void> setWifiOnly(bool on) => _downloads.requireWiFi(
    on ? RequireWiFi.forAllTasks : RequireWiFi.forNoTasks,
  );

  @override
  Future<bool> start(OnDeviceModel model) async => _downloads.enqueue(
    DownloadTask(
      taskId: model.id,
      url: model.url,
      directory: modelFolder,
      filename: ModelStore.downloadName(model),
      baseDirectory: BaseDirectory.applicationSupport,
      group: _group,
      updates: Updates.statusAndProgress,
      transferHints: {
        TransferHint.largeFile,
        // Tries again as often as it takes, while something arrives.
        TransferHint.unreliableNetwork,
        if (await _longDownloads()) TransferHint.userInitiated,
      },
    ),
  );

  /// Whether the phone lets a download the user asked for run without a time
  /// limit. On an older one, asking for it allows 2 minutes at a time instead
  /// of 9.
  Future<bool> _longDownloads() async {
    try {
      return await const MethodChannel('qirsh/phone')
              .invokeMethod<bool>('longDownloads') ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<DownloadTask?> _task(OnDeviceModel model) async =>
      (await _downloads.database.recordForId(model.id))?.task as DownloadTask?;

  @override
  Future<void> pause(OnDeviceModel model) async {
    if (await _task(model) case final task?) await _downloads.pause(task);
  }

  @override
  Future<bool> resume(OnDeviceModel model) async {
    final task = await _task(model);
    return task != null && await _downloads.resume(task);
  }

  @override
  Future<void> cancel(OnDeviceModel model) async {
    await _downloads.cancelTaskWithId(model.id);
    await _downloads.database.deleteRecordWithId(model.id);
  }
}

final modelDownloaderProvider = Provider<ModelDownloader>(
  (_) => PhoneModelDownloader(),
);
