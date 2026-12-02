# BUG-011 — Two unexplained navigation glitches, each seen once on the emulator

> **Android only (ADR-009).** Skip every iOS step; do not touch `ios/`.

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Status | Deferred (owner rule 2026-12-01: fixed in the bug-fix phase after WI-053) |
| Depends on | WI-053 (bug-fix phase starts after it) |
| Related | WI-031 (glitch 1, session 3), WI-038 (glitch 2, session 1), WI-027 (router, redirects, `ModeSwitch`), WI-036 / WI-038 (Now Playing gestures) |
| Prompt | To be written at the start of the bug-fix phase |
| Related ADR | ADR-003 (routing) |
| Created | 2026-12-02 (logged in WI-039 session 1, owner instruction) |
| Started | — |
| Closed | — |

## 1. Objective

Find out whether either glitch is a real defect, and fix it if it is: a relaunch always opens the stored mode's Home (never Settings or another screen nobody opened), and closing Track options then swiping up on Now Playing always opens Up Next | Lyrics (never drops to Home).

## 2. Steps to reproduce (each seen once, not reproduced)

**Glitch 1 — a relaunch showed Settings before anything was tapped (WI-031 session 3, 2026-12-01)**
1. Pixel_8 API 37 emulator, debug build, the 80 fictional tracks from WI-030 on it, the app in Studio.
2. Relaunch the app (the session was capturing Studio Home screenshots, relaunching between captures).
3. Seen: one capture right after a relaunch showed the S-60 Settings placeholder (at that time a `RoutePlaceholderPage`) before any tap. Expected: Studio Home.
4. Repeats: 1 of 5 launches; the 4 later launches each opened Home.

**Glitch 2 — closing Track options and swiping up ended on Home (WI-038 session 1, 2026-12-02)**
1. Pixel_8 API 37 emulator, just booted (the emulator runs 3–5× slower for some minutes after boot), profile build, Studio.
2. Play a song, open Now Playing, open Track options (its "More options"), tap Close, then swipe up on Now Playing.
3. Seen: the app ended on Home (Now Playing gone, no Up Next sheet). Expected: Up Next | Lyrics opens over Now Playing.
4. Repeats: 1 of 5 runs of the same sequence; the 4 later runs (emulator warmed up) opened Up Next.

## 3. Evidence

- WI-031 execution log, session 3 row (`docs/features/FEAT-002-flutter-app/work-items/WI-031-home-studio.md`): "One capture right after a relaunch showed the Settings placeholder before any tap; not reproduced in four later launches (each opened Home)." No screen recording or logcat kept.
- WI-038 execution log, session 1 row (`docs/features/FEAT-002-flutter-app/work-items/WI-038-track-options-sleep.md`): "One run right after boot ended on Home after Close + swipe up; not reproduced in 4 further runs of the same sequence (the emulator is 3–5× slow after boot)". No screen recording or logcat kept.
- Further occurrences are added to the execution log below (steps, screen recording if possible).

## 4. Suspected cause and options

- Glitch 1 suspects: (a) the capture tool ran a tap or an intent from the previous step late (Home's Settings button is at the top right, where the capture flow tapped before); (b) a stored or restored route: Android restoring the activity's last route state on relaunch while `AppRedirects` only sends `/start` to the Home; (c) a deep-link path passed by `MainActivity.getInitialRoute()` (BUG-004) from a stale intent.
- Glitch 2 suspects: (a) the Close tap's pop and the swipe's push racing on a slow emulator, so the swipe's vertical drag reached Now Playing's swipe-down-to-close (`NowPlayingSwipeToClose`) instead of its swipe up; (b) a double pop: Close (`router.pop`) plus the sheet's own dismissal on the drag, popping Now Playing too.
- Options: (A) reproduce on a just-booted emulator with `adb shell screenrecord` and `adb logcat` running, plus go_router's `debugLogDiagnostics`, then fix what is found; (B) a widget test with slow frames (`tester.pump` in small steps) for glitch 2's Close-then-swipe order; (C) close both as not reproducible after (A) finds nothing in 20 runs each.

## 5. Acceptance criteria (draft; confirmed in the bug-fix phase)

- [ ] AC1 — Glitch 1: 20 relaunches (warm and just after boot) all open the stored mode's Home; or the cause is found, fixed and tested.
- [ ] AC2 — Glitch 2: 20 runs of Close then swipe up (10 just after boot) all open Up Next; or the cause is found, fixed and tested.

## 6. Definition of done

- [ ] All acceptance criteria met with evidence
- [ ] `dart format` clean, `flutter analyze` no new issues, `flutter test` green
- [ ] Tests added/updated for new logic
- [ ] CHANGELOG updated
- [ ] BACKLOG status = Done

---

## 7. Before (filled when starting)

- Files and their current behaviour:
- Current test status:

## 8. Execution log

| Date | Note |
|---|---|
| 2026-12-02 | Opened `Deferred` in WI-039 session 1 (owner instruction): the two glitches from WI-031 and WI-038, each seen once and not reproduced. No code changed. |

## 9. After (filled when closing)

- Files created:
- Files modified:
- Files deleted:
- Summary of change:
- Verification: format / analyze / test results
- Follow-up WIs created:
