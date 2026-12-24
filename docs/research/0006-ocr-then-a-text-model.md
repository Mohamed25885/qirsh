# 0006 OCR reads, a text model understands, code checks (2026-12-22)

Follows [0003](0003-ocr-engines-and-small-models-second-look.md). The full story, with the final advice, is in [0007](0007-receipt-reading-final-report.md). The question: can a text model understand a receipt in general, once the OCR has read it, so we stop adding a rule for every new layout?

This is an experiment, not a decision. ADR 0031 and ADR 0052 are unchanged, and so is Qirsh. The code, the receipts, the answer keys and the raw answers stay in a private folder on the user's computer. This report never quotes them.

## Results

**Recommendation: keep the rules for total, date and currency. Don't add a model to Qirsh yet.** Two jobs are worth the fair test below: reading the items with Gemma 4 E2B, and warning when a model's total differs from the rules' total. For the warning, Qwen did about as well as Gemma and is about three times faster. Don't download Jais.

Every score is on receipts we had already looked at. The three sets are kept apart, because the rules were tuned on the old 22.

### Same questions, four readers

Each model got the exact short questions and texts of the frozen Qwen run: one reading per line, five flat fields, no line names. These are the models' own answers, before any check.

| | Gemma 4 E2B | Granite 4.0-H-3B-AR | Qwen3.5-0.8B | Rules |
|---|---|---|---|---|
| Total, practice 6 | 5/6 | 4/6 | 5/6 | 4/6 |
| **Total, newer 9** | **7/9** | **7/9** | 6/9 | 6/9 |
| Total, old 22 (20 show one) | 18/20 | 18/20 | 17/20 | 20/20 |
| Date, newer 9 (7 show one) | 4/7 | 4/7 | 4/7 | 5/7 |
| Date, old 22 (21 show one) | 17/21 | 16/21 | 14/21 | 20/21 |
| Currency, newer 9 | 1/7 | 3/7 | 2/7 | 5/7 |
| Currency, old 22 | 4/22 | 13/22 | 7/22 | 21/22 |
| Shop, newer 9 | 3/6 | 2/6 | 2/6 | not tried |
| Shop, old 22 | 6/16 | 5/16 | 3/16 | not tried |
| **Item prices, newer 9** | **66/70, 0 extra** | 58/70, 8 extra | 61/70, 21 extra | not tried |

One receipt decides most of the gaps between totals. Only the item gap is large, and it comes from six receipts.

- **Gemma rarely makes up a currency; Granite often does.** On the old set Gemma left 7 of 22 empty, copied 14 from the text (mostly the wrong word) and made up 1. Of Granite's 22 currencies on the old set, 13 are not in the text. Many are right only because it guessed EGP, which is the default we ruled out.
- **Two old receipts show no total.** Qwen and Granite filled in both. Gemma filled in one.

### Using a model as a second opinion

| | Same total as the rules | Of those, right |
|---|---|---|
| Gemma | 27 of 37 | 27 |
| Granite | 28 of 37 | 27 |
| Qwen | 26 of 37 | 26 |

**Gemma's and Qwen's totals each differed on every receipt where the rules were wrong.** There were 7 of those, counting the two receipts with no total. Gemma also differed on 3 where the rules were right, and Qwen on 4, so a difference should mean "please look", never "take the model's". Granite shows that agreeing is not proof: it and the rules once agreed on a total that isn't on the receipt.

### Formats and the evidence question

The new question asks for twelve fields, each with its line names and a status. Totals only, before checks:

| Model | Format | Newer 9 | Practice 6 | Usable JSON, newer 9 | Named the right lines, newer 9 |
|---|---|---|---|---|---|
| Gemma | Short question, for comparison | 7/9 | 5/6 | 9/9 | not asked |
| Gemma | Plain | 5/9 | not run | 7/9 | 7 of 44 values |
| Gemma | JSON | 4/9 | not run | 5/9 | 27 of 27 |
| Gemma | Hybrid | **7/9** | not run | 9/9 | 0 of 54 |
| Granite | Short question, for comparison | 7/9 | 4/6 | 9/9 | not asked |
| Granite | Plain, one reading | 6/9 | 3/6 | 8/9 | 0 of 35 |
| Granite | Plain | 4/9 | 3/6 | 5/9 | 1 of 28 |
| Granite | JSON | 4/9 | 3/6 | 7/9 | 27 of 49 |
| Granite | Hybrid | 3/9 | 3/6 | 4/9 | 6 of 12 |
| Qwen | Short question, for comparison | 6/9 | 5/6 | 9/9 | not asked |
| Qwen | Plain | 4/9 | 3/6 | 6/9 | 1 of 61 |

