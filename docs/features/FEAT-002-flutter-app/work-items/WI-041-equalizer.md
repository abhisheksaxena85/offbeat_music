# WI-041 — Equalizer

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | F |
| Status | Ready |
| Depends on | WI-040 |
| Prompt | `../prompts/WI-041.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-006, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

On Android the equalizer shapes the sound with the device's bands in the designed layout, with the five presets, on/off and reset, remembered per output device; on iPhone it shows the unavailable state.

## 2. Scope

**In scope**
- AndroidEqualizer wiring in the handler
- Band mapping: device bands placed in the 7-slot layout; presets (Flat, Warm, Bass boost, Vocal, Bright) defined as 7-band curves in `gen/s_studio.js` (`PRESETS`) and interpolated onto device band frequencies
- Per-output memory (route id from audio_session)
- iOS: "Not available on iPhone" state with a short reason
- Hidden per ADR-008: Bass boost and Wider stereo switches

**Out of scope**
- Anything not listed above

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-041/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Mapping unit tests (5-band and 10-band devices; preset values at device frequencies).
- [ ] AC2 — Manual on Android: audible change with Bass boost preset; settings restored after restart and per headphones vs speaker (record).
- [ ] AC3 — Screenshot compared with `B-S50-Equalizer`; differences from 7 bands listed as intentional (ADR-006).

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-041: Equalizer`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
