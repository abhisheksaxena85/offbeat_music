# WI-057 — WAV tags: read RIFF INFO and ID3 chunks

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-056 |
| Prompt | `../prompts/WI-057.prompt.md` |
| Related ADR | ADR-005 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

Tagged WAV files show their real title, artist, album, genre, year, track number and artwork instead of the file name and folder.

## 2. Scope

**In scope**
- In the scanner's Kotlin tag reader (WI-022 / WI-042): read the RIFF `LIST`/`INFO` chunk (`INAM` title, `IART` artist, `IPRD` album, `IGNR` genre, `ICRD` year, `ITRK` or `IPRT` track) and an embedded `id3 ` / `ID3 ` chunk (ID3v2: the same frames the MP3 path reads, plus `APIC` artwork and ReplayGain `TXXX`).
- Precedence: ID3 chunk over INFO over Android's `MediaMetadataRetriever` values; text encodings: INFO is usually Latin-1 or UTF-8, decide by validity, never show mojibake for plain ASCII.
- Existing libraries: unchanged WAV files are skipped by change detection, so the first scan after this update re-reads every WAV once (a stored reader version, like WI-042's gain re-read).
- Close the BACKLOG "WAV tags" row.

**Out of scope**
- Writing tags to files (ADR-005: edits stay in the app).
- AIFF, BWF `bext` and other chunks (log as Proposed if found useful).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| android/app/src/main/kotlin/com/invospec/offbeatmusic/** (tag reader, scanner plugin) | Modify |
| lib/features/library/data/** (scanner, re-read marker) | Modify |
| lib/core/database/** (only if a column is needed; then schema + migration test) | Modify |
| test/features/library/**, test/core/database/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-057/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Unit tests with generated WAV files: INFO only; ID3 only; both (ID3 wins); Latin-1 and UTF-8 INFO text; artwork from APIC; no tags (falls back as today).
- [ ] AC2 — On the emulator: a tagged WAV shows its title, artist and album in Library and Now Playing after the update's one-time re-read (screenshot).
- [ ] AC3 — A full rescan of WI-052's 10 000-track library is not slower than before by more than 5 % (recorded).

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
