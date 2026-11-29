# WI-019 — Spike: reading the music library on Android and iOS

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | B |
| Status | Ready |
| Depends on | WI-014; ADR-005 accepted |
| Prompt | `../prompts/WI-019.prompt.md` |
| Related ADR | ADR-005, ADR-006 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

Prove, with throwaway code, that the approach in ADR-005 works on both platforms before WI-022 builds it properly: list tracks from the system library, get artwork, and play one item through just_audio.

## 2. Scope

**In scope**
- Minimal Kotlin method channel: permission + `MediaStore.Audio` query (first 50 rows) + one embedded artwork
- Minimal Swift method channel: media library permission + `MPMediaQuery.songs()` (first 50 with `assetURL`) + one artwork
- Playing one Android `content://` URI and one iOS `ipod-library://` URL with just_audio
- A written report

**Out of scope**
- Production code, error handling, database writes
- Background playback

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| spikes/library_access/** (a separate tiny Flutter app or a branch-free folder excluded from the main build) | New |
| docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md | New |
| docs/decisions/ADR-005-music-source-local-library.md | Modify (a "Spike result" section only) |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [ ] AC1 — On an Android emulator or device with ≥ 50 audio files, the spike lists them with title, artist, album, duration and plays one.
- [ ] AC2 — On an iOS device with synced, non-DRM music (the simulator has no music library; if no device is available, say so and stop), the spike lists items with an asset URL and plays one.
- [ ] AC3 — The report records: device and OS versions, permissions and plist/manifest keys needed, query time for the items found, what failed, and a recommendation.
- [ ] AC4 — If any part of ADR-005 does not hold, the WI stops as `Blocked` and asks the owner to revise ADR-005 before WI-022.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-019: Spike: reading the music library on Android and iOS`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
