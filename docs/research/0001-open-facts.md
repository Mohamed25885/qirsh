# 0001 Open facts (researched 2026-12-12)

All facts below come from primary sources fetched on 2026-12-12. Anything a primary source did not settle is under "Unresolved".

## TL;DR

1. **iOS Shortcuts Message trigger:** Apple's current guide lists Message among automations that can run without asking, and the trigger filters only on Sender and Message Contains. Apple does not document passing the message text onward, the minimum iOS version, or a limit on `qirsh://` URLs. Implication: build the import deep link, but test the Shortcut on a real device before committing to it as a feature.
2. **FX API:** Use fawazahmed0/exchange-api (CC0, 337 currency keys, daily, dated history, no stated limits) as primary, or Frankfurter v2 (200 currencies listed, free for commercial use, dated history). open.er-api.com has no history and forbids redistribution. Implication: the Worker should fetch one daily snapshot per day and store each date's snapshot itself.
3. **Cloudflare free plan:** 100k requests/day, 10 ms CPU per invocation, 5 cron triggers per account, KV 100k reads/day, 1k writes/day, 1 GB. R2 has a free tier (10 GB, 1M Class A, 10M Class B per month). Implication: one daily cron plus a few thousand reads fits comfortably, with KV alone.
4. **Flutter packages:** `flutter_riverpod` 3.5.0, `drift` 2.36.0, `fl_chart` 1.3.2, `flutter_local_notifications` 23.0.4 and `sodium` 4.1.5+1 are all recently published. `sqlcipher_flutter_libs` is end-of-life and `sodium_libs` is discontinued. Implication: use the `sqlite3` v3 hook with `source: sqlcipher` and depend on `sodium` directly. Riverpod codegen is optional.
5. **Google Play SMS policy:** Play lists "SMS-based money management" (budget tracking) as a reviewed exception for READ_SMS and RECEIVE_SMS. It requires a Permissions Declaration Form and approval. Play has no notification-listener-specific policy that I could find. Implication: SMS reading is possible but needs approval and may be rejected, so notification listening is the lower-friction path on Android. Even so, it falls under the general sensitive-data policy.

## 1. iOS Shortcuts Message automation

- Trigger exists and filters on **Sender** and **Message Contains** (both must match if both set): https://support.apple.com/en-sg/guide/shortcuts/apdd711f9dff/ios
- Apple lists Message among automations that "can be run automatically" (no confirmation). You turn off Ask Before Running and tap Don't Ask. Apple adds "you also may need to set individual actions to run automatically". It will not notify you when triggered: https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/ios
- "Allow Running When Locked" is a separate Privacy toggle on the same page.
- Older Apple Community posts (not primary) quote an earlier version of Apple's page that said Message could not run automatically, so this changed in some iOS release. I found no primary source for which one.
- The guide's version selector offers the Message trigger page from iOS 14 upward: https://support.apple.com/en-sg/guide/shortcuts/apdd711f9dff/ios. That only shows the trigger exists in iOS 14. It is not a minimum.
- Apple documents "Use another app's URL scheme" and "Intro to URL schemes" as topics: https://support.apple.com/guide/shortcuts/intro-to-url-schemes-apd621a1ac43/ios. I could not retrieve their text. No limits on URL length or scheme are stated.

## 2. Exchange-rate APIs

| | open.er-api.com (ExchangeRate-API open access) | fawazahmed0/exchange-api | Frankfurter v2 |
|---|---|---|---|
| Currencies | "165" claimed, 162 listed; live response had 166 rates. Includes EGP, VND, IDR | 337 keys in the live `usd.min.json` (includes crypto and metals). Includes EGP, VND, IDR | 200 in `/v2/currencies` (the homepage says 219 currencies plus 39 assets). EGP, VND, IDR present, with start dates 1994, 1998 and 1993 |
| Update | Once a day. The response carries `time_next_update_utc` | Daily | Rates "update throughout the day", mostly daily from each source |
| Historical | **No** on open access. Historical Data needs a paid plan (Pro or above) | **Yes**, `@YYYY-MM-DD` in the URL. Checked 2024-03-06: EGP, VND and IDR all returned | **Yes**, `/v2/rates?date=YYYY-MM-DD`, back to the 1990s for most currencies. Checked 2024-03-06: EGP, VND and IDR all returned |
| Attribution | **Required**: a link on the pages using the rates | None stated. Repo licence is CC0-1.0 | Not required, appreciated |
| Caching / redistribution | You may cache ("You're welcome to cache the data"). "You are, however, not allowed to re-distribute it". The Terms bar use in any product offering programmatic access to rates, and limit storage and re-use to the customer's own end use | None stated beyond CC0 | Free for commercial use. Provider endpoints stay subject to each provider's terms |
| Rate limits | Per-IP, HTTP 429 and a 20-minute block. Docs suggest hourly at most | "No Rate limits" advertised. No fair-use detail | No quotas, "rate-limited to prevent abuse" |

