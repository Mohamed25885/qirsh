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
| Qwen3.5-0.8B reads the photo in 1 to 3 pieces, free answer, cropped by hand | 23 of 28 | 25 of 27 | 56 s |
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
- **The phone first scored lower than the PC** (17 against 20 totals). Two faults in the test app caused most of it, not PP-OCRv5 itself (next section).

### After fixing the phone reader and the rules (2026-12-22)

| 28 receipts, not cropped, OCR on the phone | Total | Date |
|---|---|---|
| First version | 17 of 26 | 24 of 27 |
| + sideways photos turned upright | 19 | 26 |
| + Arabic words put in reading order | 20 | 26 |
| **+ better rules for the total** | **24 of 26** | **26 of 27** |

- **Sideways photos:** two of the 28. When most lines are taller than wide, turn the photo a quarter, read a few lines both ways up and keep the way that reads better. The Latin reader chose wrongly on an Arabic receipt, so the choice must use the more confident of the two readers. Photos that are fully upside down are not covered.
- **Arabic comes out of the reader in the order it is seen**, so "الاجمالي" was backwards and never matched. PaddleOCR's own code turns it round. The real app must too, keeping numbers and Latin words as they are.
- **The rules:** "Total Item 1,234.00" is money when it has decimals; "87 50€" is 87.50; a number like "120,0000" is a misread and is ignored; a table heading with "الاجمالي" in it does not label the row below.
- **How far to trust 24 of 26.** The rules were improved on these same receipts, so it is too kind. On the 80 public receipts kept for checking they went from 70 to 71 totals, about 89%. That is the fairer number, although those labels have mistakes too. A real test needs new receipts.
- The two totals still missed have a misread label or none at all.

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

On the same 44 texts, LFM2.5-350M (run on a PC slowed to about phone speed, one prompt tried) got 5 fully right, 14 types and 11 of 37 amounts. The v1 rules got 12, 16 and 31. Jais 3 0.9B could not be run with the tools at hand. Qwen3.5-0.8B (on the phone, free answer, 13 s each) got 9 fully right, 18 types and 36 amounts: it finds the number but calls most things a withdrawal.

**Final test on 25 lines from the user, used once.** Rules improved on other lines and then frozen, against Qwen with its setup unchanged:

| | Improved rules | Qwen3.5-0.8B |
|---|---|---|
| Fully right | 20 of 25 | 13 of 25 (5 if the currency must be written as `EGP`) |
| Type | 21 of 25 | 13 of 25 (English 9 of 10, Arabic 4 of 15) |
| Amount | 23 of 24 | 23 of 24 |
| Time | instant | 11.8 s |

Qwen got none of the rules' five misses fully right, so adding it to the rules would not have helped on these lines. All five misses came without a warning, so the confirm screen has to show the type clearly. 25 lines is a small test: one line is 4 points.

| What is read | First | When that isn't enough |
|---|---|---|
| Short typed notes ("coffee 85 cash") | Qirsh's v1 rules | Ask the user |
| Full sentences, income, refunds, transfers | Improved rules that also spot the type | The user picks the type on the confirm screen. No model tested so far does better |
| Bank texts | One set of rules per bank | The optional model, for banks without rules |
| Receipts: total, date, currency, card | PaddleOCR and rules | Leave the field empty and mark it |
| Receipts: shop and category | OCR text, then what the user corrected before | Type it |
| Bill Split items | OCR text as a starting point the user edits | Type them |

This would make the 1.3 GB model an optional extra instead of a requirement, and the OCR download is about 21 MB. It changes two decisions in ADR 0031: that the model replaces the rules, and that nothing can be read without a model.

## The next test (agreed with the user, 2026-12-22)

PP-OCRv6 waits until there are 15 to 20 new receipts. The PP-OCRv5 readers, the test app and the rules are frozen as they are, and nobody opens the new photos before the answer key is written.

