# ADR-012 — Voice search with on-device recognition only

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-12-03 |
| Related | FEAT-004 WI-061; FEAT-005 WI-067 (macOS); amends ADR-008 |
| Approved by user | Yes (2026-12-03, owner: "Accept all the ADR from 11 to 14, where I have updated 14 with macos only.") |

## Context

`B-S11-Search` draws a voice button in Studio's search field; ADR-008 hid it. Offbeat makes no network calls (FEAT-002 constraints) and has no internet permission in release builds. `speech_to_text` (checked 2026-12-03) wraps the platform recognizer on Android, iOS, macOS and web, and on Windows through `speech_to_text_windows`; Android 12+ offers on-device recognition on most phones, older ones send audio to an online service.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| Platform recognizer, on-device only; button hidden where on-device is unavailable | Private, offline, no new service; consistent with the app's promise | Not every phone or language gets the button |
| Platform recognizer, online fallback allowed | Works on more phones | Audio leaves the phone through Google's service; breaks the offline promise |
| Bundle a Whisper model | Same everywhere | Tens to hundreds of MB, slow on low-end phones |

## Decision

Use `speech_to_text` with on-device recognition only. The microphone button appears only in Studio and only when on-device recognition is available; the microphone permission is asked on first use with a one-line reason. Audio is never stored. macOS follows the same rule (WI-067).

## Consequences

- New permission `RECORD_AUDIO` (asked only on tap) and a manifest `<queries>` entry; ADR-008's voice row becomes built after WI-061.
- Some phones will not show the button; recorded in the phone checks.
