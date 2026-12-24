import 'dart:typed_data';

import 'quick_entry_parser.dart';
import 'receipt_reading.dart';
import 'receipt_rules.dart';

/// One line of text found on a photo: its centre, its size along and across the
/// text, how much it leans (down per step right), and the text in reading
/// order.
typedef OcrLine = ({
  double x,
  double y,
  double width,
  double height,
  double slope,
  String text,
});

/// Finds the text on a photo. Nothing else knows which engine it is, so another
/// can take its place (ADR 0052).
abstract interface class OcrEngine {
  /// The same photo read once per alphabet the engine knows.
  Future<List<List<OcrLine>>> read(Uint8List photo);
}

/// Reads receipts with OCR and then rules (ADR 0052).
class OcrReceiptReader implements ReceiptReader {
  const OcrReceiptReader(this._ocr);

  final OcrEngine _ocr;

  @override
  Future<ReceiptDraft?> read(
    Uint8List photo,
    QuickEntryContext known, {
    required void Function(ReadingStep step) onStep,
  }) async {
    onStep(ReadingStep.findingText);
    final readings = await _ocr.read(photo);
    onStep(ReadingStep.readingTotal);
    return readReceipt(
      readings,
      home: known.awayCurrency ?? known.defaultCurrency,
      today: known.today,
    );
  }
}
