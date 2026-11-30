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
| `library/` | Tracks (with tag overrides), albums, artists, genres, folders, lyrics cache, recent searches, track search; `data/source/`: the `MusicSource` interface (access, scan, artwork, lyrics), `MediaStoreMusicSource` (Android `MediaStore` through the app's own plugin, channel `offbeat/music_library`, Kotlin in `android/app/src/main/kotlin/.../library/`) and `LibraryScanner`, which fills the library tables from it, rescans by `DATE_MODIFIED` and MediaStore generations, and keeps album artwork thumbnails (256 and 1024 px) in `ArtworkCache` (`<app support>/artwork`); lyrics come from a sidecar `.lrc` next to the file (WI-022). Queries for the screens (WI-023): `LibraryListings` (playlists, albums, artists and songs in the orders of `LibrarySort`, genres, recently added), `CollectionQueries` (album, artist with popular tracks by play count, genre), `FolderTree` (one root per storage volume, `StorageVolume` names it by kind, never by raw id), `PinRepository` (the Pinned row), each as streams with Riverpod providers in `data/library_providers.dart`; `SearchIndex` (FTS5 prefix candidates for songs and lyrics, names for albums, artists, playlists) for `search/` | WI-020, WI-022, WI-023 |
| `playlists/` | Playlists and their entries, smart playlist rules, likes | WI-020 |
| `history/` | Play events | WI-020 |
| `player/` | Equalizer presets (WI-020). Audio engine (ADR-006, WI-024, in progress): `OffbeatAudioHandler` (audio_service) is the only caller of a `PlaybackEngine` (`domain/`, pure Dart; `JustAudioEngine` in `data/` wraps one just_audio `AudioPlayer` with the queue as one gapless playlist, tests use a fake). Set queue (start item and position), play, pause, seek, stop, skip next / previous in play order (`TransportRules`: previous restarts the item after 3 s; wrap only with repeat all), skip to a queue item, play from an index, repeat off / all / one, shuffle (`StartFirstShuffleOrder`: a new queue's shuffled order starts at its start item); items whose file cannot be opened are left out when the queue is set (`SourceAvailability`; `ChannelSourceAvailability` over the app's Kotlin `SourceCheckPlugin`, channel `offbeat/player_sources`), an item the engine fails on while playing is skipped, and when playback stalls on a file deleted after its queue was set (just_audio reports nothing), a stall watchdog checks the queue again after `OffbeatAudioHandler.defaultStallLimit` (3.5 s) and rebuilds the playlist without the gone files at the same place, never skipping a file that is still there (BUG-002); all are reported once on `failures` (`PlaybackFailure`). Queue items are built from library tracks by `OffbeatMediaItems.fromTrack` (title, artist, album, genre, length, local artwork file) and carry their `content://` URI in `MediaItem.extras`. Interruptions come through `AudioFocus` (`AudioSessionFocus`, audio_session set up for music): calls pause and resume, other music apps pause, ducking on Android 7 and older, unplugged headphones pause, following the S-51 settings (`InterruptionPreferences`, `SettingsInterruptionPreferences`). Start-up (`audio_startup.dart`): `startOffbeatAudio` sets the audio session up and starts audio_service with the handler (`offbeatAudioServiceConfig`: channel `offbeat.playback`, icon `ic_stat_offbeat`, foreground kept while paused); `main.dart` overrides `audioHandlerProvider` with it. Device harnesses: `test/features/player/device/playback_harness.dart`, `stall_harness.dart` | WI-020, WI-024, BUG-002 |
| `search/` | Ranked search (S-12): `LibrarySearch` ranks the library's `SearchIndex` candidates by `MatchTier` (exact > prefix > contains > all words > found by artist or album), picks the top result, groups by type and finds the matching lyric line with highlights (`search_text.dart`); providers in `data/search_providers.dart` | WI-023 |
| `settings/` | The settings store on `shared_preferences` (ADR-004) and a provider per setting: mode, first run, appearance (incl. the fixed colour), playback, equalizer per output route, sleep timer, music folders | WI-021 |
