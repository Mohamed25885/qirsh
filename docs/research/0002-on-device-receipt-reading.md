# 0002 On-device receipt reading and a model-based quick entry (researched 2026-12-19)

The question: in v2, can Qirsh read a receipt photo **on the phone only** (no cloud OCR, no cloud model), with a model the user downloads once after install? A later scope change asks the same model to **replace the rule-based quick-entry parser** (ADR 0021) too, turning `150k pho cash` or `٨٥ قهوة كاش` into a draft Expense.

All facts come from primary sources fetched on 2026-12-19: official docs, model cards from the model's own organisation on Hugging Face, project READMEs, the Hugging Face and pub.dev APIs (for file sizes, licence tags and package data), and licence files. Where a fact comes from a third party it says so. Anything not settled is under "Unverified / open". This note gives options and trade-offs. It makes no product decision.

## TL;DR

1. **No classic OCR engine on both platforms covers all our scripts.** Google ML Kit Text Recognition v2 reads Latin (incl. Vietnamese and Indonesian), Chinese, Devanagari, Japanese and Korean. It does **not** list Arabic or Thai. Apple's Vision reads 26 languages on-device, but Apple publishes no list. Apple's consumer Live Text list has Thai and Vietnamese and **no Arabic**. PaddleOCR PP-OCRv5 has separate small recognisers for Arabic (7.9 MB), Thai (7.8 MB) and Latin incl. Vietnamese and Indonesian (8.0 MB). Tesseract has all of them at 0.5 to 4.1 MB per language. Implication: an OCR path that must read Arabic receipts needs PaddleOCR or Tesseract on both platforms. ML Kit and Apple Vision alone won't do it.
2. **Small vision-language models (VLMs) that read a photo and return JSON now fit on a phone, at 0.25 to 4 GB.** The strongest documented candidates, in rough size order, are: LiquidAI LFM2.5-VL-450M (about 0.33 GB at Q4 plus a Q8 projector), Qwen3.5-0.8B (about 0.65 GB at Q4 plus projector, or 1.3 GB as a LiteRT-LM vision file), LFM3-VL-2B (about 1.3 GB), and Gemma 4 E2B (2.4 to 2.6 GB as LiteRT-LM). Implication: the "download once after install" idea is realistic, but every one is a 0.3 to 2.6 GB download. None publishes receipt-specific results.
3. **Arabic support is the deciding filter.** Of the small VLMs, only the LiquidAI models name Arabic on their model card (LFM3-VL-2B names Arabic, Vietnamese, Thai and Indonesian; LFM2.5-VL-450M names Arabic but not Vietnamese, Thai or Indonesian). PaddleOCR-VL names Arabic and Thai. Gemma 4 ("35+ languages out of the box"), Qwen3.5 ("201 languages") and Qwen3-VL ("OCR in 32 languages") name none. Implication: the languages that matter must be tested with our own receipts before we pick any model.
4. **Licences:** Gemma 4, Qwen3.5, Qwen3-VL, MiniCPM-V 4.7, PaddleOCR(-VL), SmolVLM, Granite-Docling and Moondream 2 are Apache-2.0. Florence-2, Phi-4-multimodal, DeepSeek-OCR and dots.ocr are MIT. **Gemma 3n and PaliGemma 2 use the Gemma Terms** (gated). **LiquidAI's LFM Open License v1.0 allows commercial use only below US$10M annual revenue.** Implication: the Arabic-capable LiquidAI models carry a revenue ceiling. Gemma 4 does not.
5. **The platform built-in models are not enough on their own.** Gemini Nano through ML Kit's Prompt API takes images, runs on-device, and is "built on the architecture foundation of" Gemma 4 (Google's blog). But it only runs on listed devices (Pixel 9 and up, Galaxy S25 and up, some others), only in the foreground, under a per-app quota, and Google lists no languages for it. Apple Foundation Models has true constrained output ("guided generation"), and its on-device model "is also gaining Vision capabilities" (WWDC26). But it needs Apple Intelligence, whose languages include Vietnamese and **not Arabic, Thai or Indonesian**. Implication: either can be an optional fast path. Neither covers Arabic users or older phones.
6. **Download after install is well supported.** Google Play's **AI packs** allow 1.5 GB per pack and 4 GB in total, with install-time, fast-follow or on-demand delivery and RAM or chip targeting. But the download library is an alpha (`ai-delivery:0.1.1-alpha01`) and I found no Flutter plugin for AI packs. Apple's **Background Assets** replaces On-Demand Resources (deprecated in iOS 27) and Apple will host up to 200 GB. A plain HTTPS download from Hugging Face or our own host also works. `llamadart` caches downloads, but its README mentions no checksum. Implication: the cheapest cross-platform path is our own HTTPS download with a pinned SHA-256. AI packs and Background Assets need native code.
7. **Replacing the quick-entry parser with a model:** Gemma 4 ("native function-calling support") and Qwen3.5 ("excels in tool calling") claim tool calling. Constrained JSON output exists in llama.cpp (GBNF, plus a subset of JSON Schema), in LiteRT-LM (JSON Schema, regex and Lark via LLGuidance in C++, and in Kotlin from v0.16.0), and in Apple Foundation Models. ML Kit's structured output is experimental and validated after generation. No source tests our kind of input (`150k`, Arabic-Indic digits, `cash`). The only mid-range Android text timing I found is Qwen3.5-0.8B on a Pixel 8a CPU: 8 to 13.6 tokens/s decode and a 2 to 5.3 s first token, on the `litert-community` card (not Qwen's own). Implication: a model can fill the "create expense" fields, but ADR 0021's reasons (instant, offline, deterministic, table-testable) still argue for keeping the rule parser as the baseline that the model must beat.

## 1. Classic on-device OCR, plus our own parsing

These return text, not an Expense. The text would go through `QuickEntryParser` or a new receipt parser. Per ADR 0022 the result is untrusted and becomes a Pending Entry.

