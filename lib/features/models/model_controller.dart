import 'dart:async';

import 'package:easy_localization/easy_localization.dart' show tr;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/device_preferences.dart';
import '../../core/model_downloader.dart';
import '../../core/phone_room.dart';
import '../../data/model_store.dart';
import '../../domain/on_device_model.dart';

/// Whether the on-device model beta is on. Off until the user turns it on, and
/// a Device preference (ADR 0011).
final modelBetaProvider = boolPreference('modelBeta', false);

/// Whether a model is downloaded on Wi-Fi only.
final modelWifiOnlyProvider = boolPreference('modelWifiOnly', true);

/// The model on offer. Tests put a small one in its place.
final offeredModelProvider = Provider<OnDeviceModel>((_) => betaModel);

final modelStoreProvider = Provider<ModelStore>(
  (_) => const ModelStore(getApplicationSupportDirectory),
);

enum ModelStep {
  none,
  waiting,
  downloading,
  paused,
  checking,
  ready,

  /// It arrived, but it isn't the right file. It was deleted.
  damaged,

  /// The download stopped by itself.
  failed,
}

/// [part] is how much has arrived, from 0 to 1.
typedef ModelState = ({ModelStep step, double part});

/// Downloads, checks and deletes the on-device model (ADR 0063).
class ModelController extends Notifier<ModelState> {
  OnDeviceModel get _model => ref.read(offeredModelProvider);
  ModelStore get _store => ref.read(modelStoreProvider);
  ModelDownloader get _downloads => ref.read(modelDownloaderProvider);

  Future<void>? _checking;

  @override
  ModelState build() {
    final changes = _downloads.watch(_model).listen(_changed);
    ref.onDispose(changes.cancel);
    unawaited(_takeUp());
    return (step: ModelStep.none, part: 0);
  }

  /// What is on the phone already: a model, or a download nobody checked.
  Future<void> _takeUp() async {
    if (await _store.installed(_model) != null) {
      if (ref.mounted) _set(ModelStep.ready, 1);
    } else if (await _store.arrived(_model)) {
      await _check();
    }
  }

  void _set(ModelStep step, [double? part]) {
    if (ref.mounted) state = (step: step, part: part ?? state.part);
  }

  void _changed(Transfer t) {
    // Its record stays behind after it was checked.
    if (state.step == ModelStep.ready || _checking != null) return;
    switch (t.step) {
      case TransferStep.waiting:
        _set(ModelStep.waiting, t.part);
      case TransferStep.running:
        _set(ModelStep.downloading, t.part);
      case TransferStep.paused:
        _set(ModelStep.paused, t.part);
      case TransferStep.failed:
        _set(ModelStep.failed);
      case TransferStep.arrived:
        unawaited(_check());
    }
  }

  Future<void> _check() =>
      _checking ??= _checkOnce().whenComplete(() => _checking = null);

  Future<void> _checkOnce() async {
    if (await _store.installed(_model) != null) return _set(ModelStep.ready, 1);
    _set(ModelStep.checking, 1);
    var right = false;
    try {
      right = await _store.check(_model);
    } on Object catch (e) {
      debugPrint('Checking the model failed: ${e.runtimeType}');
    }
    // The next download starts from nothing.
    await _downloads.cancel(_model);
    _set(right ? ModelStep.ready : ModelStep.damaged, right ? 1 : 0);
  }

  /// Null when it was started, else why it can't be.
  Future<ModelObstacle?> download() async {
    ref.invalidate(phoneRoomProvider);
    final obstacle = obstacleTo(
      _model,
      await ref.read(phoneRoomProvider.future),
    );
    if (obstacle != null) return obstacle;
    _set(ModelStep.waiting, 0);
    final started = await _downloads.start(
      _model,
      wifiOnly: await ref.read(modelWifiOnlyProvider.future),
      notice: tr('models.notice'),
    );
    if (!started) _set(ModelStep.failed);
    return null;
  }

  Future<void> pause() => _downloads.pause(_model);

  /// Goes on from where it stopped, or starts over when it can't.
  Future<ModelObstacle?> resume() async {
    if (await _downloads.resume(_model)) return null;
    await _downloads.cancel(_model);
    return download();
  }

  /// Stops a download that is going on, for when the beta is turned off. What
  /// has arrived stays.
  Future<void> stop() => switch (state.step) {
    ModelStep.downloading => pause(),
    ModelStep.waiting => remove(),
    _ => Future.value(),
  };

  /// Stops the download, or takes the model off the phone.
  Future<void> remove() async {
    await _downloads.cancel(_model);
    await _checking;
    await _store.clear();
    _set(ModelStep.none, 0);
  }
}

final modelProvider = NotifierProvider<ModelController, ModelState>(
  ModelController.new,
);
