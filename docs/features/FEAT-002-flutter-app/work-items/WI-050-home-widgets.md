# WI-050 — Home-screen widgets

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | G |
| Status | Done |
| Depends on | WI-049 |
| Prompt | `../prompts/WI-050.prompt.md` |
| Related ADR | ADR-006 |
| Created | 2026-11-30 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

Offbeat has home-screen widgets on Android and iOS: Simple users get the small widget, Studio users also get wide and large, showing the current track with play/pause and next, opening the app on tap.

## 2. Scope

**In scope**
- Data bridge (home_widget package or equivalent) updated on track and state changes
- Android: AppWidget (or Jetpack Glance) layouts for small, wide, large; button intents to the media session
- iOS: WidgetKit extension with App Group; App Intents for play/pause and next (iOS 17+), tap opens `offbeat://now-playing`
- Artwork thumbnail shared through the App Group / app storage

**Out of scope**
- Lock-screen widgets

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/widgets/** | New |
| android/app/src/main/** (widget providers, layouts, xml) | New / Modify |
| ios/OffbeatWidget/** (new extension target), ios/Runner.xcodeproj, entitlements | New / Modify |
| pubspec.yaml | Modify |
| test/features/widgets/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-050/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — On Android and iOS the widgets show the current track and controls work while the app is in the background (manual, recorded with screenshots).
- [x] AC2 — Widget data updates within 2 s of a track change.
- [x] AC3 — Screenshots compared with `A-S71-Widget` and `B-S71-Widget`.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: widget extension
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-050: Home-screen widgets`

---

## 6. Before (filled when starting)

Started 2026-12-03 (session 1 of 3: Data bridge). No other WI In Progress; dependency WI-049 Done (2026-12-03); ADR-006 Accepted. Android only (ADR-009): iOS criteria and steps are N/A (ADR-009); `ios/` is not touched.

Files that will change and what they do now:
- `lib/features/widgets/**`, `test/features/widgets/**`: do not exist.
- `pubspec.yaml` (+ `pubspec.lock`): no widget package.
- `android/app/src/main/AndroidManifest.xml`: the activity (with the `offbeat://now-playing` filter, WI-027 / BUG-004), audio_service's `AudioService` and `MediaButtonReceiver`; no widget receivers. `android/app/src/main/res/`: no widget layouts, no `xml/` widget info, no `values/strings.xml`. `android/app/src/main/kotlin/.../`: `MainActivity.kt` and the app's own plugins (library, player); no widget providers.
- `lib/app/startup/app_startup.dart` (outside the list, see the log): `appReadyProvider` starts play recording, equalizer and playback-settings sync, restores the last session; nothing writes widget data.
- `lib/features/README.md`: lists the features; no `widgets/`.
- `docs/architecture/ARCHITECTURE.md`: no widgets.

Baseline (2026-12-03, emulator closed, `adb devices` empty; `home_widget` already resolved in `pubspec.lock`, no code using it): `flutter analyze` → No issues found (9.7 s); `flutter test` → 2996 passed, 0 failed (03:55).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Started (session 1/3: Data bridge). Before recorded (analyze clean, 2996 tests passed). |
| 2026-12-03 | **Package choice (owner guidance 2026-12-03, as WI-036 chose the waveform):** `home_widget` **0.10.0** (pub.dev, published 2026-09-17; releases 0.9.2–0.10.0 in May–Sept 2026, so maintained). Its Android side adds Glance 1.2, WorkManager 2.11 and coroutines, no media stack (no ExoPlayer/Media3/MediaSession of its own); the buttons still go to audio_service's session. Used for: the shared store (`HomeWidgetPreferences`) and the update broadcast; the widgets are plain `AppWidgetProvider`s (`RemoteViews`), not Glance, so its Glance code stays unused. Options considered: a small Kotlin provider + own method channel (the app's pattern for its plugins; fewer dependencies but its own store and update code to maintain), `home_widget` (recommended: maintained, the store and the broadcast tested by others, named in the WI). |
| 2026-12-03 | **Decisions (owner instruction: recommended option taken, no question asked):** (1) **Wiring outside the list:** the bridge must start once the last session is restored, and only start-up can do that: `lib/app/startup/app_startup.dart` `appReadyProvider` now watches `homeWidgetSyncProvider` after the restore (one import, three lines, its doc comment) and `lib/app/startup/README.md` says so; `lib/features/README.md` gets a `widgets/` row (the index of feature folders). Options were these lines, or a widget-only start from the shells (would start before the restore and show "Nothing playing" first). (2) **Widget copy in Android resources** (`res/values/strings.xml`, session 2), not `app_en.arb` (not in the list): the launcher draws the widget before Flutter ever runs (added before the first launch, or after the process died), so its words must be native. (3) **Thumbnails made in Dart** (dart:ui, square, centre-cropped PNG, 432 px and 108 px) and handed to the launcher as bitmaps by the provider: the launcher cannot open the app's files. (4) **The process id is written**: a widget drawn by another process (the app was killed since) shows the song paused, as nothing plays then; WI-025 restores the session paused on the next start. (5) **Progress**: written in Studio only, moving every 10 s while playing (a widget cannot animate a bar itself; each move is one write and one redraw); Simple writes none (its small widget has no bar). (6) **Like** on the wide widget is not built: toggling a like needs Dart running the database from the launcher (a headless engine beside the app's), out of this WI's data bridge; logged for the close-out as an intentional difference. |
| 2026-12-03 | Bridge (`lib/features/widgets/`, see its README): `WidgetSnapshot` / `WidgetKeys` / `WidgetSizes` (domain), `HomeWidgetBridge` (one write at a time, newest snapshot wins, only changed keys, redraw after a write, no redraw when nothing changed, a failed write makes the next one write every key, no plugin → quiet stop; unused thumbnails removed), `FileWidgetThumbnails` + `squarePng`, `PackageHomeWidgetStore` (redraws `com.example.offbeat_music.widgets.{Small,Wide,Large}WidgetProvider`, created in session 2), providers `homeWidgetSnapshotProvider` / `homeWidgetSyncProvider`; `widget_providers.g.dart` generated. Tests (28): `home_widget_bridge_test.dart` (12: every key, nothing playing, no rewrite, changed keys only, progress thousandths, three up next, collapse to newest, unreadable artwork, keepOnly, failure then full rewrite, no plugin, colours), `widget_thumbnails_test.dart` (7: centre crop of a red/blue picture, never enlarged, not an image, written once and reused, same name next run, missing / non-image / non-local, keepOnly), `widget_providers_test.dart` (9, real handler on the fake engine: Nothing playing, restored session paused with artwork, **AC2 a track change reaches the store in < 2 s** (same turn of the event loop with fakes), play / pause, Simple without progress / up next / timer, Studio up next in play order with 108 px thumbnails, progress 167 → 333 thousandths at 10 s ticks and no timer when paused, mode switch, no redraw when nothing shown changes). |
| 2026-12-03 | Verification (session 1, emulator closed): `dart format .` → 706 files, 5 changed (the new files) then clean; `flutter analyze` → No issues found; `flutter test` → 3024 passed, 0 failed (03:56; 2996 + 28). Unfinished by design: the Android widgets (no providers yet: `updateWidget` for them fails quietly on a phone until session 2), screenshots, ARCHITECTURE / CHANGELOG and close-out (session 3). |
| 2026-12-03 | Session 1/3 done: home_widget 0.10.0 chosen and added; Dart bridge pushes track, play state, Studio progress and up next, accent, mode, process id and artwork thumbnails on every change, started by start-up after the session restore; 28 tests; next: session 2 — Android widgets |
| 2026-12-03 | Session 2/3 started (Android widgets). |
| 2026-12-03 | Android (`android/app/src/main/`, approval in the session brief): `kotlin/.../widgets/` `WidgetState.kt` (reads `HomeWidgetPreferences` with `WidgetKeys`' names; `live` = audio_service's engine is up in this process and the stored process id is this one; playing shown only when live; ints read as Integer or Long), `OffbeatWidgetViews.kt` (small / wide / large `RemoteViews`: card opens `offbeat://now-playing` on `MainActivity`; play / pause disc tinted with the accent and its icon with on-accent (`setColorFilter`), Pause / Play label by state; artwork thumbnails decoded at the drawn size × density and rounded as drawn (6 of 64, 10 of 142, 6 of 36), empty sleeve on surface-3 when none; the wide bar a 1000 × 1 bitmap, played thousandths in the accent; up-next rows, line and label hidden when nothing follows), `OffbeatWidgetProviders.kt` (`SmallWidgetProvider` always on and, on each update broadcast, turns `WideWidgetProvider` / `LargeWidgetProvider` on in Studio and off in Simple; `redrawAll`), `WidgetActionReceiver.kt` (play / pause, next, previous → `KEYCODE_MEDIA_PLAY_PAUSE` / `NEXT` / `PREVIOUS` to audio_service's `MediaButtonReceiver`, as the notification's buttons; with no engine in the process the button is dropped and the widgets redrawn paused with their buttons opening Now Playing). `res/layout/widget_{small,wide,large}.xml`, `res/xml/widget_*_info.xml` (2×2, 4×2, 4×3, resizable, no periodic update, preview = layout), `res/drawable/widget_*` (card surface-2 r28, disc, empty sleeve, Lucide play / pause / skip-forward / skip-back as on the artboards), `res/values/strings.xml` (new: widget copy, same words as `app_en.arb`), `res/values/colors.xml` (+ dark tokens), `AndroidManifest.xml` (three providers, wide / large `enabled=false`; the action receiver not exported). |
| 2026-12-03 | **Why the buttons go through the app's own receiver (decision, recommended option taken):** with the process dead, audio_service's `MediaButtonReceiver` would start `AudioService`, which warms a Flutter engine without an activity: `main()` runs headless, start-up waits for a first frame that never comes and the service never goes foreground (read in audio_service 0.18.19's `AudioService.onCreate` / `AudioServicePlugin.getFlutterEngine` and `onStartCommand`, where the button is handled before a listener exists). Options were direct `MediaButtonReceiver` pending intents (simplest, breaks after a kill) or this forwarding receiver. |
| 2026-12-03 | **Defect found on the emulator and fixed (new code of this WI, not a logged bug):** after start-up the store was never written again (`offbeat_playing` stayed false while playing): `homeWidgetSyncProvider` used `ref.listen`, which Riverpod pauses once nothing listens to start-up's `appReady` (the reason `equalizerSyncProvider` listens through the container, WI-041). Fix: `ref.container.listen` + `onDispose(close)`. The provider tests now read the sync provider once, as start-up leaves it, instead of listening to it; with the old code 6 of the 9 failed (seen in session 1 before the test listened), with the fix all pass. `device-home-small.png` is the screenshot from before the fix (play shown while playing). |
| 2026-12-03 | Emulator (Pixel_8 API 37, Studio + light, the app's test library; `adb install -r` kept its data): picker shows the three with the right previews (`device-picker.png`); small, wide and large placed. **AC1 (Android):** launcher in front (`mCurrentFocus` NexusLauncherActivity): wide's Next → session on Scan Song 0003 (`dumpsys media_session`) and the widgets with it (`device-after-next.png`; the accent follows the artwork); small's play / pause three taps → PAUSED, PLAYING, PAUSED, `offbeat_playing` following. **AC2:** store title changed 1.49 s after the Next tap, measured from the host including `run-as` polling (the scan files last 2–4 s, so the queue also moves by itself: two widgets caught between two redraws once showed 0003 and 0004). Process killed (`kill -9` as low memory would): widget shows the song paused (`device-after-kill.png`), no crash in logcat; play then opened the app with the session restored paused, but on Home, not Now Playing → **BUG-013 logged (Deferred)**: after process death with the task in Recents, Android brings the old task forward and never delivers the link (reproduced with `am start` alone; `MainActivity`, BUG-004's area). Simple (prefs backed up, mode set, restored after): wide and large providers off, the placed large widget removed, small kept (labels "Offbeat widget. Scan Song 0014 by Scan Artist 01", "Play"). Screenshots `A-S71-Widget.png` (small, Simple, playing) and `B-S71-Widget.png` (wide + large, Studio, playing) with full-screen `*-device.png`. Emulator closed. |
| 2026-12-03 | Build note: Flutter warns that `home_widget` applies the Kotlin Gradle Plugin itself ("Future versions of Flutter will fail to build"); builds today. Residual risk for close-out. |
| 2026-12-03 | Verification (session 2, emulator closed): `dart format .` → 706 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 3024 passed, 0 failed (04:22). `flutter build apk --debug` built. Unfinished by design: ARCHITECTURE / CHANGELOG, After and close-out (session 3). |
| 2026-12-03 | Session 2/3 done: small, wide and large Android widgets (RemoteViews) with buttons through the media session, Studio-only wide / large, stale state after process death, sync defect fixed, checked on the emulator, BUG-013 logged; next: session 3 — close-out |
| 2026-12-03 | Session 3/3 started (close-out). ARCHITECTURE.md snapshot `history/ARCH-057-2026-12-03.md` (v1.54; BACKLOG's next free said ARCH-055, but ARCH-055 and ARCH-056 exist, so 057), then v1.55: package row, `features/widgets/` and test tree, Android host (manifest, layouts, widget infos, Kotlin `widgets/`), modules row, §6 gaps, revision row. CHANGELOG entry. After filled; Done. |
| 2026-12-03 | Final verification (emulator closed, `adb devices` empty): `dart format --set-exit-if-changed .` → 706 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 3024 passed, 0 failed (03:54). BACKLOG: open device check "Widgets on a phone" added under WI-052. Committed as `WI-050: Home-screen widgets`. |

## 8. After (filled when closing)

Closed 2026-12-03 (3 sessions). Android only (ADR-009): every iOS part is N/A (ADR-009); `ios/` untouched.

**Files created**
- `lib/features/widgets/README.md`, `domain/widget_snapshot.dart`, `data/widget_store.dart`, `data/widget_thumbnails.dart`, `data/home_widget_bridge.dart`, `data/widget_providers.dart` (+ generated `widget_providers.g.dart`)
- `test/features/widgets/support/fake_widget_store.dart`, `data/home_widget_bridge_test.dart`, `data/widget_thumbnails_test.dart`, `data/widget_providers_test.dart`
- `android/app/src/main/kotlin/com/example/offbeat_music/widgets/WidgetState.kt`, `OffbeatWidgetViews.kt`, `OffbeatWidgetProviders.kt`, `WidgetActionReceiver.kt`
- `android/app/src/main/res/layout/widget_small.xml`, `widget_wide.xml`, `widget_large.xml`; `res/xml/widget_small_info.xml`, `widget_wide_info.xml`, `widget_large_info.xml`; `res/drawable/widget_card.xml`, `widget_circle.xml`, `widget_sleeve_empty.xml`, `widget_ic_play.xml`, `widget_ic_pause.xml`, `widget_ic_next.xml`, `widget_ic_previous.xml`; `res/values/strings.xml`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-050/` (`A-S71-Widget.png`, `B-S71-Widget.png`, their `*-device.png`, `device-picker.png`, `device-home-small.png`, `device-after-next.png`, `device-after-kill.png`)
- `docs/features/FEAT-002-flutter-app/work-items/BUG-013-deep-link-lost-after-process-death.md`; `docs/architecture/history/ARCH-057-2026-12-03.md`

**Files modified**
- `pubspec.yaml` (+ `pubspec.lock`): `home_widget: ^0.10.0`
- `android/app/src/main/AndroidManifest.xml` (three widget providers, the action receiver), `res/values/colors.xml` (widget colours)
- Outside the list (owner instruction: recommended option taken, see log): `lib/app/startup/app_startup.dart` (`appReady` reads `homeWidgetSyncProvider` after the restore), `lib/app/startup/README.md`, `lib/features/README.md` (`widgets/` row)
- This file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (v1.55)

**Files deleted:** none.

**Summary:** a Dart data bridge (`features/widgets/`) writes what the widgets show through home_widget (track, play state, Studio progress and up next, accent palette, mode, process id, artwork thumbnails) on every change, started once the last session is restored; three native Android widgets (`RemoteViews`) draw `A-S71` / `B-S71`, open Now Playing on tap and send play / pause, next and previous to audio_service's media session through the app's own receiver; wide and large exist only in Studio.

**Verification (final, emulator closed):** `dart format .` → 706 files, 0 changed; `flutter analyze` → No issues found; `flutter test` → 3024 passed, 0 failed (2996 + 28 new); `flutter build apk --debug` built (warning: home_widget applies the Kotlin Gradle Plugin).

**Acceptance criteria**
- AC1 — Android: **met** on the Pixel_8 API 37 emulator with the launcher in front: Next on the wide widget skipped the session and the widgets followed (`device-after-next.png`); play / pause on the small widget paused, played and paused (`dumpsys media_session`); widgets show the current track (`A-S71-Widget.png`, `B-S71-Widget.png`). iOS: N/A (ADR-009).
- AC2 — **met**: unit test on the real handler (store updated in the same turn of the event loop after a skip; `widget_providers_test.dart`), and on the emulator the store had the new title 1.49 s after the Next tap, measured from the host including `run-as` polling.
- AC3 — **met**, compared with the `.dc.html` values (`A-S71-Widget`, `B-S71-Widget`); differences:
  - Font: the system sans-serif (Roboto) instead of Bricolage Grotesque — intentional (RemoteViews draw with the launcher's text engine; a bundled font in a widget is not reliable before Android 12).
  - Buttons 48 × 48 instead of 44 — intentional (the app's touch-target floor, standing rule).
  - Wide: no Like button, so previous / play-pause / next spread over the row — intentional (a like needs the app's database; log).
  - Wide: progress bar with square ends (drawn 2 px radius) and moving every 10 s — intentional (a bitmap bar works on every Android version; a widget cannot animate).
  - Card size follows the launcher's cells (2×2, 4×2, 4×3) rather than fixed 170 / 358 dp; padding, gaps, radii and sizes inside are the artboard's — intentional.
  - Artwork placeholder: surface-3 tile when a song has none (the artboards always have artwork) — intentional.
  - Always the dark theme — intentional (both artboards are dark; no light widget drawn).
  - Colours, copy ("Up next", labels), the accent on the play disc / bar and the layout of each size: as drawn.

**Residual risks / follow-ups:** BUG-013 (Deferred): a widget tap after process death opens where the app was. `home_widget` applies the Kotlin Gradle Plugin itself, which a future Flutter release will refuse (check on a Flutter upgrade). Real-phone check of the widgets with other launchers belongs with WI-052's device list.
