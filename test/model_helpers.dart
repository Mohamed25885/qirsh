import 'dart:async';
import 'dart:io';

import 'package:qirsh/core/model_downloader.dart';
import 'package:qirsh/data/model_store.dart';
import 'package:qirsh/domain/on_device_model.dart';

const smallModelBytes = [97, 98, 99];

/// A model of three bytes, "abc".
const smallModel = OnDeviceModel(
  id: 'small',
  name: 'Small 1',
  licence: 'Apache-2.0',
  url: 'https://example.com/small',
  file: 'small.litertlm',
  bytes: 3,
  sha256: 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
  memory: 5000000000,
);

const roomyPhone = (
  runsModels: true,
  memory: 8000000000,
  freeSpace: 90000000000,
);

/// Leaves [bytes] in [phone] as a download that just arrived.
void downloadInto(Directory phone, List<int> bytes) =>
    File('${phone.path}/$modelFolder/${ModelStore.downloadName(smallModel)}')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);

/// Downloads nothing: a test says what happens with [tell].
class FakeModelDownloader implements ModelDownloader {
  final _changes = StreamController<Transfer>.broadcast(sync: true);
  final calls = <String>[];
  bool resumes = true;

  void tell(TransferStep step, [double? part]) =>
      _changes.add((step: step, part: part));

  @override
  Stream<Transfer> watch(OnDeviceModel model) => _changes.stream;

  @override
  Future<bool> start(
    OnDeviceModel model, {
    required bool wifiOnly,
    required String notice,
  }) async {
    calls.add(wifiOnly ? 'start on Wi-Fi' : 'start');
    return true;
  }

  @override
  Future<void> pause(OnDeviceModel model) async {
    calls.add('pause');
    tell(TransferStep.paused);
  }

  @override
  Future<bool> resume(OnDeviceModel model) async {
    calls.add('resume');
    return resumes;
  }

  @override
  Future<void> cancel(OnDeviceModel model) async => calls.add('cancel');
}
