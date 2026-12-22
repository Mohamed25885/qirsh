# 0003 OCR engines and small models, a second look (2026-12-22)

Follows [0002](0002-on-device-receipt-reading.md). The question: is there something that reads our receipts better or faster than Qwen3.5-0.8B on a six-year-old Android 11 phone? This is evidence, not a decision. ADR 0031 stays as it is until the user decides.

The phone test (#68) is done except for two minor model runs. Numbers marked "measured" are ours. The rest are the owners' own claims.

## Short answer

Split the job. **A small OCR engine reads the text, then something small picks the fields.** Reading was the model's weak part, and a 13 to 21 MB OCR engine did it far better than the 1.3 GB model.

## Measured on the user's 28 receipts

Egyptian, Turkish, Vietnamese, Malaysian, French and Swiss, cropped by hand. The answer key was written before any run, by Claude reading each photo, with the item sums checked by arithmetic. The user has not checked it.

| | Right total | Right date | Time on the phone |
|---|---|---|---|
| Qwen3.5-0.8B reads the photo (512 x 512, forced JSON) | 14 of 28 (no visible total counts as right when left empty) | 12 of 27 | 37 s |
| Qwen3.5-0.8B reads the photo, free answer | 20 of 28 | 19 of 27 | 41 s |
| Qwen3.5-0.8B reads PP-OCRv5 Arabic text, free answer | 19 of 28 | 17 of 27 | 34 s + OCR |
| receipt-extractor-lfm2.5-350m reads PP-OCRv5 Latin text | 11 of 26 | not offered | 9 s + OCR |
| receipt-extractor-qwen3-0.6b | not testable: its chat template ignores the list-shaped messages our library sends | | |
| **Rules read the text of both PP-OCRv5 readers (OCR run on a PC)** | **20 of 26** | **26 of 27** | |
| The same, photos not cropped | 20 of 26 | 24 of 27 | |
| **OCR and rules, OCR run on the phone, not cropped** | **17 of 26** | **24 of 27** | **about 9 s** for both readers (added up from separate runs) |
| The same, Latin reader only | 14 of 26 | 24 of 27 | 5.3 s (slowest 8.7 s) |
| The right answer is somewhere in the Latin text | 25 of 26 | 26 of 27 | |
| The right answer is somewhere in the Arabic text | 24 of 26 | 22 of 27 | |

**On 160 public receipts** (CORU/ReceiptSense, CC-BY-4.0, mostly Egyptian): rules tuned on 80, then scored on the other 80: **70 totals of 80, 66 dates of 75**. Some of its labels are wrong. The user's misses were looked at before the last change (straightening tilted rows), so 20 of 26 is slightly flattering.

**Item prices are not solved:** rules found 110 of 183 and no receipt fully right; the 350M model none fully right either.

**Typed lines and bank texts**, with the user's lists in the prompt:

| | Qwen3.5-0.8B | Rules |
|---|---|---|
| 50 typed lines: amount, account, category | 33 of 50, 30 of 46, 22 of 38, 19 s each | 49 of 50, 46 of 46, 31 of 38, instant (Qirsh's v1 rules) |
| 45 made-up bank texts, one bank's patterns | amount 40, type 20, 28 s each | 45 of 45 in every field. The rules were written from the same patterns |

- About 98% of the line prices were in the OCR text too, which matters for the Bill Split.
- Shop names are weaker: 13 of 21 with both readers. Many are logos.
- Forcing the JSON shape hurt the model: free answers took it from 14 to 20 right totals. If a shape is forced, list values must be one word, because values are cut at a space.
- **OCR on the phone:** `flutter_onnxruntime` 1.10.0, processor only. Median 5.3 s with the Latin reader, 5.6 s with the Arabic one: 1.6 s to find the lines, the rest to read them one by one. Smaller photos (960 px) save about 1 s and cost one date. Memory peaked at 1.07 GB with test code that wastes it; the model peaks at 2.1 GB.
- **The phone scores are lower than the PC's** (17 against 20 totals). The test app finds text lines in a simpler way than the real PaddleOCR code, and misses most of two photos. Doing that step properly should close the gap, but this is not shown yet.
- Android release builds need shrinking off, or a keep rule for `ai.onnxruntime`. Otherwise the app crashes on the first read.

Model times measured on the phone: receipt about 37 s, typed line about 19 s, bank text about 31 s (two tries). The GPU was slower than the CPU for all three.

## OCR engines

| Engine | Arabic | Size | Verdict |
|---|---|---|---|
| **PaddleOCR PP-OCRv5 mobile** (Apache-2.0) | Yes, own reader | detector 4.7 MB, Arabic 8.0 MB, Latin 8.0 MB | **Best fit.** Official ONNX file for the Arabic reader since May 2026. |
| PaddleOCR PP-OCRv6 | No, officially | small reader 21 MB | Latin and Chinese only for us. |
| `medyas/arabic_PP-OCRv6_small_rec` (community) | Yes | 12.4 MB | Claims about 10% wrong characters on scans. Trained on printed synthetic lines, one author, no ONNX file. Worth a try, not a base. |
| Google ML Kit | **No** | tiny | Still no Arabic on its language page. |
| Apple Vision | Not confirmed | none | Check on a real iPhone. |
| Tesseract | Yes | 1.4 MB | Not tried. Its guide wants clean 300 dpi scans. |

KITAB-Bench gives off-the-shelf PaddleOCR very poor Arabic scores (0.77 to 0.81 wrong characters), but it predates PP-OCRv5 Arabic. On receipts what matters most is digits, and those came out well.

## Small models

| Model | What it does | Size | Verdict |
|---|---|---|---|
| **receipt-extractor-lfm2.5-350m** (Ajay0007) | OCR text to items, tax, service, discount and total, as JSON | 364 MB, LiteRT-LM file, so it fits our runtime | **Most promising for the Bill Split.** Claims 0.8 s on a server CPU. No shop, date or Arabic training. On real photos it got half the totals. LFM licence (free under US$10M a year). |
| receipt-extractor-qwen3-0.6b (same author) | Same | 614 MB, LiteRT-LM | Better on real photos (57% of totals), Apache-2.0. |
| **Nuqta-Arabic-OCR-0.8B** (Apache-2.0) | Photo to Arabic text | 560 + 205 MB, llama.cpp only | Same base as our model, trained for Arabic. Claims 0.117 wrong characters on KITAB-Bench, ahead of GPT-4o. It wants 2.4-megapixel photos, about nine times our input, so it is likely too slow here. |
| LightOnOCR-2-1B | Photo to text | about 1.2 GB | Not Arabic-specific. Bigger with no clear gain. |

Both receipt models come from one author with about 30 downloads each. Their scores are self-reported.

## How it could run in Flutter

- `flutter_onnxruntime` 1.10.0 (about 53,000 downloads a month) runs the PaddleOCR files on both platforms. We would write the steps around it: find lines, read them, join them into rows.
- `paddle_ocr_native` 0.1.1 already does those steps, but for PP-OCRv6 without Arabic. Small, one maintainer.
- `fast_paddle_ocr` is Android only.
- Running both readers doubles the reading step. One reader may do: the Arabic one also reads digits and English, with weaker dates.

## What it would change

ADR 0031 already allows this: the Seeing Model may be a plain OCR engine. The new part is making it the **default**, and letting rules or a much smaller model pick the fields. The sum check (do the dishes add up to the total?) can tell the user when to look twice.

## Recommendation (for the user to decide)

**Limit found on 2026-12-22, after the first version:** all 50 typed lines above were short spending notes. In a second test of 44 fuller texts (11 of them bank messages, all written by Claude), the v1 rules got 12 fully right and turned 22 that weren't spending into Expenses. So 49 of 50 holds for short notes only.

On the same 44 texts, LFM2.5-350M (run on a PC slowed to about phone speed, one prompt tried) got 5 fully right, 14 types and 11 of 37 amounts. The v1 rules got 12, 16 and 31. Jais 3 0.9B could not be run with the tools at hand. Qwen3.5-0.8B has not been tried on these texts.

| What is read | First | When that isn't enough |
|---|---|---|
| Short typed notes ("coffee 85 cash") | Qirsh's v1 rules | Ask the user |
| Full sentences, income, refunds, transfers | **Open** | The v1 rules can only make an Expense, and LFM2.5-350M did worse. Next: rules that also spot the type, and Qwen3.5-0.8B on the same texts |
| Bank texts | One set of rules per bank | The optional model, for banks without rules |
| Receipts: total, date, currency, card | PaddleOCR and rules | Leave the field empty and mark it |
| Receipts: shop and category | OCR text, then what the user corrected before | Type it |
| Bill Split items | OCR text as a starting point the user edits | Type them |

This would make the 1.3 GB model an optional extra instead of a requirement, and the OCR download is about 21 MB. It changes two decisions in ADR 0031: that the model replaces the rules, and that nothing can be read without a model.

## Not tested

- iPhone, for everything.
- Any bank but the user's, beyond a few published examples.
- The answer key itself: the user has not checked it.
- PaddleOCR-VL, GLM-OCR and Nuqta-Arabic-OCR-0.8B.

## Sources

- https://huggingface.co/PaddlePaddle/arabic_PP-OCRv5_mobile_rec_onnx
- https://github.com/PaddlePaddle/PaddleOCR/issues/18180
- https://huggingface.co/medyas/arabic_PP-OCRv6_small_rec
- https://developers.google.com/ml-kit/vision/text-recognition/v2/languages
- https://arxiv.org/abs/2502.14949 (KITAB-Bench)
- https://huggingface.co/Ajay0007/receipt-extractor-lfm2.5-350m
- https://huggingface.co/Ajay0007/receipt-extractor-qwen3-0.6b
- https://huggingface.co/SalahALHaismawi/Nuqta-Arabic-OCR-0.8B
- https://huggingface.co/Mungert/LightOnOCR-2-1B-GGUF
- https://pub.dev/packages/flutter_onnxruntime
- https://pub.dev/packages/paddle_ocr_native
- https://pub.dev/packages/fast_paddle_ocr
