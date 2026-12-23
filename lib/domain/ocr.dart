import 'dart:typed_data';

import 'language_model.dart';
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

/// Reads receipts with OCR and then rules (ADR 0052), and asks the on-device
/// model what it makes of the same text (ADR 0063).
class OcrReceiptReader implements ReceiptReader {
  const OcrReceiptReader(this._ocr);

  final OcrEngine _ocr;

  @override
  Future<ReceiptDraft?> read(
    Uint8List photo,
    QuickEntryContext known, {
    required void Function(ReadingStep step) onStep,
    LanguageModel? model,
  }) async {
    onStep(ReadingStep.findingText);
    final readings = await _ocr.read(photo);
    onStep(ReadingStep.readingTotal);
    final home = known.awayCurrency ?? known.defaultCurrency;
    final rules = readReceipt(readings, home: home, today: known.today);
    final text = model == null ? '' : receiptText(readings);
    if (text.isEmpty) return rules;
    onStep(ReadingStep.askingModel);
    final currency = rules?.currency ?? home;
    final ReceiptDraft? said;
    try {
      said = receiptAnswer(
        await model!.ask(receiptQuestion(text), longest: 200),
        text,
        currency: currency,
        today: known.today,
      );
    } on Object {
      // What the rules read stands without it.
      return rules;
    }
    return said == null
        ? rules
        : (rules ?? ReceiptDraft(currency: currency)).beside(said);
  }
}
