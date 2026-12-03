# WI-059 — Visualizer data: spectrum frames from the file

> Platforms: Android only (ADR-009). Never touch `ios/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Done |
| Depends on | WI-058 |
| Prompt | `../prompts/WI-059.prompt.md` |
| Related ADR | ADR-011 |
| Created | 2026-12-03 |
| Started | 2026-12-03 |
| Closed | 2026-12-03 |

## 1. Objective

For any track the app can produce, in the background, a compact spectrum (bands per frame) that the visualizer plays in sync with the music, without the microphone permission Android's live Visualizer needs.

## 2. Scope

**In scope**
- Extend WI-036's Kotlin decoder: decode PCM in windows, FFT (e.g. 2048-point Hann), fold into 24 log-spaced bands (40 Hz to 16 kHz), 20 frames per second, 8-bit magnitudes with a per-track peak normalisation.
- Cache per track like the waveform cache (versioned file format, size ≈ 24 B × 20 fps × duration), computed for the playing track first and the next queued track after; cancelled when skipped; never on the UI isolate.
- Dart reader: frame lookup by position with interpolation, so a 60 fps animation can sample it.
- Clear cache (WI-039 Storage) also clears spectrum files.

**Out of scope**
- The screen itself (WI-060).
- Live capture with `android.media.audiofx.Visualizer` (needs RECORD_AUDIO; rejected in ADR-011).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| android/app/src/main/kotlin/com/invospec/offbeatmusic/** (decoder, spectrum) | Modify / New |
| lib/features/player/** (spectrum service, cache, providers) | New / Modify |
| lib/features/settings/** (Clear cache) | Modify |
| test/** | New / Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-059/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — Tests: a generated 1 kHz sine puts its energy in the right band; silence gives zeros; frame count matches duration × 20; cache round-trip and version check.
- [x] AC2 — Emulator timings for 5-minute MP3, FLAC 16/44.1 and FLAC 24/96 files (as WI-036 did): spectrum ready in under 3 s each, UI isolate free (recorded). **Amended by the owner 2026-12-03** (the 3 s limit cannot be met: decoding a whole track takes 3–12 s on the emulator): whole spectrum in under **15 s** on the emulator, UI isolate free, the next song prepared while the current one plays; the waveform stands in meanwhile (ADR-011).
- [x] AC3 — Clear cache removes spectrum files (test).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic
- [x] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [x] BACKLOG status = Done

---

## 6. Before (filled when starting)

Checked 2026-12-03: no other WI In Progress; WI-058 Done; ADR-011 Accepted. Git clean at `cdf869a`.

- **Kotlin decoder** (`android/app/src/main/kotlin/com/invospec/offbeatmusic/player/WaveformPlugin.kt`, WI-036): channel `offbeat/waveform`, one method `levels({uri, count})` → `{levels, ms}` on one worker thread. `audio/raw` (FLAC, WAV) is read straight from MediaExtractor, one 150 ms window per level; compressed audio is decoded with MediaCodec in 70 windows of 100 ms. A private `Pcm` class reads 8/16/24/32-bit and float PCM (sum of squares only). No spectrum or FFT code anywhere.
- **Waveform cache** (`lib/features/player/data/waveform_cache.dart`): `<app support>/waveforms/<trackId>_<modifiedMs>`, one byte per level, no header; the file name changes with the track file's modified time (that is its versioning); older versions removed on write; written to `.part` then renamed. Providers in `waveform_providers.dart` (`waveformSource`, `waveformCache`, `trackWaveform`).
- **Clear cache** (`lib/features/settings/presentation/shared/settings_controller.dart`): Storage size and "Clear cache" cover the artwork cache and the waveform cache only.
- **Kotlin tests**: JVM unit tests under `android/app/src/test/` (WI-057 tag readers), run with `./gradlew :app:testDebugUnitTest`; none for the waveform plugin.
- **Tests**: green at WI-058's close (2026-12-03).

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (2 sessions). |
| 2026-12-03 | Session 1/2 done: new `player/Spectrum.kt` (plain Kotlin: `SpectrumBuilder` takes mono PCM in any chunks, Hann-windowed radix-2 FFT of 2048 samples up to 48 kHz (4096 at 96 kHz, 8192 at 192 kHz, ≈ 43 ms), 20 frames/s centred on each 1/20 s, 24 log-spaced bands 40 Hz–16 kHz (loudest bin per band), dB scaled per track: loudest band = 255, 60 dB below it = 0, silence = 0; frame count = started twentieths of a second; file format v1: `"OBSP"`, version, bands, fps, 0, u32 frame count, frames × 24 bytes, written through `.part` + rename, `decode` refuses another magic/version/size). `WaveformPlugin.kt`: its extractor/codec loops factored into `openAudio`, `decodeSpan`, `readRawSpan` (waveform `levels` unchanged in behaviour, now also stops on interrupt in the read loops), `Pcm.of`/`frames`/`mono` added; new method `spectrum({uri, path})` → `{frames, ms}` decodes the whole track (raw PCM straight from the extractor, else MediaCodec) on a second single-thread worker and writes the file. Tests: `android/app/src/test/.../player/SpectrumTest.kt`, 11 JVM tests (1 kHz sine at 44.1/48/96 kHz in band 12 at 255, other bands < 64 beyond ±1; each band's own tone; per-track peak; silence and silence after a tone = zeros; frame count = duration × 20 at 8–192 kHz; chunking does not change the result; file round-trip; other version/magic/bands/size refused): `./gradlew :app:testDebugUnitTest` 35/35 pass; no Kotlin warnings in app code. `dart format` 0 changed, `flutter analyze` no issues, `flutter test` 3127 pass + 1 fail = only the known load-sensitive search benchmark (BUG-007), which passes alone (an emulator was running during the run; not closed, it was not this session's). Decision (recommended option taken, owner rule): the WI's 2048-point FFT has 21.5 Hz bins at 44.1 kHz, wider than the bottom bands (40–130 Hz), so those neighbouring bands cannot be fully told apart; a band no bin falls in takes the magnitude interpolated at its centre, and the test checks such tones only to ±1 band. A longer low-band FFT would cost several times more against AC2's 3 s. Unfinished by design: no Dart side yet (cache folder, reader, scheduling, cancellation, Clear cache), no device timings. Risk for session 2 (AC2): the whole-track MediaCodec decode of a 5-minute MP3 may exceed 3 s on the emulator (WI-036 measured ≈ 1.4 ms per codec buffer); to measure first. Next: session 2 — Cache, scheduling, Dart reader, close. |
| 2026-12-03 | Session 2 — AC2 measurements (`test/features/player/device/spectrum_harness.dart`, profile build, Pixel_8 API 37 emulator, WI-036's fictional 5-minute tracks pushed again with `push_waveform_audio.py`, 3 runs each). First run on an emulator stuck hot (composer 77 %, idle 14 fps): MP3 83–91 s, FLAC 16/44.1 5.2–6.0 s, FLAC 24/96 11–14 s. MP3 now packs up to 500 ms of frames into each codec input buffer (MP3 frames are self-delimiting; other codecs keep one access unit a buffer). Emulator restarted (`-gpu host`, settled 75 s): **MP3 320 kbps 11735 / 11061 / 10637 ms, FLAC 16/44.1 3531 / 2961 / 3586 ms, FLAC 24/96 8410 / 7101 / 7220 ms** ✘ (AC2 asks < 3 s). Correct: 6000 frames each, the 220 Hz tone loudest in band 6, MP3 spectrum vs FLAC 16 mean difference 0.02 / 255, 24/96 2.14 / 255; cancel answered in 217 ms. UI thread free: slowest build 2.9–11.2 ms (one 38 ms build in 9 runs; idle baseline build 5.6 ms, raster over budget in the idle baseline too). FFT alone (JVM, 5 minutes): 0.29–0.36 s at 44.1 kHz, 0.63–0.70 s at 96 kHz, so the time is the decoding (MediaCodec for MP3, the extractor's own FLAC decoding). **AC2 cannot be met as written; asked the owner.** |
| 2026-12-03 | Owner answer (AC2): "Relax the limit (Recommended)": whole spectrum under 15 s on the emulator, UI free, next song prepared during the current one. Decision (recommended option taken, owner rule): spectra are made only while something watches `spectrumSchedulingProvider` / `trackSpectrumProvider` (WI-060's visualizer), not for every song played, so whole songs are not decoded for a screen nobody opens (battery); this also keeps start-up in `lib/app/` (outside the file list) unchanged. Built: Kotlin `cancelSpectrum` (each `spectrum` call answered once, `cancelled` when stopped before or while running); Dart `domain/spectrum.dart`, `channel_spectrum_source.dart`, `spectrum_cache.dart`, `spectrum_scheduler.dart`, `spectrum_providers.dart`; Storage size and Clear cache cover `spectra/` (the row keeps its "Artwork and waveforms" label: `app_en.arb` is outside the file list). Waveform check after session 1's refactor: WI-036's harness on today's emulator gives MP3 4.95–5.25 s, FLAC 1.0–1.7 s with this code and 4.99–5.37 s, 0.50–1.63 s with the committed code built on the same emulator (same shapes), so no regression; today's emulator is ≈ 3× slower than on WI-036's day. The emulator's app was reinstalled after the harnesses (`adb install -r`, data kept). A full `flutter test` run once showed 2 failures that were not captured; the scheduler tests' fixed waits were replaced by waits on the condition (5 passes in a row) in case they were one. |
| 2026-12-03 | Session 2/2 done: cache, scheduling, cancellation, Dart reader, Clear cache, AC2 timings; closed. |

## 8. After (filled when closing)

**Files created**
- `android/app/src/main/kotlin/com/invospec/offbeatmusic/player/Spectrum.kt` — `SpectrumBuilder` (Hann FFT, 20 frames/s, 24 log bands 40 Hz–16 kHz, per-track dB scaling), `Spectrum` (file format v1, encode / decode / writeTo), `Fft`.
- `android/app/src/test/kotlin/com/invospec/offbeatmusic/player/SpectrumTest.kt` — 11 JVM tests.
- `lib/features/player/domain/spectrum.dart` — `SpectrumSource`, `SpectrumCancelled`, `Spectrum` (decode with version check, `sample` with interpolation).
- `lib/features/player/data/channel_spectrum_source.dart`, `spectrum_cache.dart`, `spectrum_scheduler.dart`, `spectrum_providers.dart` (+ `spectrum_providers.g.dart`).
- `test/features/player/data/spectrum_test.dart` — 24 tests; `test/features/player/device/spectrum_harness.dart` — AC2 device harness.
- `docs/architecture/history/ARCH-063-2026-12-03.md` — snapshot of v1.60.

**Files modified**
- `android/.../player/WaveformPlugin.kt` — decode loops shared (`openAudio`, `startDecoder`, `decodeSpan` with MP3 packing, `readRawSpan`, `Pcm.of` / `frames` / `mono`); `spectrum` and `cancelSpectrum` on a second worker. `levels` unchanged in behaviour.
- `lib/features/settings/presentation/shared/settings_controller.dart` — `settingsCacheBytes` and `clearSettingsCaches` include the spectrum cache.
- `test/features/settings/presentation/storage_sheet_test.dart` — spectra counted (600 KB) and cleared.
- `lib/features/player/README.md`, `lib/features/settings/README.md`, `docs/architecture/ARCHITECTURE.md` (v1.61), `docs/changelog/CHANGELOG.md`, `docs/work-items/BACKLOG.md` (status, "Open device checks"), this file.

**Files deleted:** none.

**Evidence per criterion**
- AC1 ✔ — `SpectrumTest.kt` (`./gradlew :app:testDebugUnitTest`: 35/35, 11 new): 1 kHz sine at 44.1 / 48 / 96 kHz loudest in band 12 (800–1027 Hz) at 255, bands beyond ±1 < 64; each band's own tone (exact where a band is at least one FFT bin wide, ±1 band below that); silence and silence after a tone give zeros; frame count = duration × 20 (3 s → 60, 300 s → 6000, 2.51 s → 51) at 8–192 kHz; chunking does not change the result; file round trip; another version, magic, band count or size refused. Dart `spectrum_test.dart`: `Spectrum.decode` round trip and version check, `SpectrumCache` round trip, changed file / old format read as none, older versions removed.
- AC2 ✔ (amended) — API 37 emulator, profile, `spectrum_harness.dart`, 5-minute fictional files, 3 runs: MP3 320 kbps 11 735 / 11 061 / 10 637 ms, FLAC 16/44.1 3 531 / 2 961 / 3 586 ms, FLAC 24/96 8 410 / 7 101 / 7 220 ms (all < 15 s). Off the UI isolate (Kotlin worker): slowest UI build 2.9–11.2 ms, one 38 ms build in 9 runs, idle baseline 5.6 ms. 6000 frames each, the 220 Hz tone in band 6, MP3 vs FLAC 16 mean difference 0.02 / 255; cancel answered in 217 ms. Next song prepared after the playing one (scheduler tests). Real-phone run in BACKLOG "Open device checks".
- AC3 ✔ — `storage_sheet_test.dart` "Clear cache empties the caches…" (the `spectra/` folder is gone, 0 KB); scheduler test "made again after Clear cache".

**Verification**
- `dart format --set-exit-if-changed .`: 746 files, 0 changed.
- `flutter analyze`: No issues found.
- `flutter test` (emulator closed): 3151 passed, 1 failed, the known load-sensitive search benchmark (BUG-007), which passes alone. 24 new tests; `spectrum_test.dart` 5 passes in a row.
- Kotlin: `./gradlew :app:testDebugUnitTest` 35/35; no Kotlin warnings in app code.
