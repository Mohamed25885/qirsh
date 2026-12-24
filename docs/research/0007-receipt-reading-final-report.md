# 0007 Reading receipts on the phone: final report (2026-12-23)

This report brings together everything we measured for reading receipts in Qirsh v2: photo models, OCR engines, rules, and text models that read the OCR's output. It stands on its own. The details behind it are in [0002](0002-on-device-receipt-reading.md), [0003](0003-ocr-engines-and-small-models-second-look.md) and [0006](0006-ocr-then-a-text-model.md).

It is evidence and advice, not a decision. Qirsh itself, ADR 0031 and ADR 0052 are unchanged. No shop, date or amount from a real receipt appears here, because this repository is public.

**Contents**

1. [The answer](#1-the-answer)
2. [How we got here](#2-how-we-got-here)
3. [The receipts, and how fair the scores are](#3-the-receipts-and-how-fair-the-scores-are)
4. [How the pieces fit together](#4-how-the-pieces-fit-together)
5. [Reading the text: OCR](#5-reading-the-text-ocr)
6. [The document, formats, question and checks](#6-the-document-formats-question-and-checks)
7. [The text models](#7-the-text-models)
8. [Results](#8-results)
9. [Typed notes and Bank Messages](#9-typed-notes-and-bank-messages)
10. [What we learned](#10-what-we-learned)
11. [The options, compared](#11-the-options-compared)
12. [The fair test still to come](#12-the-fair-test-still-to-come)
13. [What is done, and what isn't](#13-what-is-done-and-what-isnt)
14. [Appendix: running it again](#14-appendix-running-it-again)

## 1. The answer

**Build v2's receipts with PP-OCRv5 and rules. Don't add a model yet.** This matches ADR 0052.

**For Bank Messages, let rules read first and ask the user when they are unsure.** If a model is added later, use Gemma, only on the unclear messages, and only to suggest an answer. See sections 9.4 and 9.5.

| Question | Answer | How sure |
|---|---|---|
| Can the phone read a receipt offline? | Yes. OCR and rules take about 9 seconds and a download of about 21 MB | Measured on the phone |
| Is the right total in the OCR's text? | On 34 of the 35 receipts that show one | Measured |
| Is a text model better than rules at the main fields? | Not clearly. On the nine newer receipts the best models got 7 totals and the rules got 6. The rules did better on dates and currencies | One receipt is the whole gap |
| Is a model useful for anything? | Perhaps for two jobs: reading the items, and warning about a doubtful total | Promising, but on receipts we had already looked at |
| Which model? | Gemma 4 E2B for items. For the warning, the smaller Qwen3.5-0.8B did about as well in a third of the time | Needs new photos |
| Is a bigger Arabic model worth trying? | Not now. Granite, made for Arabic, only tied with Gemma on totals, so Jais was not downloaded | For receipts, Granite was tested on a PC only |

**The question has changed.** It is no longer whether a model can replace the rules. It is which small jobs a model does better than what we have, at a cost worth paying.

| | Where it stands |
|---|---|
| OCR and rules | What v2 is built on |
| Gemma 4 E2B | The leading **experimental item extractor**. Not the best at understanding receipts in general |
| Qwen3.5-0.8B | A serious choice for one narrow job: the warning about a doubtful total |
| Any model in Qirsh | The direction is supported. Using one is not justified yet |

**What decides it:** 15 to 20 new photos that nobody has looked at, run once. See section 12.

## 2. How we got here

| Step | What we tried | What it showed |
|---|---|---|
| 1 | Qwen3.5-0.8B reads the photo by itself | 14 to 23 totals of 28, depending on the setup, in 37 to 56 s. Reading the text was its weak part |
| 2 | PP-OCRv5 reads the text, rules pick the fields | 17 of 26 totals at first, on the phone |
| 3 | We fixed sideways photos, Arabic word order and the total rules | 24 of 26, but on the receipts the rules were improved on |
| 4 | Nine new photos, everything frozen | 6 of 9. The 24 of 26 had been too kind |
| 5 | A community PP-OCRv6 reader for Arabic | Worse than PP-OCRv5, so v5 stays |
| 6 | Qwen reads the OCR's text | 6 of 9, the same as the rules |
| 7 | Gemma and Granite read the same text | 7 of 9 each. Gemma is much better at items |
| 8 | Longer questions, both OCR readings, three layouts | No format beat the short question. One tied with it |

Step 1 counts a receipt with no visible total as right when the model leaves it empty. That is why it is out of 28 and the next steps are out of 26.

## 3. The receipts, and how fair the scores are

There are 37 real receipts: Egyptian, Turkish, Vietnamese, Malaysian, French, Swiss and others. They come in three sets, which are never added into one accuracy score.

| Set | Receipts | What it can tell us |
|---|---|---|
| Practice | 6 | Little. The questions for the models were written on these |
| **Newer** | 9 | **The most.** The answer key was locked before the first run. They have been looked at since |
| Old | 22 | Something about models. Nothing fair about the rules, which were tuned on them |

Limits that apply to every score below:

- **All 37 have now been looked at.** Every number is a development score, not proof.
- **Nine is few.** One receipt is 11 points.
- **Claude wrote the answer keys** by reading the photos, and the user has not checked them.
- **The keys leave things out:** subtotal, tax, service, discount and item names. Those can't be scored yet.
- **One phone:** Android 11, 8 GB of memory, about six years old. No iPhone.

## 4. How the pieces fit together

```
photo -> OCR (two readers) -> document -> layout -> rules or text model -> checks in code -> the user confirms
```

| Step | The question it answers | It must not |
|---|---|---|
| OCR | What is written, and where? | Decide what an amount means |
| Document and layout | How do we keep the text and its place? | Correct, translate or drop a reading |
| Rules or text model | What does it mean, and what belongs together? | Do sums, guess, or save anything |
| Checks in code | Is it on the receipt, and does it add up? | Replace a value |
| User | Is this what I want to record? | |

Each step can be swapped without touching the others. That made it possible to change one thing at a time: first the model, then the layout.

**Privacy:** every step runs on the phone. For these tests some steps also ran on the user's own PC. No receipt or receipt text was sent to an online model.

## 5. Reading the text: OCR

### Why PP-OCRv5

Google ML Kit doesn't list Arabic. Apple doesn't confirm Arabic for Vision. PP-OCRv5 has small separate readers for Arabic and Latin, is Apache-2.0, and runs on both platforms through ONNX Runtime.

| Part | Size | Time on the phone |
|---|---|---|
| Finds the lines | 4.7 MB | about 1.6 s |
| Latin reader | 8.0 MB | 5.3 s, with finding the lines |
| Arabic reader | 8.0 MB | 5.6 s, with finding the lines |
| Both, finding the lines once | about 21 MB | about 9 s, added up from separate runs |

### What the two readers give us

Over the 37 receipts they found 1,879 lines. They agree on 1,049 and differ on 417, and 413 were seen by only one of them. So each reader catches things the other misses.

### What we fixed

- **Sideways photos** are turned upright by trying both ways and keeping the one that reads better. Upside-down photos aren't covered.
- **Arabic word order.** The reader gives Arabic in the order it is seen, so words came out backwards and never matched. They are now put in reading order, with numbers and Latin words left alone.
- **Rules for the total**, such as ignoring a table heading that contains the word for "total".

### What is still weak

- **Eastern Arabic digits (٠ to ٩)** are misread and lose their decimal point. This caused the one total that no later step can recover.
- **Bent paper** can put a label one row away from its amount.
- **Shop names** are often logos.

### Engines looked at

| Engine | State |
|---|---|
| **PP-OCRv5 mobile, Arabic and Latin** | In use, frozen |
| `medyas/arabic_PP-OCRv6_small_rec` | Tested. 8.6% wrong letters against 2.8% for v5 on 63 Arabic phrases, and fewer totals, dates and shops |
| Official PP-OCRv6 | No Arabic reader in the version we looked at |
| Google ML Kit | No Arabic |
| Apple Vision | Arabic not confirmed. Needs a real iPhone |
| Tesseract | Has Arabic, 1.4 MB. Not tested. Its guide wants clean scans |
| Nuqta-Arabic-OCR-0.8B | Apache-2.0. Not tested. Wants much larger photos, so probably slow |
| PaddleOCR-VL 1.8, GLM-OCR | Not tested. Both are over 1.9 GB. Arabic is not among GLM-OCR's listed languages |
| Falcon-OCR | Not tested. No Arabic version found in the download |

## 6. The document, formats, question and checks

### The document

One record per receipt, the same for every model: `id`, `image_size`, `language_hints` and `lines`. Each line has:

| Field | What it holds |
|---|---|
| `id` | A short name without digits (`ba`, `be`), so it can't be taken for money |
| `box`, `row` | Where it stands, and on which row |
| `observations` | What each reader saw: `raw_text` and `confidence`, never changed. `reading_order_text` and `normalized_text` are added beside it |
| `agree` | Yes, no, or only one reader saw it |

With the extras switched off, the code gives back all 49 texts of the first Qwen run, letter for letter. So old and new results can be compared.

### The layouts

| Layout | What the model sees | Typical length |
|---|---|---|
| Short (the first run's) | The receipt drawn with spaces, one reading per line, no line names | 831 characters |
| Plain | The same with line names, and the second reading where the readers differ | 1,230 |
| JSON | Text by line name, and each line's place in percent, kept apart | 2,126 |
| Hybrid | Plain, then lists of which lines share a row or a column | 1,909 |

### The questions

- **Short:** total and its label, date, currency and shop, as five flat values. A second question asks for the items.
- **Long:** twelve fields, each with its value, the lines it came from and a status, plus any other totals.

```json
{"fields": {"total": {"value": "204.75", "lines": ["ka"], "status": "supported"}}, "other_totals": []}
```

The number here is made up. In both, the model copies and our code converts, and a missing field is left out. A missing currency never becomes EGP.

### The checks

They flag and never correct:

- usable JSON, and line names that exist;
- a value that is on the receipt, and on the lines it names;
- a real amount, a real date, a known currency, and a day and month that could be swapped;
- whether subtotal, discount, tax, service and delivery make the total, and whether paid minus change does.

## 7. The text models

| Model | File | Ran on | Licence |
|---|---|---|---|
| Qwen3.5-0.8B | 1.30 GB | Phone, processor | Apache-2.0 |
| Gemma 4 E2B | 2.48 GB | Phone, processor | Apache-2.0 |
| Granite 4.0-H-3B-AR, Q4_K_M | 2.06 GB | PC, graphics card | Apache-2.0 |
| Jais 3 3.7B, Q4_K_M | 3.16 GB | Not run | Apache-2.0 |

- **Same settings for all:** always the likeliest word, 4,096 tokens in all, no system prompt.
- **Gemma runs on the processor only.** On phone graphics chips like this one's it is known to copy numbers wrongly from long texts (LiteRT-LM issue 3012, quoted in the library's own notes).
- **Granite ran on another engine**, Ollama, in another compressed form. So its scores compare the packaged models, not only the models.
- **Two ready-made receipt models** were tried earlier. `receipt-extractor-lfm2.5-350m` got 11 of 26 totals. `receipt-extractor-qwen3-0.6b` could not run with our library.

## 8. Results

### 8.1 The main fields, short question

The models' own answers, before any check.

| | Gemma | Granite | Qwen | Rules |
|---|---|---|---|---|
| Total, practice 6 | 5/6 | 4/6 | 5/6 | 4/6 |
| **Total, newer 9** | **7/9** | **7/9** | **6/9** | **6/9** |
| Total, old 22 (20 show one) | 18/20 | 18/20 | 17/20 | 20/20 |
| Date, newer 9 (7 show one) | 4/7 | 4/7 | 4/7 | 5/7 |
| Date, old 22 (21 show one) | 17/21 | 16/21 | 14/21 | 20/21 |
| Currency, newer 9 | 1/7 | 3/7 | 2/7 | 5/7 |
| Currency, old 22 | 4/22 | 13/22 | 7/22 | 21/22 |
| Shop, newer 9 | 3/6 | 2/6 | 2/6 | not tried |
| Shop, old 22 | 6/16 | 5/16 | 3/16 | not tried |

- **Totals are close.** One or two receipts separate everything on the newer nine.
- **Currency needs our own code.** Gemma mostly copies a wrong word or leaves it empty. Granite often guesses: 13 of its 22 answers on the old set aren't in the text. Some of its right answers are guesses of EGP, the default we ruled out.
- **Two old receipts show no total.** The rules, Qwen and Granite filled in a number on both. Gemma did on one.

### 8.2 Items, short question

Prices of the items on the six newer receipts that have a list in the key.

| Receipt | Prices in the key | Gemma | Granite | Qwen |
|---|---|---|---|---|
| n01 | 18 | 18 | 14, 1 extra | 18, 4 extra |
| n04 | 5 | 4 | 2, 1 extra | 3, 3 extra |
| n05 | 9 | 9 | 8, 1 extra | 8, 5 extra |
| n06 | 9 | 9 | 9, 2 extra | 9, 7 extra |
| n08 | 9 | 9 | 9 | 9 |
| n09 | 20 | 17 | 16, 3 extra | 14, 2 extra |
| **All** | **70** | **66, 0 extra** | **58, 8 extra** | **61, 21 extra** |
| **Lists with every price right and nothing extra** | 6 | **4** | 1 | 1 |

This is the clearest win for any model, and it matters for the Bill Split. Rules managed 110 of 183 prices on the old receipts and got no list fully right. That is a different set, so it isn't a direct comparison. Item names were not scored.

**Asking for quantity and unit price too wasn't worth it.** Gemma got the same 66 prices, with 1 extra, but the middle time rose from 93 s to 136 s, and the slowest from 206 s to 291 s. Most quantities were right, but it swapped a unit price with a line price, put some names on the wrong line, and filled in unit prices that weren't printed. Keep the simple question.

### 8.3 A model as a warning light

Let the rules fill in the total. If a model reads a different one, ask the user to look.

| | Gemma | Granite | Qwen |
|---|---|---|---|
| Rules wrong (7 receipts): the model differed | **7** | 6 | **7** |
| Rules right (30 receipts): the model differed anyway | 3 | 3 | 4 |
| Both gave the same total | 27 | 28 | 26 |
| Of those, right | 27 | 27 | 26 |
| Time | about 70 s | PC only | 22 to 24 s |

- **Gemma and Qwen are nearly equal here,** and Qwen is about three times faster and half the size. Earlier we recommended Gemma for this job. That was before the models were compared side by side.
- **The 7 are all the failures there are:** five wrong totals, and two receipts with no total where the rules filled one in.
- **A difference means "please look", never "use the model's".** When they differed, the model was sometimes the wrong one.
- **Agreement isn't proof.** Granite and the rules once agreed on a total for a receipt that shows none.
- This table adds the three sets together because it counts disagreements, not accuracy. Most of the 30 are old receipts that the rules were tuned on.

### 8.4 Every receipt

R is right, W is wrong, a dash is left empty. A star means it differs from the rules.

| Receipt | Rules | Gemma | Granite | Qwen | |
|---|---|---|---|---|---|
| r09, practice | W | R* | R* | R* | |
| r20, practice | R | W* | W* | W* | The decimal point was lost |
| r23, practice | W | R* | W* | R* | |
| n03, newer | W | W* | W* | W* | The OCR never read the right total |
| n04, newer | W | R* | R* | W* | |
| n07, newer | W | W* | W* | W* | The total is in the text, and all picked another number |
| r13, old | R | W* | W* | W* | |
| r16, old | R | R | R | W* | |
| r17, old | R | R | R | W* | |
| r18, old, no total | W | -* | W | W* | Empty is the right answer |
| r19, old, no total | W | W* | W* | W* | Empty is the right answer |
| r22, old | R | W* | R | R | |
| r27, old | R | R | W* | R | |
| The other 24 | R | R | R | R | |

### 8.5 Longer questions and other layouts

Right totals before checks. "Right lines" is how often a value named the lines it really stands on.

| Model | Question and layout | Newer 9 | Practice 6 | Usable JSON, newer 9 | Right lines, newer 9 | Middle time |
|---|---|---|---|---|---|---|
| Gemma | **Short** | **7/9** | 5/6 | 9/9 | not asked | about 70 s |
| Gemma | Long, plain | 5/9 | not run | 7/9 | 7 of 44 | 183 s |
| Gemma | Long, JSON | 4/9 | not run | 5/9 | 27 of 27 | 294 s |
| Gemma | Long, hybrid | **7/9** | not run | 9/9 | 0 of 54 | 195 s |
| Granite | **Short** | **7/9** | 4/6 | 9/9 | not asked | 4 s, PC |
| Granite | Long, plain, one reading | 6/9 | 3/6 | 8/9 | 0 of 35 | 8 s, PC |
| Granite | Long, plain | 4/9 | 3/6 | 5/9 | 1 of 28 | 9 s, PC |
| Granite | Long, JSON | 4/9 | 3/6 | 7/9 | 27 of 49 | 11 s, PC |
| Granite | Long, hybrid | 3/9 | 3/6 | 4/9 | 6 of 12 | 12 s, PC |
| Qwen | **Short** | **6/9** | 5/6 | 9/9 | not asked | 22 s |
| Qwen | Long, plain | 4/9 | 3/6 | 6/9 | 1 of 61 | 90 s |

- **The short question is still the best choice.** Gemma's hybrid run tied with it on totals and got one more date, but took nearly three times as long.
- **The hybrid layout helped Gemma and hurt Granite.** So no layout is best for every model.
- **The usual failure is a broken or empty answer, not a misread total.** Models wrote until they hit the length limit, skipped the line names, or put the total in the wrong slot.
- **The second reading didn't help.** With Granite, the only model where it was tested by itself, right totals on the newer nine fell from 6 to 4.
- Qwen's JSON and hybrid runs were stopped, because it already failed the answer format. One of Gemma's JSON answers was cut off by the app's 4-minute limit.

### 8.6 What the check catches

The check used with the short question asks whether the model's total is among the amounts the OCR read.

| Wrong totals, all three sets | Gemma | Granite | Qwen |
|---|---|---|---|
| Stopped | 2 | 2 | 4 |
| Let through | 4 | 6 | 5 |

It stopped no right total. **It catches made-up amounts, not wrong picks.** A wrong number that is printed on the receipt gets through, and that is the more common mistake. Comparing with the rules catches more.

### 8.7 Where a total can go wrong

| Step | Example | Who can fix it |
|---|---|---|
| OCR | Eastern Arabic digits misread | A better reader, or a new photo. No text model can |
| Wrong pick | A line item or subtotal taken as the total | Better rules or model, or the user after a warning |
| Lost decimal point | "87 50€", with small raised cents, becomes 8750€ | Rules can repair it. The check misses it when the OCR printed the wrong form too |
| Invented | A total on a receipt that shows none | Checks, and allowing an empty answer |

### 8.8 Time and memory

| | Main fields, middle / slowest | Items, middle / slowest | Peak memory |
|---|---|---|---|
| OCR, both readers | about 9 s | the same run | 1.07 GB, with wasteful test code |
| Rules | no noticeable time | | |
| Qwen, phone | 22 to 24 s / 56 s | 54 s / 80 s | 1.9 GB |
| Gemma, phone | about 70 s / 107 s | 93 s / 206 s | 2.2 GB |
| Granite, PC | 4 s / 6 s | 8 s / 16 s | not measured |

Model times come on top of the OCR. A receipt with Gemma for both questions would take roughly three minutes. ADR 0031's queue means the user wouldn't have to wait for it, but the battery cost was not measured.

### 8.9 For comparison: a model that reads the photo

| Qwen3.5-0.8B on 28 receipts | Totals | Dates | Time |
|---|---|---|---|
| Whole photo, forced JSON | 14 of 28 | 12 of 27 | 37 s |
| Whole photo, free answer | 20 of 28 | 19 of 27 | 41 s |
| Photo in 1 to 3 pieces, cropped by hand | 23 of 28 | 25 of 27 | 56 s |

It is slower than OCR and rules, and its best result needed photos cropped by hand. Forcing a JSON shape made it worse.

On 80 public receipts kept for checking, OCR and rules got 71 totals. That is about 89%, though some of those labels are wrong.

## 9. Typed notes and Bank Messages

ADR 0052 says rules for both, with no model. For short typed notes the tests agree. For Bank Messages, newer tests suggest that a model with a few rules is worth another look.

### 9.1 Typed notes

| Test | Rules | Qwen3.5-0.8B |
|---|---|---|
| 25 lines from the user, used once: fully right | **20** | 13 |
| The same: right amount | 23 of 24 | 23 of 24 |
| Time | instant | 11.8 s each |

- **Qwen got none of the rules' five misses fully right,** so adding it would not have helped on those lines.
- The 35 sealed typed notes were not opened.

### 9.2 Bank Messages

**All messages here are invented. None is a real message.** Gemma ran on the phone and Granite on a PC.

44 fuller texts, 33 notes and 11 bank messages. The rules are the first version:

| | Type | Amount | Currency | Middle time |
|---|---|---|---|---|
| Rules, first version | 16 of 44 | 31 of 37 | 28 of 37 | instant |
| Qwen | 18 of 44 | 36 of 37 | 20 of 37 | |
| Granite | 37 of 44 | 37 of 37 | 36 of 37 | 2 s, PC |
| Gemma | 37 of 44 | 37 of 37 | 36 of 37 | 38 s |

- **Declined payments differ.** Granite recorded 3 as spending. Gemma answered "declined payment" for 4. That isn't an allowed type, so it counts as wrong here, but code can treat it as nothing spent.

45 messages in one bank's formats:

| | Type | Amount | Currency | Codes and other non-spending left alone | Middle time |
|---|---|---|---|---|---|
| Granite, short question | 22 of 44 | 38 of 38 | 38 of 38 | 7 of 7 | 2.5 s, PC |
| Gemma, short question | 34 of 44 | 38 of 38 | 31 of 38 | 5 of 7 | 49 s |
| The same answers, corrected by four small rules, both models | 44 of 44 | 38 of 38 | 38 of 38 | 7 of 7 | the same |

- **The four rules:** a message with a purchase code is not spending; a transfer added to the account is income; a card charge at a shop is spending; and the currency is the code printed next to the amount.
- **The last row is not a fair score.** The rules were written after seeing these mistakes, on these messages. It shows that the mistakes are of a kind that rules can fix, not how well this works on another bank.
- **The amount was always right** with the short question. The long question got 42 of 45 amounts from both, but only 14 types from Gemma and 17 from Granite.
- **Gemma's worst mistakes:** 7 foreign amounts marked as EGP, and 2 purchase codes recorded as spending.
- One card payment has no matching type in the short question, so its type wasn't scored.

### 9.3 Bank Messages from several banks

This is the fairer test. We locked the rules first and only then looked up how other banks word their messages. Then we wrote 60 messages and the key, locked those too, and ran each model once.

- **Where the wording comes from:** the tests of open-source SMS apps, for CIB, Banque Misr, Mashreq, HSBC, QNB, wallets and a Saudi bank. Not every app says its formats were real. Every shop, name and amount is invented.
- **17 of the 60 are messages where no money moved:** codes, declined payments, adverts, balances and statements.
- The rules here are wider than the four above. They also cover declined payments, amounts that aren't in the message, and amounts that are really a balance.

| | Fully right | Type | Amount | Currency | No money moved, left alone | Sent to the user to check | Wrong with no warning | Middle time |
|---|---|---|---|---|---|---|---|---|
| Rules alone | 40 of 60 | 41 of 60 | 42 of 43 | 43 of 43 | 11 of 17 | 15 | 5 | instant |
| Granite alone | 46 of 60 | 47 of 60 | 42 of 43 | 43 of 43 | 9 of 17 | 0 | 14 | 2.3 s, PC |
| Granite + rules | 50 of 60 | 51 of 60 | 42 of 43 | 43 of 43 | 13 of 17 | 3 | 8 | the same |
| Gemma alone | 47 of 60 | 47 of 60 | 43 of 43 | 43 of 43 | 8 of 17 | 0 | 13 | 49 s, phone |
| **Gemma + rules** | **54 of 60** | **54 of 60** | **43 of 43** | **43 of 43** | **14 of 17** | 2 | 5 | the same |

**Asking the user when two readings differ.** We added this check after seeing the scores, so it needs a new test.

| Compared | No warning | Of those, wrong | Sent to the user to check |
|---|---|---|---|
| Rules alone, and Granite + rules | 40 | 2 | 20 |
| Rules alone, and Gemma + rules | 43 | 3 | 17 |

- **A model with rules beat either one by itself.** The model helps with types and the rules help with messages where no money moved.
- **Gemma's lead over Granite is 4 messages of 60.** That is too small to be sure of.
- **The mistakes that get through are mostly about direction:** a transfer into the user's account read as one going out. A transfer request that hadn't happened yet was also read as income.
- **The rules were not changed after this test.** Fixing them for these messages would need new messages to test again.
- One person's assistant wrote the rules, the messages and the key, and the user hasn't checked the key. Four messages accept two types, such as a cheque counting as either spending or a transfer.

### 9.4 Granite and Gemma on the phone, and asking the model less often

This section answers two questions. Is Granite a better practical choice than Gemma on this phone? **No.** Can we avoid running a model on every message? **Yes.**

Four groups of results are kept apart here: the PC, Gemma on the phone, Granite on the phone, and the new messages. Scores from the 60 messages and the 82 new ones must not be added together.

#### Does Granite run on this phone?

Yes. The phone has Android 11, a Snapdragon 710 and 8 GB of memory.

- **How it ran:** the ready-made Android build of llama.cpp (`b13656`), started over USB as a separate program. Nothing was added to Qirsh or to the Gemma test app. Processor only, 8 threads (the fastest setting we tried), 4,096 tokens of context.
- **It read all 147 messages** (5 trial, 60 and 82) with no crash and no timeout. One answer was broken: Granite added a second, made-up message after its first answer. The scorer counted that answer as wrong.
- **The phone gave the same text as the PC** on 54 of the 60 messages and 65 of the 82 new ones. The scores barely moved.
- **Not tried:** Granite inside a Flutter app, on the graphics chip, or on an iPhone. Using it in Qirsh would mean shipping a second engine beside the one ADR 0032 chose.

#### What each model costs on the phone

| | Gemma, 60 | Granite, 60 | Gemma, 82 new | Granite, 82 new |
|---|---|---|---|---|
| Middle time | 48.7 s | 53.5 s | 45.7 s | 50.0 s |
| 95% were faster than about | 54 s | 65 s | 51 s | 57 s |
| Slowest | 58 s | 68 s | 53 s | 64 s |
| First message after loading | 53 s | 54 s | 45 s | 50 s |
| Loading the model | 2.4 s | 6.4 s | 2.6 s | 11.3 s |
| Peak memory | 1.4 GB | 2.2 GB | 1.4 GB | 2.1 GB |
| Processor cores kept busy | not measured | 7.6 of 8 | 3.8 of 8 | 7.6 of 8 |
| Battery lost while plugged into USB | not measured | 686 mAh in 54 min | 242 mAh in 59 min | 888 mAh in 69 min |
| Hottest | not measured | 38 °C | 37 °C | 40 °C |
| Broken answers | 0 | 0 | 0 | 1 |

- **Download:** 2.48 GB for Gemma, 2.06 GB for Granite. For comparison, Granite takes about 2 seconds a message on the PC.
- **Battery:** the phone was charging slowly from USB, so the real use is higher than the table says. Per message, the loss we saw was about 3 mAh for Gemma and 11 mAh for Granite.
- **Part of that gap comes from the settings.** Granite used all eight cores. We did not compare the two on the same number of cores.
- **Memory:** most of Granite's is the model file itself, which Android can drop and read again.
- **Heat never slowed the phone down.** The speed limit of the big cores didn't change during either model's measured runs.
- **Gemma's memory is lower here than in section 8.8**, where receipts are much longer.

#### Reading each part right, before any rules

| | Type | Amount | Currency | No money moved, left alone |
|---|---|---|---|---|
| **60 messages** | | | | |
| Gemma, phone | 47 of 60 | 43 of 43 | 43 of 43 | 8 of 17 |
| Granite, phone | 46 of 60 | 42 of 43 | 43 of 43 | 10 of 17 |
| Granite, PC | 47 of 60 | 42 of 43 | 43 of 43 | 9 of 17 |
| **82 new messages** | | | | |
| Gemma, phone | 52 of 82 | 49 of 55 | 50 of 55 | 8 of 27 |
| Granite, phone | 53 of 82 | 53 of 55 | 52 of 55 | 15 of 27 |
| Granite, PC | 52 of 82 | 54 of 55 | 53 of 55 | 14 of 27 |

On its own, Granite is a little better than Gemma on the new messages. Neither is safe on its own: both turned many messages where no money moved into spending or income.

#### Three ways to use a model

- **Every message:** the model reads each one and rules correct it.
- **Only trust agreement:** the rules and the model both read each one, and any difference goes to the user.
- **Rules first:** the rules decide the clear messages. Only the unclear ones go to the model, and rules check its answer. This is the selective way.

We wrote the "rules first" step after seeing the 60 messages, so its perfect score there proves nothing. We then wrote 82 new messages from 24 senders, none of them used before. We locked the messages, the key, the rules and the scorer before any model read them. Nothing was changed afterwards.

**"Silent mistake"** means a wrong result with no warning: money recorded that never moved, a real transaction dropped, or a wrong direction, type, amount or currency.

**The 60 messages (used for development):**

| | Right | Asks the user | Silent mistakes | Model runs on |
|---|---|---|---|---|
| Rules alone, as in 9.3 | 40 | 15 | 5 | 0 |
| Rules first, no model | 51 | 9 | 0 | 0 |
| Gemma + rules, every message | 53 | 2 | 5 | 60 |
| Granite + rules, every message | 48 | 3 | 9 | 60 |
| Rules first, then Gemma | 57 | 3 | 0 | 9 |
| Rules first, then Granite | 57 | 3 | 0 | 9 |

These counts differ slightly from 9.3, because this scorer counts messages sent to the user separately.

**The 82 new messages (the fair test):**

| | Right | Asks the user | Silent mistakes | Model runs on |
|---|---|---|---|---|
| Rules alone, as in 9.3 | 44 | 24 | 14 | 0 |
| **Rules first, no model** | 48 | 28 | **6** | **0** |
| Gemma alone | 47 | 0 | 35 | 82 |
| Granite alone | 51 | 0 | 31 | 82 |
| Gemma + rules, every message | 48 | 18 | 16 | 82 |
| Granite + rules, every message | 50 | 13 | 19 | 82 |
| Trust agreement, Gemma | 38 | 36 | 8 | 82 |
| Trust agreement, Granite | 41 | 34 | 7 | 82 |
| **Rules first, then Gemma** | **62** | **8** | 12 | 30 |
| Rules first, then Granite | 58 | 7 | 17 | 30 |

#### The silent mistakes on the new messages

| | Money recorded that never moved | Real transaction dropped | Wrong direction | Wrong type | Wrong amount or currency |
|---|---|---|---|---|---|
| Rules first, no model | 1 | 4 | 1 | 0 | 0 |
| Rules first, then Gemma | 2 | 4 | 3 | 3 | 0 |
| Rules first, then Granite | 1 | 4 | 3 | 9 | 0 |
| Gemma + rules, every message | 5 | 3 | 5 | 3 | 0 |
| Granite + rules, every message | 4 | 3 | 4 | 8 | 0 |

- **Six mistakes come from the rules, before any model is asked.** Four are real transactions with wording the rules didn't know, dropped as "no money moved". That is the most important thing to fix.
- **The model then adds more:** six with Gemma, eleven with Granite. Most are transfers, or messages with wording the rules had no opinion about.
- **Agreement is not proof.** The rules and Gemma agreed on a wrong answer 8 times, and the rules and Granite 7 times.
- **Asking the model on every message is worse than asking it on 30.** It also costs almost three times as much.

#### Recommendation

| Option | Verdict |
|---|---|
| A. Gemma + rules on every message | No. More silent mistakes than rules first, and about 46 s for each message |
| B. Granite + rules on every message | No. Slower than Gemma, uses more memory and battery, and makes more silent mistakes |
| C. Rules first, Gemma for unclear messages | The best use of a model, but only as a suggestion |
| **D. Rules only, asking the user when unsure** | **Start here** |

1. **Start with rules first and no model.** Clear messages become Pending Entries. Unclear ones become Review Items.
2. **Never drop a message silently when it has an amount and the rules don't know why.** Make it a Review Item. This has since been built and tested on new messages: see 9.5.
3. **If the user turns on a model, use Gemma, and only for the unclear messages.** Its answer should fill in the Review Item for the user to confirm, and never create a Pending Entry by itself. On the new messages that keeps silent mistakes at 6 instead of 12, and Gemma's suggestion would have been right for 14 of the 28 messages the rules sent to the user.
4. **Don't add Granite.** It would need a second engine, and it isn't faster or safer here.

**Is the extra complexity worth it?** Rules first: yes, it costs almost nothing. The model: not yet for Bank Messages alone. A 2.48 GB download and about 46 seconds per unclear message buys a filled-in suggestion, not a safe automatic answer. If Gemma is already on the phone for receipts, using it here too is reasonable.

#### Limits of this test

- **The same assistant wrote the rules, the new messages and the key.** Nobody else has checked the key. The banks and wording were new to the rules, but this is not an independent test.
- **The messages are made up.** Hard kinds were included on purpose, so the share of messages that need the model (30 of 82) says nothing certain about a real inbox.
- **One phone, processor only, one run each.** iPhone, other phones, and running in the background were not tested. Android may stop a 2 GB job in the background.
- A model's currency counts as wrong if it copies "SR" instead of "SAR". This makes the two models look slightly worse on their own. The rules correct it.

### 9.5 The rules fix, and four models on new messages

Added on the evening of 2026-12-23. The rules fix from 9.4 is now built in the prototype and tested. Ministral and Kakugo were added, and Gemma was run on the PC, so all four models could read the same new messages. Nothing in Qirsh changed.

**The short answer:** the fix works, at the price of more questions. Gemma is still the best of the four, by a small margin. No model is safe enough to decide by itself.

#### The messages

| Set | Messages | Who wrote the answers | Seen before? |
|---|---|---|---|
| The 60 | 60 | The assistant | Yes, by the rules |
| The 82 | 82 | The assistant | Yes. The fix came from its mistakes |
| Other app, English and Arabic | 593 from 105 banks. The models read a sample of 150 | The authors of an open-source app | Not by the first fix or the models. Yes by the second fix |
| Other app, other languages | 236 from 72 banks | The same authors | **No** |
| Egyptian-style | 45, made up | The assistant | **No** |

The other app is `sarim2000/pennywiseai-tracker`. Its answers cover the direction, amount and currency only.

#### The rules fix, without a model

A message with an amount is now dropped only for a reason the rules can name, such as an advert or a balance message. Anything else becomes a Review Item. The first version still lost 22 of the 593, so a second version followed.

"Silent" means a wrong result nobody is asked about. "Lost" is the part of it where a real transaction was dropped.

| Set | Before: right / asked / silent (lost) | After: right / asked / silent (lost) |
|---|---|---|
| The 60 | 51 / 9 / 0 (0) | 51 / 9 / 0 (0) |
| The 82 | 48 / 28 / 6 (4) | 48 / 32 / 2 (0) |
| Other app, 593 | 176 / 306 / 111 (80) | 165 / 419 / 9 (0) |
| **Other app, other languages, 236** | 51 / 83 / 102 (99) | **44 / 181 / 11 (8)** |
| **Egyptian-style, 45** | 8 / 35 / 2 (1) | **7 / 36 / 2 (1)** |

The two bold rows are the fair ones.

- **It loses far less:** 8 of 236 instead of 99, in languages the rules were never written for.
- **It asks a lot:** on the 593 it asks about 7 in 10, and on the Egyptian-style messages 8 in 10. Before v2 ships, the rules need the wording of the user's own banks.
- **Two known mistakes remain** in the Egyptian-style set. A 200-pound phone top-up is dropped, because the word for credit also means balance. A login code for a payment is read as a payment. We stopped tuning there, so the set stays a fair test.

#### The four models, with the fixed rules first

| | **Gemma 4 E2B** | Granite 4.0-H 3B | Ministral 3 3B | Kakugo 3B |
|---|---|---|---|---|
| **The model decides unclear messages** (right / asked / silent) | | | | |
| Egyptian-style, 45 | 32 / 7 / **6** | 32 / 3 / 10 | 26 / 4 / 15 | 32 / 3 / 10 |
| Other app, 150 | **76** / 66 / **8** | 71 / 68 / 11 | 69 / 71 / 10 | 71 / 67 / 12 |
| The 82 | **59** / 15 / **8** | 56 / 13 / 13 | 58 / 13 / 11 | 58 / 11 / 13 |
| The 60 | 57 / 3 / 0 | 57 / 3 / 0 | 57 / 3 / 0 | 57 / 3 / 0 |
| **The model only suggests** (right suggestions) | | | | |
| Egyptian-style, 36 unclear | **26** | 25 | 20 | 25 |
| Other app, 106 unclear | **39** | 33 | 34 | 34 |

When a model only suggests, the silent mistakes stay those of the rules: 2 of 45, 4 of 150, 2 of 82 and 0 of 60. When Gemma decides, they become 6, 8, 8 and 0.

- **Gemma** makes the fewest silent mistakes on all three harder sets. Its lead in suggestions is small, and on the Egyptian-style messages it is one message.
- **Granite** is close to Gemma, but needs a second engine.
- **Ministral** often gets the direction wrong in Egyptian wording. It read a salary and a refund as money going out.
- **Kakugo**, trained on Egyptian Arabic, did no better than Granite. Alone, it turned 26 of the 82 messages into money that never moved.
- **Alone, Gemma looks weak on the other app** (69 of 150 right, against 99 for Granite and 101 for Ministral). Much of this is currency: it copies "Rs." or leaves the field empty where the key says INR. The rules correct much of it.

#### Can PC answers stand in for phone answers?

Gemma used the same model file on both. On the 60, all 60 came to the same decision and amount, and only the formatting differed. For Granite, the PC and the phone gave the same totals with rules first on the 60 and the 82. Ministral and Kakugo have never run on the phone.

**PC speed says nothing about phone speed.** The middle time per message was 1.0 s for Kakugo, 1.8 s for Ministral and 2.1 s for Granite, with help from the graphics card. Gemma took 10 to 14 s on the processor alone, on a busy PC. On the phone, Gemma took about 46 s and Granite about 50 s.

#### What this changes

1. **Rules first, asking when unsure, is still the plan.** The fix belongs in the app version of the rules, if the user approves it.
2. **If a model is added, use Gemma, and only to suggest.** On Egyptian-style messages it would fill in about 7 of 10 Review Items correctly. On foreign banks, fewer than 4 of 10.
3. **Leave Ministral, Kakugo and Granite.** None beats Gemma, and Gemma is also the best of the tested models at receipt items.

**Limits:** the sets are small, so gaps of one to three messages may be chance. The Egyptian-style messages are made up, and nobody else has checked their answers. Most of the other app's banks are far from Egypt. Each model ran once, with one prompt. Real messages from the user's own banks would settle more than another model would.

## 10. What we learned

1. **Split reading from understanding.** 21 MB of OCR read receipts better than a 1.3 GB model did.
2. **Ask a small model a small question.** Every extra field, line name and status made answers worse or slower.
3. **Let code do what code can do exactly:** convert numbers, find where a value stands, check sums and decide the currency.
4. **Don't show positions as numbers in the text.** The first layout did, and the model read coordinates as prices.
5. **A worked example can hurt.** It took Qwen from 5 to 2 right practice totals.
6. **Two different methods that disagree are worth more than one that sounds sure.** That is the best use we found for a model on totals.
7. **Scores on receipts you have tuned on mislead.** The rules went from 24 of 26 to 6 of 9 on new photos.
8. **More languages on the label isn't better Arabic on receipts.** Granite's Arabic training didn't show in these scores.

### Corrections to earlier statements

- The right total is in the OCR text on **34** of 35 receipts, not 33. Our code missed one written with a space instead of a decimal point.
- Gemma doesn't mostly leave a doubtful currency empty. On the old set it more often copied a wrong word.
- "When a model and the rules agree, it is always right" held for Gemma and Qwen, but not for Granite.
- Gemma is not the only good warning light. Qwen did about as well.
- The check did not stop the lost decimal point on the practice receipt, because one OCR reader had lost it too. It did stop one on an old receipt.

## 11. The options, compared

| | OCR and rules | + Qwen as a warning | + Gemma for items | + Gemma for both |
|---|---|---|---|---|
| Extra download | about 21 MB | 1.3 GB | 2.5 GB | 2.5 GB |
| Extra time per receipt | none | about 23 s | about 93 s | about 160 s |
| Peak memory | about 1 GB | 1.9 GB | 2.2 GB | 2.2 GB |
| Main gain | Fast and predictable | Points at doubtful totals | A nearly complete item list for the Bill Split | Both, with one model |
| Main risk | Wrong totals look normal | A big download for one warning | Slow. Based on six receipts | Slowest |
| **Advice** | **Build this** | Fair test first | Fair test first | Fair test first |

### Recommendation

1. **Build v2's receipts with PP-OCRv5 and rules**, as ADR 0052 says. Keep its place for a model.
2. **Let the user edit the item list** in the Bill Split, starting from the OCR's text.
3. **Run the fair test** with the rules, Gemma and Qwen, before any model is added.
4. **Don't download Jais.** Don't add Granite either. On the phone it is slower than Gemma, and it makes more silent mistakes with Bank Messages (section 9.4). Ministral and Kakugo did no better than Gemma either (section 9.5).
5. **Work on Eastern Arabic digits separately.** It is the one failure that no text model can fix.
6. **For Bank Messages, start with rules first and no model**, using the fixed rules (section 9.5). ADR 0052 stays as it is until the user decides.

## 12. The fair test still to come

### To settle before freezing

**The frozen item question asks only for a name and a price.** It can't measure quantity or unit price, whatever the photos show. So a fuller item question (name, quantity, unit price, line total) has to be tried first, on receipts we have already looked at. If it makes the prices worse, as longer questions did before, the short one stays and quantities are left to the user.

The main question asks for total, date, currency and shop only. The key will also hold subtotal, tax and the rest, but no model is scored on those in this test.

### The photos

15 to 20 receipts nobody has looked at, photographed the way the user normally would. One photo can count for several rows.

| At least | Kind | Why |
|---|---|---|
| 8 | A list of items. 4 of them print quantity and unit price too | Items are Gemma's job, and six receipts were too few |
| 3 | No grand total printed, such as an order slip. Real ones, not a total covered up | Does the model leave it empty? |
| 4 | Eastern Arabic digits (٠ to ٩) | The OCR's worst weakness |
| 3 | Bent or creased paper | Labels slip away from their amounts |
| 5 | Arabic and English mixed | Word order and matching labels |

These photos are picked to be hard. So results are given **for each kind**, and the overall score doesn't say how Qirsh does on an average receipt.

### The answer key

- **For each receipt:** merchant, date, currency, subtotal, discounts, taxes, service, delivery, total, paid and change.
- **For each item:** name, quantity, unit price and line total.
- Anything not printed is written down as "not there". That is different from "can't be read".

### The steps

1. **Freeze** the OCR, rules, both models, questions, checks and scorer, with checksums.
2. **Take the photos.** Nobody opens them before step 3.
3. **Write the key** from the photos, before any OCR, rule or model runs on them.
4. **The user checks every line** against the photos. Then the key is locked with a checksum.
5. **Run once:** the rules, Qwen and Gemma. Score the raw answer and the checked answer apart.

### Proposed pass marks

Not approved yet. The user approves or changes them before step 1.

| Job | A model is worth adding if |
|---|---|
| Warning | It differs on at least 4 of every 5 wrong rule totals, and on no more than 1 in 5 right ones |
| No total printed | On at least 2 in 3, the total is left empty, or the difference from the rules warns the user |
| Item prices | At least 9 in 10 line totals are right, with no more than one wrong extra per five receipts |
| Item names | At least 8 in 10 are recognisable. The user judges, without seeing which model wrote them |
| Quantity and unit price | Reported only. We have no earlier score to set a mark from |
| Time | Every receipt finishes in under 4 minutes on this phone, with no crash |

If the rules get nearly everything right, there will be too few wrong totals to judge the warning. Then the answer is "no model needed", not "passed".

## 13. What is done, and what isn't

| State | What |
|---|---|
| **Built, as a prototype** | The document, the layouts, the checks, the scorer and a PC runner, with 18 passing tests. The fixed Bank Message rules, with 50 passing tests |
| **Shown on receipts we had looked at** | Every score in section 8 |
| **Proposed, not built** | Finding the source line with code, the warning, Gemma for items, the pass marks |
| **Not tested** | New photos. iPhone. Granite on receipts on a phone. Jais. Granite inside a Flutter app. The short question with the hybrid layout. Both readings with the short question. Lines the OCR was unsure of. A full score for item names, quantities and unit prices. Ministral and Kakugo on a phone or on receipts. Real Bank Messages from the user's own phone. Shop names in Bank Messages. Battery use without a cable |

**Main risks:** the scores may drop on new photos, as they did for the rules. The keys may contain mistakes. Gemma may be too slow or too big for phones with less memory than this one.

## 14. Appendix: running it again

The code is in `private/receipt_llm/` on the user's computer, which is never committed. Receipts, keys, job files and raw answers are private too. The phone test apps were deleted on 2026-12-24.

| File | What it does |
|---|---|
| `receipt.py` | The document, the layouts, the questions and the checks |
| `test_receipt.py` | 18 tests on made-up receipts |
| `harness.py` | Writes a job for the test app, and scores the answers |
| `on_pc.py` | Runs the same job on a PC through Ollama |

```
python -m pytest -q
python harness.py job <run> <model file> <type> <single|plain|json|hybrid> <fields|items> <ids>
python on_pc.py <server> <model> <job.json> <log.jsonl>
python harness.py score <run>
```

`QIRSH_RECEIPTS` must point to the private folder. The short-question runs use the older frozen scripts kept there, with checksums.

| Model file | Source | SHA-256 |
|---|---|---|
| Qwen3.5-0.8B | `litert-community/Qwen3.5-0.8B` | `7413f51eafb82e7c...` |
| Gemma 4 E2B | `litert-community/gemma-4-E2B-it-litert-lm`, revision `c6a1202a` | `3bbd6af6e175fec302cf1a0ebbbf13a0dd15a446215e20abec980042d9f27415` |
| Granite 4.0-H-3B-AR | `mradermacher/granite-4.0-h-3b-ar-GGUF`, revision `2efdbdcd` | `54b17f6d0dcfb3e8d9b5d98af050e1aa6d1e64d4f5cd167d506230aa7ddfeeb7` |
| Ministral 3 3B, Q4_K_M | revision `eb599d40` | `9ed150d4367e68df0ac8e1540f6ddc65b42d0ee26378329d1ecbca60f93fc5f8` |
| Kakugo 3B | `ptrdvn/kakugo-3B-arz`, revision `fb5cd6f8`, compressed here to Q4_K_M | `4159db534198502e6c9705cda6e19c051eec6751df6200212698d259fc8cbf2f` |

Phone: `flutter_edge_ai` 2.9.4 with `flutter_edge_ai_litertlm` 1.25.0. Granite on the phone: llama.cpp `b13656`, `llama-b13656-bin-android-arm64.tar.gz`. PC: Ollama 0.40.25. Gemma on the PC: `litert-lm-api` 0.21.0. The Bank Message rules and their 50 tests are in `private/bank_messages/`. Web sources are listed in 0002 and 0003. Message wording in 9.3 and 9.5: `sarim2000/pennywiseai-tracker`, `ag2273/SMSCostTracker`, `zaitounish/Masareef` and `ahmedoshelmy/qirsh` on GitHub.
