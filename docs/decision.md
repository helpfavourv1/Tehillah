# Decision log

Each entry records what was decided, why, and when. A change of plan is added as a new entry that supersedes the old one; old entries are never deleted. The master blueprint (Claude Doc "Tehillah Soccer — Master Blueprint") holds the full specification; this file holds the decisions that govern the build.

Status values: Accepted, Superseded, Open.

## ADR-001: Engine and language (Accepted, 2026-11-15)
Flutter with the Flame engine, Dart, one codebase, 2D, for Android and iOS. A 2D penalty shootout is achievable to a premium finish by one developer; 11-a-side 3D is not.

## ADR-002: Own chrome, no Material or Cupertino widgets (Accepted, 2026-11-15)
The app shell is `WidgetsApp` with its own component library (card, row, chip, primary button, section header, empty state). Flat filled surfaces, hairline borders, no elevation, no ripple, opacity-only press feedback. Reason: the look must belong to the product, not to a widget library.

## ADR-003: State management (Accepted, 2026-11-15)
`ValueNotifier` over immutable state, one provider per state domain, bound with `ListenableBuilder`. No `setState` for business logic. Services are built once in `main` and handed down through an `AppScope` inherited widget, with no global singletons.

## ADR-004: Layering (Accepted, 2026-11-15)
`lib/core` is pure Dart (no `dart:io`, no Flutter, no plugins) and is unit-testable on a plain VM. `lib/platform` implements interfaces declared in `core`. An architecture test fails the build if `core` imports anything else.

## ADR-005: Determinism (Accepted, 2026-11-15)
A match outcome is a pure function of the shot, the keeper roll and a seed. This allows headless balance simulation and an identical Daily Bread for every player each day.

## ADR-006: Scripture delivery (Accepted, 2026-11-16; supersedes the earlier "download everything on first install")
Curated verses for all 11 languages are bundled in the app. The full Bible is one compressed file per language on Cloudflare Pages, downloaded only when the user first uses the reader, with a Wi-Fi-only or Wi-Fi-and-mobile-data choice. Every pack is verified by SHA-256 and installed atomically. The reader language is independent of the app language. Full details are in the blueprint, section 5.

## ADR-007: Scripture sources (Accepted, 2026-11-16)
English BSB, Spanish RV1909, French LSG 1910, German Luther 1912, Portuguese (Brazil) Bíblia Livre, Arabic SVD 1865, Hindi Indian Revised Version 2019, Japanese Kougo-yaku 1954/55, Korean Revised Version 1961, Simplified Chinese CUV, Hebrew (Old Testament WLC, New Testament Modern Hebrew Bible). All text is extracted by script, never retyped. Open verification items: French provenance, Japanese public-domain status, Hindi notice re-read, Luther verse map, Korean empty verses.

## ADR-008: Ads and consent (Accepted, 2026-11-17)
AdMob with Google's sample IDs during the build; production IDs only when the owner supplies them. UMP is the consent platform and every ad request is gated on its `canRequestAds` result. A failed or offline refresh never overrides saved consent. A declined consent does not by itself stop requests; the app follows UMP's result and Google determines what is served. Where a required form is unanswered, no request is made. A Privacy choices row appears in Settings when UMP requires it. Ad SDK failure collapses the slot silently.