Sources:
- https://www.exchangerate-api.com/docs/free
- https://www.exchangerate-api.com/terms
- https://www.exchangerate-api.com/docs/overview
- https://www.exchangerate-api.com/docs/supported-currencies
- https://open.er-api.com/v6/latest/USD
- https://github.com/fawazahmed0/exchange-api
- https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.min.json
- https://frankfurter.dev/
- https://frankfurter.dev/docs/
- https://api.frankfurter.dev/v2/currencies
- https://api.frankfurter.dev/v2/rates?date=2024-03-06&base=USD&quotes=EGP,VND,IDR

Notes:
- For the three source types, the 2024-03-06 USD/EGP rate was 30.93 (fawazahmed0) and 30.901 (Frankfurter). Pick one source and don't mix them within a user's history.
- The ExchangeRate-API Terms say "Any aspect of any of the available Free Plans is subject to change at any time".
- fawazahmed0's README tells users to build a fallback between the jsDelivr and `currency-api.pages.dev` mirrors.
- Whether the Worker's cached rates count as "redistribution" under the ExchangeRate-API Terms is a judgement for that provider. The Terms reserve the decision to ExchangeRate-API and direct questions to support@exchangerate-api.com.

## 3. Cloudflare Workers free plan

- Workers: 100,000 requests/day, 10 ms CPU per invocation, 50 subrequests, 5 cron triggers per account, 10 ms CPU per cron invocation: https://developers.cloudflare.com/workers/platform/limits/
- Cron triggers run in UTC and changes can take up to 15 minutes to propagate: https://developers.cloudflare.com/workers/configuration/cron-triggers/
- KV free: 100,000 reads/day, 1,000 writes/day (distinct keys), 1 write/sec to the same key, 1 GB storage, 25 MiB value: https://developers.cloudflare.com/kv/platform/limits/
- R2 free tier exists, per month: 10 GB-month Standard storage, 1M Class A, 10M Class B, free egress: https://developers.cloudflare.com/r2/pricing/. That page does not say whether a payment method is required.
- Fit: one cron a day uses about 1 invocation and a few KV writes. A few thousand reads/day is under 5% of both the request and KV read limits. The 10 ms CPU limit is the one to watch: the fetch and JSON parse of a 337-key payload should be mostly I/O wait, but I did not measure it. Storing only the needed currencies reduces the risk.

## 4. Flutter packages (pub.dev, as of 2026-12-12)

| Package | Latest | Published | Status / caveats |
|---|---|---|---|
| flutter_riverpod | 3.5.0 | 2026-11-06 | Active. https://pub.dev/api/packages/flutter_riverpod |
| riverpod_generator | 4.0.10 | 2026-11-06 | Active. README calls it "an alternative" syntax and says plain Riverpod can be kept. I found no primary statement that it is now the recommended style: https://pub.dev/packages/riverpod_generator |
| drift | 2.36.0 | 2026-12-09 | Active (2.35.3 on 2026-10-23, 2.35.4 on 2026-11-08). Depends on `sqlite3 ^3.4.0`: https://pub.dev/packages/drift |
| sqlcipher_flutter_libs | 0.7.0+eol | 2026-02-15 | **End of life.** "Not used anymore, update to version 3.x of package:sqlite3". Don't add it: https://pub.dev/packages/sqlcipher_flutter_libs |
| sodium_libs | 4.0.1 | 2026-07-11 | **Discontinued**, replaced by `sodium`: https://pub.dev/packages/sodium_libs |
| sodium | 4.1.5+1 | 2026-11-24 | Active. Platforms: Android, iOS, Linux, macOS, web, Windows: https://pub.dev/packages/sodium |
| flutter_local_notifications | 23.0.4 | 2026-11-23 | Active. 23.0.0 needs Flutter 3.44.0, Dart 3.12.0 and Android `compileSdk` 37. Min iOS 13 and Android 7.0 since 21.0.0: https://pub.dev/packages/flutter_local_notifications/changelog |
| fl_chart | 1.3.2 | 2026-11-27 | Active (1.3.1 on 2026-11-09, 1.3.0 on 2026-10-21): https://pub.dev/api/packages/fl_chart |

