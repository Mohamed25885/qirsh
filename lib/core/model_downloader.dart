import 'dart:async';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/model_store.dart';
import '../domain/on_device_model.dart';

enum TransferStep { waiting, running, paused, arrived, failed }

/// How a download stands. [part] is from 0 to 1, null when it isn't known.
typedef Transfer = ({TransferStep step, double? part});

/// Fetches a model's file, also while Qirsh is closed. It knows nothing of
/// whether the file is right: `ModelStore` checks it.
abstract interface class ModelDownloader {
  /// The download that is going on, if there is one, and every change to it.
  Stream<Transfer> watch(OnDeviceModel model);

  /// [notice] is what the phone shows while it runs.
  Future<bool> start(
    OnDeviceModel model, {
    required bool wifiOnly,
    required String notice,
  });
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
  Stream<Transfer> watch(OnDeviceModel model) {
    final changes = StreamController<Transfer>();
    void tell(TaskStatus status, double part) {
      final step = switch (status) {
        TaskStatus.enqueued ||
        TaskStatus.waitingToRetry => TransferStep.waiting,
        TaskStatus.running => TransferStep.running,
        TaskStatus.paused => TransferStep.paused,
        TaskStatus.complete => TransferStep.arrived,
        TaskStatus.failed || TaskStatus.notFound => TransferStep.failed,
        TaskStatus.canceled => null,
      };
      // Below 0 it is a code, not a part.
      if (step != null) changes.add((step: step, part: part < 0 ? null : part));
    }

    _downloads.registerCallbacks(
      group: _group,
      taskStatusCallback: (u) {
        if (u.task.taskId == model.id) tell(u.status, -1);
      },
      taskProgressCallback: (u) {
        if (u.task.taskId == model.id && u.progress >= 0 && u.progress < 1) {
          tell(TaskStatus.running, u.progress);
        }
      },
    );
    unawaited(() async {
      try {
        await _downloads.configure(
          iOSConfig: (Config.excludeFromCloudBackup, Config.always),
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

  @override
  Future<bool> start(
    OnDeviceModel model, {
    required bool wifiOnly,
    required String notice,
  }) => _downloads.enqueue(
    DownloadTask(
      taskId: model.id,
      url: model.url,
      directory: modelFolder,
      filename: ModelStore.downloadName(model),
      baseDirectory: BaseDirectory.applicationSupport,
      group: _group,
      updates: Updates.statusAndProgress,
      requiresWiFi: wifiOnly,
      retries: 5,
      // Android 14 and later let it run on without a time limit; earlier ones
      // stop it every 9 minutes, and it goes on from there.
      transferHints: {TransferHint.userInitiated, TransferHint.largeFile},
      notificationConfig: TaskNotificationConfig(
        running: TaskNotification(notice, model.name),
        progressBar: true,
      ),
    ),
  );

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
