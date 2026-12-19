# Models run on flutter_edge_ai with LiteRT-LM, and v2 needs Android 11 and iOS 16.4

**Status:** accepted (2026-12-19), for v2. Packages checked on pub.dev that day (docs/research/0002-on-device-receipt-reading.md, addendum). Goes with ADR 0031.

- **Running models: `flutter_edge_ai` with the `flutter_edge_ai_litertlm` engine.** One API over several engines (LiteRT-LM, llama.cpp through llamadart, ONNX, MediaPipe), which is what a list of models from different makers needs. The LiteRT-LM engine is the only package checked that names Qwen3.5-0.8B, and it takes images and forces a JSON schema. It is MIT and has five maintainers. Exact versions are pinned: the engine releases often.
- **Downloading: `background_downloader`, and we check the SHA-256 ourselves** with `crypto` once the file is complete. It pauses and resumes, keeps going on iOS when the app is closed, and supports Android 14's user-started transfers. `flutter_edge_ai` already depends on it.
- **Behind our own interfaces.** The app talks to a Reading Model and a Seeing Model through its own interfaces; only the adapter knows these packages, so an engine or package can be swapped.
- **Qwen3.5 runs with thinking off** and a thinking budget set. The JSON schema can't be combined with thinking or tools, and the engine's notes say Qwen3.5's reasoning can run past 2,048 tokens.
- **v2 raises the minimum phones to Android 11 (minSdk 30, 64-bit ARM only) and iOS 16.4.** The LiteRT-LM engine needs minSdk 30 and arm64-v8a; the llama.cpp add-on needs iOS 16.4. minSdk is for the whole app, so older phones can't install v2 at all. The user accepted this: their own test phone is about six years old and runs Android 11, and older phones would struggle to run the model anyway.

## Alternatives not taken

- **`flutter_downloader`.** Weak upkeep: 335 open issues, an open release crash with Android Gradle Plugin 9 (#1028), and "Download is canceled when I close the app" (#993).
- **`llamadart` alone.** One maintainer, and it doesn't name Qwen3.5. It stays reachable as a `flutter_edge_ai` engine.
- **Google Play AI packs or iOS Background Assets.** Different on each platform, the Play download library is in alpha, and neither has a Flutter plugin.