## ADR-009: Ad placement and frequency (Accepted, 2026-11-17)
- Banner: menu screens only, never in a match or the reader.
- Interstitial: only at natural breaks (the Result screen's Continue, and returning to the Journey map after a stage is cleared). Never during a kick or match, in the reader, onboarding, Settings or the purchase screen. Minimum gap 10 minutes, counted from the last interstitial or from app start. No daily cap and no session cap. Never in the very first session.
- Rewarded, always opt-in and never required for any unlock: extra Selah for the next match; streak rescue for one missed Daily Bread or Seven Days day; extra stones in Sling and Stone; retry a lost Journey match once.
- Sensitive ad categories are blocked in the AdMob console (owner step).

## ADR-010: Monetization (Accepted, 2026-11-17)
One non-consumable purchase, `com.zdmgold.tehillah.removeads`, removes the banner and interstitials. Rewarded ads remain available after purchase because they are opt-in. No unlock is ever sold. Restore purchase is always visible in Settings; the paywall is never a blocking modal.

## ADR-011: Audio (Accepted, 2026-11-17)
Sound effects (kick, goal, save, post, miss, whistle, Selah, tap) and one original menu music loop, both synthesized by script with a fixed seed so there is no licensing risk. Music has its own off switch in Settings.

## ADR-012: Remote flags (Accepted, 2026-11-17)
A static `flags.json` on Cloudflare Pages is read at launch with a timeout and cache. It can switch off ads, the reader download or a feature without a new build. If it cannot be reached the app uses built-in defaults. It carries no user data.

## ADR-013: Crash and diagnostic reporting (Accepted, 2026-11-17)
No analytics or crash-reporting SDK. A rotating local log is kept on the device and the user can email the debug lines to support from the error screen or Settings. This keeps the privacy label minimal.

## ADR-014: Translation review (Accepted, 2026-11-17)
The ten non-English interface languages are drafted and checked by Claude with a back-translation to English shown side by side for every string in every language. No separate reviewer is used after the build. Because no native-speaker review takes place, each language is recorded here as "unreviewed by a native speaker" and the store listing makes no claim otherwise. The back-translation reports are kept in `docs/l10n_review/`.

## ADR-015: Rating prompt (Accepted, 2026-11-17)
One rating prompt, after a stage win, never after a loss.

## ADR-016: Store category (Accepted, 2026-11-17)
Games, Sports. The store listing leads with the game; the Bible reader is a secondary feature.

## ADR-017: CI model (Accepted, 2026-11-17)
The light check (`check.yml`) runs on every push to any branch and never builds an app or signs anything. Builds and emulator runs are `workflow_dispatch` only, with no push trigger ever. Each batch goes to `ci-analyser` first; only a green commit goes to `main`.

## ADR-018: Toolchain pin (Accepted, 2026-11-17)
Flutter 3.47.9 stable (Dart 3.13.7) is pinned exactly in CI and was confirmed to install on the runner by the bootstrap workflow on 2026-11-17 (the newer 3.50.0 was released days earlier and is not used for a pin). The pubspec Dart constraint is recorded in batch p1d. The pin is never floating `stable`.

## ADR-019: Repository visibility and license (Accepted, 2026-11-17)
The repository is public during the build so CI minutes are unmetered, and is changed to private after the build. No license file is added, so the code is all rights reserved. The in-app licenses screen is separate and lists every third-party and scripture notice. Note: GitHub's free plan meters private-repository Actions minutes, so manual builds after the switch use that quota.

## ADR-020: Language set (Accepted, 2026-11-15)
en, es, fr, de, pt_BR, ar, hi, ja, ko, zh_Hans, he. Arabic and Hebrew are right-to-left through `Directionality`. Layouts use start and end, never left and right.

## ADR-021: Content rules (Accepted, 2026-11-15)
No depiction of God, Jesus, angels or saints in art or animation. Misses are met with encouragement. No luck mechanics and no claim that prayer or Selah gives a spiritual or competitive advantage. Opponents are fictional. Audience 13 and over.

## ADR-022: Fonts (Accepted, 2026-11-18)
Two open-license (SIL OFL) Latin faces are bundled: Inter and Source Sans 3. Working assignment, to be confirmed before batch p1d: Inter for the brand, buttons and menus; Source Sans 3 for verse and reader text. Arabic, Hindi, Japanese, Korean, Chinese and Hebrew use the platform's system fonts. Measured Latin web-format sizes for four weights: Inter 97 KB, Source Sans 3 63 KB; the in-app TrueType files will be larger and are measured in p1d.

## ADR-023: Platform manifests (Accepted, 2026-11-18)
- Android permissions, each tied to a capability in the blueprint: INTERNET and ACCESS_NETWORK_STATE (ads, pack download, connectivity check), com.google.android.gms.permission.AD_ID (ads), POST_NOTIFICATIONS (opt-in Daily Bread reminder, requested at the time of use), VIBRATE (haptics). RECEIVE_BOOT_COMPLETED and the notification receivers are added in the batch that pins the notification plugin, after its documentation is read.
- Android `queries` allow https links and mailto (license links, support email). iOS `LSApplicationQueriesSchemes` mirrors this.
- Android `allowBackup` is off so local progress is not restored into an inconsistent state on another device.
- AdMob app IDs are Google's documented sample IDs, taken from Google's official `google_mobile_ads` example project (Android `ca-app-pub-3940256099942544~3347511713`, iOS `ca-app-pub-3940256099942544~1458002511`). They are replaced by production IDs only when the owner supplies them.
- iOS: `NSUserTrackingUsageDescription` and 50 `SKAdNetworkItems` taken from Google's AdMob iOS privacy-strategies page on 2026-11-18. The list is re-checked against Google's page and the SDK version when the iOS build is first run.
- iOS `PrivacyInfo.xcprivacy` is registered in the Xcode project resources. It declares tracking (the app asks for tracking permission), no tracking domains and no collected data types of its own (the ad SDK ships its own privacy manifest), and the UserDefaults required-reason API (CA92.1) for settings. The App Store Connect privacy answers are written separately in `store_submission/DATA_BACKING.md` (batch p7c).
- Android release signing reads `android/key.properties`, written by the release workflow from secrets and never committed. Without it the build falls back to the debug key; the release workflow (batch p7b) fails if the file is missing so an unsigned-by-intent release can never ship.
- The iOS project could not be compiled on the Linux runner; it is first built by Codemagic.

## ADR-024: Orientation and device range (Accepted, 2026-11-18)
Portrait and landscape are both supported on every screen and in the match. The Redmi A5 is the cheapest test target, not the only supported device, so layouts must also work on larger phones, tablets and foldables. The emulator runs in batch p6c cover both orientations. The generated Android and iOS projects already allow both and stay that way.

## ADR-025: Website (Accepted, 2026-11-18)
A hand-written static site in `website/` with no build step and no shared code with the app, live at https://tehillah.helpfavourv1.workers.dev (Cloudflare, connected by the owner). Pages use clean URLs: `/support` and `/privacy`. It loads no third-party scripts, fonts or cookies: Inter is self-hosted (SIL OFL, license text included). Colors follow the app's light and dark tokens. `_headers` sets security headers and a content-security policy on every response, long immutable caching for fonts and versioned Bible files, and short caching for the manifest and flags file. The home page shows the Google Play and App Store badges, cropped from the owner's image; they are not linked until the store pages exist (the Play URL will be `https://play.google.com/store/apps/details?id=com.zdmgold.tehillah`; the App Store link needs the numeric ID Apple assigns). `tools/check_website.py` runs in the light check and fails on broken local links, missing assets or missing page basics.

## ADR-026: Legal pages (Accepted, 2026-11-18)
Only a short privacy policy and a support page exist. There is no terms page, because the owner states the free game carries no obligations to anyone. The policy is kept short and states only what the app does (ads and consent, local data, store payments, downloads, notifications, age 13+). The support email address appears only on the support page; every other page links to the support page instead. The policy names no publisher or legal entity because none was supplied. The store privacy forms still need the privacy policy URL, which is the `/privacy` page.

## ADR-027: Dependencies and icon set (Accepted, 2026-11-18)
Exact-pinned dependencies resolved on a runner (see `docs/dependencies.md`). Icons come from the Phosphor bold icon font (MIT), bundled as a 49-icon subset because the `phosphor_flutter` package 2.1.0 does not compile on Flutter 3.47.9 (it extends `IconData`, which is now final). The font's stroke is 24/256 of the icon size (2.25 px at 24 px, about 2.06 px at the 22 px interface size), inside the 2.0 to 2.25 stroke rule. One `AppIcon` widget and one alias file (`icon_aliases.dart`) are the only places the icon set is named. Icons that imply direction mirror in right-to-left layouts; every other icon keeps its orientation. The reminder is scheduled inexactly, so no exact-alarm permission is needed.

## ADR-028: Batch p1d scope change (Accepted, 2026-11-18)
`core/errors/app_error.dart` moves from p1f to p1d because the global error handler needs it. The demo `main.dart` and counter test from the generated project are removed; the real `main.dart` arrives in p6a, so the app cannot be built before then. `GlobalErrorHandler` is instance based and takes a log sink, so it is testable and needs no singleton.

## ADR-029: Fonts bundled (Accepted, 2026-11-18)
Four Inter weights (400, 500, 600, 700) and two reading weights (400, 600) as Latin TrueType subsets. The reading face is Source Sans 3 renamed to "Tehillah Reading Sans" because its license reserves the original name for unmodified copies. No italics are bundled. Other scripts use system fonts.

## ADR-030: Match domain models (Accepted, 2026-11-19)
Changes from the blueprint tables for batch p1e, each made so the later logic is simpler and cannot disagree with itself:
- `ShotParams` has four values, not three: `direction` and a new `elevation` (0 ground, 1 crossbar) plus `power` and `curve`, because wide and high misses and the low-shot and high-shot gear effects need a vertical aim.
- The keeper has six places to go (`KeeperDive`: left, centre or right, low or high).
- An opponent carries its `KeeperProfile` directly instead of a profile id, so a `MatchConfig` is fully self-contained for replay. A new `MatchSide` enum (player, opponent) covers Watchman, where the opponent kicks.
- `MatchState` stores counts and scores; whose turn it is and the sudden-death flag are derived from the counts, never stored. A saved state whose counts do not alternate is rejected as corrupt.
- Ball and gear effects are data: one `StatMods` value of additive fractions per item, plus a `GearSpecial` rule for the three effects that are rules (reveal tendency, post to goal once per match, Selah never empties). Unlock thresholds are in lamps (`unlockLamps`) so `progression_rules` reads them from the catalog.
- The stage catalog builds 48 fictional opponents (four per stage) from fixed tables, with no randomness, so the catalog is identical on every device. Boss stages are 6 and 12. All numbers are tuning starting points for the balance simulation in p2b.
- `core` models have no `package:meta`/`equatable` dependency; equality, hashing and copyWith are written by hand, and every `fromJson` throws `FormatException` on bad data so the storage layer can recover.

## ADR-031: Progress, settings and scripture models (Accepted, 2026-11-19)
Batch p1f decisions, adjusting the blueprint tables:
- `Progress` holds everything the blueprint puts in the one JSON file (stars per opponent id, lamps per stage, announced unlocks, achievements, Daily Bread history, bookmarks, highlights) plus the last loadout, running statistics (`ProgressStats`, which the fruit achievements read), a session count (so interstitials never show in the first session), a rating-prompt-shown flag and the current Seven Days run. `schemaVersion` is 1. Missing fields in an older file read as defaults; wrong types or out-of-range values throw `FormatException` so the codec can fall back to the backup. A file with a newer `schemaVersion` is parsed but the codec (p2c) treats it as read-only. Equality compares the canonical saved form (sorted).
- `SettingsModel` reads forgivingly: a bad field falls back to its default and the other settings are kept. Defaults: theme follows the system, reader light, flick input, sound, music and haptics on, reminders off with the time at 18:00, reader text scale 1.0 (range 0.8 to 2.0), packs on Wi-Fi only. Language codes are the ARB codes (`pt_BR`, `zh_Hans`).
- `BiblePack` and `PackManifest` fix the file shapes the p2a tools must write: pack `{schemaVersion, language, translationId, source, license, books{OSIS id: [[verse text]]}}` and manifest `{schemaVersion, packs[{language, translationId, version, url, bytes, sha256, noticePath}]}` with sha256 as 64 lowercase hex digits. Pack verse numbers are the language's own; `VerseRef` (`Book.chapter.verse`, OSIS ids for the 66 books) is the canonical key and the verse-number map (p2c) converts between them.
- Achievements are data: nine fruit entries, each a rule (`AchievementRule`) and a threshold: love 10 wins, joy 50 goals, peace 3 clean sheets, patience 3 sudden-death wins, kindness 10 keeper saves, goodness 6 lamps, faithfulness 7-day Daily Bread streak, gentleness 10 three-star matches, self-control 9 goals in a row. Thresholds are starting values.
- A `LicenseNotice` covers scripture sources, fonts and icons alike, so the licenses screen has one list.

## ADR-034: Pure game logic (Accepted, 2026-11-21)

Batch p2b. Everything below is pure Dart in `core/logic` and `core/input` and is tested on a plain VM.
- Randomness is `SeededRng` (mulberry32). A match forks three streams from its seed (`shot`, `keeper`, `shooter`), and `ShotResolver` always reads the same 14 numbers per kick, so adding a rule never shifts later kicks and a match replays exactly.
- A shot resolves to goal, saved, post, wide or high from aim error (grows with nerve and with power above the ideal 0.78), curve, wind, the six-cell goal grid and the keeper's dive coverage. Save chance is the keeper's skill (60% reaction, 40% reach). Constants were tuned against a Python twin and are held by `balance_simulation_test` (reference player wins about 91% of stage 1 and about 30% of stage 12; no ball above 62% at stage 12).
- The keeper picks a dive from its tendency table; on later stages it blends in the player's own aimed-cell history. The shooter AI (Watchman) and the defender in Sling and Stone scale with difficulty.
- Nerve rises with pressure (sudden death, trailing, boss) and falls with a goal or Selah; Selah charges, Shield, Belt and Helmet are rules in `MatchRules`/`MatchEngine`.
- Daily Bread uses the starter loadout so every player faces the identical challenge. Sling and Stone gives 7 stones for 5 targets; 3, 4 and 5 hits earn 1, 2 and 3 stars.
- Input strategies only emit `ShotParams`; flick and timing bar share one interface.

## ADR-035: Ports, saving and the reader index (Accepted, 2026-11-21)

Batch p2c, adjusting the blueprint.
- **Ports.** `core/ports` declares one small interface per adapter: storage, log, ads, consent, billing, notifications, audio, haptics, share, connectivity, url, pack download and flags. Two ports not in the blueprint table were added (`UrlPort`, `FlagsPort`) because p2d and p2e already list adapters for them. Every port is plain Dart (`Future`/`Stream`) and has an in-memory fake in `test/fakes`.
- **The banner widget.** `AdsPort` exposes only the banner's state and height. The SDK's banner widget cannot be named in `core`; the platform layer will hand the slot a builder through `AppScope` in p2e/p3b.
- **Progress file.** Envelope `{format, sha256, payload}` where the payload is the progress JSON kept as a string, so the checksum is over exact bytes. `Migrator` runs numbered steps from the stored version to the current one, refuses gaps when it is built, and flags a newer version as read-only. `ProgressStore` is the single load/save path: a damaged main file uses the backup, two damaged files start clean with a one-time notice, a newer file is read but never replaced, and a read that throws blocks writes until a load succeeds, so good data is never overwritten by an empty save. A failed write returns a `StorageDegradedError` (warning banner); the app keeps working from memory.
- **Consent.** `ConsentTracker` implements the blueprint rule: a completed refresh is honored, including a decline or withdrawal; a failed refresh never replaces the last saved state, so saved permission survives an offline launch, and with nothing saved ads stay off.
- **Flags.** Every remote flag defaults to on; a missing or mistyped value falls back to on.
- **No verse-number map.** ADR-032 keeps each pack in its own numbering and limits curated verses to chapters whose verse counts agree in all 11 languages, so a canonical reference opens the same verse in every pack. `verse_number_map.dart` and `verse_maps.py` are therefore not built. Bookmarks and highlights carry the language they were saved in and are shown in that language's reader.
- **Verse repository.** Parses `curated.json` and the eleven text files and fails if any language lacks any verse, has an unknown id, or names another language. `forMoment` is deterministic in its seed and skips recently shown ids unless nothing else fits.
- **Reader index.** One inverted index per installed pack. Text is folded (case, Latin accents, Hebrew and Arabic vowel marks); Chinese, Japanese and Korean runs are indexed as overlapping character pairs and verified for adjacency; other words match from three letters as word starts. A synthetic 31,000-verse pack is searched under 250 ms in CI (the target on device is under 50 ms; checked on the emulator in p6c).

## ADR-036: Consent, ads, billing, packs and flags adapters (Accepted, 2026-11-22)

Batch p2e. Platform adapters behind the p2c ports.
- **Consent** (`ConsentService`): Google's User Messaging Platform. `refresh()` updates consent information, shows the form only when the platform says one is required, then reads status, `canRequestAds` and privacy-options requirement. It throws when the update fails so `ConsentTracker` keeps the saved state. A debug geography and test device IDs can be passed for the region tests before release.
- **Ads** (`AdService`): every method first asks a `mayRequest` callback (consent allows, ads not removed, flag on), so the SDK is not even initialized before consent. SDK failures become "no ad" plus a log line. The banner is anchored-adaptive, is exactly its ad's height, and `buildBanner()` returns null (zero height, nothing drawn) unless an ad is ready. The app content rating is capped at teen. Ad units are Google's sample IDs (`AdUnitIds.production` is false) until real IDs are supplied.
- **Billing** (`BillingService`): one non-consumable, `com.zdmgold.tehillah.removeads`. On launch it replays the store's purchases; a purchased or restored event means owned, and the last owned answer is remembered so an offline launch still shows the purchase. An empty answer to a restore the app itself started is the signal that the store holds no purchase (refund), and only then is ownership removed. The rules are the pure function `entitlementAfter`, tested without a store.
- **Packs** (`PackService`): download to `{lang}.part`, one automatic resume with a Range request, SHA-256 check against the manifest, a parse check, then an atomic rename; any failed check discards the file. A language counts as installed only when the pack, notice and meta files are all in place. Requests ask for no content encoding so Cloudflare cannot change the bytes under the hash. Parsing an installed pack runs in a background isolate.
- **Flags** (`FlagsService`): 6 second timeout; a good answer is cached; text that is not a JSON object is ignored and never overwrites the cache; with no answer and no cache every flag is on. `website/flags.json` ships with everything on.
- **Config** (`AppConfig`): the website origin, manifest and flags URLs, support email and product ID live in one file.
- **Network errors**: no connection or a timeout is a user-recoverable error (retry); anything else the server or transfer did is a system-recoverable error.

## Open items

| Item | Status |
| --- | --- |
| iOS permission and app-name strings in the 11 languages (InfoPlist.strings) | Added in batch p6b |
| Cloudflare Pages URL | Pending, owner supplies after batch p1c |
| Launcher icon | Several concepts will be submitted for the owner to choose from before batch p7a |
| Apple team ID and App Store Connect key | Pending, needed only for the iOS release build |
| AdMob production IDs | Pending |

## ADR-032: Scripture sources and packs

Status: accepted.

- Eleven Bibles, one per app language, all from sources whose licence permits redistribution: BSB, RV1909, LSG1910, Lutherbibel 1912, Bíblia Livre (CC BY 4.0), Smith and Van Dyck, Hindi IRV (CC BY-SA 4.0, FreeBiblesIndia), Kougo-yaku, KRV 1961, CUV Simplified, WLC plus Modern Hebrew Bible. Exact files, commits and SHA-256 hashes are pinned in `tools/scripture/sources.json`.
- Every text change is a named rule in `corrections.json`; the builder logs how many verses each rule touched and fails if a rule touches nothing. Nothing is edited by hand in a pack.
- Packs keep each language's own chapter and verse numbering. The reader navigates by the pack's own structure. Chapters whose numbering differs between languages (about 15 to 160 per language, mostly textual-variant differences in the New Testament and Hebrew/German/French Old Testament) are not mapped; the curated verses used in play are limited to chapters with the same verse count in all 11 languages.
- Gaps in a source (about 17 verses in Japanese and Korean, 16 in English, 10 merged verses in Hebrew) stay as empty verses; the reader hides them.
- Some sources place a psalm's superscription inside verse 1 (Spanish, French, Portuguese). Curated verses avoid affected verses.
- Hebrew spacing before the sof pasuq is normalised; cantillation marks are not present in the supplied text.
- CI runs `verify_packs.py` on every push (hash, size, book order, verse count range, spot checks).

## ADR-033: Curated verses

Status: accepted.

- 169 verses are bundled for play moments: miss 46, goal 31, selah 29, win 37, daily 52 (a verse may suit several moments). Chosen for accuracy and fit: comfort after a miss, thanks after a goal, calm at the pause, humility and perseverance at a win, steady daily encouragement.
- Candidates are listed in `tools/scripture/curated_refs.json`; `build_curated.py` keeps one only if its chapter has the same verse count in all 11 languages, no language has a blank, quotation marks balance, it starts a sentence in English and it fits a card (English 200 characters, any language 260). 66 of 235 candidates were dropped by those checks. Four more were excluded by hand with the reason recorded in the file: Gal 5:22–23 and 1 Pet 4:8 (languages split the verses differently), Ps 37:4 (could be read as a promise of winning).
- No verse is chosen as a promise of winning matches.
- Bundled as `app/assets/verses/curated.json` (id, ref, moments) plus `{lang}.json` (id to text). Text is copied from the packs unchanged.

## ADR-037: Providers (p3a)

- **One writer per file.** `SettingsProvider` is the only writer of the settings key; `ThemeProvider` and `LocaleProvider` are thin views that follow it and save through it, so there is one source of truth. `ProgressProvider` is the only writer of the progress file; loadout, bookmarks and achievements save by calling its `update`.
- **Write queue.** A change is applied in memory first and saved afterwards. Writes never overlap and the newest value always wins. A failed write never loses the change: the provider flags it (banner), keeps working from memory and writes again on the next change or on Retry.
- **Safe by construction.** Updates before `load` are ignored and logged, so a default can never overwrite a saved file. A read-only or unreadable store switches saving off and shows the same warning.
- **Achievements and unlocks** are computed inside `applyMatch` / `applyDaily` and returned to the caller (`MatchRecorded`), so the result screen can show them and the file is written once.
- **Entitlement.** Only `EntitlementStatus.owned` sets `adsRemoved`; `unknown` and `pending` keep ads. A restore shows progress until the store answers or 20 seconds pass.
- **Language.** Device languages resolve to the eleven shipped codes (`pt` to `pt_BR`, any `zh` to `zh_Hans`, `iw` to `he`); a manual override always wins. The reader language is separate.

## ADR-038: Feature providers (p3b)

- **One ad decision.** The rules live in `core/ads/ad_policy.dart` as pure functions and are tested as a truth table; `AdProvider` only gathers inputs and drives the ad port. Banner and interstitial need consent, the remote switch and a store answer of "not owned" (unknown or pending requests nothing, so a buyer never sees an ad flash up). An interstitial never shows in the first session and at most once per ten minutes. Rewarded stays available after Remove Ads but still needs consent and its switch.
- **The slot has no height unless an ad is ready.** `bannerHeightDp` is zero whenever the banner is hidden, loading, failed, withdrawn, removed, or the keyboard is open.
- **Daily Bread** uses the device's own calendar day. Reminder text is passed in by the screen because it is localized. On launch a revoked notification permission switches the reminder off.
- **Packs** never download until asked. The provider checks the remote switch, then connectivity (Wi-Fi only fails with `pack.needs_wifi` so the prompt can offer mobile data), then fetches the list and streams progress; every failure becomes a state with an error code.
- **Reader** reads the installed pack for the reader language and remembers the place per language. The search index is built on first search. It follows language, install and text-size changes.
- **Bookmarks and highlights** live in the career file and are written through `ProgressProvider`. Choosing a verse's current highlight colour again removes it.
- **Match** wraps the engine and ignores any call that does not fit the current prompt, so the engine's StateError can never reach the UI. Boss stages (6, 12) are applied in Journey.
- **`AppScope`** carries one `AppServices` container built in `main`; there are no singletons.

## ADR-039: Component library (p4a)

- **One press behaviour.** `Pressable` gives every control a 48 by 48 hit area, button semantics, a keyboard focus ring and opacity or scale feedback (never a ripple). A null `onTap` disables it. Each component picks its own feedback: card and chip fade to 0.7, row tints, button scales to 0.97 and darkens.
- **Six components, no copies.** `AppCard`/`CardSurface`, `AppRow`, `AppChip`, `PrimaryButton` (with `SecondaryButton` and `DestructiveButton`, all filled, never outlined), `SectionHeader`, `EmptyState`, plus `IconChip` (40 inside 48) for every toolbar action.
- **Brand once.** `BrandWordmark` takes its text from the caller; `NavBar.brand` is used on the home screen only, inner screens use `NavBar.back`.
- **Screen shape.** `ScreenFrame` handles the safe area, caps content at 640 wide, and removes the bottom slot entirely while the keyboard is open; the content makes room for the keyboard once.
- **Large text.** Rows and cards wrap rather than clip; at 3.1x text they grow and the screen scrolls. Tests render at 3.1x in left-to-right and right-to-left.
- **Visual gate.** Gate 2 (a screenshot on the cheapest-device profile against a reference app) needs the emulator workflow built in p6c; until then these components are verified by code and widget tests only.

## ADR-040: Feature widgets (p4b)

- **Widgets take state, not services.** `AdSlot` reads a `ValueListenable<AdState>` and reports its width and the keyboard state through one callback; `EntitlementBadge` reads a `ValueListenable<Entitlement>`. Screens wire them to the providers, so the widgets test with a plain `ValueNotifier`.
- **Ad slot spec.** Banner height plus 8 above, 8 below and a hairline on top while a banner is ready; in every other case (loading, failed, no consent, purchased, keyboard open, zero height) the slot is zero height and draws nothing.
- **Verse direction.** A verse keeps the direction of its own language (`directionForLanguage`), so Hebrew or Arabic text reads right to left under any interface language.
- **Meaning never rests on colour.** The nerve meter, stars, banners and switches pair colour with an icon, words, a percent value or thumb position, and expose it to screen readers.
- **One banner face.** `BannerSurface` backs both `FeedbackBanner` (live region, auto-hides after 3 s, 6 s for failures, dismissible) and `WarningBanner` (persistent, optional Retry). Every action reports through `FeedbackProvider`; a newer message restarts the time and an old timer never clears it.
- **Sheets and dialogs** are plain modal routes (no Material): sheet 20 top radius, 400 ms ease-out up and 280 ms down; dialog 16 radius, fade; both instant under Reduce Motion, both keep clear of the keyboard and safe area and scroll when tall.
- **Fatal fallback.** `ErrorStateView` is a full-screen surface with plain words, a filled Retry, a report button and an optional short code.

## ADR-041 — The match world, input layers and controller (p4c)

**Decision.** The pitch is a Flame world that only draws results the rules have already decided.
`MatchProvider` decides a kick at once; `MatchController` then plays that `KickRecord` through
`MatchWorld`, closes input while it plays, reopens it when it ends, kicks for the computer after a
short beat, and reports the match finished once, after the last kick's animation.

**Why.** Rules stay pure and testable without a renderer; the picture can be skipped, paused or
replayed without changing a result; input can never land mid-kick.

**Consequences.**
- Perspective comes from one `PitchProjection`; the scene, zone grid and dive layer all ask it, so
  touch targets sit exactly where the goal is drawn. Zones shorter than 48 grow away from the goal's
  middle so none overlap.
- The HUD is held to a 1.6x text ceiling over live play (the same facts are spoken through
  semantics); every other screen follows the system size in full.
- Gate 2 (screenshot against a reference app) cannot run until the emulator workflow in p6c;
  figure scale, shooter placement and camera values are verified by geometry tests until then.

## ADR-042 — Screens take data, labels and callbacks (p5a)

**Decision.** Screens do not read `AppScope` or the localizations class. Each one takes its data
(plain values or a `ValueListenable`), a labels object holding every string it shows, and callbacks
for every way out. The router built in p6a is the only place that reads providers, builds the labels
from `AppLocalizations`, and decides what each callback does.

**Why.** Screens test with plain values instead of a full `AppServices`; the literal-string check in
p6a stays trivial because no screen contains text; and navigation lives in one file.

**Consequences.**
- Home, stage intro, loadout, match and result screens exist (p5a). Home also carries an
  Achievements card so that screen is reachable.
- The match screen starts nothing: the caller starts the match on `MatchProvider`, owns the
  `TehillahGame` and `MatchController`, and learns the outcome through `onFinished` / `onQuit`.
  System back opens the pause sheet; it never leaves the match by accident.
- The result screen runs `beforeLeave` (the interstitial's natural break) once, before either
  leaving button, and ignores taps while it runs. The rewarded "retry" offer is opt-in and is not a
  leave. At text sizes above 1.3x the buttons scroll with the content instead of staying fixed.
- The match HUD is held to a 1.6x text ceiling over live play (ADR-041); other screens follow the
  system size in full.
- Open: the Sling and Stone mode has rules (`mode_rules.dart`) but no gameplay screen in the batch
  plan. It needs one, decided with Ak before p5b.
- Open: the once-only rating prompt after a stage win is wired in the router (p6a), not in a screen.

## ADR-043 — Plan amendments from the p5a gap audit

**Method.** After p5a every row of the blueprint's capability matrix (section 3), monetization
(section 7) and manifest (section 10) was checked against the code on main, together with every
decision recorded since. Phases 1 to 4 match the manifest file for file. These gaps were found; none
is dropped.

| # | Gap | Resolution | Batch |
|---|---|---|---|
| 1 | Sling and Stone has rules (`SlingAndStone`) but no round state, no world drawing, no input, no screen, and nothing records its result | Core round state machine, world, controller and screen; result recorded as best stars | p4d, p4e, p5b |
| 2 | Jericho has round rules but nothing remembers how far the run got | Persist the run (rounds cleared, walls down) | p4d |
| 3 | Of the four rewarded ads you chose, only "retry a lost Journey match" has a place to live | Extra Selah, streak rescue and extra stones get their rules and hooks | p2f |
| 4 | Rating prompt: a `ratingPromptShown` flag exists, but no port, adapter, dependency or trigger rule | `RatingPort`, store adapter, once-only rule after a stage win, never after a loss | p2f |
| 5 | The crash report ("email the local debug lines") and "delete downloaded Bibles" are decisions with no named screen row | Explicit rows in Settings | p5d |
| 6 | The menu loop is built in `AudioService` but nothing starts or stops it | The router starts it on menu screens and stops it in a match | p6a |
| 7 | An update prompt (blueprint section 24) was never decided | Not built; listed for you to decide before p7c | p7c |

**Defaults chosen (change any of them by saying so).**
- Sling and Stone: seven stones, five targets (existing rules); stars 3 / 2 / 1 for 5 / 4 / 3 hits;
  unlimited replays with a new seed each time; the best stars are kept. It uses the same two input
  schemes as a kick.
- Extra stones: one rewarded ad per round adds three stones.
- Extra Selah: one rewarded ad per match adds one Selah charge before the first kick.
- Streak rescue: when exactly one day was missed, one rewarded ad restores it; at most once per
  calendar week.
- Progress schema moves to the next version with a migration, a codec test and a newer-version
  read-only test, as every earlier change did.

**Revised order from here.** p2f (rating, reward rules) -> p4d (sling and Jericho core, progress
migration) -> p4e (sling world and controller) -> p5b (journey map, modes, mode intro, sling screen,
Daily Bread, achievements) -> p5c -> p5d -> p6a -> p6b -> p6c -> p7a -> p7b -> p7c. The three new
batches extend phases 2 and 4 and land before any phase 5 screen depends on them.

## ADR-044 — Rating, rewards and update prompt (p2f)

**Decision.** Three behaviours get their rules and adapters before any screen uses them.
- **Rating.** `RatingRules.shouldPrompt` allows the store's rating dialog once per install, right
  after a stage is cleared, never after a loss. `RatingPort` is implemented by `RatingService`
  over `in_app_review` 2.0.11; a failure or an unavailable dialog just answers false.
- **Rewards.** `RewardRules` holds the four opt-in rewarded-ad uses. Extra Selah is one pause per
  match through `MatchConfig.bonusSelah`. Streak rescue restores the one missed day (yesterday
  missing, the day before played), at most once per Monday-to-Sunday week, recorded in
  `Progress.rescuedDays`, which counts toward current and longest streak. Extra stones is three,
  used by Sling and Stone. Retry-a-lost-match already has its button on the result screen.
- **Update prompt.** `UpdateRules.shouldPrompt` is true when `flags.json` names a newer
  `latestBuild` than `AppConfig.buildNumber` and the user has not said "not now" to that build
  (`SettingsModel.dismissedUpdateBuild`). It is soft and never blocks play. A test keeps
  `AppConfig.buildNumber` equal to the number after the plus in `pubspec.yaml`.

**Schema.** Progress moves to version 2 with a 1 to 2 migration. The new fields (`rescuedDays`,
`jerichoCleared`, `jerichoCompletions`, `slingBest`, `slingPlays`) are optional on read, so the
step changes only the version; an older app reading a version 2 file treats it as read-only. The
Jericho and Sling fields are used from p4d.

**Open for Ak.** The update link exists only for Android (`AppConfig.playStoreUrl`). The iOS link
needs the App Store ID, which exists only after the app is created in App Store Connect; until
then the prompt does not appear on iOS. To announce a release, set `latestBuild` in
`website/flags.json` to the new build number.

## ADR-045 — Sling round and Jericho run rules (p4d)

**Decision.** `SlingRules` is pure Dart and immutable. A round starts with 7 stones and 5 seeded
targets. A throw takes a `ShotParams` and the seconds since the round began; when a stone covers
several targets, the smallest not-yet-hit target takes it. A target is hit once. The round ends
when stones run out or every target is hit. After a round that ended short, a rewarded ad may add
3 stones once (`addExtraStones`). Stars come from `SlingAndStone.stars` (5 hits 3, 4 hits 2, 3
hits 1).

**Progression.** `ProgressionRules.recordSling` counts plays and keeps the best stars.
`recordJericho` accepts only the next round in order. Winning rounds 1 to 6 advances the run;
winning round 7 counts a completion and starts a new run.

**Open for Ak (default chosen).** A Jericho loss sends the run back to round 1. If you would
rather a loss only repeats the same round, it is a one-line change in `recordJericho`.

## ADR-046 — Sling world, aim and controller (p4e)

**Decision.** Sling and Stone gets its own scene, built from the same parts as the match.
- **Shared base.** `SceneGame` holds the palette and perspective; `TehillahGame` and the new
  `SlingGame` extend it, and `SceneLayer` asks `SceneGame`, so Pitch and GoalFrame serve both.
- **World.** `SlingWorld` holds the round clock, the stone in flight and which targets have
  fallen. The clock and stone move only while `running`. Targets are drawn on the goal plane as
  ellipses of `r * halfGoal` by `r * goalHeight`, the exact region the rules count as a hit. A live
  target is a filled disc with rings; a hit target is a hollow ring with a tick (shape, not colour).
- **Aim.** `SlingAimLayer`: press, drag the crosshair, lift to throw. The crosshair sits 56 px above
  the finger so the finger never hides it. Aim is converted by the same projection the scene uses.
- **Controller.** A release asks the rules about the moment the stone will arrive (clock plus
  0.3 s), so the picture always agrees with the rules. The published state updates when the stone
  lands, so the numbers never run ahead of it. Input is closed during flight, pause and after the
  round; `onFinished` fires after the last stone lands, and again after rewarded extra stones.

**Open for Ak.** Stone flight is 0.3 s and the crosshair lift is 56 px; both are tuning values
to adjust after you try Test APK 1.

## ADR-047 — Journey map, modes and achievements screens (p5b-1)

**Decision.**
- **Journey rules (defaults, Ak can change).** Stage 1 is open from the start; each later stage
  opens when the stage before it has its lamp. Within a stage, a round opens when the round before
  it has at least one star. Tapping a stage starts `suggestedRound`: the first round with no star;
  if all have one, the first below three stars; if all are perfect, round 1. The Home "Continue"
  button uses `nextJourneyMatch`: the first stage without its lamp and its suggested round.
- **Screens.** `JourneyMapScreen` (twelve stage cards: lamp, padlock with the reason, or round
  progress; locked stages ignore taps), `ModesScreen` (every mode, locked ones show how to open
  them), `AchievementsScreen` (nine fruit; earned ones show a check, others show progress capped at
  the target). Status is always told by icon and text, never colour.
- **No separate mode-intro file.** The blueprint listed `mode_intro_screen.dart`. `StageIntroScreen`
  now takes an optional opponent, optional rules lines and a rules header, so one screen serves
  Journey, Friendly, Watchman, Jericho, Seven Days and Sling and Stone (no opponent). A second
  screen would have duplicated it.

## ADR-048 — Daily Bread and Sling and Stone screens (p5b-2)

**Decision.**
- **Daily Bread screen.** Opponent, facts, today's result (once played), the streak, a seven-day
  strip (won, played, restored, missed, today; each chip has an icon and a spoken state), the
  streak-rescue offer (only when a day can be restored), the reminder switch, and a fixed start
  button. Once today has a result the button reads "Play again" and a note says only the first
  result counts, which matches `recordDaily`. Ak can change this to block replays.
- **Sling screen.** Scene full-bleed, aim layer, pills for stones left and targets hit, an end
  panel with stars and the way on. A round is recorded only when the player moves on from the end
  panel (`onPlayAgain` or `onLeave`, each with the stars), so extra stones never double-count a
  play. Leaving from the pause sheet records nothing. The extra-stones button appears only when a
  rewarded ad is available and the offer is still open.
- **Shared pause sheet.** `showPauseSheet` replaces the copy inside `MatchScreen`; both play
  screens use it.

## ADR-049 — Verse library and reader screens (p5c)

**Decision.**
- **Highlight tokens.** `highlightSun/Leaf/Sky/Rose` are palette tokens in all three palettes;
  a test holds body text at 4.5:1 on every fill. A highlight is a fill behind the verse and a
  bookmark is an icon, so neither relies on colour alone.
- **Verse library.** Moment filter chips are fixed; the verse cards scroll and are built lazily.
  Read chapter hands over to the reader, which asks for the download if the Bible is missing.
- **Download prompt.** One sheet with four phases (ask, downloading, failed, blocked): Wi-Fi only
  or Wi-Fi and mobile data, one progress bar with Cancel, Retry on failure. Declining never blocks
  play.
- **Reader.** Fixed top bar (back, chapter title chip, search, theme, language, text size) and
  fixed previous/next chips; only the verses scroll. Verse direction follows the Bible's language,
  not the app's. The focus verse is scrolled into view once per chapter.
- **Reader tools.** Search screen and `AppSearchField` (the only text field; built on
  `EditableText`, no Material), reading settings (text size 80–200% in steps of 10%, live preview,
  link to bookmarks), theme sheet, language sheet (state in words plus icon), verse actions sheet
  (bookmark, share, four colours with a check on the one in use, remove), and bookmarks screen
  (open, or remove bookmark and highlight).
- **Boundaries.** Every screen takes data, a labels object and callbacks. The router in p6a maps
  `ReaderProvider`, `PackProvider` and `BookmarkProvider` onto them.

**Why.** Same pattern as p5a/p5b: screens stay pure and testable; wiring is one place.

## ADR-050 — Onboarding, settings, licenses, upgrade, error (p5d)

**Decision.**
- **Onboarding.** The brand once, one promise line and the eleven languages in their own names, all
  scrolling together; Play is fixed at the bottom so it stays reachable at 3x text on a small
  phone. Choosing a language applies it at once. The UMP form, where required, is shown by the
  platform after Play and is not drawn here.
- **Settings.** One screen in seven groups (appearance, play, daily, reading, purchases, data,
  about). Restore purchase is always visible. Privacy choices appears only when consent says options
  are required. Delete downloaded Bibles is disabled at zero. Debug-log email is a row under Data.
  Results of actions go through the app-wide `FeedbackHost`, so the screen draws no banner of its
  own. The reminder time is chosen in a sheet with one-hour and five-minute steps (no wheel
  picker), and the app language in a sheet that starts with "Same as device".
- **Upgrade.** Never a modal. Buy is disabled while the price is unknown, while a purchase is
  pending and while a restore runs; once owned, Buy is replaced by a confirmation. The page says
  that nothing in the game is sold and that rewarded ads stay optional.
- **Licenses.** Every notice shown verbatim, the license as a chip, a link chip only where a link
  exists; the list is lazy.
- **Error screen.** `ErrorStateView` (p4b) is the full-screen fallback, so no separate
  `error_screen.dart` is added; the blueprint line is satisfied by that widget.

**Why.** Same data, labels and callbacks pattern as every screen. Deviation from the blueprint:
`error_screen.dart` and `mode_intro_screen.dart` (ADR-047) are not separate files because existing
widgets already do their job.

## ADR-051 — Release gates for the first test build (p6a-3)

- **Storage notices are part of the shell.** `StorageNotices` sits above the navigator. A broken save
  (progress or settings) shows a persistent banner with Retry; a damaged, reset or newer-version
  load shows a one-time banner with Dismiss. While a banner is visible it takes the top safe-area
  inset and the navigator loses it, so no screen pads for the status bar twice. With nothing to
  say, nothing is drawn.
- **Restore reports unreachable stores.** `EntitlementProvider.restore()` returns false when the
  store call fails, and the flow shows `feedbackRestoreFailed` instead of "no purchase found".
- **`tools/check_strings.py` runs in CI** (check.yml). It fails on hardcoded user-facing literals in
  `lib/widgets`, `lib/screens`, `lib/app` and `lib/game` (exempt a line with `// l10n-ok: reason`),
  on ARB keys that nothing uses, and, once other locales exist, on missing, extra or
  placeholder-mismatched keys. Four unused English keys were removed (`adRewardStones`,
  `adRewardRescue`, `feedbackShared`, `feedbackSaveFailed`, `dlSize`); the share sheet gives its
  own feedback, and the banner covers save failures.
- **Menu music starts at launch.** The audio adapter already honours the music toggle and remembers
  that a loop is wanted.
- **Smoke test.** `test/app_smoke_test.dart` boots the whole app on fakes (`fakeServices()`), once
  as a new player (onboarding) and once as a returning player (home).

**Why.** The first phone build is the first look at real behaviour; these close gaps that tests on
single screens could not see.

## ADR-052 — 3D match stage, sound and commentary (p9c–p9e)

- **Engine.** Godot was rejected after a spike; the match is drawn by Flutter Scene (Impeller and
  Flutter GPU) inside the app, so there is one codebase, one build and one set of screens. The
  flat Flame rig stays as the fallback: `MatchStage` gives up after 25 s (or at once on an error)
  and the match continues in 2D. One shared `Scene.initializeStaticResources` call serves every
  stage.
- **Assets.** The player is the P-Vi.Art rig (CC BY 4.0) retargeted by `art_pipeline/retarget_gk.py`
  with 14 Mixamo clips; the stadium is Karpulya's "Eden Arena" (CC BY 4.0) rebuilt by
  `art_pipeline/stadium/` (goal-end orientation, repainted atlas). Both credits are on the
  Licenses screen and in `docs/CREDITS.md`. Clip timings are verified by `gen_clip_table.py`;
  the pipeline pins the scene to 30 fps so re-exported clips keep their speed.
- **Framing.** `PitchProjection` is the single perspective: the camera, the aim layers and the
  tests all use it, so touch zones match the picture. Portrait lowers the goal line so the stands
  fill the top and the bottom quarter stays free for the controls; landscape has its own value.
- **Crowd.** About 3,300 low-poly spectators in seven instanced bands on the stand plane; they sway
  and jump on a goal and stand still under Reduce Motion.
- **Sound.** All sound effects, the menu loop and the crowd bed are synthesised by
  `tools/gen_audio.py` (about 1.5 MB, no third-party audio). `MatchWorld` raises cues (whistle,
  strike, goal, saved, post, wide) and the page maps them to sound, haptics and commentary.
- **Commentary.** The phone's own text-to-speech (`flutter_tts` 4.2.5) reads short lines from the
  ARB files in the app language; `CommentaryScript` never repeats a line twice running; a missing
  voice or language pack means silence, never a line in the wrong language. It follows the Sound
  switch and has its own Settings switch. Lines in the other ten languages arrive with the
  translation batch.

**Why.** The first look at the game decides whether it reads as FIFA-class; these choices keep that
look while staying inside the existing architecture, size budget and testing gates.

## ADR-053: Sling stage in 3D, low-end mode, crowd cheering, interface languages

**Status.** Accepted.

- **Sling and Stone in 3D.** `SlingScene` draws the thrower (wind-up and release from the
  `sling_pitch` clip), the stone from his hand to the rules' target, the discs on the goal panel
  and the crowd, inside the shared `Stage3D` host. The wind-up is added to the arrival time asked
  of the rules (`windupSeconds`), so the rules stay unchanged. Timing runs on a real-time
  stopwatch because the world clock stops at the end of a round. The flat rig remains the fallback.
- **Low-end mode.** `Stage3D` feeds each frame time to `FrameBudget` (pure logic, unit-tested):
  after 45 warm-up frames, a 90-frame average slower than 34 ms (under about 30 fps) asks the scene
  to `reduceDetail()`, which rebuilds the crowd with every other seat empty. It decides once and
  checks for four windows. Probes of the sling stage turn it off to show the full crowd.
- **Crowd cheering.** Each band carries a third instanced mesh of raised arms, shown only while
  the crowd energy is up and waving band by band. Under Reduce Motion the arms stay up for the
  cheer with no waving.
- **Languages.** Ten interface languages join English: es, fr, de, pt (base) and pt_BR, ar, hi, ja,
  ko, zh (base) and zh_Hans, he. Flutter requires the base `pt` and `zh` files beside the regional
  ones, so they carry the same text. Plural forms follow each language (Arabic and Hebrew use
  one/two/other forms). Every file is checked for the same keys and placeholders as English by
  `tools/check_strings.py` and `test/l10n/arb_parity_test.dart`.
- **Landscape.** Verified on a 2340×1080 emulator: the same projection fits the goal, keeper,
  shooter and ball; the goal spans about a quarter of the width because the shooter's feet must
  stay on screen.

## ADR: crimson in-app accent (2026-12-15)

Ak chose crimson as the in-app accent so the app matches the crimson dove icon. Light accent `#B01238` (dim `#960F30`, white label), dark `#FF5C7A` (dim `#D9405D`, near-black label), sepia `#A8112F`. Error moved to a burnt orange (`#B23A08` light, `#FF9F5A` dark, `#A33806` sepia) so errors stay distinct from the accent; errors are always paired with an icon or label. Verse card surfaces take a faint rose tint. Pitch greens and the success green are unchanged. The website palette and `theme-color` follow the same values. All text pairs stay at 4.5:1 or better (tokens_test).

## ADR: figure model slimmed for load time (p9n)

Real-device result: "Preparing the pitch" took about a minute on a Redmi-class phone and the stage fell back to the flat rig. Emulator logs showed the figure model (loaded twice) was ~37 s of the load; the pitch, stadium and kits together were ~3 s.

Decision: `tools/slim_figure.py` drops the three clips the game never plays and swaps the two embedded textures for 4x4 pictures (every figure is re-textured from the kit images at run time). The pitch loads first; the stadium and crowd join afterwards only when the essentials took 5 s or less, otherwise simple stands and no shadows. A load that fails or times out (15 s) puts the rest of the run on the flat rig at once. The 3D engine's one-time set-up starts on the home screen.

Update (p9n-10): the emulator timing probe showed the engine's unpacking time grows with the number of animation clips (about half a second each) and not with channels, keyframes, textures or geometry. `tools/slim_figure.py` now joins the ten used clips into one long animation; `FigureRig.clipStart` gives each clip's start and the rig seeks `start + time`. Fingers keep their animation.

Update (p9n-11): a four-way emulator test showed the figure's unpack time follows the total length of the animations loaded (about 0.2 s per second of clip with every bone, about 0.07 with one bone), not the clip, channel or keyframe count alone. The merged animation therefore also drops keys a straight line reproduces (2e-3), leaves finger and toe-tip bones at rest, and the stadium now always loads after the pitch is up. Emulator: unpack 6-9 s, was ~38 s for two figures; the phone ran about 1.6x the emulator's time.

Update (p9n-13 to p9n-16): the figure now loads as two files. `figure_mesh.glb` has no animation and unpacks almost at once, so the pitch, kits and players are up first. `figure.glb` (the merged animation) unpacks in the background and each `FigureRig` attaches its clips when it arrives; a figure stays hidden until then, at most 6 s, then shows standing still. The stadium model and crowd always join after the pitch is up. When the frame budget trips, `Stage3DHealth.markSlow()` stores the time, and for the next 7 days the match starts with simple stands and no shadows. Emulator result: essentials in about 8.5 s on a shared emulator, down from 16-21 s; not measured on a phone.

Update (p9o, p9p, 2026-12-22): the two-file split (static mesh first, animation attached later) is withdrawn. The match clock drives the ball on schedule, so a figure that got its animation late kicked after the ball had gone: the ball played itself and the player moved afterwards. A gate added later (p9n-25) did not remove the cause. `figure_mesh.glb`, the hidden-until-animated figure, `FigureRig.animated` and the stadium-after-ready `enhance` step are gone. `FigureRig.load` now returns a figure that already has every clip attached, built from the slimmed `figure.glb` that is unpacked once per run and copied. What stays from p9n: the slim merged animation, the early start-up on the home screen, `Stage3DHealth` (slow-phone memory, flat rig after a failed load), the frame-budget warm-up trip, and the lite scene (simple stands, no shadows) for a phone found slow. The stadium loads with the rest. Emulator: essentials in about 18 s (the unslimmed figure took about 55 s and fell back to the flat rig).

## ADR: Rewards on the Remove Ads page and landscape scoreboard (p9n-17, p9n-18)

The Remove Ads page ends with a Rewards row, shown even where the store does not sell Remove Ads (the Amazon build), so a rewarded ad stays one tap away from every place a player looks for help with ads. In landscape the match scoreboard (pause, score pills, kick dots) sits in the top-left corner, at most 30% of the width and between 200 and 260 wide, because the goal sits near the top of a wide screen; a test checks it clears the goal at 1280x800, 1024x600, 800x360 and 1920x1200.

## ADR: Unlock, interstitial, Rewards and Amazon fork (record)

- **Unlock.** Every game mode is unlocked for good; nothing is sold except Remove Ads, and ads are never required for any unlock.
- **Interstitial.** One interstitial shows on the results screen of every finished match, never during play, and never for a player who has removed ads.
- **Rewards page.** Four opt-in rewarded-ad uses (extra Selah before a match, streak rescue, extra stones, retry a lost Journey match) are listed on one page, reached from Home, Settings and the Remove Ads page. Extra Selah is offered on the kick-off card, before the first kick, once per match.
- **Amazon fork.** `helpfavourv1/Tehillah-Amazon` is generated from this repo by `sync-from-main.sh` and `amazon/patch.py`: its own application ID and signing, Remove Ads shown as "not yet available in this store", Google AdMob test IDs until the Amazon submission, no Google Play billing. It is re-synced after every main change.

## ADR: Kits (p9n-20 to p9n-24)

The figure is dressed from one 1024x1024 atlas, so a kit is that atlas with its cloth panels recoloured. `tools/gen_kits.py` builds all kit textures from the plain ones in `tools/kit_base/`. It finds the cloth by comparing the plain red, blue and yellow kits, then paints the torso, the sleeves, the shorts, the socks and the armband separately. The map of which panel is which came from an emulator render with each panel in its own colour: the left panel is the torso, one panel holds the right sleeve below row 330 and the shorts above it, another is the left sleeve, one is the socks, and the small one is the captain's armband (always black).

The designs are original classic-stripe kits with no club names, crests or sponsors, because real club kits carry trademarks. Home is crimson and navy. The opponent shirts are black and white stripes, white with navy, sky blue, red with white sleeves, and amber with black. A match picks one by its seed (`KitLibrary.opponentShirtFor`), so a match still decodes four pictures: on the emulator the whole set loads in 0.4 to 0.7 s whichever opponent it is, and a new design costs nothing. The figure's animation is attached when the figure loads (see the p9o/p9p update under the figure-model ADR).

### ADR-054 (p9aa–p9ak, 2026-12-25/27): original animation back, no flat fallback, kept pitch, per-role figure files

Context: build 6e94651-14 (merged "all" animation) showed no kick animation and a keeper that only lifted and dropped; sound and commentary kept playing in the background; the 25 s load timeout dropped phones into the flat 2D rig, which Ak rejected as not shippable.

Decision:
- The original clips are back as separate animations (emulator frames show the kick swing and the keeper's flat dive); the merged animation is withdrawn.
- There is no flat 2D rig and no load timeout. A 3D pitch that cannot load shows `StageFailed` (error screen with Retry).
- `MatchScene.obtain` / `SlingScene.obtain` keep the loaded pitch between matches or rounds; only the opponent shirt reloads. Only one kept pitch exists at a time, and it is freed on memory pressure. Emulator log: second match ready in 2-4 s; second Sling entry did not rebuild.
- `AudioPort.suspend/resume` and `CommentaryPort.stop` run when the app leaves the foreground.
- Each role loads its own file: `figure_shooter.glb` (idle_a, penalty_kick, victory, defeat), `figure_keeper.glb` (gk_idle, gk_dive, gk_catch, gk_block, gk_miss), `figure_thrower.glb` (idle_a, sling_pitch). `tools/strip_clips.py` cuts them from `tools/source/figure.glb`; clip data is byte-identical to the source (checked numerically). Reason: load time grows with total clip length.
- `KickoffBanner._start` ignores taps until the pitch is ready; before, a tap during "Preparing the pitch" used up the single start and the card never started again.

### ADR-055 (p9am, 2026-12-28): the boot now meets the ball; calm stance while waiting

Ak's phone test: the player ran to a spot where the ball was not, the ball left on its own, and the waiting pose looked like a boxer's guard.
Measured from the clip skeleton (forward kinematics over `figure.glb`, penalty_kick):
- ClipTable times run one frame (1/30 s) behind the clip's own timeline, but `seek` used the table times as they are, so every pose was one frame early.
- `kickFoot` was the ankle one frame after the strike, 0.3 m behind the toe tip, and the ball sat on it; at the strike the toe tip was still about 0.1 m short.
- Fix: `ClipTable.clockOffset` added in `FigureRig.pose`; contact is the frame where the right toe is fastest and at ground level (clip time 23/30 s, table 0.7333); the ball sits one radius ahead of the toe tip there (x -0.8124, z 2.6946).
- The waiting stance is the first frame of `victory` (feet planted, arms down); `idle_a` is a boxer's guard and stays only for the sling thrower. `figure_shooter.glb` holds penalty_kick, victory, defeat.
Unproven until a phone test: the visual contact itself (emulator probe shows held frames at 0.70 / 0.7333 / 0.77).

Load time, measured on the emulator with per-role files (f62f821): shooter 17 s + keeper 11 s, whole pitch 38 s (was 66 s). Fingers took 60% of the animation channels (120 of 198), so p9am also leaves the 40 finger joints unanimated in the role files (`strip_clips.py ... nofingers`); they stay in the rest pose. Other channels unchanged byte for byte.

Correction (12-30, measured): the scene mirrors the clip's x axis. Held frames at three sideways offsets (probe 3c50f3c) showed the boot on the ball only with the shooter origin at +0.8124 mirrored, i.e. origin x = `kickFoot.x`, not `-kickFoot.x`. The post-contact hips join uses the same sign. The earlier 1.2 m miss was this sign, not the contact frame.