1. Run the frozen version on the new photos. This gives the honest score.
2. Run PP-OCRv6 on exactly the same photos.
3. Compare how often the right total is in the text, Arabic text, dates, shop names, and items matched to their prices. Totals are not the main measure: the current reader already sees 25 of 26.
4. Only then decide whether PP-OCRv6 is worth building in.

### First run on new photos (2026-12-22)

Nine new photos (not the 15 to 20 planned), run once on the phone with everything frozen, after the answer key was written. **Total 6 of 9, date 5 of 7, currency 5 of 7.** About 5 s per reader. Nine is few: one photo is 11 points. But 24 of 26 was clearly too kind, as expected.

Why three totals were wrong:

- **Eastern Arabic digits (٠ to ٩) are misread**, and the decimal point is lost. The right total was in neither reader's text. This is a reader problem, so it is a main question for PP-OCRv6.
- **The two readers are not combined by place.** One read the label, the other the amount beside it. Both use the same line finder, so their text can be joined line by line. This is ours to fix.
- **A bent receipt puts the label one row away from its amount.** Ours to fix.

`SAR` was also missing from the rules' currency list. These nine have now been looked at, so the next fair test needs other photos.

### PP-OCRv6 for Arabic: tested, not better (2026-12-22)

`medyas/arabic_PP-OCRv6_small_rec` (community fine-tune, Apache-2.0, 12.4 MB to run) against the PP-OCRv5 Arabic reader we have. Run on the PC on the nine new photos: same 541 line crops, same Latin reader, same frozen rules, same locked key. V6 ran in PaddlePaddle itself, with its Arabic put in reading order as its page asks.

| Arabic reader | V5 | V6 | V5, short lines padded | V6, short lines padded |
|---|---|---|---|---|
| Wrong letters, 63 Arabic phrases on 6 receipts | **2.8%** | 8.6% | 2.4% | 10.3% |
| Phrases exactly right | **48** | 36 | 51 | 33 |
| Right total in its own text | **7 of 9** | 6 | 7 | 6 |
| Right date in its own text | **4 of 7** | 2 | 4 | 2 |
| Shop name in its own text | **4 of 6** | 1 | 4 | 1 |
| Final total / date, with the Latin reader | 6 of 9 / 5 of 7 | same | same | same |

- V6 is worst on small or blurred print, and drops more lines as unsure (434 kept against 513).
- **Eastern Arabic digits:** neither reads them reliably. V6 is worse: it mixes them with letters and brackets. Its training text had Western digits only.
- **Decision for now: keep PP-OCRv5.** V6 was not converted for the phone or timed there, because it did not earn it. `paddle2onnx` 2.1.0 does not load beside `paddlepaddle` 3.3.1 on Windows.
- This is about this one model, not all of PP-OCRv6. The official PP-OCRv6 has no Arabic; if one appears, run the same test. The phrases were typed from the photos by eye, and only the ones clear enough to read.

## A model reads the OCR text (first run, 2026-12-22)

The question: can a text model understand the receipt once the OCR has read it, with our code only checking the answer? This is the first try at that split: **PP-OCRv5, both readers → plain-text layout → Qwen3.5-0.8B → checks in code**. The prompt, layout and checks were frozen before the run, and each receipt was asked once.

**Short answer: not better than the rules yet, but a good second opinion.** When the model and the rules gave the same total, it was right every time. When they differed, the model was never the one that was right in the two frozen runs.

### Results

The three sets have different histories, so they are not added together.

| | 6 practice receipts | **9 new receipts** | 22 old receipts |
|---|---|---|---|
| What they are | The prompt was written on these | **Main result.** Answer key locked first | New to this prompt, but the **rules** were tuned on them, so the rules' scores are too kind |
| Total, model | 5 of 6 | **6 of 9** | 17 of 20 |
| Total, rules | 4 of 6 | **6 of 9** | 20 of 20 |
| Date, model / rules | 5 / 6 of 6 | **4 / 5 of 7** | 14 / 20 of 21 |
| Currency, model / rules | 2 / 4 of 6 | **2 / 5 of 7** | 7 / 21 of 22 |
| Shop, model | 2 of 5 | **2 of 6** | 3 of 16 |
| Item prices, model | not run | **61 of 70, plus 21 wrong extras** (6 receipts) | not run |

