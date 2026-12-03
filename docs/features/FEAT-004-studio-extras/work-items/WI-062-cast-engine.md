# WI-062 — Cast engine: Google Cast session and local file server

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Ready (starts once its ADRs are Accepted) |
| Depends on | WI-061 |
| Prompt | `../prompts/WI-062.prompt.md` |
| Related ADR | ADR-013, ADR-008 |
| Created | 2026-12-03 |
| Started | — |
| Closed | — |

## 1. Objective

The app can send the current queue to a Chromecast or Cast-enabled speaker on the same Wi-Fi and control it, with playback handed back to the phone when casting stops.

## 2. Scope

**In scope**
- `flutter_chrome_cast` (latest stable, Android) with the Default Media Receiver (app id `CC1AD845`), discovery, session start/stop, remote media client.
- A small HTTP server in Kotlin that streams the track's `content://` URI and its artwork with Range support, bound to the Wi-Fi address, URLs carrying a random per-session token, running only while a cast session is active.
- Hand-over: on connect the phone pauses and the remote loads the queue (Cast queue items) at the current position; transport, seek, next/previous, shuffle and repeat go to the remote; the notification and lock screen (audio_service) show the remote state; on disconnect the phone takes the queue back at the remote position, paused.
- Formats the Default Media Receiver plays (MP3, AAC, FLAC, Ogg/Opus, WAV); a track it cannot play (e.g. ALAC) is skipped with a message, never silently.
- Permissions: `INTERNET` (needed for local sockets; release builds have none today, WI-053), `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`; check what Android 16/17 require for local-network access and add it with a reason if needed. Record the permission change in the README's privacy notes.

**Out of scope**
- The device picker and UI (WI-063).
- Casting video, DLNA / AirPlay, casting from Simple mode (Variant A has no output screen).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| android/app/src/main/** (manifest, Kotlin server, cast options provider) | New / Modify |
| lib/features/player/** (cast service, handler hand-over) | New / Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| README.md (privacy / permissions section) | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-062/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [ ] AC1 — Tests with fake cast and server: hand-over both ways keeps queue, index and position; controls route to the remote while connected; unsupported formats are skipped with a message.
- [ ] AC2 — Server tests: Range requests, wrong token rejected, server stops when the session ends.
- [ ] AC3 — Real check (owner, phone + Cast device on the same Wi-Fi) listed in the open device checks; on the emulator, discovery and server start are checked as far as the emulator allows (recorded).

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
| 2026-12-03 | Planned in FEAT-004 (3 sessions). |

## 8. After (filled when closing)

_Not closed._
