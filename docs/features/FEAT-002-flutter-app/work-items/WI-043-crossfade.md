# WI-043 — Crossfade

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Done |
| Depends on | WI-042 |
| Prompt | `../prompts/WI-043.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | 2026-12-02 |
| Closed | 2026-12-02 |

## 1. Objective

Crossfade blends the end of one track into the next over the chosen length using a second player, without breaking gapless playback when it is off, and the lock screen and queue stay correct.

## 2. Scope

**In scope**
- Dual-player handler mode: preload next, equal-power volume ramps, hand-over of metadata and position streams
- Length 1–12 s (Studio slider), Simple switch uses the default length
- Rules: no crossfade between consecutive tracks of the same album when gapless is on

**Out of scope**
- Anything not listed above

**Owner decisions (2026-12-02, session 2), behaviour during a fade** (the incoming song is already the current one, since the hand-over is at the fade's start):
- D1 — Next, previous, seek or picking a song end the fade at once: the outgoing song stops with a short ~150 ms ramp (no click) and the action applies to the incoming song.
- D2 — Pause pauses both; play resumes the fade where it stopped.
- D3 — A queue edit that removes or moves the incoming song cancels the fade: the outgoing song ramps back to its own volume, becomes current again and plays on, and the new next song follows (with a fresh fade if there is time). Edits elsewhere in the queue leave the fade alone.
- D4 — Same-album rule: when gapless is on, consecutive tracks of the same album (same album, next track number) play gapless instead of crossfading.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-043/*.png` | New |

## 4. Acceptance criteria

