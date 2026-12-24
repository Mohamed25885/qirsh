import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import '../domain/language_model.dart';

/// Runs a `.litertlm` file on the processor (ADR 0032, ADR 0063). The only file
/// that knows `flutter_edge_ai`.
class LiteRtModel implements LanguageModel {
  LiteRtModel(this._path);

  final String _path;
  InferenceModel? _model;

  static Future<void>? _engine;

  Future<InferenceModel> _load() async {
    // It would write what it is asked into the phone's log.
    FlutterEdgeAi.logLevel = EdgeAiLogLevel.none;
    try {
      await (_engine ??= FlutterEdgeAi.initialize(
        inferenceEngines: [
          const LiteRtLmEngine(
            backendFallback: false,
            nativeLogLevel: LiteRtLmLogLevel.silent,
          ),
        ],
      ));
    } on Object {
      // The next question tries again.
      _engine = null;
      rethrow;
    }
    // Used where it is, not copied.
    await FlutterEdgeAi.installModel(
      modelType: ModelType.gemma4,
      fileType: ModelFileType.litertlm,
    ).fromFile(_path).install();
    return FlutterEdgeAi.getActiveModel(
      maxTokens: 4096,
      preferredBackend: PreferredBackend.cpu,
    );
  }

  @override
  Future<String> ask(String question, {required int longest}) async {
    final model = _model ??= await _load();
    // A chat of its own, so no question sees another one's text.
    final chat = await model.openChat(
      temperature: 0,
      topK: 1,
      maxOutputTokens: longest,
    );
    try {
      await chat.addQueryChunk(Message.text(text: question, isUser: true));
      final answer = StringBuffer();
      await for (final part in chat.generateChatResponseAsync().timeout(
        // Between two words. The first takes longest: it reads the question.
        const Duration(minutes: 4),
      )) {
        if (part is TextResponse) answer.write(part.token);
      }
      return '$answer';
    } finally {
      await chat.close();
    }
  }

  @override
  Future<void> unload() async {
    final model = _model;
    _model = null;
    await model?.close();
  }
}
