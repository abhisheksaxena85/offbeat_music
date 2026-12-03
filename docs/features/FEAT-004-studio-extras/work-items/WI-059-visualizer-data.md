# WI-059 — Visualizer data: spectrum frames from the file

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-058 |
| Prompt | `../prompts/WI-059.prompt.md` |
| Related ADR | ADR-011 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

For any track the app can produce, in the background, a compact spectrum (bands per frame) that the visualizer plays in sync with the music, without the microphone permission Android's live Visualizer needs.

## 2. Scope

**In scope**
- Extend WI-036's Kotlin decoder: decode PCM in windows, FFT (e.g. 2048-point Hann), fold into 24 log-spaced bands (40 Hz to 16 kHz), 20 frames per second, 8-bit magnitudes with a per-track peak normalisation.
- Cache per track like the waveform cache (versioned file format, size ≈ 24 B × 20 fps × duration), computed for the playing track first and the next queued track after; cancelled when skipped; never on the UI isolate.
- Dart reader: frame lookup by position with interpolation, so a 60 fps animation can sample it.
- Clear cache (WI-039 Storage) also clears spectrum files.

**Out of scope**
- The screen itself (WI-060).
- Live capture with `android.media.audiofx.Visualizer` (needs RECORD_AUDIO; rejected in ADR-011).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| android/app/src/main/kotlin/com/invospec/offbeatmusic/** (decoder, spectrum) | Modify / New |
| lib/features/player/** (spectrum service, cache, providers) | New / Modify |
| lib/features/settings/** (Clear cache) | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-059/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Tests: a generated 1 kHz sine puts its energy in the right band; silence gives zeros; frame count matches duration × 20; cache round-trip and version check.
- [ ] AC2 — Emulator timings for 5-minute MP3, FLAC 16/44.1 and FLAC 24/96 files (as WI-036 did): spectrum ready in under 3 s each, UI isolate free (recorded).
- [ ] AC3 — Clear cache removes spectrum files (test).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [ ] BACKLOG status = Done

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (2 sessions). |

## 8. After (filled when closing)

_Not closed._
