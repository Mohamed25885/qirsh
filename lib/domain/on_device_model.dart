/// A language model the user can download to run on this phone (ADR 0063).
final class OnDeviceModel {
  const OnDeviceModel({
    required this.id,
    required this.name,
    required this.licence,
    required this.url,
    required this.file,
    required this.bytes,
    required this.sha256,
    required this.memory,
  });

  final String id;
  final String name;
  final String licence;

  /// One exact version of the file, so what arrives can be checked.
  final String url;
  final String file;
  final int bytes;
  final String sha256;

  /// The least memory a phone needs to run it, in bytes.
  final int memory;
}

/// The one model of the beta. Another takes its place here.
const betaModel = OnDeviceModel(
  id: 'gemma-4-e2b',
  name: 'Gemma 4 E2B',
  licence: 'Apache-2.0',
  url:
      'https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/'
      'c6a1202a829ddd234650c1adaebfa7215c935c8b/gemma-4-E2B-it.litertlm',
  file: 'gemma-4-E2B-it.litertlm',
  bytes: 2481831936,
  sha256: '3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415',
  // It takes about 2.2 GB while it runs. A phone sold with 6 GB says a bit
  // less, and one with 4 GB would close Qirsh.
  memory: 5000000000,
);

/// What this phone has, as far as it says.
typedef PhoneRoom = ({bool runsModels, int? memory, int? freeSpace});

/// Why a model can't go on this phone.
enum ModelObstacle { phone, memory, space }

/// Left free after a download, so the phone still works well.
const _spare = 500000000;

/// The free space a download needs.
int spaceFor(OnDeviceModel model) => model.bytes + _spare;

/// Null when nothing speaks against it. What the phone doesn't say is no reason
/// to refuse.
ModelObstacle? obstacleTo(OnDeviceModel model, PhoneRoom phone) {
  if (!phone.runsModels) return ModelObstacle.phone;
  if ((phone.memory ?? model.memory) < model.memory) {
    return ModelObstacle.memory;
  }
  final needed = spaceFor(model);
  return (phone.freeSpace ?? needed) < needed ? ModelObstacle.space : null;
}