- **No new format beat the short question. One tied with it:** Gemma with hybrid, at 7 of 9. It found the total that Gemma's short question had picked wrongly, and missed one that the short question had right. It also got 5 of 7 dates instead of 4, but took 195 s instead of about 70, and never named the right lines. The other seven runs did worse. With Granite, hybrid was the worst format, so the layout's value depends on the model.
- **Why the others did worse.** The usual failure is an empty or broken answer, not a misread total: the model rambles to the length limit, skips the line names, or puts the total under "other totals".
- **Showing both readings didn't help.** Granite fell from 6 to 4 when the second reading was added. That is the only run that isolates it.
- **Line names worked best in JSON**, and with Gemma only there. But JSON is the slowest format and gave Gemma fewer usable answers.
- **So don't ask the model for evidence.** Ask the short question, then let code look the value up in the document. When a number is printed in several places, code can only list them all. This is a proposal and hasn't been built.

Qwen's JSON and hybrid rounds were stopped, because it already failed the answer format itself.

### Where totals go wrong

On the newer 9, with the short question, both Gemma and Granite miss two. On one, the OCR never read the right total, so no text model could find it. On the other the total was there and both picked a different amount. The checks stopped the first kind, because the number wasn't on the receipt. They let the second through, because it was. **The checks catch invented amounts, not wrong picks.**

### Time and memory

| | Where | Fields, middle / slowest | Items, middle / slowest | Peak memory |
|---|---|---|---|---|
| Gemma | Phone | about 70 s / 107 s | 93 s / 206 s | 2.2 GB |
| Qwen | Phone | 22 to 24 s / 56 s | 54 s / 80 s | 1.9 GB |
| Granite | PC graphics card | 4 s / 6 s | 8 s / 16 s | not measured |

The OCR adds about 9 s. Granite's times say nothing about a phone. It also ran on another engine (Ollama 0.40.25), so its scores compare the packaged models, not only the models. In the new formats Gemma's middle time was 3 to 5 minutes a receipt, and one JSON answer was cut off by the app's 4-minute limit.

### What is done, and what isn't

| State | What |
|---|---|
| Built, as a prototype with 18 tests | The document, the formats, the checks, the scorer, a PC runner |
| Shown on development receipts | The scores above |
| Proposed | Code finds the evidence; Gemma for items; a warning when a model's total differs from the rules' |
| Not tested | New photos, the short question with the hybrid layout, Granite on a phone, Jais, both readings with the short question, weaker OCR lines, item names |

## Who does what

| Step | The question it answers | Must not |
|---|---|---|
| OCR (PP-OCRv5, two readers) | What is written, and where? | Decide what an amount means |
| Document and format | How do we keep the text and its layout? | Correct, translate or drop a reading |
| Text model | What does it mean, and what belongs together? | Do sums, guess, or save anything |
| Checks in code | Is it on the receipt, and does it add up? | Replace a value |
| User | Is this what I want to record? | |

Each step can be swapped alone. The model only ever sees a job file (a question and a text), so trying another one means naming another file.

## The document

One record per receipt, the same for every model: `id`, `image_size`, `language_hints` and `lines`. Each line has:

- **`id`**: a short name without digits (`ba`, `be`, ...), so it can't be taken for money. Names that are also currencies, such as `le` and `rm`, are never used.
- **`box`**, and the **`row`** it stands on.
- **`observations`**: what each reader saw, with `raw_text` and `confidence`. `reading_order_text` (Arabic turned the right way round) and `normalized_text` (Western digits) are added beside it. The raw text is never changed.
- **`agree`**: yes, no, or only one reader saw the line.

With the extras switched off, it gives back all 49 texts of the earlier Qwen run, letter for letter. So old and new results can be compared.

**On our 37 receipts:** 1,879 lines. The readers agree on 1,049 and differ on 417, and 413 were seen by only one of them. The right total is somewhere in the text on 34 of the 35 receipts that show one. No text model can do better than that.