Drift with SQLCipher: the `sqlite3` v3 upgrade guide says `sqlcipher_flutter_libs` "is no longer functional". Enable SQLCipher through the build hook in `pubspec.yaml`: https://github.com/simolus3/sqlite3.dart/blob/main/UPGRADING_TO_V3.md

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlcipher
```

`source: sqlite3mc` (SQLite3 Multiple Ciphers) is the documented alternative, and it also works on web. The key is still set per connection with `PRAGMA key`. A plain build treats unknown pragmas as a no-op, so a misconfigured build can write plaintext. Verify with `PRAGMA cipher_version`; this advice is from project write-ups and is not official, so check it yourself.

sodium API (https://pub.dev/documentation/sodium/latest/sodium/Crypto-class.html and https://pub.dev/documentation/sodium/latest/sodium_sumo/CryptoPwhashAlgorithm.html):
- XChaCha20-Poly1305 AEAD: yes, `aeadXChaCha20Poly1305IETF` on `Crypto`.
- `crypto_kx`: yes, `kx` on `Crypto`.
- Argon2id via `crypto_pwhash`: yes, `CryptoPwhashAlgorithm.argon2id13`, but in the **Sumo** API only.
- `crypto_scalarmult`: Sumo only (README API table).
- On web the Sumo build needs `dart run sodium:update_web --sumo` and `SodiumSumoInit.init()`.
- `SecureKey` wraps native memory and must be `dispose()`d.
- `SodiumInit.init()` no longer takes a library reference in v4.

## 5. Google Play SMS and Call Log policy

Source: https://support.google.com/googleplay/android-developer/answer/10208820

- The policy page lists "SMS-based money management", described with the example "apps that track and manage budget". The eligible permissions are READ_SMS, RECEIVE_MMS, RECEIVE_SMS and RECEIVE_WAP_PUSH. This is a use-case exception for apps that are not the default SMS handler. It is subject to Play review.
- Exception wording: Play "may provide a temporary exception" when "there's currently no alternative method to provide the core functionality".
- Apps must complete the Permissions Declaration Form in Play Console and resubmit it if their use of the permission changes.
- Budgeting apps "may not exfiltrate or share non-financial or personal SMS history of a user" (paraphrased from the page). Qirsh's end-to-end encrypted, local-first design suits this, but the declaration must say that SMS content stays on-device.
- Notification listener: the SMS page doesn't mention it. The broader sensitive-permissions page https://support.google.com/googleplay/android-developer/answer/16558241 doesn't mention `NotificationListenerService` either. Its general rules apply: access must be necessary for core functionality and limited to user-consented purposes. I found no Play-specific restriction or declaration form for notification listeners. This is a negative finding: I searched, but a policy elsewhere could still exist.

## Unresolved

- Minimum iOS version for the Message automation trigger and for running it without confirmation. Apple's current pages don't state it.
- Whether the Message trigger can pass the message text into an "Open URL" action. Apple does not document it. Also unconfirmed are any URL length limits and any confirmation prompt when a Shortcut opens a custom URL scheme. Test on a device.
- Frankfurter currency count: the homepage says 219 currencies plus 39 assets, while `/v2/currencies` returned 200 entries. The extra ones may be under `scope=all` (the docs say that scope includes legacy currencies), but that is unconfirmed.
- Whether fawazahmed0 has any fair-use terms or an SLA. The repo states none, and it is a community project served from jsDelivr and Cloudflare Pages.
- Whether the Worker's cache of ExchangeRate-API open-access rates is allowed under their "no redistribution" clause. Only the provider can decide.
- Whether `sodium` on Flutter builds the Sumo variant (needed for Argon2id and scalarmult) on Android and iOS by default. Check this with a small build before depending on it.
- Whether Riverpod's own docs now recommend codegen. The Riverpod docs site timed out, so only the pub.dev README was read.
- Drift's own encryption documentation page timed out, so the SQLCipher guidance above comes from the sqlite3 package's upgrade guide, not from drift's docs.
- Exact publish dates for sodium_libs 4.0.1 beyond the date from the pub.dev API, and the Play notification-listener question beyond the negative finding above.
