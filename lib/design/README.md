# design

Design system (ADR-001, ADR-007): tokens, theme, typography, the accent
engine and shared components. Filled from WI-015 onwards.

| Folder | What |
|---|---|
| `tokens/`, `theme/` | Colours, type, spacing, radii, motion; dark and light themes (WI-015); WI-039: `OffbeatTheme.darkWith` / `lightWith` (true black `bg`, sleeve corner scale) and `theme/sleeve_shape.dart` (`OffbeatSleeveShape`, the theme's sleeve radius scale, read by `OffbeatArtwork`, cards, the record sleeve, the sleeve Hero) |
| `accent/` | Accent engine and cross-fade (WI-016) |
| `icons/` | Lucide icons and the painted shapes (WI-017) |
| `components/controls/` | Buttons, chips, rows, fields, top bar (WI-017); `OffbeatBadge`, the quality badge (WI-034); `OffbeatSliderRow`, the settings slider (S-51 Crossfade, WI-043) |
| `components/music/` | Artwork, rows, tiles, cards, shelves, dock parts, sheet, empty / error block (WI-018); the Album header's sleeve over a record, `OffbeatRecordSleeve`, the artist picture made of album sleeves, `OffbeatArtistCollage`, and a row height override on the list rows (WI-034); Now Playing's sleeve Hero, `OffbeatSleeveHero` with `nowPlayingSleeveTag` (moved from `lib/app/placeholder_pages.dart`), and `OffbeatPlayPauseButton` at any size, `OffbeatSeekBar.waveform` (Studio's waveform seek with the plain bar as its fallback) (WI-036); `OffbeatNoticeBar` (a short message with an optional link action, the error states' bar, WI-052) |
| `components/sleeves/` | `SampleSleeve`: the design's sample sleeves painted in code (WI-018; here since WI-054). Used by Welcome, S-06's previews, Home ("Liked songs", mix covers) and the debug gallery |
