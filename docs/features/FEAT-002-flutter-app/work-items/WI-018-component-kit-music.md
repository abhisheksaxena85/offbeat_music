# WI-018 — Component kit 2: music components and component gallery

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Ready |
| Depends on | WI-016, WI-017 |
| Prompt | `../prompts/WI-018.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

The music-specific components exist (artwork, track row, tiles, cards, shelves, seek bar, sheets, empty state, the spinning dock disc), and a debug-only gallery shows every component in dark and light for review.

## 2. Scope

**In scope**
- Artwork widget: radius by size (6 ≤ 64 px, 10 large), circle for artists, placeholder, cached thumbnails
- Track row: 60 px (Simple) / 52 px (Studio), current-track state with animated equalizer bars in the accent, trailing action
- Tile, card, shelf (horizontal list with header)
- Seek bar: thickens under the finger, time label above the thumb, played part in accent
- Sheet scaffold: 28 px top corners, handle, translucent header with blur (solid when reduce transparency is on)
- Empty / error state block
- Dock disc: sleeve that turns while playing, conic progress ring in accent, stops when paused; no spin with reduce motion
- Glow background (radial wash, ≤ 60% opacity)
- Gallery route `/debug/gallery`, only in debug builds

**Out of scope**
- The docks themselves (WI-028, WI-029)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/components/music/** | New |
| lib/app/debug/gallery_page.dart | New |
| lib/app/router.dart | Modify (debug route) |
| test/design/components/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-018/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — Each component in scope exists, appears in the gallery, and has a widget test.
- [ ] AC2 — The seek bar reports drag start, update and end and shows the time label while dragging (test).
- [ ] AC3 — The disc animation stops when paused and is absent with `MediaQuery.disableAnimations` (test).
- [ ] AC4 — Gallery screenshots in dark and light are saved and compared with the Foundations artboard; differences listed.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-018: Component kit 2: music components and component gallery`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
