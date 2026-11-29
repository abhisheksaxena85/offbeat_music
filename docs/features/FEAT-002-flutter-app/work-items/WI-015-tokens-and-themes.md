# WI-015 — Design tokens, typography and themes

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Ready |
| Depends on | WI-014; ADR-007 accepted |
| Prompt | `../prompts/WI-015.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

`lib/design/` holds the Lamplight tokens (colour, type, spacing, radius, motion) and dark and light `ThemeData`, with Bricolage Grotesque bundled, and tests prove the values match `design-direction.md`.

## 2. Scope

**In scope**
- Colour tokens dark and light (`design-direction.md` §2.1) as a `ThemeExtension` plus a `ColorScheme`
- Type scale (§3): eight styles with weight, size, line height, width axis (`FontVariation('wdth', …)`), letter-spacing, tabular figures where §3 says so
- Bundled Bricolage Grotesque variable TTF and its OFL licence (registered with `LicenseRegistry`)
- Spacing, radius (§4), elevation/blur, motion tokens (§6)
- Theme mode provider: system / dark / light (default dark)

**Out of scope**
- The accent from artwork (WI-016)
- Components (WI-017, WI-018)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/tokens/*.dart, lib/design/theme/*.dart | New |
| assets/fonts/BricolageGrotesque*.ttf, assets/fonts/OFL.txt | New |
| pubspec.yaml | Modify (fonts, assets) |
| test/design/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — Every colour value in `design-direction.md` §2.1 (dark and light) exists as a token with the same hex value; a test lists them all.
- [ ] AC2 — Every row of the contrast table in `design-direction.md` §9 is asserted in a test (computed WCAG ratio ≥ the required ratio).
- [ ] AC3 — The eight type styles render with the specified width axis; a widget test checks size, weight, height and the `wdth` variation of each.
- [ ] AC4 — Dark and light themes switch at run time through the theme provider; default is dark.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: design layer added
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-015: Design tokens, typography and themes`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
