# Receipts are read with PP-OCRv5 and rules

**Status:** accepted (2026-12-23), for v2 (#71). It carries out points 3 and 4 of ADR 0052.

## The parts

- **`OcrEngine`** (`lib/domain/ocr.dart`): a photo in, lines of text with their places out, once per alphabet the engine knows. `PaddleOcr` (`lib/core/paddle_ocr.dart`) is the only file that knows PP-OCRv5 or ONNX Runtime. Another engine replaces one line, in `receiptReaderProvider`.
- **`readReceipt`** (`lib/domain/receipt_rules.dart`): lines in, a draft out. Plain Dart, no engine and no phone.
- **`OcrReceiptReader`** joins the two behind `ReceiptReader`, which is all the queue (ADR 0061) knows.

## The engine

- **PP-OCRv5 mobile**, one model that finds lines and two that read them (Latin and Arabic). They ship inside the app: about 21 MB, so scanning works offline from the first day. Apache-2.0, listed under Open-source licences. SHA-256: `det` 4d97c44a…, `rec_la` b20bd37c…, `rec_ar` c1192e63….
- It runs on **ONNX Runtime** (`flutter_onnxruntime`). It loads the models for a read and closes them after it, so no memory is held between receipts.
- **Both readers read every line.** The Arabic reader is weaker at Latin words, and the Latin one turns Arabic into nonsense, so the rules see both.
- A photo whose lines mostly stand on end is turned, and whichever way up its widest lines read better wins. An upright photo turned fully upside down is not noticed.

## The rules

- **The total** is the best-scored number: words such as "total" or «الإجمالي» near it, a currency beside it, how often it is printed, and whether the subtotal with tax, service and discount adds up to it. Below a minimum score it is **left empty**, and the user types it. That minimum was chosen with invented receipts and not measured on real ones.
- **The date** is read day first, or month first when only that makes a day that has come. A day ahead of today is dropped. The time isn't read.
- **The currency** is the one the receipt names, else the Trip country's, else the Default Currency.
- **The shop** is the largest text at the top; **the items** are the rows with words and a price above the total, as printed, in the Description.
- Table tests use invented receipts only. The total's weights are those measured in docs/research; the rest is new and has not been tried on real receipts.

## The photo

It goes from the camera or gallery into the encrypted database, and the plugin's own copy is deleted at once. If Android closes Qirsh while the camera is open, the next start takes the photo back and reads it. Until the Entry is confirmed or discarded, its form has **See the photo**, to compare the two.

## Alternatives not taken

- **Downloading the models on first use.** It would save 21 MB for those who never scan, and cost everyone else a wait and a connection.
- **Google ML Kit.** It has no Arabic.
