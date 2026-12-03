# WI-069 — Windows release package, signing notes and integration tests

> Platforms: Android, macOS and Windows (ADR-014, once Accepted). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-005 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-068 |
| Prompt | `../prompts/WI-069.prompt.md` |
| Related ADR | ADR-014 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

A Windows release of Offbeat as an MSIX package, built and tested on CI, with the owner's signing steps written down.

## 2. Scope

**In scope**
- Identity `com.invospec.offbeatmusic` / publisher placeholder for the owner, app name Offbeat, icon (`.ico` and MSIX assets) from WI-053's mark.
- MSIX with the `msix` package (latest stable) or the Windows App SDK packaging, minimum Windows 10 1809; capability list minimal (no broadFileSystemAccess: folders come from the picker).
- CI: build the MSIX artifact and run the desktop integration flows on `windows-latest`; keep outputs.
- README: signing with the owner's certificate, sideload and Store notes; owner checks on a real Windows PC (audio, SMTC, folders, voice) listed.

**Out of scope**
- Microsoft Store submission.

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| windows/** (icons, runner metadata) | Modify |
| .github/workflows/windows.yml | Modify |
| integration_test/** | Modify |
| README.md | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-005-desktop-macos-windows/screenshots/WI-069/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — CI produces an MSIX artifact and the integration flows pass on `windows-latest` (link the run).
- [ ] AC2 — README signing and install steps present; owner's Windows checks listed with steps.
- [ ] AC3 — Android and macOS builds unchanged.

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
| 2026-12-03 | Planned in FEAT-005 (2 sessions). |

## 8. After (filled when closing)

_Not closed._