Not kept, because the OCR test app doesn't save it: the photo's size, lines it was less than 50% sure of, and any second guesses within one reader. Testing weaker lines needs a rebuilt OCR app, so it is a separate experiment.

## Three formats

| Format | What the model sees | Typical length |
|---|---|---|
| Plain | The receipt drawn with spaces. Each row starts with its name. A row the readers disagree on is followed by `or:` and the other reading | 1,230 characters |
| JSON | The text by line name, and apart from it each line's place in percent | 2,126 |
| Hybrid | Plain, then lists of which lines share a row or a column | 1,909 |

The Qwen run's format, one reading and no names, was 831. Position numbers appear only in JSON, in their own part.

## What the model answers

```json
{"fields": {"total": {"value": "204.75", "lines": ["ka"], "status": "supported"}}, "other_totals": []}
```

The fields are merchant, date, currency, subtotal, discount, tax, service, delivery, total, paid, change and payment method. Items are a second question: name, quantity, unit price, line total and lines.

Three choices differ from the first outline:

- **The model copies, and code converts.** It doesn't return a normalised value. It could get that wrong, and it costs time.
- **A missing field is left out.** Our code marks it `not_found`, and marks a value that isn't on the receipt `unsupported`. The model itself can only say `supported`, `ambiguous` or `unreadable`.
- **No shared Dart interface yet.** The job file already separates the model from the rest. The interface belongs in the app, if a model ever earns a place there.

## The checks

They flag and never correct: usable JSON; line names that exist; a value that is on the receipt, and on the lines it names; a real amount, date and known currency; a day and month that could be swapped; subtotal, discount, tax, service and delivery against the total; paid minus change against the total. A missing currency stays missing. It never becomes EGP.

A value that passes is **printed on the receipt**. That doesn't make it the right one.

## Models

All three candidates are Apache-2.0 and need no sign-up.

| Model | File | Engine | State |
|---|---|---|---|
| Qwen3.5-0.8B | 1.30 GB | LiteRT-LM, in the test app | Reference, frozen with checksums |
| Gemma 4 E2B | 2.48 GB | LiteRT-LM, in the test app | Tested on the phone |
| Granite 4.0-H-3B-AR | 2.06 GB (Q4_K_M) | llama.cpp | Tested on the PC only. Lists Egyptian Arabic |
| Jais 3 3.7B | 3.16 GB (Q4_K_M) | llama.cpp, with a new model type (`k2-horizon`) that our add-on may not know yet | Not tried: Granite, also made for Arabic, only tied with Gemma |

The test app's library has a llama.cpp add-on, so putting Granite or Jais on a phone would not need a new library, only that add-on.

**Gemma 4 runs on the processor only.** On phone graphics chips like this one's it is known to copy numbers wrongly from long texts (LiteRT-LM issue 3012, quoted in the library's own notes). For receipts that rules it out.

`receipt-extractor-lfm2.5-350m` and `receipt-extractor-qwen3-0.6b` were tested before. See 0003.

## OCR engines, tracked apart

Every text-model run here uses the same frozen PP-OCRv5 text.

| Engine | State |
|---|---|
| PP-OCRv5 mobile, Arabic and Latin | Baseline |
| `medyas/arabic_PP-OCRv6_small_rec` | Tested, worse on our nine photos (0003) |
| Official PP-OCRv6 | No Arabic reader in the version we looked at |
| Tesseract Arabic | Not tested |
| Nuqta-Arabic-OCR-0.8B | Apache-2.0, 1.78 GB at full size, built on Qwen3.5-0.8B. Not tested |
| PaddleOCR-VL 1.8 | Apache-2.0, 1.92 GB. Reads a whole page, so it is not a text model. Not tested |
| GLM-OCR | MIT, 2.65 GB. Arabic is not among its listed languages. Not tested |
| Falcon-OCR | Apache-2.0, 1.08 GB. No Arabic version found in this download. Watch |

## The fair test still to come

All 37 receipts have been looked at, so every score here is a development score. The plan for a fair test on new photos is in [0007, section 12](0007-receipt-reading-final-report.md#12-the-fair-test-still-to-come). The 35 typed notes stay sealed.
