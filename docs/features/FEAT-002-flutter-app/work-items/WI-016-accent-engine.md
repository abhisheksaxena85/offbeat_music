# WI-016 — Accent engine: colour from artwork, brass fallback, data tone

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Ready |
| Depends on | WI-015 |
| Prompt | `../prompts/WI-016.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Given artwork bytes, the app computes the accent (dark and light), the glow and the data tone exactly as `design-direction.md` §2.2 and §2.5 define, off the UI thread and cached, and the theme cross-fades to it over 600 ms.

## 2. Scope

**In scope**
- `AccentPalette` model: accentDark, accentLight, glow, dataTone, onAccent
- Extraction with `material_color_utilities` (quantise → score → seed → HCT tones); brass fallback below the chroma threshold
- Data tone: OKLCH port of `design/gen/datatone.js`
- Isolate-based computation and a per-album cache
- An `AnimatedTheme`-style cross-fade helper (600 ms; 120 ms fade with reduce motion)

**Out of scope**
- Reading artwork from the library (WI-022); tests use the generator's sample sleeve SVGs rasterised to PNG, or generated images

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/accent/** | New |
| pubspec.yaml | Modify (material_color_utilities) |
| test/design/accent/**, test/fixtures/sleeves/*.png | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — For each of the 12 sample sleeves, the data tone equals the value in `design-direction.md` §2.5 (exact hex, or ΔE OK < 1 with the reason written down).
- [ ] AC2 — Grey or near-grey artwork returns the brass fallback (`#F2C14E` dark, `#7A5A00` light).
- [ ] AC3 — Accent dark has HCT tone 80 ± 2, accent light tone 40 ± 2, glow tone ≤ 22; on-accent ink on accent dark meets 4.5:1 (test).
- [ ] AC4 — Computation runs in an isolate; a 3000 × 3000 artwork is processed without dropping UI frames (measured in a test with a timer or documented in "After").

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-016: Accent engine: colour from artwork, brass fallback, data tone`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
