# WI-036 — Now Playing (both modes)

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | E |
| Status | Ready |
| Depends on | WI-035 |
| Prompt | `../prompts/WI-036.prompt.md` |
| Related ADR | ADR-001, ADR-002, ADR-003, ADR-007, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Now Playing controls the current track in both modes, with the accent and glow following the artwork, the play/pause morph, like, shuffle, repeat and seek; Studio adds the waveform seek, quality and output chips, tools row and lyric preview.

## 2. Scope

**In scope**
- Sleeve (Hero from the dock), title, artist, like, seek, transport at the same y in both modes (y = 600 on 844)
- Accent and glow cross-fade 600 ms on track change
- Play ↔ pause shape morph (circle ↔ rounded square); none with reduce motion
- Simple: one "Up next" line
- Studio: waveform seek (computed in the background per track and cached; plain seek bar until ready), quality chip, output chip (opens WI-044 placeholder), tools row (sleep timer, EQ, speed, lyrics), lyric preview line
- Swipe down to close
- Hidden per ADR-008: visualizer entry in the Studio tools row

**Out of scope**
- Up Next and Lyrics sheets (WI-037)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/features/**/presentation/** (screens of this WI) | New / Modify |
| lib/features/**/{domain,data}/** (only what these screens need) | Modify |
| lib/app/routes/** (replace placeholders) | Modify |
| lib/l10n/app_en.arb | Modify |
| test/features/** | New / Modify |
| pubspec.yaml | Modify (a maintained waveform-extraction package; if none fits, record the options in the WI log and ask the owner before adding anything) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-036/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Widget tests for all controls and both layouts; accent updates on track change (fake palette).
- [ ] AC2 — Waveform: computed off the UI thread for a 5-minute file in under 2 s on an emulator (number in "After"); fallback shown before.
- [ ] AC3 — Screenshots of the four artboards compared, including light.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-036: Now Playing (both modes)`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
