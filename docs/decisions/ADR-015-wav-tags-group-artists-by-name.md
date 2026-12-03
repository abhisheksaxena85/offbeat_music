# ADR-015 — WAV songs named by their tags join artists by name

| Field | Value |
|---|---|
| Status | Accepted |
| Date | 2026-12-03 |
| Related | FEAT-004, WI-057; amends ADR-005 (ids come from MediaStore) and sits beside ADR-010 (tag edits) |
| Approved by user | Yes (2026-12-03, WI-057 session 2: owner chose "Artists by name (Recommended)") |

## Context

WI-057 reads the tags of WAV files (RIFF `LIST`/`INFO` and the `id3 ` chunk) in the app's Kotlin plugin, because Android's WAV extractor reads none. MediaStore therefore indexes every WAV with the artist `<unknown>` and the folder name as album: every WAV shares MediaStore's one "unknown artist" `ARTIST_ID`, and each folder's WAVs share one `ALBUM_ID` (ARCHITECTURE v1.58: albums and artists are keyed by MediaStore's ids, `ms:<id>`, plus ADR-010's `tag:<n>` groups made by edits).

Putting the tag names on the songs alone would leave every tagged WAV of every artist in that one artist group, shown under one of their names. WI-052's 10 000-track test library has about 2 000 tagged WAVs (every fifth album), so it would show at once.

## Options considered

| Option | Pros | Cons |
|---|---|---|
| A. Artists by name: a WAV song whose tags name an artist joins the artist of that exact name (as the files of other formats group it), else the WAV songs naming it form one app-made artist `wav:<n>`; albums stay MediaStore's per-folder album, named by the tags | Right artists; same matching rule as ADR-010; no schema column; albums need no change (artwork stays keyed by the MediaStore album) | A new `MediaSource`; two albums' WAVs in one folder stay one album |
| B. Artists and albums by name | Also handles mixed folders and a WAV copy of an MP3 album | Albums need app-made ids and their artwork copied (as ADR-010 albums); more files and risk |
| C. Names only, keep MediaStore's groups | Smallest | Every tagged WAV of every artist in one artist entry under one of their names: misleading |

## Decision

**Option A** (owner, 2026-12-03).

- The scan gives a WAV song whose tags hold an artist a provisional artist id `wav:<its own MediaStore id>`. A song without an artist tag keeps MediaStore's ids, as before.
- After every scan that writes or removes tracks, the scanner regroups the songs whose stored artist id is `wav:`: each joins the smallest stored artist id of the songs with that exact file artist name whose id is not `wav:` (MediaStore's group of that name, which a WAV song joined earlier also holds); when there is none, every `wav:` song with that name gets `wav:<n>`, `n` the smallest MediaStore id among them. Names match exactly, as in ADR-010.
- A WAV song read again with its artist name unchanged keeps the artist id it has, so a full rescan writes nothing new.
- `MediaSource.wav` (`wav:<n>`, a non-negative integer) is the source of these groups. Tracks are never `wav:`. Its ids cannot collide with ADR-010's `tag:<n>`.
- Albums: a WAV song keeps MediaStore's album id (one per folder for WAVs); the album, album artist, genre, year, track and disc come from the tags. ADR-010's effective album and artist (edits) apply on top unchanged: an edit matches against the file names and ids, `wav:` ones included.

## Consequences

- Before → after: artists = MediaStore groups + ADR-010 edit groups → also WAV songs grouped by their artist tag (joined to MediaStore's group of that name, else `wav:<n>`).
- New code: `MediaSource.wav` (`lib/features/library/domain/media_id.dart`), the regrouping pass (`lib/features/library/data/source/wav_artists.dart`) called by `LibraryScanner`. No query changes: every query already groups by `tracks.artist_id`.
- Like ADR-010's groups, a `wav:<n>` id changes when its smallest song is removed (pins and routes holding it then point at nothing, as for an album whose files are deleted).
- Limits (accepted): two albums' WAVs in one folder stay one album; a WAV album and an MP3 copy of it stay two albums; matching is exact ("marrow & pine" is not "Marrow & Pine").
