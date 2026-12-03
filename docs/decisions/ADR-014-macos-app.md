# ADR-014 — Offbeat on macOS

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-12-03 |
| Related | FEAT-005, WI-064 to WI-068; amends ADR-001, ADR-005, ADR-006 and ADR-009 |
| Approved by user | Yes (2026-12-03, owner: "Accept all the ADR from 11 to 14, where I have updated 14 with macos only.") |

## Context

ADR-009 made Offbeat Android only. On 2026-12-03 the owner asked for macOS and Windows, then the same day withdrew Windows: "Withdraw the windows build, only go with macos app." iOS, Windows, Linux and web stay out. Checked 2026-12-03:

- Library: a Mac has no MediaStore; the music is in folders. Pure-Dart tag readers exist (`audio_metadata_reader` 1.4.x: ID3, Vorbis comments, iTunes atoms; `metadata_audio`: a broader port of music-metadata). A sandboxed macOS app keeps access to a chosen folder across launches only through security-scoped bookmarks.
- Playback: just_audio plays natively on macOS (AVFoundation); `audio_service` supports macOS (Now Playing, Control Center, media keys).
- Android-only parts of the app: the Kotlin plugins (MediaStore scanner, tag reader, waveform and spectrum decoder, output switcher, effects, cast server), the equalizer and loudness enhancer, home-screen widgets.
- The owner develops on a Mac, so the Mac app is built and checked locally.

## Options considered

| Topic | Option chosen | Alternatives and why not |
|---|---|---|
| Library source | `FolderMusicSource` (same `MusicSource` interface) over user-chosen folders, Dart tag reader chosen by a spike in WI-065, `file:` ids | Native tag code in Swift (more native code to keep) |
| Folder access | Sandbox + user-selected read-only + app-scoped bookmarks | No sandbox (simpler, but rules out the App Store later and weakens safety) |
| Playback | just_audio's macOS backend, checked by a spike in WI-066 (formats, gapless, seek, two players) | A third-party backend (only if the spike fails) |
| System controls | audio_service on macOS | Custom native code |
| Layout | The phone layouts in a resizable window, content column capped and centred, mouse and keyboard support | A new desktop design (no artboards exist; a later feature if wanted) |
| Android-only features | Hidden on macOS through one capability provider: equalizer and effects, loudness enhancer, widgets, cast, car mode, waveform seek and visualizer, output switcher | Porting the Kotlin decoder (large; later if wanted) |

## Decision

Offbeat targets Android and macOS (12+). iOS, Windows, Linux and web stay unbuilt and their folders untouched. macOS uses the choices in the table above; whatever it cannot do is hidden through `PlatformCapabilities`, never shown broken.

## Consequences

- ADR-009 is amended: "Android only" becomes "Android and macOS"; ADR-001, ADR-005 and ADR-006 gain the macOS rows above.
- The README gains macOS build, signing and notarization notes.
- Every later work item names which platforms it touches; Android-only code stays in Kotlin plugins behind capabilities.
- Risk: formats AVFoundation cannot play (likely Ogg/Opus) are skipped with a message unless the WI-066 spike finds a better path.
