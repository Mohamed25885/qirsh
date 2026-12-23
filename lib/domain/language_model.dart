import 'dart:convert';

/// A language model on this phone: text and a question in, an answer out.
/// Nothing else knows which one it is or what runs it, so another can take its
/// place (ADR 0063).
abstract interface class LanguageModel {
  /// Loads it when it isn't yet. [longest] is how long the answer may be, in
  /// tokens.
  Future<String> ask(String question, {required int longest});

  /// Frees its memory. The next question loads it again.
  Future<void> unload();
}

/// The text under [name] in what a model [said]; empty when there is none.
String fieldOf(Map<String, dynamic> said, String name) => switch (said[name]) {
  final String s => s.trim(),
  final num n => '$n',
  _ => '',
};

/// [name] when [text] has it: a model can make things up.
String? nameIn(String text, String name) =>
    name.isNotEmpty && text.toLowerCase().contains(name.toLowerCase())
    ? name
    : null;

/// The JSON in an [answer], without the words models put around it. Null when
/// there is none.
Map<String, dynamic>? jsonIn(String answer) {
  final start = answer.indexOf('{'), end = answer.lastIndexOf('}');
  if (start < 0 || end < start) return null;
  try {
    return jsonDecode(answer.substring(start, end + 1)) as Map<String, dynamic>;
  } on Object {
    return null;
  }
}
