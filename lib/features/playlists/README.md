# features/playlists

Playlists made in the app, smart playlists and likes (WI-020, WI-025, WI-035, WI-047). Screens are in `features/library/presentation` (S-21, S-52, S-63, S-75).

| File | What it holds |
|---|---|
| `domain/` | `Playlist`, `PlaylistEntry`, `SmartPlaylistRule` (+ sealed `SmartCondition`), `Like`, and their repository interfaces (WI-020). WI-047: `SmartPlaylistRuleRepository.watchForPlaylist` |
| `data/drift_*_repository.dart` | The drift repositories (ADR-004); `smart_condition_json.dart` stores conditions as JSON in `smart_playlist_rules` (schema v1) |
| `data/like_providers.dart` (+ `.g.dart`) | Likes, Liked songs, app playlists and their songs, covers (WI-025, WI-035) |
| `data/smart_playlist_engine.dart` | WI-047. The rules engine: `smartWhereSql` (genre is / is not, year between with tag edits, plays from the history, added within, liked; All `AND` / Any `OR`; values bound), `addedSince`, `sortSmartTracks` (newest / oldest added, title, artist, most / least played, random stable per playlist), `watchSmartPlaylist` → `SmartPlaylistResult` (songs after the limit, `matched` before it), re-run on tracks, tag edits, plays and likes |
| `data/smart_playlist_providers.dart` (+ `.g.dart`) | WI-047. `smartPlaylistClockProvider`, `smartPlaylistRuleRepositoryProvider`, `smartPlaylistRuleProvider(id)`, `smartPlaylistTracksProvider(id)`, `smartPlaylistPreviewProvider(rule)`, `SmartPlaylistEditing` (create / update with the rule, one transaction) |
