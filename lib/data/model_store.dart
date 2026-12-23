import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';

import '../domain/on_device_model.dart';

/// The folder the models are in, inside the app's own files. It is outside the
/// database, so no Backup has it.
const modelFolder = 'models';

/// The model's file on this phone (ADR 0063). It has its own name only once it
/// was checked: whatever is there under that name can be used.
class ModelStore {
  const ModelStore(this._appFiles);

  final Future<Directory> Function() _appFiles;

  Future<Directory> _folder() async =>
      Directory('${(await _appFiles()).path}/$modelFolder');

  /// Where it can be loaded from, or null when it isn't on this phone.
  Future<File?> installed(OnDeviceModel model) async {
    final file = File('${(await _folder()).path}/${model.file}');
    return await file.exists() ? file : null;
  }

  /// The name it is downloaded under.
  static String downloadName(OnDeviceModel model) => '${model.file}.download';

  /// Whether a whole download waits to be checked.
  Future<bool> arrived(OnDeviceModel model) async {
    final file = await _download(model);
    return await file.exists() && await file.length() == model.bytes;
  }

  Future<File> _download(OnDeviceModel model) async =>
      File('${(await _folder()).path}/${downloadName(model)}');

  /// Checks what was downloaded. The right file is installed, in place of any
  /// other model; a cut-off or tampered one is deleted.
  Future<bool> check(OnDeviceModel model) async {
    final file = await _download(model);
    if (!await file.exists()) return false;
    final path = file.path;
    final right =
        await file.length() == model.bytes &&
        await Isolate.run(() async {
              final digest = await sha256.bind(File(path).openRead()).first;
              return '$digest';
            }) ==
            model.sha256;
    if (!right) {
      await file.delete();
      return false;
    }
    await for (final other in (await _folder()).list()) {
      if (other is File && !other.path.endsWith(downloadName(model))) {
        await other.delete();
      }
    }
    await file.rename('${(await _folder()).path}/${model.file}');
    return true;
  }

  /// Takes every model off this phone, half-downloaded ones too.
  Future<void> clear() async {
    final folder = await _folder();
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}