| Option | Scripts / languages (as documented) | Size | Runs where | Flutter package |
|---|---|---|---|---|
| **Google ML Kit Text Recognition v2** | Latin (31 languages incl. English, Vietnamese, Indonesian, Malay, Turkish), Chinese, Devanagari, Japanese, Korean. **Arabic and Thai not listed in any tier.** | Android unbundled: "About 260 KB size increase per script architecture", model fetched by Google Play services. Android bundled: "About 4 MB ... per script per architecture". iOS: always bundled, "About 38 MB per script SDK". Android API 23+. | On-device | `google_mlkit_text_recognition` 1.0.3 (2026-11-13, 150/160 points, MIT, publisher flutter-ml.dev, community, not Google) |
| **Apple Vision** `VNRecognizeTextRequest` (iOS 13+), `RecognizeTextRequest` (iOS 18+), `RecognizeDocumentsRequest` (iOS 26+) | "26 languages" (WWDC25). No list in the docs: you query `supportedRecognitionLanguages` at runtime. Word-level results "not supported for ... Chinese, Japanese, Korean, and Thai". Arabic: **not confirmed** (see section 8). | Part of iOS, zero download | "All vision APIs run entirely on-device" (WWDC25) | No official plugin. Community: `platform_text_recognition` 0.2.0 (Vision on iOS, ML Kit on Android, 160/160, 326 downloads/30 days), `flutter_native_ocr` 0.1.0 (2025-06) |
| **PaddleOCR PP-OCRv5 mobile** | Separate recognisers per script: `latin_` (incl. Vietnamese, Indonesian), `arabic_` (Arabic, Persian, Urdu, ... + English), `th_` (Thai + English), `korean_`, default (Chinese, Japanese, English) and more. 109 languages in total. | det 4.7 MB. rec: default 16.5 MB, latin 8.0 MB, arabic 7.9 MB, thai 7.8 MB, korean 13.3 MB (Paddle format, HF API). Official ONNX of the default rec is 16.5 MB. | ONNX Runtime or Paddle | Community: `paddle_ocr_native` 0.1.1 (PP-OCRv6, ONNX Runtime, Android + iOS), `flutter_paddle_ocr_v5` 0.0.3 (ONNX, Android + iOS + web), `fast_paddle_ocr` 0.0.5 (NCNN, Android only). All small, single maintainers. |
| **PaddleOCR PP-OCRv6** (2026-06-11) | One model for 50 languages: Chinese, English, Japanese and "46 Latin-script languages" (tiny: 49, no Japanese). Vietnamese and Indonesian not named. **No Arabic, Thai or Korean in it.** | tiny rec 4.4 MB, small rec 21.1 MB, small det 9.8 MB. 1.5M to 34.5M parameters. | ONNX Runtime | `paddle_ocr_native` |
| **Tesseract** (`tessdata_fast`) | 126 traineddata files. `ara`, `vie`, `tha`, `ind`, `eng`, `chi_sim`, `jpn` and `kor` all exist. | fast: vie 0.5, ind 1.1, tha 1.1, ara 1.4, kor 1.7, chi_sim 2.5, jpn 2.5, eng 4.1 MB. best: 7.6 to 15.4 MB each. Apache-2.0. | On-device | `tesseract_ocr` 0.6.0 (2026-11-14). `flutter_tesseract_ocr` is **discontinued**. |

Notes:
- ML Kit's unbundled Android model downloads "the first time the scanner runs" unless declared in the manifest or requested through `ModuleInstallClient`. Requests made before it arrives "return no results".
- `RecognizeDocumentsRequest` is described for "receipts, nutritional labels, textbook pages, forms" and returns words, lines, paragraphs, tables and lists. It is iOS 26+.
- Tesseract's own guide says it works best at 300 dpi or more, and that skew, uneven backgrounds and noise lower accuracy. A phone photo of a crumpled thermal receipt hits all of those. Its guide does not cover phone photos.
- PaddleOCR's accuracy figures per script (Latin 84.7, Arabic 81.27, Thai 82.68) come from different datasets, and the page says so. They are not comparable to each other.
- Other engines: I did not research RapidOCR, EasyOCR or docTR in depth. RapidOCR runs PaddleOCR models. The Flutter Paddle packages above already cover that route.

## 2. Small vision-language models (photo in, structured fields out)

Sizes are real file sizes from the Hugging Face API. "LM" is the language-model file and "proj" is the vision projector (`mmproj`), which llama.cpp needs as well. RAM is only given where the model's own card or the runtime card reports it.

### 2.1 Size, RAM, licence, runtimes, Flutter

