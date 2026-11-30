# WI-026 — First run: Launch, Welcome, Choose your mode, Music access

> **Amended by ADR-009 (2026-11-30): Android only.** Skip every iOS step below (iOS code, iOS simulator or iPhone runs, `flutter build ios`/`ipa`, Info.plist, Swift, WidgetKit, VoiceOver). Record each iOS acceptance criterion or verification step as "N/A (ADR-009)" in "After". Do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | D |
| Status | Ready |
| Depends on | WI-018, WI-021, WI-022 |
| Prompt | `../prompts/WI-026.prompt.md` |
| Related ADR | ADR-003, ADR-008 |
| Created | 2026-11-30 |
| Started | — |
| Closed | — |

## 1. Objective

A new install shows Launch, Welcome, "Simple or Studio?" and Music access exactly as designed; the answer is stored, access is requested, the scan runs with progress, and the person lands on Home in the chosen mode.

## 2. Scope

**In scope**
- S-01 Launch (native splash + the brand screen while the database and handler start)
- S-02 Welcome (one version; the Studio artboard's "I already have an account" link is hidden per ADR-008)
- S-06 Choose your mode: the two cards with the real Home of each mode in miniature (scaled, non-interactive, excluded from semantics) per `mode-question.md` §2 and §6
- S-03 Music access: reason, "Allow access", "Not now", scan progress card, "Continue"
- Store mode and first-run completion; closing the app before answering shows the question again
- Back: Music access → question → Welcome

**Out of scope**
- Shell routing after first run (WI-027)
- The real Home layouts shown in the miniatures (use the shell placeholders until WI-030/031 exist, then they appear automatically because the miniature renders the real Home widget)

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/app/first_run/**, lib/app/router.dart | New / Modify |
| android/app/src/main/res/** (splash), ios/Runner/Assets.xcassets/LaunchImage*, ios/Runner/Base.lproj/LaunchScreen.storyboard | Modify |
| lib/l10n/app_en.arb | Modify |
| test/app/first_run/** | New |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |
| `docs/features/FEAT-002-flutter-app/screenshots/WI-026/*.png` | New |

## 4. Acceptance criteria

- [ ] AC1 — A widget test walks Launch → Welcome → question → Simple → Music access (fake source: allow → scan → Continue) → Simple Home placeholder; and the same for Studio.
- [ ] AC2 — Nothing is pre-selected on the question screen; each whole card is one button with the mode name as label and the sentence as hint (semantics test).
- [ ] AC3 — Permission denied leads to a state that explains and offers "Open settings" and "Not now"; "Not now" continues to an empty library (test).
- [ ] AC4 — Screenshots of S-01, S-02, S-06, S-03 (both mode variants of S-03) compared with the artboards.

## 5. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] Screenshots of every implemented artboard stored and compared
- [ ] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done
- [ ] Committed as `WI-026: First run: Launch, Welcome, Choose your mode, Music access`

---

## 6. Before (filled when starting)

_Not started._

## 7. Execution log

| Date | Note |
|---|---|

## 8. After (filled when closing)

_Not closed._
