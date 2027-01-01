import 'dart:convert';
import 'dart:typed_data';

/// The most text one import may carry (ADR 0022). A bank SMS is under 200
/// characters. Longer is refused, not cut: a cut-off amount is a wrong one.
const maxImportText = 500;

final _control = RegExp(
  r'[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F-\u009F]',
);

/// Shared or linked [raw] text made safe to parse: newlines become
/// spaces and the ends are trimmed. Null when it is empty, over
/// [maxImportText], or holds control characters. Imported text is untrusted
/// input (ADR 0022), so every way in comes through here.
String? cleanImportText(String raw) {
  if (raw.length > maxImportText * 4) return null; // before any other work
  final text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty || text.length > maxImportText) return null;
  return _control.hasMatch(text) ? null : text;
}

/// A line the user [typed] themself outside Qirsh, on one line and without
/// control characters. Nothing else is refused: no line is lost (ADR 0067).
String cleanTypedLine(String typed) =>
    typed.replaceAll(_control, '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// The text a `qirsh://import?text=...` link carries, or null if the link
/// isn't exactly that: one `text` parameter and no other, no path, port, user
/// or fragment. Never throws: the link comes from any app on the phone
/// (ADR 0022).
String? importTextFromLink(Uri uri) {
  final text = _onlyValue(
    uri,
    host: 'import',
    name: 'text',
    longest: maxImportText * 12,
  );
  return text == null ? null : cleanImportText(text);
}

/// The longest `qirsh://receipt` link read (ADR 0068). The iPhone's share
/// extension sends far less.
const maxPhotoLink = 8 * 1024 * 1024;

/// Whether [uri] is meant to hand over a photo of a receipt.
bool isReceiptLink(Uri uri) => uri.scheme == 'qirsh' && uri.host == 'receipt';

/// The photo a `qirsh://receipt?photo=...` link carries in base64url, or null
/// if the link isn't exactly that (ADR 0068).
Uint8List? receiptPhotoFromLink(Uri uri) {
  final photo = _onlyValue(
    uri,
    host: 'receipt',
    name: 'photo',
    longest: maxPhotoLink,
  );
  if (photo == null || photo.isEmpty) return null;
  try {
    return base64Url.decode(base64Url.normalize(photo));
  } on FormatException {
    return null;
  }
}

/// What the one parameter [name] of a `qirsh://[host]` link holds, or null for
/// any other link: no other parameter, path, port, user or fragment. Never
/// throws: the link comes from any app on the phone (ADR 0022).
String? _onlyValue(
  Uri uri, {
  required String host,
  required String name,
  required int longest,
}) {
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
    final values = all[name];
    if (all.length != 1 || values == null || values.length != 1) return null;
    return values.single;
  } on Object {
    // A bad percent escape or bytes that aren't UTF-8.
    return null;
  }
}
