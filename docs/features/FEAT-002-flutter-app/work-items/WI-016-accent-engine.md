# WI-016 — Accent engine: colour from artwork, brass fallback, data tone

| Field | Value |
|---|---|
| Feature | FEAT-002 |
| Phase | A |
| Status | Done |
| Depends on | WI-015 |
| Prompt | `../prompts/WI-016.prompt.md` |
| Related ADR | ADR-007 |
| Created | 2026-11-30 |
| Started | 2026-11-30 |
| Closed | 2026-11-30 |

## 1. Objective

Given artwork bytes, the app computes the accent (dark and light), the glow and the data tone exactly as `design-direction.md` §2.2 and §2.5 define, off the UI thread and cached, and the theme cross-fades to it over 600 ms.

## 2. Scope

**In scope**
- `AccentPalette` model: accentDark, accentLight, glow, dataTone, onAccent
- Extraction with `material_color_utilities` (quantise → score → seed → HCT tones); brass fallback below the chroma threshold
- Data tone: OKLCH port of `design/gen/datatone.js`
- Isolate-based computation and a per-album cache
- An `AnimatedTheme`-style cross-fade helper (600 ms; 120 ms fade with reduce motion)

**Out of scope**
- Reading artwork from the library (WI-022); tests use the generator's sample sleeve SVGs rasterised to PNG, or generated images

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| lib/design/accent/** | New |
| pubspec.yaml | Modify (material_color_utilities) |
| test/design/accent/**, test/fixtures/sleeves/*.png | New |
| `../prompts/WI-016.prompt.md` (the "Notes" block only; added at hand-over 2026-11-30) | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`, `docs/architecture/ARCHITECTURE.md` (+ history snapshot when the structure changes) | Modify |

## 4. Acceptance criteria

- [x] AC1 — For each of the 12 sample sleeves, the data tone equals the value in `design-direction.md` §2.5 (exact hex, or ΔE OK < 1 with the reason written down).
- [x] AC2 — Grey or near-grey artwork returns the brass fallback (`#F2C14E` dark, `#7A5A00` light).
- [x] AC3 — Accent dark has HCT tone 80 ± 2, accent light tone 40 ± 2, glow tone ≤ 22; on-accent ink on accent dark meets 4.5:1 (test).
- [x] AC4 — Computation runs in an isolate; a 3000 × 3000 artwork is processed without dropping UI frames (measured in a test with a timer or documented in "After").

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green
- [x] Tests added/updated for new logic
- [x] ARCHITECTURE.md updated if the structure changed (snapshot first)
- [x] CHANGELOG updated
- [x] BACKLOG status = Done
- [x] Committed as `WI-016: Accent engine: colour from artwork, brass fallback, data tone`

---

## 6. Before (filled when starting)

Recorded 2026-11-30, at commit `0870b71`, working tree clean.

| File | Current state |
|---|---|
| `lib/design/accent/` | Does not exist. The accent is the fixed brass of `OffbeatColors` (`brass`, `accentFill`, `glow` = Second Summer glow `#3A2B0E` in dark, brass at 55 % in light); `OffbeatTheme.colorSchemeFor` sets `primary` = brass, `secondary` = accent-fill |
| `pubspec.yaml` | No direct dependency on `material_color_utilities`; it is in `pubspec.lock` only as a transitive dependency of the Flutter SDK (SDK pins `0.13.0`) |
| `test/design/accent/`, `test/fixtures/sleeves/` | Do not exist |
| `docs/features/FEAT-002-flutter-app/prompts/WI-016.prompt.md` | Prompt as planned, without the hand-over "Notes" block |

Checks before the change (Flutter 3.47.2, Dart 3.13.2):

- `dart format --set-exit-if-changed .` → `Formatted 25 files (0 changed)`, exit 0.
- `flutter analyze` → `No issues found!` (see execution log: run with `ANALYZER_STATE_LOCATION_OVERRIDE`).
- `flutter test` → `+129: All tests passed!`

## 7. Execution log

| Date | Note |
|---|---|
| 2026-11-30 | Started. Prompt handed over in chat with a "Notes" block (MCU pinned by the SDK; SVG rasterising optional, generated test images are enough; cross-fade helper not wired yet). The block was added to the repo copy of the prompt, and the prompt itself to this WI's file list. |
| 2026-11-30 | Environment: `flutter analyze` crashes on this machine because `~/.dartServer` is a macOS Finder alias, not a folder (`FileSystemException: Creation failed … Not a directory`). Not changed (outside the repo, owner's home folder). Every analyze run in this WI sets `ANALYZER_STATE_LOCATION_OVERRIDE` to a scratch folder; the analysis itself is unchanged. |
| 2026-11-30 | `material_color_utilities: ^0.13.0` added; resolves to 0.13.0 (the SDK pin). pub.dev latest is 0.13.1, which the constraint also accepts once the SDK moves. `pubspec.lock` changes with it (the dependency turns from transitive to direct main; no version change). No desktop plugin registrant changed (pure Dart package). |
| 2026-11-30 | Numbers §2.2 leaves open, calibrated on the hand-picked §2.3 colours (HCT: accents chroma 21–47 at tone 75–89; glows tone 10–19, chroma 9–31) and recorded in `AccentRules`: accent chroma clamped to 16–48 ("mid range"; 48 is Material's A1 target); glow tone 14, chroma ≤ 32; grey threshold seed chroma < 12 (Material's `Score` already drops chroma < 5 and hues covering ≤ 1 % of the image). |
| 2026-11-30 | Readability guard of §2.2 (text-1 ≥ 7:1, text-2 ≥ 4.5:1 on the glow): HCT tone fixes luminance regardless of hue and chroma, so a glow at tone 14 always passes (text-2 ≈ 7.1:1); no "darken if needed" loop is needed. Tested across 72 hues × 4 chromas × 3 seed tones. |
| 2026-11-30 | Pipeline follows Flutter's own `ColorScheme.fromImageProvider` (artwork scaled to ≤ 112 px, Celebi with 128 colours, `Score` with 1 result), except that decoding is done with `ImageDescriptor` (scaled by the engine on its own threads) and quantising runs in `Isolate.run`. Pixels that are not fully opaque are ignored (as Material's `QuantizerMap`), so transparent areas do not count as black. |
| 2026-11-30 | `dart:ui` decoding cannot run in a background isolate, so the split is: decode + scale on engine threads (UI isolate only awaits), quantise + score + tones in `Isolate.run`. `instantiateImageCodecWithSize` does not dispose its buffer when `ImageDescriptor.encoded` throws, so `decodeArtwork` manages buffer, descriptor, codec and image itself and releases each in `finally`. |
| 2026-11-30 | Undecodable artwork gives the Brass fallback (and is cached: the same bytes give the same result). Any other failure is not cached, so the next request retries. |
| 2026-11-30 | Cross-fade helper: `AnimatedAccent` (an implicitly animated widget, linear, 600 ms / 120 ms with `MediaQuery.disableAnimations`) applies the palette with `themeWithAccent`: `primary` = accent dark (dark) / accent light (light), `secondary` and `accentFill` = accent dark, glow = palette glow (dark) / accent dark at the light glow token's 55 % alpha (light, the WI-015 rule from `kit.js`). With the fallback palette it reproduces the WI-015 themes exactly (tested). No `OffbeatColors` change was needed; it is copied with `copyWith`. |
| 2026-11-30 | No PNG fixtures added: every test image is generated in the test (RGBA buffers in `test/design/accent/images.dart`, PNGs drawn with `PictureRecorder` where the real decoder is tested), as the hand-over notes allow. |
| 2026-11-30 | No Riverpod provider here: WI-025 owns "the accent palette provider … cached per album" (its AC4) and can wrap `AccentEngine`. |

## 8. After (filled when closing)

**Files created**

- `lib/design/accent/accent_palette.dart` — `AccentPalette` (`ThemeExtension`, value equality, `lerp`), `AccentPalette.fallback` (Brass `#F2C14E`, Brass deep `#7A5A00`, glow `#3A2B0E`, data tone `#C39302`, on-accent `#1B1505`, all read from the WI-015 tokens)
- `lib/design/accent/data_tone.dart` — `dataTone(accent)`, `Oklch` (from / to sRGB, `deltaE`): line-for-line port of `design/gen/datatone.js`
- `lib/design/accent/accent_extractor.dart` — `AccentRules`; `paletteFromRgba`, `argbFromRgba`, `seedFromPixels` (Celebi → `Score`), `paletteFromSeed` (HCT tones, chroma limits, grey → fallback)
- `lib/design/accent/accent_engine.dart` — `AccentEngine` (decode → isolate → per-album LRU cache, shared in-flight requests, failures not cached), `decodeArtwork`, `computePaletteInIsolate`
- `lib/design/accent/animated_accent.dart` — `AnimatedAccent`, `themeWithAccent`
- `test/design/accent/data_tone_test.dart` (19 tests), `accent_extractor_test.dart` (33), `accent_engine_test.dart` (16), `animated_accent_test.dart` (13), `images.dart` (test artwork generators)
- `docs/architecture/history/ARCH-005-2026-11-30.md` (snapshot of v1.2)

**Files modified**

- `pubspec.yaml` — `material_color_utilities: ^0.13.0` (with a comment on the SDK pin); `pubspec.lock` follows (transitive → direct main, still 0.13.0)
- `docs/features/FEAT-002-flutter-app/prompts/WI-016.prompt.md` — the hand-over "Notes" block and its line in the file list
- `docs/architecture/ARCHITECTURE.md` — v1.3; this file; `docs/work-items/BACKLOG.md`; `docs/changelog/CHANGELOG.md`

**Files deleted:** none (a throwaway script that printed the table below was deleted before the commit).

**Summary.** Given artwork bytes, `AccentEngine.paletteFor(albumKey, bytes)` returns the accent dark (tone 80), accent light (tone 40), glow (tone 14), data tone and on-accent ink. Decoding is scaled down on the engine's threads, quantising and the tone rules run in a background isolate, and results are cached per album. Grey, missing or broken artwork gives Brass. `AnimatedAccent` cross-fades a theme to a new palette in 600 ms (120 ms with reduce motion). Nothing in the app uses it yet (WI-025, WI-036).

Extracted accents for two-colour stand-ins of the twelve sample sleeves (colour A on the top 55 %, B below, 64 × 64), next to the hand-picked mock-up accent. Material's `Score` weighs area as well as chroma, so where A covers more of the image it can win over the colour the designer picked; the tone rules hold for all twelve (the prompt's note expects such differences):

| Sleeve | Mock-up accent | Accent dark | Accent light | Glow | Data tone | HCT of accent dark |
|---|---|---|---|---|---|---|
| Low Tide Radio | `#F2C9A0` | `#9ACEE1` | `#306576` | `#002832` | `#3AAACC` | T 79.9 C 28.3 |
| Paper Lanterns | `#FF9F85` | `#FFB5A0` | `#9B442B` | `#421508` | `#D6826A` | T 80.1 C 29.4 |
| Night Bus to Nowhere | `#AEB8FF` | `#BCC2FF` | `#4D57A9` | `#191F4C` | `#8E93DE` | T 79.9 C 34.9 |
| Second Summer | `#F2C14E` | `#F9BC49` | `#7D5700` | `#322000` | `#CA8F00` | T 79.9 C 47.9 |
| Kitchen Dancing | `#A8DDB5` | `#97D4AA` | `#2F6947` | `#002A15` | `#60AF7C` | T 79.9 C 34.3 |
| Borrowed Sunlight | `#A7D8F5` | `#EDB1FF` | `#7D4A90` | `#351740` | `#BB82CC` | T 80.0 C 45.0 |
| Half Past Blue | `#FFC56B` | `#B9C6EA` | `#525E7D` | `#16233F` | `#8098E0` | T 80.0 C 23.9 |
| Velvet Static | `#F5B5BC` | `#FFB2BB` | `#994251` | `#43131C` | `#D67E8A` | T 80.0 C 31.2 |
| Tin Roof Rain | `#BEE9D7` | `#B5C9D7` | `#4E616D` | `#132630` | `#52A5D8` | T 79.9 C 16.0 |
| Small Hours | `#C7B6FF` | `#CDBDFF` | `#635496` | `#271C4A` | `#A18DD8` | T 80.0 C 36.2 |
| Marine Drive, 2 a.m. | `#FFA99B` | `#A4CBEC` | `#3C627F` | `#00263C` | `#5BA2DB` | T 80.0 C 28.6 |
| Postcards from the B-Side | `#DCD78A` | `#BDCE86` | `#556428` | `#1D2700` | `#93A553` | T 80.0 C 33.5 |

**Verification** (Flutter 3.47.2, owner's Mac)

| Check | Result |
|---|---|
| `dart format --set-exit-if-changed .` | 35 files, 0 changed, exit 0 |
| `flutter analyze` (with `ANALYZER_STATE_LOCATION_OVERRIDE`, see log) | No issues found |
| `flutter test` | 210 tests, all passed (129 before + 81 new: data tone 19, extractor 33, engine 16, cross-fade 13) |

**Acceptance criteria evidence**

- AC1 — `data_tone_test.dart`, group "data tone matches design-direction.md §2.5 exactly (AC1)": one test per sleeve, all twelve give the **exact** hex of the §2.5 table (no ΔE allowance needed). Also: L = 0.69 and C ≥ 0.11 for all, hue kept, chroma above the floor kept, OKLCH round trip exact for 8-bit colours.
- AC2 — `accent_extractor_test.dart`, group "fallback palette (AC2)": mid grey, black, white, grey gradient, grey noise, warm and cool near-greys, tinted grey noise, grey with a 0.5 % red speck, fully transparent and empty artwork all return `AccentPalette.fallback`, whose values are asserted as `#F2C14E` / `#7A5A00` (glow `#3A2B0E`, data tone `#C39302`). End to end through the real decoder and isolate: `accent_engine_test.dart` "grey PNG artwork gives Brass (AC2)"; missing, empty and broken bytes also give Brass.
- AC3 — `accent_extractor_test.dart`, group "tone rules (AC3)": for 72 hues × seed chroma 13 / 30 / 60 / 120 × seed tone 20 / 50 / 85, and for solid, gradient, colour-noise and the twelve two-colour sleeve images: accent dark HCT tone 80 ± 2, accent light 40 ± 2, glow ≤ 22, on-accent `#1B1505` on accent dark ≥ 4.5:1 (actual ≈ 10:1), plus text-1 ≥ 7:1 and text-2 ≥ 4.5:1 on the glow and accent light ≥ 4.5:1 on Bone. Chroma limits and hue preservation tested separately.
- AC4 — `accent_engine_test.dart`, group "UI isolate stays free (AC4)": a 1 ms timer on the UI isolate records the longest gap between ticks while the engine processes a 3000 × 3000 PNG (3.6 MB). Last runs: done in 68–83 ms, longest UI-isolate gap 2.8–4.5 ms, asserted below one 60 Hz frame (16.7 ms). Proof that the isolate matters: the same quantising of a 256 × 256 noise image blocks the UI isolate for ≈ 300 ms when run on it, while in the isolate the longest gap is 5–10 ms (asserted > and < one frame respectively). Both measured after one warm-up call, because debug/test builds JIT-compile on first use (release builds are AOT).
