import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/paddle_ocr.dart';
import '../../domain/ocr.dart';
import '../../domain/receipt_reading.dart';

/// What reads receipts. The one place that names the OCR engine.
final receiptReaderProvider = Provider<ReceiptReader>(
  (_) => const OcrReceiptReader(PaddleOcr()),
);