- [x] AC1 — Handler tests with fake players: ramp timing, skip during fade, pause during fade, queue edits during fade.
- [x] AC2 — Manual listening check on both platforms recorded. (Android: emulator device check with real players recorded; by ear on a phone in BACKLOG "Open device checks", WI-052. iOS: N/A (ADR-009).)
- [x] AC3 — With crossfade off, the gapless test from WI-024 still passes.

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] Screenshots of every implemented artboard stored and compared
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-043: Crossfade`

---

## 6. Before (filled when starting)

Started 2026-12-02. No other WI In Progress; WI-042 (dependency) Done 2026-12-02; ADR-001/002/003/006/007/008 Accepted. Android only (ADR-009): iOS criteria and steps are N/A (ADR-009).

Files that will change and what they do now:
- `lib/features/player/data/offbeat_audio_handler.dart`: drives one `PlaybackEngine` (`_engine`, final) with one optional `DeviceEqualizer` and `DeviceLoudness`; the queue is one gapless playlist; gain, boost, speed and gapless on / off from WI-042; no crossfade.
- `lib/features/player/data/audio_startup.dart`: builds one just_audio `AudioPlayer` with the equalizer and loudness enhancer in its audio pipeline.
- New in `lib/features/player/{domain,data}/`: the crossfade rules and the dual-player engine; `lib/features/player/README.md` (kept current).
- Later sessions: `playback_settings_providers.dart` (crossfade from the settings, which already store `crossfadeEnabled` (default true) and `crossfadeSeconds` (default 6, 1–12) since WI-021), S-51's Crossfade slider (left out of `StudioPlaybackSettingsView` in WI-042), Simple's S-60 switch (shown since WI-039, stores only), `app_en.arb`.
- Tests: `test/features/player/**`.

Current results (before any change; emulator closed):
- `flutter analyze`: No issues found.
- `flutter test`: 2530 passed, 1 failed — the search benchmark (`search_benchmark_test.dart`, known load-sensitive, BUG-007); run alone right after: passed (slowest median 32.4 ms < 50 ms).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Session 1 start: no other WI In Progress, WI-042 Done; WI-043 set In Progress in this file and BACKLOG; "Before" filled. |
| 2026-12-02 | Design (ADR-006: "second player with volume ramps, owned by the handler"): `CrossfadeEngine` (`data/crossfade_engine.dart`) puts both players behind the existing `PlaybackEngine` port; `OffbeatAudioHandler` builds it from its engine plus `secondPlayer:` (a `CrossfadePlayer`: engine, equalizer, loudness enhancer) and owns / disposes it, so the handler's queue, transport, stall (BUG-002) and gap (WI-042) rules keep driving one engine unchanged. Off (default, `setCrossfade(null)`): the second player holds nothing and every command goes to one player — the gapless playlist is untouched (AC3 path). On: the standby holds a copy of the queue (sources, inserts, removes, moves, play order, repeat, shuffle with the active player's order) and waits paused at volume 0 at the next item in play order (preload next). `Crossfade.plan` (`domain/crossfade.dart`): the fade starts length + 100 ms before the end in real time at the current speed (so the outgoing player never runs into the next item audibly), a song shorter than two fades fades over half its length, a seek past the start fades at once over what is left, no fade under 1 s. At the start the standby plays at volume 0 and the roles swap at once (hand-over): snapshots, position, play order and auto advances follow the incoming player, so the handler's `mediaItem` / `queueIndex` / position move to the next song when its fade starts (as the lock screen shows it); ramps every 50 ms on the equal-power curves (in = sin, out = cos of t·π/2), clock-based (late timers do not lengthen the fade); at the end the outgoing player pauses and becomes the standby, preloaded with the item after. No fade with repeat one, after the last item with repeat off, or when the standby failed / is not at the next item (the active player then runs into it gaplessly and reports it as before). |
| 2026-12-02 | Same sound on both players (owner ask, tested): speed goes to both (also while off); equalizer changes go to both (`_BothEqualizers`: the handler waits for the first only; the second follows with the latest settings, so a second player that has not loaded audio yet, whose Android equalizer has no bands, never holds the handler up; a refusal is sent again with the next change); volume and loudness boost go to the active player, and at the hand-over the incoming player starts from the outgoing one's volume and boost, so nothing changes until the handler sets the next song's gain — the outgoing song keeps its own gain and boost through the fade. `audio_startup.dart` builds a second just_audio player with its own `AndroidDeviceEqualizer` and `AndroidDeviceLoudness` (Android effects are per audio session). |
| 2026-12-02 | For session 2 (Edge cases), current behaviour noted: a queue change, seek, skip, pause, stop or turning crossfade off during a fade cuts the outgoing song (tested for pause only, labelled "session 2 reviews it"); a sleep-timer fade or a duck during a crossfade reaches only the incoming player; back-to-back very short songs fade one into the next all the way (each over half its length); the album rule (no crossfade between consecutive tracks of the same album with gapless on) is not built yet; ARCHITECTURE.md (snapshot first) and CHANGELOG at close. |
| 2026-12-02 | For session 3: crossfade is not yet wired from the settings (`setCrossfade` has no caller), so the app still plays gaplessly. To decide then: the settings default `crossfadeEnabled = true` (WI-021) conflicts with ADR-006 "Off by default; gapless stays exact when off". |
| 2026-12-02 | Verification (session 1, emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2568 passed, 1 failed — the search benchmark (BUG-007, known load-sensitive), run alone right after: passed. New tests (38): `test/features/player/domain/crossfade_test.dart` (8: equal power, curves, length limits, plan timing at 1× / 2×, short songs, seek near the end), `test/features/player/data/crossfade_engine_test.dart` (22, fake players + fake timers: off untouched, preload next, repeat / shuffle / edits copied, a failed preload, ramp timing at 3.9 s / +1 s / +3 s / +6 s, 50 ms steps, 2×, short song, 12 s and the swap back, seek near the end, pause during a fade, volume / boost / equalizer / speed on both), `test/features/player/data/offbeat_audio_handler_crossfade_test.dart` (8: hand-over of `mediaItem`, `queueIndex`, position; gains and boosts per song; speed; equalizer; dispose). Existing handler tests unchanged and green. |
| 2026-12-02 | Session 1/3 done: dual-player `CrossfadeEngine` owned by the handler (preload next, equal-power ramps every 50 ms, hand-over of metadata and position streams at the fade start), second just_audio player with its own equalizer and loudness enhancer, same speed / equalizer / gain / boost on both (tested), ramp timing tests with fake players; next: session 2 — Edge cases |
| 2026-12-02 | Session 2 start: WI-043 In Progress, log says "Session 1/3 done". Owner decisions D1–D4 written into §2. |
| 2026-12-02 | D1 (`CrossfadeEngine`): `seek` (the handler's next, previous, seek and picked queue item all seek the engine), `setSources` (a new queue, e.g. a song picked from a list), `stop` and crossfade off end a fade as a cut: the outgoing player goes to silence along the equal-power curve over `cutRamp` (150 ms, 3 steps of 50 ms), then pauses; the incoming player comes up from its fade level to its full level over the same 150 ms (no jump in either). The freed player then waits at the item after the new current one (or gets the new queue, crossfade off: is emptied). D2: `pause` pauses both and freezes the fade (levels held exactly; the fade's clock counts only playing time); `play` plays both and the ramps go on from that point (total fade time unchanged). A skip while the fade is paused ends it silently. D3: queue edits no longer end a fade; they reach both players (the outgoing item's index follows the edit). An edit that removes the incoming item (`removeSources` over it) or moves it (`moveSource` from it) cancels the fade (`canRevertFade`): the outgoing player is active again and comes back to its level over 150 ms, the incoming one goes silent and pauses, misses that edit and is loaded again with the queue once free, waiting at the new next item; the fade is then planned afresh (`Crossfade.plan`: past its start point it starts at once over the time left, none under 1 s). In the handler the incoming song is the current item, which `removeQueueItemAt` refused: it now accepts it while a fade can be cancelled (the UI's swipe-to-remove of the next song can land just after the hand-over); outside a fade it still throws. No UI path moves the current item, so "moved" is reached through the engine only (tested there). Decision (recommended, taken per owner rule): an edit that removes the outgoing song leaves the fade alone (it fades out as planned; that player is loaded again afterwards) and the fade can no longer be cancelled. Standby reloads wait until no command is under way, so an edit is never applied to it twice. D4: `Crossfade.playsGapless` (domain; same album id, same disc, track + 1, gapless on), queue items now carry `albumId`, `discNumber`, `trackNumber` extras (`OffbeatMediaItems.albumPlaceOf`); the handler gives the engine `gaplessBetween`, asked when a fade is due, so the active player runs into the next album track gaplessly (and reports the auto advance as before); `setGapless` plans again. Play history: a cancelled fade makes the outgoing song current again with seconds left, below the 30 s count threshold, so nothing is counted twice. Kept as noted in session 1 (recommended, no owner ask): a sleep-timer fade or duck during a crossfade reaches only the incoming player (the outgoing one is fading out within 12 s anyway). |
| 2026-12-02 | Tests (session 2): `crossfade_engine_test.dart` +10 (the session 1 "pause cuts the outgoing song" test replaced by D2's): next during a fade (outgoing levels at 50 / 100 / 150 ms on the cos curve, incoming up to 1, the freed player preloaded after), seek in the incoming song, picking a song (new queue to the freed player once silent), stop and crossfade off, pause holds both and play goes on (6 s of fading in all), skip while paused, edits elsewhere (play next, insert before the outgoing song, move, remove, shuffle on / off: fade untouched, both players hold the same queue), removing the incoming song (outgoing back to full, fresh fade into the new next song), moving it, removing the outgoing song, the same-album predicate (no fade, gapless run-in, next pair fades). `offbeat_audio_handler_crossfade_test.dart` +11: next, previous, pause / play, removing the incoming (current) song, other edits, the current song still not removable outside a fade, album tracks with gapless on / off, another album, a skipped track number, gapless turned off near the end. `crossfade_test.dart` +2 (`playsGapless`), `media_items_test.dart` +2 (`albumPlaceOf`). Mutation check: a 300 ms cut ramp or a disabled revert each fail tests. AC3: the WI-024 gapless test ("gapless one item runs into the next without a command or a jump", `offbeat_audio_handler_test.dart`) passes with crossfade off. |
| 2026-12-02 | Verification (session 2, emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2594 passed, 0 failed. |
| 2026-12-02 | Session 2/3 done: edge cases per owner decisions D1–D4 (cut with 150 ms ramps on skip / seek / pick / stop, pause holds and play resumes the fade, edits keep the fade, removing or moving the incoming song cancels it, same-album gapless rule), 25 new tests, WI-024 gapless test green with crossfade off; next: session 3 — Settings wiring, listening check, close |
| 2026-12-02 | Session 3 start (owner: "when it is done, then continue with session 3"; recommended options taken, owner instruction 2026-12-02). Default conflict decided: `SettingsDefaults.crossfadeEnabled` true (WI-021) → **false**, as Accepted ADR-006 says ("Off by default"); options were keep true (contradicts the ADR) or follow the ADR (recommended). A stored choice is kept; only installs that never set it change. The artboards A-S60 / B-S14 / B-S51 draw it on (sample values). |
| 2026-12-02 | Settings wiring: `playbackSettingsSyncProvider` also listens to crossfade on / off, its length and the app mode: off → `setCrossfade(null)`; Studio → the stored length; Simple → `SettingsDefaults.crossfadeSeconds` (6 s), as the scope says ("Simple switch uses the default length"). S-51: Crossfade slider first in the group (`B-S51` spec from the built `.dc.html`: label + "6 s" in body-l / text-2 tabular, 6 px `surface-3` track with the accent part, 16 px `text-1` thumb, "Off" / "12 s" micro text-3, padding 12 / 16 / 14, row 106 px); one value 0–12, 0 = off (the length is kept, so on again restores it); stored once per gesture. No slider component existed (the seek bar is time-based): `OffbeatSliderRow` added in `lib/design/components/controls/slider.dart` with `test/design/components/controls/slider_test.dart`, per the prompt's rule ("If a component is missing, add it to lib/design/components/ with a test, inside this WI"), as WI-034 / WI-036 / WI-039 did; `lib/design/**` and `test/design/**` are not in §3's list: recommended option taken (owner instruction 2026-12-02). 48 px target on the design's track centre (standing rule). Strings: `playbackSettingsCrossfade`, `playbackSettingsCrossfadeSeconds`, `playbackSettingsCrossfadeOff`; the screen reader says "6 seconds" (existing `studioHubCrossfadeSeconds`). Simple's S-60 switch already stored its value (WI-039); unchanged. |
| 2026-12-02 | Device check (AC2, Android; API 37 Pixel_8 emulator): new `test/features/player/device/crossfade_harness.dart` (three generated 10 s tones, two real just_audio players, 3 s fades, samples every 50 ms). First run 5/6: "remove" failed on the harness's own check (it looked for song 1 at full volume 400 ms after the remove, but with ~2 s left the fresh fade into song 3 had already started, as designed); check corrected to the ramp-back window. Second run **6/6**: fade — hand-over 2991 ms after the start (planned 2900), both playing 2900 ms, v1² + v2² 1.000…1.000, then song 1 paused, song 2 at 1.0; skip — song 1 paused 150 ms after next, song 3 current at 1.0; pause — both paused, levels 0.86 / 0.51 held for 2 s, after play the fade ended 1.9 s later; remove — song 1 current again, back up to 1.00, fresh fade into song 3 right after, queue of 2; off — the second player never played, song 1 ran into song 2 on one player; album — no fade between tracks 1 and 2 (gapless on). App (data backed up first, restored after): S-51 opened from the Studio tab's Crossfade tile ("Crossfade. Off"); the slider tapped at its middle stored `crossfadeEnabled = true`, `crossfadeSeconds = 6`, no exception in logcat; Simple mode S-60 shows the switch off. Emulator closed. Listening by ear: BACKLOG "Open device checks" under WI-052 (recommended option taken, as in WI-041 / WI-042). |
| 2026-12-02 | Found and fixed in this session (own new code, before close): the slider's "12 s" end label sat next to "Off" (loose `Flexible`s) in the first render; fixed with `spaceBetween` plus a test for both ends. |
| 2026-12-02 | Verification (session 3, emulator closed): `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2607 passed, 0 failed. |

## 8. After (filled when closing)

Closed 2026-12-02 (three sessions, one run).

**Files created**
- `lib/features/player/domain/crossfade.dart`, `lib/features/player/data/crossfade_engine.dart`
- `lib/design/components/controls/slider.dart`
- `test/features/player/domain/crossfade_test.dart`, `test/features/player/data/crossfade_engine_test.dart`, `test/features/player/data/offbeat_audio_handler_crossfade_test.dart`, `test/design/components/controls/slider_test.dart`, `test/features/player/device/crossfade_harness.dart`
- `docs/features/FEAT-002-flutter-app/screenshots/WI-043/B-S51-PlaybackSettings.png` (render), `B-S51-PlaybackSettings-light-emulator.png`, `A-S60-Settings-light-emulator.png`
- `docs/architecture/history/ARCH-050-2026-12-02.md`

**Files modified**
- `lib/features/player/data/offbeat_audio_handler.dart` (second player, `setCrossfade`, the incoming item removable during a fade, same-album rule), `audio_startup.dart` (second just_audio player with its own equalizer and loudness enhancer), `media_items.dart` (album place extras), `playback_settings_providers.dart` (crossfade sync), `lib/features/player/README.md`
- `lib/features/settings/domain/settings_repository.dart` (crossfade off by default), `presentation/studio/studio_playback_settings_view.dart`, `presentation/shared/playback_settings_page.dart`, `lib/features/settings/README.md`
- `lib/design/components/controls/controls.dart` (export), `lib/design/README.md`
- `lib/l10n/app_en.arb` (+ generated `app_localizations*.dart`)
- Tests: `media_items_test.dart`, `playback_settings_providers_test.dart`, `playback_settings_test.dart`, `playback_settings_screenshots_test.dart` (now writes to WI-043's folder), `simple_settings_test.dart`, `studio_hub_test.dart`, `settings_providers_test.dart`, `shared_preferences_settings_repository_test.dart` (default off)
- Docs: this file, BACKLOG, CHANGELOG, ARCHITECTURE.md (v1.48)

**Deleted:** none.

**Summary:** crossfade per ADR-006: a second player behind the engine port, owned by the handler; preload next, equal-power ramps every 50 ms, hand-over of metadata and position at the fade start; owner decisions D1–D4 for skips, pause, queue edits and consecutive album tracks; the S-51 slider and the S-60 switch drive it; off by default, and with it off the queue is the WI-024 gapless playlist, untouched.

**Verification:** `dart format --set-exit-if-changed .` exit 0; `flutter analyze` No issues found; `flutter test` 2607 passed, 0 failed (Before: 2530 passed + 1 known load-sensitive failure; 76 new tests over the three sessions).

**Acceptance criteria evidence**
- AC1: `crossfade_engine_test.dart` (32: ramp timing at 3.9 s / +1 s / +3 s / +6 s, 50 ms steps, 2×, short song, 12 s; skip / seek / pick / stop / off cut with 150 ms ramps; pause holds both, play resumes; edits elsewhere keep the fade; removing or moving the incoming song cancels it; removing the outgoing song; same album), `offbeat_audio_handler_crossfade_test.dart` (19: hand-over, gains, next, previous, pause / play, removing the incoming song, other edits, album rule with gapless on / off).
- AC2: Android: device check on the API 37 emulator, 6/6 (see §7); listening by ear on a phone in BACKLOG "Open device checks" (WI-052). iOS: N/A (ADR-009).
- AC3: "gapless one item runs into the next without a command or a jump" (`offbeat_audio_handler_test.dart`, WI-024) passes; crossfade is off unless set, and the harness's "off" check showed one player across the join.

**Screenshots and differences** (`B-S51-PlaybackSettings`: a render with the artboard's values, plus the emulator in the stored light theme; `A-S60-Settings`: emulator, Simple, light):
- B-S51: Mono audio row and the Quality group not shown: intentional (ADR-008).
- B-S51 / A-S60 on the emulator: crossfade shows Off (slider at its left end, switch off) where the artboards draw 6 s / on: intentional (ADR-006 default; the render with 6 s matches the artboard).
- B-S51: the slider's target is 48 px (design 44) on the same track centre; the row stays 106 px: intentional (standing rule).
- B-S51 emulator: light theme, so the thumb is the light `text-1` (Ink): intentional (stored theme; the dark render matches the artboard's colours).
- The "12 s" end label at the left in the first render: fixed (see §7).

**iOS:** every iOS step and criterion N/A (ADR-009).