| Model (owner) | Params | Download (quantised) | RAM / speed on a phone (as reported) | Licence | Phone runtimes with a published build | Flutter route |
|---|---|---|---|---|---|---|
| **Gemma 4 E2B-it** (Google) | 2.3B effective, 5.1B with embeddings. Vision encoder ~150M. | LiteRT-LM: 2.48 GB (CPU), 2.39 GB (GPU build). GGUF QAT q4_0: 3.35 GB LM + 0.99 GB proj. | Galaxy S26 Ultra: GPU decode 52.1 tok/s, 676 MB. CPU 46.9 tok/s, 1,733 MB. iPhone 17 Pro: CPU 25.0 tok/s, 607 MB. GPU 56.5 tok/s, 1,450 MB. (1,024 prefill / 256 decode tokens, text) | **Apache-2.0** | LiteRT-LM (`litert-community`), llama.cpp (Google and ggml-org GGUF) | `flutter_edge_ai` + `flutter_edge_ai_litertlm`, `llamadart`, `flutter_litert_lm` |
| **Gemma 4 E4B-it** (Google) | 4.5B effective, 8B with embeddings | LiteRT-LM 3.49 GB. GGUF q4_0 5.15 GB + 0.99 GB proj. | Not on the card I read | Apache-2.0 | Same | Same |
| **Gemma 3n E2B / E4B-it** (Google) | E2B: 6B raw, "memory footprint comparable to a traditional 2B model" | LiteRT-LM int4: 3.66 GB (E2B), 4.92 GB (E4B) | Not read | **Gemma Terms** (gated) | LiteRT-LM, llama.cpp (E4B GGUF) | Same as Gemma 4. Superseded by Gemma 4. |
| **Qwen3.5-0.8B** (Qwen) | 0.8B LM + vision encoder ("Causal Language Model with Vision Encoder") | GGUF Q4_K_M 0.53 GB + proj 0.12 GB (Q8) or 0.21 GB (BF16). LiteRT-LM vision file 1.30 GB (int8). Text-only LiteRT-LM 0.49 to 0.96 GB. MLC q4f16 ≈ 0.43 GB. ONNX builds exist. | `litert-community` card: Pixel 9 GPU (text build) 32.8 tok/s, 373 MB RAM + 433 MB accelerator. Pixel 8a CPU (older text build) 8.0 to 13.6 tok/s, TTFT 2.0 to 5.3 s. Galaxy S26 vision file: CPU 43.9 tok/s, peak 1,666 MB. GPU peak 3,778 MB, 46.8 s cold init. | **Apache-2.0** | llama.cpp (ggml-org, unsloth GGUF with mmproj), LiteRT-LM (`litert-community`), MLC (`mlc-ai`), ONNX (`onnx-community`) | `llamadart` (GGUF and LiteRT-LM), `flutter_edge_ai` |
| **Qwen3.5-2B** (Qwen) | ~2.27B | LiteRT-LM vision file 3.15 GB. Text 2.0 to 2.1 GB. | Not read | Apache-2.0 | LiteRT-LM, MLC, ONNX | Same |
| **Qwen3-VL-2B-Instruct** (Qwen) | 2B | Q4_K_M 1.11 GB + proj 0.45 GB (Q8) | Not reported | Apache-2.0 | llama.cpp (Qwen's own GGUF) | `llamadart` |
| **Qwen2.5-VL-3B** (Qwen, GGUF by ggml-org) | 3B | Q4_K_M 1.93 GB + proj 0.84 GB | Not reported | Apache-2.0 (tag) | llama.cpp | `llamadart` |
| **LFM3-VL-2B** (LiquidAI, 2026-10) | 1.92B (1.73B LM, 164M vision) | Q4_K_M 1.10 GB + proj 0.20 GB (Q8) | Card says lowest memory and highest prefill of the compared models on a Galaxy S26 Ultra. Numbers are only in a chart image. | **LFM Open License v1.0**: commercial use only below US$10M annual revenue | llama.cpp (own GGUF), MLX 4-bit | `llamadart` (its README lists LFM3-VL-2B as checked for still-image OCR, on macOS) |
| **LFM2.5-VL-450M** (LiquidAI) | ~0.4B (350M LM + 86M vision) | Q4_K_M 0.23 GB + proj 0.10 GB (Q8) | Not reported. Card: "not well-suited for ... fine-grained OCR". | LFM Open License v1.0 | llama.cpp | `llamadart` |
| **MiniCPM-V 4.7 1B** (OpenBMB, 2026-10) | "1B" (HF metadata says 2B) | Q4_K_M 0.67 GB + proj 0.90 to 1.11 GB (f16) | Card: "can run on phones and tablets", iOS, Android, HarmonyOS. No numbers in the text. | Apache-2.0 | llama.cpp (own GGUF) | `llamadart` (untested) |
| **SmolVLM2-2.2B / SmolVLM-500M / 256M** (Hugging Face) | 2.2B / 0.5B / 0.26B | 2.2B: Q4_K_M 1.11 GB + proj 0.59 GB. 500M: Q8 0.44 + proj 0.11 GB. | Not read | Apache-2.0 | llama.cpp | `llamadart` |
| **PaddleOCR-VL / VL-1.5** (Baidu) | 0.9B (ERNIE-4.5-0.3B + NaViT encoder) | BF16 1.92 GB (no official small quant read). Layout model 0.21 GB extra. | Not stated | Apache-2.0 | llama.cpp for the VLM part (VL-1.5 news, 2026-03-06) | Not found |
| **Florence-2 base / large** (Microsoft) | 0.23B / 0.77B | Not checked | Not read | MIT | ONNX builds exist (not read) | Not found |
| **Granite-Docling-258M** (IBM) | 0.26B | Not checked | Not read | Apache-2.0 | Not read | Not found |
| **SmolDocling-256M** | 0.26B | Not checked | Not read | CDLA-Permissive-2.0 | Not read | Not found |
| **Moondream 2 (2025-04-14)** | 1.9B | 4-bit build exists | Not read | Apache-2.0. **Moondream 3 is "other"** | Moondream's own | Not found |
| **Phi-4-multimodal** (Microsoft) | 5.6B | Not checked | Not read | MIT | Not read | Not found |
| **PaliGemma 2 3B** (Google) | 3.0B | Not checked | Not read | Gemma Terms (gated) | Not read | Not found |
| **dots.ocr / DeepSeek-OCR / Nanonets-OCR2-3B / olmOCR-2** | 3.0B / 3.3B / 3.75B / 8.3B | Not checked | Server-class | MIT / MIT / **no licence tag on HF** / Apache-2.0 | Not read | Too large for most phones |
| **GOT-OCR-2.0** (StepFun) | 0.56B | Not checked | Not read | Apache-2.0 | Not read | Not found |

### 2.2 Document and OCR results the owners publish

None of the cards I read reports SROIE or CORD (the two public receipt sets). These are the closest numbers. They are self-reported and use different benchmarks, so they don't compare across rows.

| Model | Reported |
|---|---|
| Qwen3.5-0.8B | OCRBench 74.5 (thinking) / 79.1 (non-thinking). CC-OCR 63.2 / 66.7. OmniDocBench1.5 61.0 / 70.6. |
| Qwen3.5-2B | OCRBench 84.5 / 85.4. CC-OCR 72.9 / 75.8. OmniDocBench1.5 79.8 / 80.9. |
| LFM3-VL-2B | DocVQA 96.7, OCRBench v1 86.3, OCRBench v2 (En) 63.5, InfoVQA 86.2 |
| LFM2.5-VL-450M | OCRBench 684 (out of 1000), InfoVQA 43.02 |
| Gemma 4 E2B / E4B | OmniDocBench 1.5 edit distance 0.290 / 0.181 (lower is better) |
| Phi-4-multimodal | DocVQA 93.2, OCRBench 84.4 (vision is English only) |
| PaddleOCR-VL-1.5 | OmniDocBench v1.5 94.5%. Tested against skew, warping, screen photos and lighting (Real5-OmniDocBench). |
| Qwen3-VL-2B | OCR "robust in low light, blur, and tilt". No numbers in the card text. |

OCRBench v1 has 1,000 question-answer pairs and includes Key Information Extraction (MultimodalOCR README). CORD is 1,000 released Indonesian receipts from shops and restaurants, CC BY 4.0. It is a ready test set for the Indonesian case and comes with labels.

## 3. Language-support matrix

**Yes** means the owner's docs name the language or script. **No** means the docs list languages and leave it out. **?** means no named statement (test it). Arabic-Indic digits (١٢٣) are not named by any source, so every cell in that column is **?** unless noted.

| Option | English | Arabic | Arabic-Indic digits | Vietnamese | Thai | Indonesian | Chinese / Japanese / Korean |
|---|---|---|---|---|---|---|---|
| ML Kit Text Recognition v2 | Yes | **No** | ? (Arabic script not supported) | Yes | **No** | Yes | Yes / Yes / Yes |
| Apple Vision (API) | Yes | ? (not in the consumer Live Text list) | ? | ? (in Live Text list) | Yes (named, line-level only) | ? (in Live Text list) | Yes / Yes / Yes (named) |
| PaddleOCR PP-OCRv5 per-script | Yes | Yes (`arabic_`) | ? | Yes (`latin_`) | Yes (`th_`) | Yes (`latin_`) | Yes / Yes / Yes (`korean_`) |
| PaddleOCR PP-OCRv6 | Yes | No | ? | ? (46 Latin languages, unnamed) | No | ? | Yes / Yes (not tiny) / No |
| Tesseract tessdata_fast | Yes | Yes (`ara`) | ? | Yes (`vie`) | Yes (`tha`) | Yes (`ind`) | Yes / Yes / Yes |
| Gemma 4 E2B / E4B | Yes | ? ("35+" out of the box, 140+ pretrained) | ? | ? | ? | ? | ? |
| Gemma 3n | Yes | ? (140 spoken languages in training) | ? | ? | ? | ? | ? |
| Qwen3.5-0.8B / 2B | Yes | ? ("201 languages and dialects") | ? | ? | ? | ? | ? |
| Qwen3-VL-2B | Yes | ? (OCR in 32 languages, unnamed) | ? | ? | ? | ? | ? |
| LFM3-VL-2B | Yes | **Yes** | ? | **Yes** | **Yes** | **Yes** | Yes / Yes / Yes |
| LFM2.5-VL-450M | Yes | **Yes** | ? | No | No | No | Yes / Yes / Yes |
| MiniCPM-V 4.7 1B | ? | ? | ? | ? | ? | ? | ? |
| PaddleOCR-VL | Yes | Yes | ? | ? (not named of 109) | Yes | ? | Yes / ? / Yes |
| Granite-Docling-258M | Yes | Experimental | ? | No | No | No | Experimental / Experimental / No |
| SmolVLM / SmolVLM2 | Yes (only `en` tag) | ? | ? | ? | ? | ? | ? |
| Phi-4-multimodal (vision) | Yes | **No** (vision is English only) | No | No | No | No | No |
| Florence-2 | ? (no statement) | ? | ? | ? | ? | ? | ? |
| Gemini Nano (ML Kit Prompt API) | ? (no list published) | ? | ? | ? | ? | ? | ? |
| Apple Foundation Models | Yes | **No** (not an Apple Intelligence language) | ? | Yes (Writing Tools list) | No | No | Yes / Yes / Yes |

## 4. Platform built-in models (zero download)

**Android: Gemini Nano through ML Kit GenAI (Prompt API).**
- It takes "text or multimodal (image and text) inputs", up to 10 images per request. The context is "typically 4,000 tokens".
- It runs on-device: "Input, inference, and output data is processed locally."
- Devices: only those on Google's lists. Nano 4 covers Pixel 10 and 11, Galaxy S25 and S26 series, OnePlus 13 and 15, recent OPPO Find, vivo X200 and X300, Honor Magic 7 and 8, and others. Nano 3 covers Pixel 9 and some OPPO Reno phones. Nano 2 covers some Xiaomi, POCO, vivo and realme phones. "Model availability and version may vary depending on the device's RAM configuration, OS version, and AICore update status."
- Limits: foreground use only (`BACKGROUND_USE_BLOCKED`), a per-app inference quota and a daily battery quota.
- Languages: none listed. "Availability of specific language support may vary depending on the particular device's configuration."
- Structured output and function calling are **Experimental**. The structured-output page describes parsing and validating after generation, not constrained decoding.
- Requires API 26+ (`genai-prompt:1.0.0`).
- Google's blog (2026-07) says the latest Nano "is built on the architecture foundation of the recently released Gemma 4 model", runs on "over 140 million devices", and names E2B and E4B preview models.
- Flutter: `google_mlkit_genai_prompt` 0.4.2 is Android only. Its README says `runInference()` is "still work-in-progress and currently return a platform error" on Android, so image requests don't work in the plugin yet. Others: `flutter_edge_ai_builtin_ai` 0.5.0 and `flutter_local_ai` 0.6.1 wrap Nano, Apple Foundation Models and more. Note that `flutter_local_ai` advertises "opt-in cloud", which would need to stay off for Qirsh.

**iOS: Apple Foundation Models.**
- `SystemLanguageModel` (iOS 26+) is "the on-device text foundation model that powers Apple Intelligence". It needs an Apple Intelligence device and region.
- WWDC26: "the on-device model is also gaining Vision capabilities". Images go in as attachments (UIImage, CGImage, pixel buffers, file URLs). The session doesn't state the OS version, but the model versions listed in the docs run to iOS 27.0.
- Guided generation: "The framework uses constrained sampling when generating output ... Constrained sampling prevents the model from producing malformed output."
- Languages are those of Apple Intelligence. Apple's feature-availability page lists Vietnamese and not Arabic, Thai or Indonesian under Writing Tools. A news source (The Mac Observer, not primary) says Arabic is not an Apple Intelligence language as of iOS 27.
- The same session introduces Private Cloud Compute and third-party server models. Those leave the device and are out of scope.

## 5. Getting a model onto the phone after install

| Route | Limits and facts | Flutter |
|---|---|---|
| **Google Play for On-device AI (AI packs)** | Install-time, fast-follow or on-demand. "Individual AI packs can be up to 1.5GB" (compressed), and "maximum cumulative app size ... is 4GB". Targeting by RAM, chip, device model and system features (AGP 8.10+). Models "should only be used by your apps". Over 200 MB on mobile data needs the user's consent (`WAITING_FOR_WIFI`). The download library is `com.google.android.play:ai-delivery:0.1.1-alpha01`. AGP 8.8+. Packs hold models only, no code. | No AI-pack plugin found. `store_asset_packs` 1.0.0 (Play Asset Delivery + iOS Background Assets/ODR) and `asset_delivery` 1.1.0 cover asset packs, not the `ai-delivery` library. Would need our own platform channel. |
| **Play Asset Delivery** (games-oriented) | Same three delivery modes. Size limits point to Play's size-limit page (not read). Fast-follow and on-demand packs are unpacked to internal storage. | `store_asset_packs`, `asset_delivery` |
| **Apple Background Assets** | iOS 16+. Managed or self-hosted. "Apple-Hosted Background Assets hosts up to 200GB of compressed assets". Updates without a new app build. Needs a downloader extension target and an App Group. **On-Demand Resources (`NSBundleResourceRequest`) is deprecated in iOS 27**: "Use Background Assets instead." | `store_asset_packs` (claims Background Assets + ODR) |
| **Plain HTTPS** (Hugging Face or our own host) | Works on both platforms with one Dart code path. We must check integrity ourselves (pin a SHA-256 per file) and handle resume and storage. `llamadart` "downloads on first use and is cached" from `hf://` or a URL. Its README mentions no checksum. | `background_downloader` 9.8.1 (412k downloads/30 days), or the engine package's own loader |

Licences for redistributing the model file:
- Apache-2.0 and MIT models can be re-hosted with their licence and notices.
- The LFM Open License (Section 4) requires a copy of the licence, notices on changed files, kept attribution notices and any NOTICE file. Commercial use is capped at US$10M revenue (Section 5).
- The Gemma Terms (Gemma 3n, PaliGemma 2, FunctionGemma, Gemma 3 270M) are gated on Hugging Face. I did not read the terms' redistribution clauses (see section 8).

## 6. Using the model as the quick-entry parser too

The coordinator asked whether one model can fill a "create expense" interface (amount, currency, account hint, category, date, title) from a typed line **and** from a receipt photo.

### 6.1 Qwen3.5-0.8B, checked

- **It exists.** It is `Qwen/Qwen3.5-0.8B`, published 2026-02-28.
- It is **multimodal**: "Causal Language Model with Vision Encoder", trained with "Early fusion ... on multimodal tokens".
- It has 0.8B parameters in the LM and is Apache-2.0. The context is 262,144 tokens.
- It supports "201 languages and dialects", but the card names none.
- On tool calling: "Qwen3.5 excels in tool calling capabilities." The card says nothing about a JSON mode.
- It runs in non-thinking mode by default. The card warns it "is more prone to entering thinking loops" and that its intended uses are "prototyping, task-specific fine-tuning, and other research or development purposes".
- OCR scores are in section 2.2.
- Phone builds:
  - llama.cpp GGUF with mmproj (ggml-org, unsloth).
  - LiteRT-LM text and vision files (`litert-community`, Apache-2.0).
  - MLC q4f16.
  - ONNX (`onnx-community`).
  - MLX (`mlx-community`).
- Flutter: `llamadart` 0.31.0 (160/160, MIT, published 2026-12-16) runs GGUF with images and `.litertlm` on Android and iOS. `flutter_edge_ai` 2.9.3 runs LiteRT-LM and GGUF (through llamadart).
- I found no ExecuTorch build.

### 6.2 Structured output per model and runtime

| Model | Tool / function calling (own card) | Constrained output on the phone runtime | Text-only latency on a mid-range Android (official) |
|---|---|---|---|
| Gemma 4 E2B / E4B | "native function-calling support" | LiteRT-LM: JSON Schema / regex / Lark via LLGuidance in C++. Kotlin `ResponseFormat.json(...)` from v0.16.0. Swift: not documented. llama.cpp: GBNF / JSON Schema subset. | None. Only S26 Ultra and iPhone 17 Pro are reported. |
| Qwen3.5-0.8B / 2B | "excels in tool calling" | Same runtimes | 0.8B text build: Pixel 8a CPU 8.0 to 13.6 tok/s decode, TTFT 2.0 to 5.3 s. Pixel 8a GPU did not start. Pixel 9 GPU 32.8 tok/s. (`litert-community` card, not Qwen's own) |
| LFM3-VL-2B, LFM2.5-VL-450M | Not stated in what I read | llama.cpp GBNF / JSON Schema | Not reported |
| MiniCPM-V 4.7 1B, SmolVLM, Qwen3-VL-2B | Not stated | llama.cpp GBNF / JSON Schema | Not reported |
| FunctionGemma 270M (text only) | Built for it, but "intended to be fine-tuned". Base 58% vs fine-tuned 85% on Mobile Actions. Evals "included only English language prompts". | LiteRT | S25 Ultra CPU (flagship): 288 MB, ~550 MB RSS, ~126 tok/s, 0.3 s TTFT |
| Gemini Nano (ML Kit) | Function calling: Experimental (from a search result for developer.android.com's Prompt API skill page, not re-read) | Structured output: Experimental, validated after generation, text parts only | Not published |
| Apple Foundation Models | Tool calling: yes (WWDC26 shows tools) | **Guided generation with constrained sampling** (`@Generable`) | n/a (iOS) |

Runtime facts behind the table:
- llama.cpp "supports converting a subset of" JSON Schema to GBNF. "Unsupported features are skipped silently", and "Nested `$ref`s are broken."
- LiteRT-LM allows only one constraint mode per Conversation. Its LLGuidance setup fails without a single-token stop sequence.
- `llamadart` lists "JSON constrained to a schema". Its issue #174 says strict JSON Schema for LiteRT-LM is "delivered on the recorded CPU paths and qualified GPUs" and is still refused on web (closed 2026-11-15, with a comment calling it "partial delivery").

What no source covers: none of the cards tests a typed line like `150k pho cash`, `20 usd taxi 4521` or `٨٥ قهوة كاش`. Our rules give these lines meaning that the model has no way to know: Thousands Shorthand for VND and IDR, `k` and `m`, `cash` meaning the Cash Wallet of that currency, the last 4 digits of a Debit Card, and the user's own keyword corrections (ADR 0021). The prompt would have to carry the user's Accounts, Categories and corrections, and the result would still need the same checks as today: the currency must match the Account, nothing is guessed, and the user confirms before saving.

## 7. One model for both jobs, vs OCR plus a small text model

| | One VLM for photo and text | OCR engine + small text model (or + our rule parser) |
|---|---|---|
| **Download** | 0.33 GB (LFM2.5-VL-450M Q4 + Q8 proj) to 2.5 GB (Gemma 4 E2B LiteRT-LM). Vision costs extra: Qwen3.5-0.8B is 0.96 GB text-only vs 1.30 GB with vision (both int8 LiteRT-LM). In GGUF the projector adds 0.12 to 0.21 GB to a 0.53 GB LM. | OCR: 0.3 MB (ML Kit unbundled) to about 25 MB (PP-OCRv5 det + default rec + Arabic rec + Latin rec). Text model: 0 (rules), 0.29 to 0.30 GB (Gemma 3 270M / FunctionGemma), 0.49 to 0.53 GB (Qwen3.5-0.8B text). |
| **RAM** | Qwen3.5-0.8B vision file on S26: 1,666 MB peak (CPU), 3,778 MB (GPU). Gemma 4 E2B: 0.6 to 1.7 GB depending on backend. | FunctionGemma about 550 MB RSS. OCR engines: not reported by their owners. |
| **Speed** | Image tokens add prefill. Gemma 4 offers 70 to 1,120 visual tokens per image ("higher budgets suit OCR ... and small text"). Qwen3.5: "larger images will consume more tokens and incur more latency" (Apple says the same of its model). No owner reports receipt-to-JSON time on a phone. | The OCR pass is small. Typed lines skip OCR, so a typed line costs only the text model, or nothing with the rule parser. |
| **Accuracy** | Sees layout (item next to price, TOTAL vs SUBTOTAL) directly. Owners report document benchmarks only (section 2.2). | Plain OCR text loses some layout unless the engine returns structure (Apple `RecognizeDocumentsRequest` returns lines, paragraphs and tables). The script must be chosen per receipt for PaddleOCR and Tesseract. |
| **Languages** | Only LiquidAI names Arabic + Vietnamese + Thai + Indonesian together. | PaddleOCR or Tesseract cover all our scripts on both platforms. ML Kit and Apple Vision do not cover Arabic. |
| **Determinism / testability** | Sampling output can change between runs. Constrained decoding fixes the shape, not the values. | A rule parser is deterministic and table-tested (ADR 0021). OCR output is fixed for one image and engine version. |
| **Failure modes** | Small Qwen3.5 "thinking loops". Hallucinated fields are possible. The download may fail to load on some GPUs (Pixel 8a GPU did not start). | OCR misreads on thermal, crumpled or skewed photos (Tesseract's guide). The rules can't read free-form receipts. |
| **Licence spread** | One licence | Two or more (e.g. Apache OCR + Apache or Gemma text model) |

Either way, ADR 0022 still applies: the model's output is untrusted and becomes a Pending Entry that the user confirms.

## Sources

ML Kit and Android:
- https://developers.google.com/ml-kit/vision/text-recognition/v2
- https://developers.google.com/ml-kit/vision/text-recognition/v2/languages
- https://developers.google.com/ml-kit/vision/text-recognition/v2/android
- https://developers.google.com/ml-kit/vision/text-recognition/v2/ios
- https://developers.google.com/ml-kit/genai
- https://developers.google.com/ml-kit/genai/prompt
- https://developers.google.com/ml-kit/genai/prompt/android
- https://developers.google.com/ml-kit/genai/prompt/android/get-started
- https://developers.google.com/ml-kit/genai/prompt/android/structured-output
- https://android-developers.googleblog.com/2026/07/android-on-device-inference.html
- https://developer.android.com/google/play/on-device-ai
- https://developer.android.com/guide/playcore/asset-delivery
- https://developers.google.com/edge/mediapipe/solutions/genai/llm_inference (maintenance-only notice, via search snippet)

Apple:
- https://developer.apple.com/documentation/vision/vnrecognizetextrequest
- https://developer.apple.com/documentation/vision/recognizetextrequest/supportedrecognitionlanguages
- https://developer.apple.com/documentation/vision/recognizedocumentsrequest
- https://developer.apple.com/videos/play/wwdc2025/272/
- https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel
- https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation
- https://developer.apple.com/documentation/foundationmodels/supporting-languages-and-locales-with-foundation-models
- https://developer.apple.com/videos/play/wwdc2026/241/
- https://developer.apple.com/videos/play/wwdc2026/237
- https://www.apple.com/ios/feature-availability/
- https://developer.apple.com/documentation/backgroundassets
- https://developer.apple.com/documentation/backgroundassets/downloading-apple-hosted-asset-packs
- https://developer.apple.com/documentation/foundation/nsbundleresourcerequest
- https://www.macobserver.com/news/apple-intelligence-english-only-features-16-languages/ (secondary, Arabic and Apple Intelligence)

PaddleOCR and Tesseract:
- https://github.com/PaddlePaddle/PaddleOCR
- http://www.paddleocr.ai/main/en/version3.x/algorithm/PP-OCRv5/PP-OCRv5_multi_languages.html
- https://www.paddleocr.ai/latest/en/version3.x/algorithm/PP-OCRv6/PP-OCRv6.html
- https://huggingface.co/PaddlePaddle (sizes via `https://huggingface.co/api/models/PaddlePaddle/<repo>?blobs=true` for PP-OCRv5_mobile_det, PP-OCRv5_mobile_rec, latin_/arabic_/th_/korean_PP-OCRv5_mobile_rec, PP-OCRv5_mobile_rec_onnx, PP-OCRv6_tiny_rec, PP-OCRv6_small_rec, PP-OCRv6_small_det, PaddleOCR-VL, PaddleOCR-VL-1.5)
- https://huggingface.co/PaddlePaddle/PaddleOCR-VL
- https://huggingface.co/PaddlePaddle/PaddleOCR-VL-1.5
- https://github.com/tesseract-ocr/tessdata_fast and https://github.com/tesseract-ocr/tessdata_best (sizes via the GitHub contents API)
- https://tesseract-ocr.github.io/tessdoc/ImproveQuality.html

Models (cards and HF API metadata, `https://huggingface.co/api/models/<repo>`):
- https://huggingface.co/google/gemma-4-E2B-it
- https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm
- https://huggingface.co/litert-community/gemma-4-E4B-it-litert-lm
- https://huggingface.co/google/gemma-4-E2B-it-qat-q4_0-gguf
- https://huggingface.co/google/gemma-4-E4B-it-qat-q4_0-gguf
- https://huggingface.co/ggml-org/gemma-4-E2B-it-GGUF
- https://huggingface.co/google/gemma-3n-E2B-it
- https://huggingface.co/google/gemma-3n-E2B-it-litert-lm
- https://huggingface.co/google/gemma-3n-E4B-it-litert-lm
- https://huggingface.co/google/functiongemma-270m-it
- https://huggingface.co/litert-community/gemma-3-270m-it
- https://huggingface.co/Qwen/Qwen3.5-0.8B
- https://huggingface.co/Qwen/Qwen3.5-2B
- https://huggingface.co/ggml-org/Qwen3.5-0.8B-GGUF
- https://huggingface.co/unsloth/Qwen3.5-0.8B-GGUF
- https://huggingface.co/litert-community/Qwen3.5-0.8B
- https://huggingface.co/litert-community/Qwen3.5-2B
- https://huggingface.co/mlc-ai/Qwen3.5-0.8B-q4f16_1-MLC
- https://huggingface.co/onnx-community/Qwen3.5-0.8B-ONNX (existence only)
- https://huggingface.co/Qwen/Qwen3-VL-2B-Instruct
- https://huggingface.co/Qwen/Qwen3-VL-2B-Instruct-GGUF
- https://huggingface.co/ggml-org/Qwen2.5-VL-3B-Instruct-GGUF
- https://huggingface.co/LiquidAI/LFM3-VL-2B
- https://huggingface.co/LiquidAI/LFM3-VL-2B/blob/main/LICENSE
- https://huggingface.co/LiquidAI/LFM3-VL-2B-GGUF
- https://huggingface.co/LiquidAI/LFM2.5-VL-450M
- https://huggingface.co/LiquidAI/LFM2.5-VL-450M-GGUF
- https://huggingface.co/openbmb/MiniCPM-V-4.7-1B
- https://huggingface.co/openbmb/MiniCPM-V-4.7-1B-gguf
- https://huggingface.co/ggml-org/SmolVLM2-2.2B-Instruct-GGUF
- https://huggingface.co/ggml-org/SmolVLM-500M-Instruct-GGUF
- https://huggingface.co/microsoft/Florence-2-large
- https://huggingface.co/microsoft/Phi-4-multimodal-instruct
- https://huggingface.co/ibm-granite/granite-docling-258M
- https://huggingface.co/rednote-hilab/dots.ocr
- HF API metadata only: docling-project/SmolDocling-256M-preview, google/paligemma2-3b-pt-448, moondream/moondream-2b-2025-04-14, moondream/moondream3-preview, stepfun-ai/GOT-OCR-2.0-hf, allenai/olmOCR-2-7B-1025, nanonets/Nanonets-OCR2-3B, deepseek-ai/DeepSeek-OCR, OpenGVLab/InternVL3_5-1B

Runtimes:
- https://github.com/google-ai-edge/LiteRT-LM
- https://github.com/google-ai-edge/LiteRT-LM/blob/main/docs/api/cpp/constrained-decoding.md
- https://github.com/google-ai-edge/LiteRT-LM/issues/1662
- https://github.com/ggml-org/llama.cpp/blob/master/grammars/README.md
- https://github.com/leehack/llamadart
- https://github.com/leehack/llamadart/issues/174
- https://github.com/DenisovAV/flutter_edge_ai

Flutter packages (pub.dev API `https://pub.dev/api/packages/<name>` and `/score`, 2026-12-19):
- google_mlkit_text_recognition, google_mlkit_genai_prompt (also https://pub.dev/packages/google_mlkit_genai_prompt), google_mlkit_document_scanner
- llamadart (also https://pub.dev/packages/llamadart), llama_cpp_dart, fllama
- flutter_edge_ai, flutter_edge_ai_litertlm, flutter_edge_ai_builtin_ai, flutter_gemma (discontinued, moved to flutter_edge_ai), flutter_litert_lm, flutter_litert (google-ai-edge), litert
- mediapipe_genai (discontinued), flutter_local_ai
- tesseract_ocr, flutter_tesseract_ocr (discontinued)
- paddle_ocr_native, flutter_paddle_ocr_v5, fast_paddle_ocr, paddle_ocr
- platform_text_recognition, flutter_native_ocr
- onnxruntime, flutter_onnxruntime, executorch_flutter, cactus
- store_asset_packs, asset_delivery, flutter_play_asset_delivery, background_downloader

Benchmarks:
- https://github.com/Yuliang-Liu/MultimodalOCR (OCRBench)
- https://github.com/clovaai/cord (CORD)

Repo context: `docs/adr/0021-quick-entry-is-a-rule-parser-behind-an-interface-and-confirms-before-saving.md`, `docs/adr/0022-pending-entries-wait-in-the-inbox-and-imports-are-untrusted.md`.

## Unverified / open

- **Apple Vision's language list.** Apple says "26 languages" but publishes no list. Whether `RecognizeTextRequest` or `RecognizeDocumentsRequest` reads Arabic, Vietnamese or Indonesian is not confirmed. The consumer Live Text list (Thai, Vietnamese, Indonesian, no Arabic) is a different feature. Call `supportedRecognitionLanguages` on an iOS 26 device to settle it.
- **Arabic-Indic digits (١٢٣) and the marks ٫ ٬** are not named by any OCR engine or model. Test every candidate.
- **Real receipt accuracy.** No owner reports SROIE or CORD for these small models, and none tests thermal, crumpled or mixed-script receipts. A test set of our own (Egyptian Arabic, Vietnamese, Thai and Indonesian receipts, plus CORD) is needed before any choice.
- **Typed-line parsing by a model** (`150k pho cash`, `٨٥ قهوة كاش`): no source tests it. Accuracy, determinism and latency against the ADR 0021 rule table are unknown.
- **Mid-range Android latency.** Google reports Gemma 4 E2B only on a Galaxy S26 Ultra and iPhone 17 Pro. The only mid-range numbers (Pixel 8a, Qwen3.5-0.8B) come from a `litert-community` card, not from Qwen, and they are for an older text build. The Pixel 8a GPU did not start. No vision timing on a mid-range phone exists in what I read.
- **Gemini Nano Prompt API languages** are not published. A web search summary claimed only English and Korean were validated, but the English get-started page I fetched does not say so. Which phones actually get image input, and whether Nano's quota allows a receipt per session, are also unknown.
- **Apple Foundation Models image input:** the WWDC26 sessions don't state the minimum OS for on-device vision, or whether images work in every Apple Intelligence language.
- **Gemma 4 licence:** the card and HF tag say Apache-2.0 and link https://ai.google.dev/gemma/docs/gemma_4_license. I did not read that page. **Gemma Terms** redistribution and prohibited-use clauses (for Gemma 3n, FunctionGemma, Gemma 3 270M, PaliGemma 2) were not read either.
- **Gemma 4 E2B GGUF size:** Google's QAT q4_0 file is 3.35 GB, larger than the 2.4 to 2.5 GB LiteRT-LM file. I didn't find out why (per-layer embeddings are likely, but that is a guess).
- **MiniCPM-V 4.7 1B:** languages, OCR numbers and phone speed are only in images or not stated. Its f16 projector (0.9 to 1.1 GB) is larger than its Q4 LM. I did not check whether a quantised projector exists.
- **LFM3-VL-2B phone numbers** are in a chart image I could not read. Tool calling is not stated in what I read.
- **LiteRT-LM constrained decoding on iOS (Swift)** is not documented. In Flutter it depends on llamadart's partial support (issue #174) and is unverified for `flutter_edge_ai`.
- **MLC LLM and ExecuTorch:** I did not verify vision support for Qwen3.5 or constrained decoding on these. The MLC Qwen3.5 build looks text-only by size (≈0.43 GB), but that is unconfirmed. `executorch_flutter` 0.9.1 calls its LLM path "experimental".
- **Flutter maturity:** every on-device LLM package is community-maintained (`flutter_edge_ai` is led by one person). Google's own `flutter_litert` runs plain LiteRT models, not LiteRT-LM. No Google- or Apple-maintained Flutter package runs a VLM.
- **Play AI packs from Flutter:** no plugin found for `ai-delivery`. Whether `store_asset_packs` (Play Asset Delivery) can serve model files the same way was not tested. Play's general size-limit page was not read.
- **PP-OCRv6** names neither Vietnamese nor Indonesian among its 46 Latin languages, and has no Arabic or Thai. The per-script PP-OCRv5 models remain the documented route for those.
- **ML Kit's unbundled model on phones without Google Play services** (e.g. some Huawei phones) was not checked.
- **RapidOCR, EasyOCR and docTR** were not researched.

## Addendum: Flutter packages (checked 2026-12-19)

Dates and versions are from `pub.dev/api/packages/<name>`. Nothing was built or run on a device.

| Package | Latest | What it is | Notes |
|---|---|---|---|
| `flutter_downloader` | 1.12.1 (2026-08-22) | Background file download | 335 open issues. Open: release crash with AGP 9 + R8 (#1028), Gradle 9 / AGP 9 (#1026), "Download is canceled when I close the app" (#993), odd progress values (#1006). Issue #1009 points to `background_downloader`. No Wi-Fi-only, resume or checksum in the README. |
| `background_downloader` | 9.8.1 (2026-12-18) | Background file download | Pause and resume, `TransferHint.largeFile`, iOS URLSession keeps going when the app is closed, Android 14+ user-initiated transfer (`priority: 0`). Wi-Fi-only, checksum and licence not confirmed in the README. `flutter_edge_ai` depends on it. |
| `llamadart` | 0.31.0 (2026-12-16) | llama.cpp (GGUF) and LiteRT-LM bindings | Prebuilt native libraries fetched by a build hook. iOS 16.4+, Metal; Android CPU, Vulkan, OpenCL. Image input and JSON-schema output documented; GBNF not named. Qwen3.5 not named. One maintainer. |
| `flutter_edge_ai` | 2.9.3 (2026-12-14) | One API over pluggable engines: LiteRT-LM, MediaPipe, ONNX, llama.cpp (via llamadart), OS models | MIT, 5 maintainers, 13 open issues. `ResponseFormat.jsonSchema` (not with tools or thinking). iOS 15 core (16.4 with the llama add-on). |
| `flutter_edge_ai_litertlm` | 1.24.1 (2026-12-14) | LiteRT-LM engine for `flutter_edge_ai` | The only one of these that names Qwen3.5 (0.8B and 2B). Says Qwen3.5 needs a thinking-token budget. Constrained JSON only on qualified CPU/GPU setups. **Android minSdk 30, arm64-v8a only.** Fast version churn, so pin exact versions. |

Sources: https://pub.dev/packages/flutter_downloader, https://github.com/fluttercommunity/flutter_downloader/issues, https://pub.dev/packages/background_downloader, https://pub.dev/packages/llamadart, https://github.com/leehack/llamadart, https://pub.dev/packages/flutter_edge_ai, https://github.com/DenisovAV/flutter_edge_ai, https://pub.dev/packages/flutter_edge_ai_litertlm

Unverified: whether Qwen3.5-0.8B image input works through LiteRT-LM or llamadart; which llama.cpp build llamadart ships; Wi-Fi-only and checksum in `background_downloader`; APK size impact of each runtime.
