# ADR-007 — Theming, typography, icons and colour from artwork

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-11-30 |
| Related | FEAT-002, WI-015…WI-018 |
| Approved by user | Yes (2026-11-30, "ADR-001 to ADR-008 accepted") |

## Context

`design-direction.md` defines the "Lamplight" tokens, the Bricolage Grotesque type scale with a width axis, Lucide icons, and an accent taken from the playing track's artwork with fixed tone rules (§2.2) and a separate chart "data tone" (§2.5). Its §10 lists implementation notes that need a decision.

## Options considered

| Topic | Options | Choice |
|---|---|---|
| Tokens | Material `ColorScheme` only · `ColorScheme` + `ThemeExtension` | **`ColorScheme` + `ThemeExtension`** (`surface-1…3`, `text-1…3`, glow, data tone, motion, radii, spacing) |
| Font | `google_fonts` (downloads at run time) · bundled variable TTF | **Bundled** Bricolage Grotesque variable font (SIL OFL, licence file included), widths via `FontVariation('wdth', …)`; Noto Sans as fallback for other scripts |
| Icons | Material icons · a maintained Lucide Flutter package · Lucide SVGs via `flutter_svg` | **A Lucide icon package if one is maintained** (release within the last 12 months), else the official `lucide-static` SVGs (ISC licence) through `flutter_svg`. WI-017 checks and records which |
| Accent | `ColorScheme.fromImageProvider` · `material_color_utilities` directly | **`material_color_utilities`**: quantise the artwork, score for the seed, then HCT tone 80 (dark) / 40 (light) with chroma limited to a mid range; brass fallback below a chroma threshold; glow at tone ≤ 22 |
| Data tone | — | Port of `design/gen/datatone.js` (OKLCH L 0.69, C ≥ 0.11), tested against the table in §2.5 |

## Decision

As chosen in the table. Token values are copied from `design-direction.md` §2–§6 and tested: every pair in the §9 contrast table is asserted in a unit test.

## Consequences

- Fonts and licence files in `assets/fonts/`.
- The accent changes with every track; it is computed off the UI thread and cached per album.
