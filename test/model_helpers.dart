import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart';
import 'package:qirsh/core/model_downloader.dart';
import 'package:qirsh/data/model_store.dart';
import 'package:qirsh/domain/language_model.dart';
import 'package:qirsh/domain/on_device_model.dart';
import 'package:qirsh/features/models/model_controller.dart';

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

/// Half a download, where the package keeps it.
void halfInto(Directory phone, List<int> bytes) =>
    File('${phone.path}/$modelFolder/com.bbflight.background_downloader-7')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);

/// Puts the small model in [phone], checked and ready.
void installInto(Directory phone) =>
    File('${phone.path}/$modelFolder/${smallModel.file}')
      ..createSync(recursive: true)
      ..writeAsBytesSync(smallModelBytes);

/// Says [answer] to everything, or fails with none.
class FakeLanguageModel implements LanguageModel {
  FakeLanguageModel([this.answer]);

  String? answer;
  final asked = <String>[];
  int unloads = 0;

  /// Runs before each answer.
  Future<void> Function()? meanwhile;

  @override
  Future<String> ask(String question, {required int longest}) async {
    asked.add(question);
    await meanwhile?.call();
    return answer ?? (throw StateError('no answer'));
  }

  @override
  Future<void> unload() async => unloads++;
}

/// A phone with the small model on it, run by [model]. The beta still has to
/// be turned on.
List<Override> modelOn(Directory phone, LanguageModel model) => [
  offeredModelProvider.overrideWithValue(smallModel),
  modelStoreProvider.overrideWithValue(ModelStore(() async => phone)),
  languageModelProvider.overrideWithValue((_) => model),
];

/// Downloads nothing: a test says what happens with [tell].
class FakeModelDownloader implements ModelDownloader {
  final _changes = StreamController<Transfer>.broadcast(sync: true);
  final calls = <String>[];
  bool resumes = true;

  void tell(TransferStep step, [double? part]) =>
      _changes.add((step: step, part: part));

  @override
  Stream<Transfer> watch(OnDeviceModel model, {required String notice}) =>
      _changes.stream;

  @override
  Future<void> setWifiOnly(bool on) async =>
      calls.add(on ? 'Wi-Fi only' : 'any connection');

  @override
  Future<bool> start(OnDeviceModel model) async {
    calls.add('start');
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
