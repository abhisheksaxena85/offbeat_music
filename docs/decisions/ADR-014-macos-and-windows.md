# ADR-014 — Offbeat on macOS and Windows

| Field | Value |
|---|---|
| Status | Proposed |
| Date | 2026-12-03 |
| Related | FEAT-005, WI-064 to WI-069; amends ADR-001, ADR-005, ADR-006 and ADR-009 |
| Approved by user | No |

## Context

ADR-009 made Offbeat Android only. The owner now wants macOS and Windows too ("Platform - MacOS, Windows (Only other than Android)", 2026-12-03); iOS, Linux and web stay out. Checked 2026-12-03:

- Library: desktops have no MediaStore; the music is in folders. Pure-Dart tag readers exist (`audio_metadata_reader` 1.4.x: ID3, Vorbis comments, iTunes atoms; `metadata_audio`: a broader port of music-metadata). A sandboxed macOS app keeps access to a chosen folder across launches only through security-scoped bookmarks.
- Playback: just_audio plays natively on macOS; on Windows it needs an extra implementation (`just_audio_media_kit` over libmpv, or `just_audio_windows` over WinRT). just_audio_media_kit ignores just_audio's shuffle order.
- System controls: `audio_service` supports macOS but not Windows; Windows needs an SMTC adapter (`audio_service_win`, young; or `smtc_windows`).
- Android-only parts of the app: the Kotlin plugins (MediaStore scanner, tag reader, waveform and spectrum decoder, output switcher, effects, cast server), the equalizer and loudness enhancer, home-screen widgets.
- The owner develops on a Mac, so Windows can only be built and tested on CI (GitHub Actions `windows-latest`) or on a Windows PC.

## Options considered

| Topic | Option chosen | Alternatives and why not |
|---|---|---|
| Library source | `FolderMusicSource` (same `MusicSource` interface) over user-chosen folders, Dart tag reader chosen by a spike in WI-065, `file:` ids | Native tag libraries per OS (more native code to keep) |
| macOS access | Sandbox + user-selected read-only + app-scoped bookmarks | No sandbox (simpler, but rules out the App Store later and weakens safety) |
| Windows playback | Decided by a spike in WI-066 between media_kit and WinRT backends (gapless, seek, formats, two players) | Fixing it now without a test |
| System controls | audio_service on macOS; an SMTC adapter on Windows | Custom native code on both |
| Layout | The phone layouts in a resizable window, content column capped and centred, mouse and keyboard support | A new desktop design (no artboards exist; a later feature if wanted) |
| Android-only features | Hidden on desktop through one capability provider: equalizer and effects, loudness enhancer, widgets, cast, car mode, waveform seek and visualizer, output switcher | Porting the Kotlin decoder (large; later if wanted) |
| Windows builds | GitHub Actions on `windows-latest` for build and tests; owner checks audio and controls on a real PC | Building on the Mac (not possible) |

## Decision

Offbeat targets Android, macOS (12+) and Windows (10 1809+, x64). iOS, Linux and web stay unbuilt and their folders untouched. Desktop uses the choices in the table above; whatever a desktop cannot do is hidden through `PlatformCapabilities`, never shown broken.

## Consequences

- ADR-009 is amended: "Android only" becomes "Android, macOS and Windows"; ADR-001, ADR-005 and ADR-006 gain the desktop rows above.
- New CI workflow; the README gains desktop build, signing and notarization notes.
- Every later work item names which platforms it touches; Android-only code stays in Kotlin plugins behind capabilities.
- Risk: young Windows packages (SMTC, audio backends) may need replacing; the spikes record the evidence.
