# WI-017 — Component kit 1: controls (buttons, chips, rows, switches, fields)

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Ready |
| Depends on | WI-015 |
| Prompt | `../prompts/WI-017.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The control components every screen uses exist in `lib/design/components/`, look like their counterparts on the Foundations artboard, and are tested for size, semantics and states.

## 2. Scope

**In scope**
- Icon set decision (ADR-007: maintained Lucide package or `lucide-static` SVGs via `flutter_svg`) and an `OffbeatIcon` wrapper
- Pill button (primary on accent in the dark theme; in the light theme primary is an Ink fill (`text1`) with a Bone label (`bg`), owner decision 2026-11-30; secondary on surface), icon button (44 × 44 target), text link button
- Chip and chip row (selected uses accent; `accentFill` is used for selected chips only)
- Section header with optional link
- Segmented control (Theme: System / Dark / Light) and the compact mode switch (`K.modeSwitch` in `gen/kit.js`)
- Switch row, navigation row (icon, label, value, chevron), grouped list container, caption
- Text field (search) with icon and trailing action
- Top bar (back, title, right slot)

**Out of scope**
- Music-specific components (WI-018)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/components/controls/**, lib/design/icons/** | New |
| pubspec.yaml | Modify (icon package or flutter_svg + SVG assets) |
| assets/icons/** (only if SVGs are used) | New |
| test/design/components/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-017/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Each component in scope exists and is used by the gallery (WI-018) or a test.
- [ ] AC2 — Every tappable component has a hit area of at least 44 × 44 (test with `tester.getSize` on the hit box) and a semantic label or role.
- [ ] AC3 — Selected, pressed, disabled and focused states are visible and tested.
- [ ] AC4 — The icon set choice and licence are recorded in ARCHITECTURE.md and ADR-007 (as a note under Consequences; the decision itself is unchanged).
- [ ] AC5 — In the light theme the primary pill is an Ink fill (`text1`) with a Bone label (`bg`); `accentFill` appears only on selected chips. Tested in both themes.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first) — expected: revision row: components
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-017: Component kit 1: controls (buttons, chips, rows, switches, fields)`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Scope amended before execution (owner decision, BACKLOG Proposed table): light theme primary fill is Ink with a Bone label, not `accentFill`; `accentFill` stays for selected chips only. Added to scope and as AC5, in this file and the prompt. Status stays Ready. |

## 8. After (filled when closing)

_Not closed._
