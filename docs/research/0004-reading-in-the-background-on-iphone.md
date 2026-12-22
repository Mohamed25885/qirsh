# Reading in the background on iPhone

Researched 2026-12-22, for the reading queue in ADR 0031. Question: after the user leaves Qirsh without closing it, does iOS let it keep reading a receipt?

## Answer

**Not by default.** An app that is still in the app switcher is usually *suspended*: it stays in memory but gets no processor time. Apple: "By default, backgrounded apps are suspended. They don't get CPU time." [1] It looks alive because it reopens where it was.

There are two honest ways to finish a read after the user leaves, and a third for later:

| Way | Since | How long | Fits Qirsh |
|---|---|---|---|
| `beginBackgroundTask` | iOS 4 | About 30 seconds for the whole app, not promised [2][3] | Yes, if a read takes a few seconds |
| `BGContinuedProcessingTask` | iOS 26 | Minutes, with progress shown by the system and a cancel button [4] | Yes: it is made for work the user started with a tap |
| `BGProcessingTask` | iOS 13 | Minutes, but only while the phone is idle, at a time iOS picks [5] | Only to catch up on leftovers |

## Limits of `BGContinuedProcessingTask`

- It must start from a tap in the app. "Scan" counts. A bank message arriving does not. [1]
- It must report progress. iOS stops tasks that show little or none first when it is short of resources. [4]
- It can be ended at any time, and the app in front comes first. [1][4]
- GPU use needs an entitlement and a supported device [4]. A developer found no GPU support on an iPhone 16 Pro Max [6]. Plan for the processor only.
- Developers report heavy work running several times slower in the background, and tasks ending early [7][8]. We only saw these reports in search results; the forum blocks automated reading.

## Closing the app

If the user swipes Qirsh away in the app switcher, iOS stops it. An Apple engineer: iOS takes that to mean the user doesn't want the app running at all. [9] The saved queue continues at the next opening.

## Why calls and music keep running, and why we can't copy them

LiveKit is a voice and video call library. Its calls continue in the background because the app turns on iOS's **audio** mode and is really playing or recording sound. [10] LiveKit adds no way of its own to stay alive.

The other modes are the same: location, Bluetooth, VoIP and so on each exist for one job [11]. App Review rule 2.5.4: background services may be used only "for their intended purposes" [12]. Apps that turn on audio without audible sound get rejected [13]. So no silent audio, fake call or location trick.

## ActivityKit (Live Activities)

ActivityKit shows live progress on the Lock Screen and in the Dynamic Island. **It shows the work; it does not keep the app running.** [14]

- It starts while the app is in front, and the app can update it from the background only while something else is giving it time to run. [14]
- It lasts up to 8 hours, its data is limited to 4 KB, and it can't use the network itself. [14]
- A suspended app can't update it. The usual way round that is push messages from a server, which Qirsh doesn't have.

It still fits: **`BGContinuedProcessingTask` does the running, and iOS shows its progress as a Live Activity by itself** [4]. So Qirsh gets "Reading your receipt" on the Lock Screen without building one. A Live Activity of our own (our colours, "Ready to check" at the end) would need a widget extension in Swift. Proposed: leave it for later.

## Flutter packages

- `workmanager` 0.10.10 (its iOS part, `workmanager_apple`, 0.9.11): `BGContinuedProcessingTask` since 0.9.6, and an Android foreground service. About 530,000 downloads a month. First choice to try.
- `flutter_continued_task` 0.2.3: the same two, with a simpler interface, but new (August 2026) and about 380 downloads a month.

Neither has been tried. Both need Xcode 26 and a Mac to build for iOS.

## Proposed for Qirsh

1. Start the read at once when the user taps, and ask for the extra 30 seconds every time.
2. On iOS 26 or later, also start a `BGContinuedProcessingTask`, one step of progress per stage.
3. If iOS stops it, the saved queue carries on when Qirsh next opens.
4. Prefer the fastest reader on iPhone. A read of a few seconds fits in step 1 alone. A 30 to 40 second model read does not fit safely.

**To test on a real iPhone:** time per read in front and in the background, with the screen locked, and whether iOS ends the app for the model's memory use (about 2 GB on our Android phone).

## Sources

1. Apple, WWDC25 session 227, "Finish tasks in the background": https://developer.apple.com/videos/play/wwdc2025/227/
2. Apple, "Extending your app's background execution time": https://developer.apple.com/documentation/uikit/extending-your-app-s-background-execution-time
3. Apple engineer, "UIApplication Background Task Notes" (2017): https://developer.apple.com/forums/thread/85066
4. Apple, "Performing long-running tasks on iOS and iPadOS", and `BGContinuedProcessingTask`: https://developer.apple.com/documentation/backgroundtasks/performing-long-running-tasks-on-ios-and-ipados
5. Apple, `BGProcessingTask`: https://developer.apple.com/documentation/backgroundtasks/bgprocessingtask
6. Developer report: https://developer.apple.com/forums/thread/816774
7. Developer report, slowdown: https://developer.apple.com/forums/thread/807957
8. Developer report, early ending: https://developer.apple.com/forums/thread/805554
9. Apple engineer, on force quitting: https://developer.apple.com/forums/thread/685525
10. LiveKit, Flutter quickstart: https://docs.livekit.io/transport/sdk-platforms/flutter.md
11. Apple, "Configuring background execution modes": https://developer.apple.com/documentation/xcode/configuring-background-execution-modes
12. Apple, App Review Guidelines 2.5.4: https://developer.apple.com/app-store/review/guidelines/
13. Developer reports of rejections: https://developer.apple.com/forums/thread/826849
14. Apple, "Displaying live data with Live Activities": https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities
