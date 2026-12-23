/// The most text one import may carry (ADR 0022). A bank SMS is under 200
/// characters. Longer is refused, not cut: a cut-off amount is a wrong one.
const maxImportText = 500;

final _control = RegExp(
  r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F]',
);

/// Shared, pasted or linked [raw] text made safe to parse: newlines become
/// spaces and the ends are trimmed. Null when it is empty, over
/// [maxImportText], or holds control characters. Imported text is untrusted
/// input (ADR 0022), so every way in comes through here.
String? cleanImportText(String raw) {
  if (raw.length > maxImportText * 4) return null; // before any other work
  final text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty || text.length > maxImportText) return null;
  return _control.hasMatch(text) ? null : text;
}

/// The text a `qirsh://import?text=...` link carries, or null if the link
/// isn't exactly that.
String? importTextFromLink(Uri uri) =>
    switch (_textOf(uri, 'import', maxImportText * 12)) {
      final text? => cleanImportText(text),
      null => null,
    };

/// The Bank Message a `qirsh://bank?text=...` link carries, as it came, or null
/// if the link isn't exactly that. The iPhone's "Import to Qirsh" action sends
/// it (ADR 0033). One over [maxImportText] is still told apart from a typed
/// line: it is asked about, not refused.
String? bankMessageFromLink(Uri uri) =>
    _textOf(uri, 'bank', maxImportText * 12 * 4);

/// The one `text` parameter of a link of scheme `qirsh` to [host], with no
/// other parameter, path, port, user or fragment, and no longer than [longest].
/// Never throws: the link comes from any app on the phone (ADR 0022).
String? _textOf(Uri uri, String host, int longest) {
  try {
    if (uri.scheme != 'qirsh' ||
        uri.host != host ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        (uri.path != '' && uri.path != '/') ||
        uri.toString().length > longest) {
      return null;
    }
    final all = uri.queryParametersAll;
    final values = all['text'];
    if (all.length != 1 || values == null || values.length != 1) return null;
    return values.single;
  } on Object {
    // A bad percent escape or bytes that aren't UTF-8.
    return null;
  }
}
