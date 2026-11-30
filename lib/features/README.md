# features

One folder per feature (ADR-001):

```
features/<feature>/
  data/                 repositories, data sources, providers
  domain/               models, repository interfaces and pure logic
  presentation/
    shared/             widgets used by both modes
    simple/             Simple mode layouts
    studio/             Studio mode layouts
```

Database tables are not in `data/`: they all live in
`lib/core/database/tables/` (WI-020), and each feature's `data/` maps their
rows to its models.

Rules:
- Logic, models and repositories exist once; only layouts differ by mode.
- A screen in both modes has one route and one controller and picks its
  layout from the current mode.
- Features never import each other's `data/` directly; they go through
  providers.

Features so far (`domain/` and `data/` only, no `presentation/` yet):

| Feature | Holds | Since |
|---|---|---|
| `library/` | Tracks (with tag overrides), albums, artists, genres, folders, lyrics cache, recent searches, track search; `data/source/`: the `MusicSource` interface (access, scan, artwork, lyrics), `MediaStoreMusicSource` (Android `MediaStore` through the app's own plugin, channel `offbeat/music_library`, Kotlin in `android/app/src/main/kotlin/.../library/`) and `LibraryScanner`, which fills the library tables from it, rescans by `DATE_MODIFIED` and MediaStore generations, and keeps album artwork thumbnails (256 and 1024 px) in `ArtworkCache` (`<app support>/artwork`); lyrics come from a sidecar `.lrc` next to the file (WI-022) | WI-020, WI-022 |
| `playlists/` | Playlists and their entries, smart playlist rules, likes | WI-020 |
| `history/` | Play events | WI-020 |
| `player/` | Equalizer presets | WI-020 |
| `settings/` | The settings store on `shared_preferences` (ADR-004) and a provider per setting: mode, first run, appearance (incl. the fixed colour), playback, equalizer per output route, sleep timer, music folders | WI-021 |
