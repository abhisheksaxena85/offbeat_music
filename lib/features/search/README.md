# features/search

Search (S-11 browse, S-12 results, S-73 no results). Ranking and recent
searches are WI-023's (`domain/`, `data/`); the screens are WI-032's.
Owner decisions 2026-12-01: S-11's field opens Results (S-12) ready to
type, and No results (S-73) is a state of Results; a browse tile opens
Results with its genre's songs, albums and artists (Genre, S-23, is
Studio's only). One
controller for both modes; Simple's and Studio's layouts differ only as
layouts (ADR-001).

| File | What |
|---|---|
| `domain/search_text.dart` | Words of a text (`tokensOf`), `SearchQuery`, `MatchTier` / `matchName`, lyric lines with highlights (`findLyricLine`) |
| `domain/library_search.dart` | `LibrarySearch`: ranked groups, top result, lyric matches from the library's `SearchIndex` |
| `domain/search_results.dart` | `SearchResults`, the top-result hits, `LyricMatch`, `SearchLimits` |
| `domain/recent_searches.dart` | `RecentSearches`: newest first, one per query (case, accents, punctuation, spacing ignored), at most 10 |
| `data/search_providers.dart` (+ `.g.dart`) | `librarySearchProvider`, `searchResultsProvider(query)`, `recentSearchesProvider`, `recentSearchListProvider` |
| `presentation/shared/search_screen_controller.dart` (+ `.g.dart`) | WI-032. `SearchFilter`, `filterResults` (Studio's chips: one group, the top result back at its head; the chip stays while typing, resets on clear or a new search). `SearchClock` / `searchClockProvider` (now and a one-shot timer; tests move time), `searchSuggesterProvider`. `SearchScreenController` / `searchScreenControllerProvider` (playing, WI-055: a song row plays the songs as shown from other; the top result's button plays a song from other, an album's tracks from the album, an artist's tracks from the artist): `SearchState` (field text, `SearchView`: `SearchBrowse`, `SearchWaiting`, `SearchFound`, `SearchNoResults` with suggestions, `SearchFailed`; `searching`). Typing searches 150 ms after the last change (`debounce`); a result that comes after a newer change is dropped; the last results stay while the next search waits; changes that keep the words search nothing new; no words = browse at once. Recorded in "Recent searches" on `submit`, `rememberSearch` (a result opened) and `searchRecent` (a recent search tapped), never per keystroke; `removeRecent`, `clearRecent`, `useSuggestion`. Browse tiles: `browseGenres` (the 6 genres with most tracks, then A to Z; none without tracks), `BrowseTile` (genre + its newest album's sleeve), `searchBrowseTilesProvider` (follows the library) |
| `presentation/shared/search_page.dart` | WI-032 session 2, the wiring once for both modes: `SearchPage(mode)` (S-11; keeps the controller while the Search tab exists; the field opens Results ready to type, a recent search opens `results?q=`, a tile `results?genre=`) and `SearchResultsPage(mode, base, query, genre)` (S-12 / S-73 at `results` below any tab; takes the controller's words, else the link's; the field follows the controller; opening or playing a result records the search; album, artist, playlist and Track options open below `base`). Each page picks its mode's layout; Studio's tiles open Genre (S-23) |
| `presentation/shared/search_parts.dart` | Parts both modes draw: `SearchFieldRow` (back, field, clear), `SearchFieldButton` (S-11's field as a button), `RecentSearchSection`, `SearchResultActions`, `searchResultSections` (Top result, Songs, In the lyrics, Artists, Albums, Playlists; empty groups left out; density per mode), `SearchNoResultsBlock` (a suggestion chip too wide for the screen scrolls) |
| `presentation/simple/simple_search_view.dart` | `SimpleSearchView` (`A-S11-Search`): display-l heading, field button, Recent with Clear, Browse grid; bottom padding clears the dock (120 px as drawn) |
| `presentation/studio/studio_search_view.dart` | WI-032 session 3. `StudioSearchView` (`B-S11-Search`): display-m heading, field button (the artboard's voice button is left out, ADR-008), Recent, Browse grid (tiles open S-23); bottom padding clears Studio's dock (172 px as drawn) |
| `presentation/studio/studio_search_results_view.dart` | `StudioSearchResultsView` (`B-S12-Results`, `B-S73-NoResults`): field row; with results the filter chips (All, Songs, Albums, Artists, Playlists, Lyrics; `filterResults`) and the sections in Studio's density, songs with their length; otherwise as Simple |
| `presentation/simple/simple_search_results_view.dart` | `SimpleSearchResultsView` (`A-S12-Results`, `A-S73-NoResults`): field row, then recent searches (no words), nothing (first search running), the result sections, No results, or the error block with "Try again" |
| `presentation/shared/search_suggestions.dart` | WI-032, "Did you mean" (S-73): `editDistance` (insert, delete, substitute, swap neighbours), `allowedEdits` (0 up to 2 letters, 1 up to 5, 2 above), `fitName`, `SearchSuggester`: candidates are song titles the FTS index finds by each typed word's first letter plus album, artist and playlist names; each typed word must be close to a word of the name (the last may be its start); suggestion = those words lower-cased in the typed order, fewest edits first, then fewest extra words, then A to Z; never the typed text itself. A typo in a word's first letter is not corrected |

Results are read once per search; they do not refresh while a scan changes
the library (search again to see new tracks).

Tests: `test/features/search/` (`domain/`, `data/`;
`presentation/shared/`: the controller on WI-023's seeded library with the
debounce on fake timers, the suggestions; `presentation/search_app.dart`:
the app on fakes at a mode's Search, used by `presentation/simple/` and
`presentation/studio/` (each mode's screens in the app); and
`presentation/screenshots_test.dart`, which writes the six comparison PNGs
with `--dart-define=WRITE_SCREENSHOTS=true`).
