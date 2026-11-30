# WI-021 — Settings store

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Done |
| Depends on | WI-020 |
| Prompt | `../prompts/WI-021.prompt.md` |
| Related ADR | ADR-004 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

All user settings are stored with `shared_preferences` behind a typed repository and exposed as providers: app mode, first-run state, theme, appearance options, playback options, sleep-timer defaults, equalizer state per output, library folders.

## 2. Scope

**In scope**
- `AppMode { simple, studio }` and `firstRunComplete`
- Theme mode, colour source (artwork / fixed brass), true black, sleeve corner style (S-61)
- Playback: crossfade on/off and seconds, gapless, normalise, speed
- EQ: enabled, preset, band gains per output route id
- Folders included / excluded

**Out of scope**
- UI for any of these

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/settings/{domain,data}/** | New |
| `lib/core/README.md`, `lib/features/README.md` (and the `README.md` of any folder this WI adds code to) | Modify — **owner decision 2026-11-30** (see Execution log) |
| test/features/settings/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — Each setting has a typed getter, setter and provider; defaults match the artboards (dark theme, gapless on, crossfade on in Simple Settings as drawn — confirm against `A-S60-Settings`).
- [x] AC2 — Values survive an app restart (test with `SharedPreferences.setMockInitialValues`).
- [x] AC3 — Changing the mode notifies listeners once (test).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-021: Settings store`

---

## 6. Before (filled when starting)

Recorded 2026-11-30, at commit `d4d5e83`, working tree clean.

**Dependencies:** WI-020 Done (2026-11-30); ADR-004 Accepted. No other WI In Progress.

**Files that will change and their current state**

| Path | Current state |
|---|---|
| `lib/features/settings/{domain,data}/` | Does not exist. `lib/features/` holds `library`, `playlists`, `history`, `player` (WI-020) and `README.md` |
| `test/features/settings/` | Does not exist |
| `lib/core/README.md` | Says "Nothing here yet"; `lib/core/` holds `database/` since WI-020 |
| `lib/features/README.md` | Says "No features yet; the first arrive with WI-020 and WI-021" and lists database tables under `data/` (they live in `lib/core/database/tables/` since WI-020) |
| `docs/architecture/ARCHITECTURE.md` | v1.7. `shared_preferences` 2.5.6 is pinned (WI-014) but unused. Theme mode lives in memory only (`lib/design/theme/theme_mode.dart`, `themeModeControllerProvider`, default dark; §6 says the settings store persists it) |

**Baseline checks**

- `flutter analyze`: No issues found (6.7 s).
- `flutter test`: 596 tests, all passed (emulator closed).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Session plan from the owner: 1/2 mode, first run, theme, appearance; 2/2 playback, EQ, folders, defaults checked against the artboards, close-out and commit. |
| 2026-11-30 | **README update (owner decision 2026-11-30):** the Proposed BACKLOG item logged by WI-020 (bring `lib/core/README.md` and `lib/features/README.md` up to date) is approved and done in this WI, adding the settings feature. Standing rule from now on: the `README.md` of any folder a WI adds code to counts as an allowed file. Added to §3. |
| 2026-11-30 | Session 1 decisions: (1) **Legacy `SharedPreferences` API**, because AC2 and the owner name `SharedPreferences.setMockInitialValues`, which only drives that API; the package README (2.5.6) says it "will be deprecated in the future" in favour of `SharedPreferencesWithCache` / `SharedPreferencesAsync`. Moving later touches only `SharedPreferencesSettingsRepository` and the test helpers. (2) **Loaded once before the first frame:** `SharedPreferencesSettingsRepository.load()`; `settingsRepositoryProvider` throws a clear `StateError` unless overridden with the loaded store, so every setting provider is synchronous (first-run redirects, theme without a flash). Nothing reads it yet; the override in `main.dart` (outside this WI's files) belongs to the first consumer, WI-026 (Launch "while the database and handler start"). (3) `AppMode` is nullable: `null` until "Simple or Studio?" is answered, since nothing is pre-selected (`mode-question.md` §2). (4) Defaults from `B-S61-Appearance` (theme Dark, also Dark on `A-S60-Settings`; accent from the artwork; true black off; reduce motion off; sleeve corners Soft); first run incomplete. (5) **Reduce motion** added: it is on the Appearance artboard and the Task asks for every setting shown there; how it combines with the system setting is for the screens (WI-039 / WI-051). (6) Stored by fixed keys `settings.<name>`: enums by `name`, flags as `bool`; an unreadable value (wrong type, unknown name) reads as the default. (7) `set` stores first, then updates the state: listeners hear a change once, only after it is stored, and not at all for the current value; a refused write throws `SettingsWriteException`, reloads the plugin's cache and leaves the state as it was. (8) The app still shows the in-memory `themeModeControllerProvider` (`lib/design/theme/`, outside this WI's files): logged as `Proposed` in BACKLOG. (9) **Open question for the owner:** `B-S61-Appearance` draws four swatches (`#F2C14E`, `#AEB8FF`, `#FF9F85`, `#A8DDB5`) beside "One fixed colour", but this WI's scope says "fixed brass"; `AccentSource.fixed` means Brass. If the swatches are a choice, a fixed-colour setting is needed (by WI-039). |
| 2026-11-30 | Session 1/2 done: `lib/features/settings/domain/` (`AppMode`, `AccentSource`, `SleeveCorners`, `SettingsRepository` with typed getters and setters, `SettingsDefaults`, `SettingsWriteException`) and `data/` (`SharedPreferencesSettingsRepository` + `SettingsKeys`; `settings_providers.dart` with `settingsRepositoryProvider` and one keep-alive provider per setting: mode, first run, theme mode, accent source, true black, reduce motion, sleeve corners; generated `settings_providers.g.dart`); 20 tests in `test/features/settings/` (defaults, stored format, AC2 restart via `setMockInitialValues` for every setting and every enum value, unreadable values, refused writes, AC3 mode notifies once and only after it is stored); `lib/core/README.md` and `lib/features/README.md` brought up to date (owner decision). `dart format` 0 changed, `flutter analyze` no issues, `flutter test` 616 passed (emulator closed). Unfinished by design: playback, EQ, sleep-timer and folder settings (AC1 for those), AC1 defaults for the Playback, Equalizer and Sleep timer artboards, close-out and commit; next: session 2 — Playback, EQ, folders; defaults from artboards |
| 2026-11-30 | Session 2 started: WI-021 In Progress, log says "Session 1/2 done". Owner's session plan: Playback, EQ, folders; every default from `A-S60-Settings`, `B-S60-Settings`, `B-S61-Appearance`, `B-S51-PlaybackSettings`, `B-S50-Equalizer`; close-out and commit. |
| 2026-11-30 | **Owner decision (2026-11-30) on "One fixed colour"** (answers session 1 question 9): it is a choice of the four swatches drawn on `B-S61-Appearance` (`gen/s_studio.js`, `appearance()`): Brass `#F2C14E` (default), periwinkle `#AEB8FF`, coral `#FF9F85`, mint `#A8DDB5`, stored as a typed value; the hex values are the dark-theme accents; each light-theme accent is derived from the same hue with the WI-016 rules (HCT tone 40); a test checks that on-accent ink on each dark value and each light value on `bg` meet the §9 contrast rules; the picker is WI-039's. Done as `FixedAccent` (`settings.fixedAccent`, default `brass`). Derived light values: periwinkle `#505A9A`, coral `#944934`, mint `#386848`. **Brass (Claude's call, for the owner to confirm):** derived it would be `#785A00`; it keeps the existing Brass deep `#7A5A00` (`AccentPalette.fallback.accentLight`, tone 40.3, hue within 1° of the swatch), so fixed Brass and the fallback are one colour. §9 results: on-accent `#1B1505` on the dark values 9.13–11.83:1 (needs 4.5), light values on Bone 5.32–5.40:1 (needs 4.5), dark values on the dark `bg` 9.46–12.26:1 (needs 3). |
| 2026-11-30 | **Owner decisions 2026-11-30 (asked in session 2, where the artboards cannot be followed literally):** (1) **Normalise volume defaults to off**: `A-S60-Settings` draws it off, `B-S51-PlaybackSettings` on; sound settings are one value for both modes (`mode-question.md`: a mode switch changes nothing about sound), so Simple's drawing wins. (2) **Equalizer starts off, on Flat, on every route**: the Warm "Saved for Studio Buds" on `B-S50` / "Warm" on `B-S60` is sample data (like "Music folders: 2"), and Simple has no Equalizer screen to turn a default curve off. (3) **Sleep-timer defaults are stored now** (the WI objective lists them): "Custom" 25 min and "Fade out" on, as drawn on `B-S36-SleepTimer`. |
| 2026-11-30 | Session 2 decisions: (1) Crossfade is a flag plus a length (whole seconds 1–12, WI-043; the length is kept while crossfade is off; the S-51 slider's "Off" end maps to the flag). Default on, 6 s (`A-S60` switch on, `B-S51` "6 s"). (2) Speed is a `double` 0.5–2.0 (WI-042), default 1.0 ("Normal"). (3) **EQ per output route**: enabled, preset id and the seven gains are kept per route id (WI-041: "on/off … remembered per output device"); the gains are stored with the preset id so a custom curve (preset `null`) or a deleted user preset keeps its sound. One JSON key, `settings.eqByRoute`; an unreadable entry reads as the initial state and is dropped on the next write. (4) **Folders** are `Folder.path` values normalised with `Folder.normalizePath`, stored sorted; included empty = every folder on the phone; a folder in both sets is left out; subfolders follow their folder. Applying them to the scan is WI-022 / WI-045. (5) Sleep-timer custom length: multiple of 5 within 5–240 min; the upper end is not drawn (twice the longest preset), WI-038 may change it. (6) A number out of range throws `ArgumentError` before anything is written; a stored number out of range, or of the other kind (`int` vs `double`), reads as the default. (7) **Two more S-51 switches stored** (the Task asks for every setting shown, as Reduce motion in session 1): "Resume after a call" and "Pause when headphones disconnect", both on as drawn; WI-042 shows them, WI-024's handler can honour them. **Not stored**, deferred by FEAT-002 requirement §4 / ADR-008: Mono audio, Bass boost, Wider stereo, Streaming and Downloads quality. (8) The two Settings READMEs and the features README row cover the new files (standing rule). |
| 2026-11-30 | Session 2/2 done; WI closed (see After). |

## 8. After (filled when closing)

Closed 2026-11-30.

**Files created** (all inside the WI's file list)

| Path | What |
|---|---|
| `lib/features/settings/domain/settings_values.dart` | `AppMode`, `AccentSource`, `SleeveCorners` (session 1; session 2 updated the `AccentSource.fixed` doc) |
| `lib/features/settings/domain/fixed_accent.dart` | `FixedAccent` (four swatches, `dark` as drawn, `light` at HCT tone 40) |
| `lib/features/settings/domain/eq_settings.dart` | `EqSettings` (enabled, preset id, 7 gains; validated; `initial` = off, Flat) |
| `lib/features/settings/domain/settings_repository.dart` | `SettingsRepository` (typed getter + setter for every setting), `SettingsDefaults`, `SettingsLimits`, `SettingsWriteException` |
| `lib/features/settings/data/shared_preferences_settings_repository.dart` | `SettingsKeys`, `SharedPreferencesSettingsRepository` |
| `lib/features/settings/data/settings_providers.dart` (+ generated `.g.dart`) | `settingsRepositoryProvider` and 22 keep-alive setting providers (`eqSettingProvider(routeId)` is a family) |
| `test/features/settings/support.dart` | `freshStore`, `restartApp` (copies what reached the device store into a new `SharedPreferences`), `RefusingPreferences` |
| `test/features/settings/data/shared_preferences_settings_repository_test.dart`, `…/settings_providers_test.dart`, `test/features/settings/domain/fixed_accent_test.dart`, `…/eq_settings_test.dart` | 71 tests |

**Files modified:** `lib/core/README.md`, `lib/features/README.md` (owner decision, see log); this WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.8, snapshot `history/ARCH-010-2026-11-30.md` created first). **Deleted:** none. `ios/` untouched.

**Settings and defaults** (AC1; source in brackets)

| Setting | Type | Key (`settings.…`) | Default | Source |
|---|---|---|---|---|
| Mode | `AppMode?` | `appMode` | `null` (unanswered) | `mode-question.md` §2 |
| First run complete | `bool` | `firstRunComplete` | false | `mode-question.md` §3 |
| Theme | `ThemeMode` | `themeMode` | dark | `A-S60`, `B-S61` (Dark selected) |
| Accent source | `AccentSource` | `accentSource` | artwork | `B-S61` |
| Fixed colour | `FixedAccent` | `fixedAccent` | brass | owner decision; `B-S61` swatches |
| True black | `bool` | `trueBlack` | false | `B-S61` |
| Reduce motion | `bool` | `reduceMotion` | false | `B-S61` |
| Sleeve corners | `SleeveCorners` | `sleeveCorners` | soft | `B-S61` |
| Crossfade | `bool` | `crossfadeEnabled` | true | `A-S60` switch on; `B-S51` slider at 6 s |
| Crossfade length | `int` s, 1–12 | `crossfadeSeconds` | 6 | `B-S51` "6 s"; `B-S14-Studio` tile "6 seconds" |
| Gapless | `bool` | `gapless` | true | `A-S60`, `B-S51` |
| Normalise volume | `bool` | `normaliseVolume` | false | `A-S60` off (`B-S51` on): owner decision |
| Speed | `double`, 0.5–2.0 | `playbackSpeed` | 1.0 | `B-S51` "Normal" |
| Resume after a call | `bool` | `resumeAfterCall` | true | `B-S51` |
| Pause when headphones disconnect | `bool` | `pauseOnHeadphonesDisconnect` | true | `B-S51` |
| Equalizer per route | `EqSettings` | `eqByRoute` (JSON) | off, Flat, 0 dB × 7 | owner decision (`B-S50` draws on / Warm) |
| Sleep timer custom length | `int` min, 5–240 step 5 | `sleepTimerCustomMinutes` | 25 | `B-S36` "25 min" |
| Sleep timer fade out | `bool` | `sleepTimerFadeOut` | true | `B-S36` |
| Included folders | `Set<String>` | `includedFolders` | empty = all | `A-S60` / `B-S60` "Music folders" (the "2" is sample data) |
| Excluded folders | `Set<String>` | `excludedFolders` | empty | as above |

`B-S60-Settings` "Sleep timer: Off" is the timer's run state (WI-038), not a stored setting.

**Acceptance criteria — evidence**

- **AC1** ✔ Every row above has a getter and setter on `SettingsRepository` and a provider in `settings_providers.dart`. Tests: `AC1 — a new install has the defaults drawn on the artboards` (6 tests, one per artboard group), `defaults are the SettingsDefaults constants`, `providers start from the stored defaults`, `each setter changes what its getter returns`, `each setting stores its new value and notifies once` (19 providers). Dark theme, gapless on and crossfade on confirmed against `A-S60-Settings` (`gen/s_shared.js` `settings()`: `segment(['System','Dark','Light'], 1)`, `switchRow('Crossfade between songs', true)`, `switchRow('Gapless playback', true)`). Fixed colour: `fixed_accent_test.dart` (19 tests: swatches as drawn, tone 40 / same hue, §9 pairs for each).
- **AC2** ✔ With `SharedPreferences.setMockInitialValues`: `restartApp()` copies the device store into a new `SharedPreferences` instance and a new repository. Tests: `AC2 — values survive an app restart` (every setting changed, every value of every enum, the ends of every range, flags switched back, EQ on three routes and a custom curve, folders emptied, unchanged install) and `AC2 — values set through providers survive an app restart`.
- **AC3** ✔ `AC3 — changing the mode` (3 tests): one notification per change, none for the current mode, heard only after the value is stored.
- iOS criteria and steps: N/A (ADR-009).

**Verification** (2026-11-30, emulator closed)

- `dart format --set-exit-if-changed .` → `Formatted 177 files (0 changed)`, exit 0.
- `flutter analyze` → `No issues found!` (7.8 s; no analyzer crash, no temporary state folder needed).
- `flutter test` → `+667: All tests passed!` (616 at the end of session 1; session 2 adds 51 tests, 71 in `test/features/settings/`). The WI-016 timing test passed.
- Screenshots: none; the WI prompt's Verification asks for none (no UI in this WI).

**Residual / follow-ups:** the app still shows the in-memory `themeModeControllerProvider` and nothing loads the store before the first frame (BACKLOG Proposed item from session 1; WI-026 / WI-039). Brass's light accent kept as `#7A5A00` (see log) awaits the owner's confirmation.
