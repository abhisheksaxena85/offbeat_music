# ADR-010 — Tag edits move a song between albums and artists

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-12-02 |
| Related | FEAT-002, WI-046 (session 2: S-53 Tag editor); amends ADR-005 |
| Approved by user | Yes (2026-12-02, WI-046 session 2: owner chose "Move to matching group" when asked how grouping follows an album or artist edit) |

## Context

ADR-005 stores tag edits (S-53) as overrides in `tag_overrides` and shows them "everywhere in the app". Until WI-046 the albums and artists were keyed by Android's `ALBUM_ID` / `ARTIST_ID` (`MediaId` `ms:<id>`) and rebuilt by the scanner from the file tags only (`LibraryCollections`, ARCHITECTURE v1.50). An album or artist edit therefore showed on the song's own line but left the song in its file's album and artist, and the album and artist names never followed an edit.

WI-046 (owner, 2026-12-02) requires that overrides update "album / artist grouping when artist or album changes".

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. Move to the matching group: an edited song joins the album or artist it now names, else forms a new one with an app-made id | What the person means by an edit; no schema change | Every album / artist query uses the song's *effective* album and artist id; app-made ids need a new `MediaId` source |
| B. Rename only: groups keep their MediaStore ids, names follow the edits | Small | A song given another album still sits in its file's album |
| C. Defer: edits show on songs only | Smallest | Albums and artists ignore edits |
| D. Store the chosen album / artist id in `tag_overrides` | Explicit | Schema change and migration (`lib/core/database`), an album picker not designed |

## Decision

**Option A** (owner, 2026-12-02).

- **Effective album** of a song: its file album (`tracks.album_id`) unless its album is edited. An edited song joins the album with that title and the same album artist (the album artist tag, else the artist, edits applied) formed by songs whose album is not edited (the smallest such `album_id`); when there is none, every song edited to that title and album artist forms one album with the app-made id `tag:<n>`, where `n` is the smallest MediaStore id among those songs. An artist edit alone does not move a song between albums.
- **Effective artist**: the file artist (`tracks.artist_id`) unless the artist is edited. An edited song joins the artist with that exact name among songs whose artist is not edited (the smallest such `artist_id`), else every song edited to that name forms one artist `tag:<n>` (same rule).
- Names match exactly (the editor trims them): "kavya meridian" is not "Kavya Meridian".
- `MediaSource.tag` (`tag:<n>`, a non-negative integer) is the source of app-made groups. Tracks are never `tag:`.
- The effective ids are computed in SQL (`library_query_support.dart`: `effectiveAlbumIdSql` / `effectiveArtistIdSql`), so every query that reads a track, or groups or filters by album or artist, uses the same rule; `Track.albumId` / `Track.artistId` read from the library are the effective ids.
- The albums and artists tables are rebuilt from the tracks with their overrides applied (names, year, track number, effective ids) after every scan and after every tag save or reset (`LibraryCollectionsSync`), so album titles, artist names, counts and years follow the edits.
- An app-made album shows the artwork of the file album of its first song (disc, track, id order): its thumbnails are copied in the `ArtworkCache` under its own id when the collections are rebuilt.

## Consequences

- Before → after: albums and artists = MediaStore groups of file tags → MediaStore groups of the songs whose album / artist is not edited, plus groups made by edits.
- Pins, play sources ("Jump back in") and routes that hold an album or artist id keep working while the group exists. A group emptied by edits (every song moved away) disappears like an album whose files are deleted; a reset brings it back with its old id.
- Cost: a song with an album or artist edit adds one or two indexed lookups per read; songs without edits cost nothing more (the `CASE` only runs the lookups for edited songs).
- Limits (accepted): an album without album artist tags whose songs have different artists (a compilation) is joined only by a song with one of those artists; matching is exact.
- Disc number and genre are not in `tag_overrides`, so they are not editable (S-53 draws them; see the BACKLOG row from WI-046).