Two of the 22 old receipts show no total. The right answer there is to leave it empty, and both the model and the rules filled in a number on both.

### What the check in code did

The check asks one thing: is the model's total really among the amounts the OCR read? A stopped answer is a blank, not a correct one.

| Model's total | 9 new | 22 old |
|---|---|---|
| Right | 6 | 17 |
| Wrong, stopped by the check | 2 | 2 |
| **Wrong, let through** | **1** | **3** (two of them on receipts with no total) |
| Right, stopped by mistake | 0 | 0 |

It catches invented numbers. It cannot catch a real number from the wrong row.

### Model and rules together

| | 9 new | 22 old |
|---|---|---|
| Same total | 6, all right | 17, all right |
| Different, on a receipt with a total | 3: both wrong | 3: the rules right each time |
| Different, no total on the receipt | none | 2: both wrong |

- Falling back to the rules when the check stops the model gives 6 of 9 and 19 of 22. That is no better than the rules alone (6 of 9 and 20 of 22).
- The useful part is the signal: **same answer, fill it in; different answers, ask the user.** That would have asked about 3 of the 9 and 5 of the 22, and filled in no wrong total. It needs new receipts before we rely on it.

### Questions we set out to answer

- **Why did the model find two totals the rules missed (practice set)?** In one, the OCR misread the label and the rules need the exact word. In the other, it took a fare row that has no word for "total".
- **Does it understand which label belongs to which amount?** Not shown. It sometimes gave the right total next to the wrong label, such as a column heading or an item's row.
- **Was the lost decimal point (a total 100 times too big) stopped only by the check?** Once. On an old receipt the check stopped it. On a practice receipt it got through, because one OCR reader had lost the point too (corrected 2026-12-23). On both, the rules gave a different total.
- **Does it invent values?** Yes: 2 totals in each frozen set. It also guessed currencies that are nowhere in the text, and copied the total into the date 3 times.
- **What does it do when the two readers disagree?** Not tested. Our code keeps the surer reading of each line first, so the model never sees both.
- **Does the layout work beyond the six practice receipts?** It ran on all 31 and always gave usable JSON. Accuracy on the nine new ones was lower than in practice.

### How the text is laid out matters

- **Position numbers were read as prices.** The first layout gave each line its coordinates, and the model took them for amounts. Drawing the receipt as plain text, with spaces for position, fixed that.
- **A worked example made it worse:** 2 of 6 totals instead of 5, with four empty answers. It was dropped.
- Positions are still worth keeping, as separate data or line names without digits. That is a test of its own.

### Time and memory on the phone

About 22 to 24 s for the main fields (slowest 56 s) and 54 s for the items (slowest 80 s), on top of about 9 s of OCR. Memory peaked at 1.9 GB. The rules take no noticeable time.

### What this means

- **It does not change ADR 0052.** For v2, OCR and rules stay the reader for receipts, and the place for a model stays open.
- **It does not rule the idea out.** This is one small model with one prompt. It was weak at Arabic in the typed notes too.
- **A text model can't repair digits the OCR never read.** One of the nine failed that way. That needs the photo itself, so it is a separate test.

### Next, if the user wants to go on

Run larger text models on the same frozen input, prompt and checks. None is downloaded yet.

| Model | Smallest sensible file | In our test app |
|---|---|---|
| Gemma 4 E2B | 2.48 GB | Right format, not tried on this phone |
| Granite 4.0-H-3B-AR | 2.06 GB | Needs another engine |
| Jais 3 3.7B | 3.16 GB | Needs another engine |

**Start with Gemma 4 E2B**, because it needs no new engine. The nine new receipts have now been looked at, so they are practice material: a fair comparison needs new photos. Before the other two, the layout, the answer format and the checks should be separated from the model, so that each one gets the same test.

How far to trust all this: nine receipts is few (one is 11 points), and the answer keys were typed by Claude from the photos and not checked by the user.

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
