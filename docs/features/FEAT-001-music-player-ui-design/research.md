# Research — music-player design landscape and user needs

**WI-001 · FEAT-001 · 2026-11-30**

**Method.** Web research: 17 searches and 5 page reads, favouring sources from 2025–2026. Older sources are used only for stable ergonomics and colour guidance. Sources are paraphrased, numbered `[S-n]` and listed in §9.

**Evidence levels.** `P` = primary (official guidance, vendor announcement) · `R` = trade-press reporting · `A` = anecdotal (forum posts, reader comments).

---

## 1. Summary

1. In 2025–26 the big players converged on four moves: **floating translucent navigation**, **artwork-driven colour**, **bigger artwork with chunkier controls**, and **the queue pulled into Now Playing**.
2. Listeners push back on two things: **clutter** (too much on Now Playing and Home) and **lost readability** (text placed on artwork colours).
3. There are two audiences. One wants to open the app and listen. The other wants an equalizer, crossfade, several queues, folders, tag editing and format support.
4. That split maps directly onto the two requested variants: **A "Acoustic"** for the first audience, **B "Studio"** for the second.

---

## 2. Landscape 2025–2026

### 2.1 Apple Music

| What changed | Source | Level |
|---|---|---|
| iOS 26 introduced "Liquid Glass": translucent, reflective interface elements across the system. In Music it adds depth to the playing view. | [S-1] [S-2] | R |
| New features in the same release: lyrics translation, lyrics pronunciation, AutoMix transitions, and pins that keep favourites at the top of the library. | [S-2] | R |
| The lock screen gained full-screen, sometimes animated, album artwork. | [S-3] | R |
| iOS 26.4 (March 2026) gave albums and playlists a full-screen design: artwork fills the page and the tracklist sits on the artwork's dominant colour. | [S-4] [S-5] | R |
| Reaction to that design is divided. Complaints centre on accessibility and on tracklists that are hard to read against colourful backgrounds; the reviewer prefers a clear separation between artwork and list. | [S-5] | R |
| Apple Music 7.0 for Android (Sept–Oct 2026): floating translucent bottom bar; mini-player detached and floating above it; title and overflow on one line; artist pages tinted from the cover image with a more prominent play button; edge-to-edge layout; accent changed from red to blue. | [S-6] [S-7] | R |

### 2.2 YouTube Music

| What changed | Source | Level |
|---|---|---|
| Now Playing was reworked through 2025–26: larger cover art, a thicker scrubber, and a split view where the lower part of the screen is the Up Next queue (swipe up to raise it). The Lyrics and Related tabs left the bottom of the screen. | [S-8] [S-9] | R |
| Press coverage notes that the relocated controls force users to relearn muscle memory. A reader comment misses a direct route to the full-screen queue. | [S-10] [S-8] | R / A |
| Album and playlist pages are being tested with immersive headers and cleaner controls. | [S-11] | R |

### 2.3 Spotify

| What changed | Source | Level |
|---|---|---|
| May 2025 update aimed at control: a revamped Queue with Shuffle, Smart Shuffle, Repeat and Sleep Timer close at hand; Smart Shuffle and Autoplay can be turned off. | [S-12] | R |
| April 2026: a dedicated tablet/foldable layout with adaptive orientation and browsing beside a persistent player panel. | [S-13] [S-14] | R / P |
| Community idea: lyrics now sit too far from the main player and should return as a visible icon or swipeable tab; the "Create" button uses a bottom-bar slot users want for the library; the "+" button should add to a playlist in one tap. | [S-16] | A |
| Community complaint: lyrics and "about the artist" cards crowd Now Playing and push the transport controls up the screen. The poster wants an app that simply lets them listen. | [S-17] | A |
| Older complaint: a Now Playing change made the screen hard to work with one hand. | [S-18] | A |
| Reader comments on a 2026 redesign story: one misses equalizer, bass and crossfade; another objects to the app being dark-only. | [S-15] | A |

### 2.4 Platform design languages and other players

| Finding | Source | Level |
|---|---|---|
| Material 3 Expressive (Google) rests on research: bolder use of colour, size, shape and containment helped participants find key elements up to four times faster. | [S-20] | P |
| That research spanned 46 studies and more than 18,000 participants, and time-to-tap on key actions dropped. | [S-21] | R |
| Larger key buttons removed the usual age gap in finding controls. | [S-22] | R |
| Preference for expressive design is strongest among 18–24-year-olds. | [S-23] | P |
| Qobuz (July 2026) rebuilt its player with real-time lyrics, an artwork-inspired interface and controls that stay reachable. | [S-19] | R |
| 2026 trend round-ups list Liquid Glass, purposeful motion and accessibility-first design among the main directions, and stress patterns proven with real users over novelty. | [S-24] [S-25] | R |

### 2.5 Local / offline players

| Finding | Source | Level |
|---|---|---|
| 2026 reviews weight offline library handling heavily: fast scanning, accurate metadata, and modern formats such as FLAC, ALAC and Opus. | [S-26] | R |
| Musicolet is recommended for multiple queues, folder browsing, tag editing, backups, lyrics and Android Auto, with no internet permission. | [S-27] | R |
| Features that recur in "best player" lists: built-in equalizer with bass boost, Chromecast and Android Auto, lightweight UI, sleep timer, themes, scrobbling. | [S-28] [S-29] | R |

---

## 3. What listeners want

| # | Need | Evidence | Level |
|---|---|---|---|
| N1 | Simplicity: open, play, no clutter | [S-17] [S-5] | A / R |
| N2 | An interface that is easy to use, good audio quality, a large library | [S-30] | R (small vendor study) |
| N3 | Personalisation and discovery that reflect their taste; offline listening | [S-31] | R (vendor blog) |
| N4 | Lyrics close to the player, synced, with translation | [S-16] [S-19] [S-2] | A / R |
| N5 | Queue control: predictable shuffle, repeat, sleep timer within reach | [S-12] [S-16] | R / A |
| N6 | Adding to a playlist in one tap | [S-16] | A |
| N7 | Search by lyrics or tune | [S-32] | R (2021, figures paywalled) |
| N8 | Sound tools: equalizer, bass, crossfade | [S-15] [S-28] | A / R |
| N9 | A light theme, not dark-only | [S-15] [S-33] | A / P |
| N10 | One-handed operation | [S-18] [S-37] [S-38] | A / P |
| N11 | For local libraries: folders, tags, multiple queues, formats, fast scan | [S-26] [S-27] | R |
| N12 | Favourites pinned at the top of the library | [S-2] | R |

---

## 4. Patterns that work

| Pattern | Seen in | Why it works | How Offbeat applies it |
|---|---|---|---|
| Floating translucent bottom bar with a detached mini-player | Apple Music [S-6] | Content stays visible behind the chrome; the player is always one tap away | One floating dock (A merges navigation and mini-player; B stacks them) |
| Artwork-tinted pages | Apple Music [S-6], YouTube Music [S-11], Qobuz [S-19] | Each album feels distinct; the artwork is the hero | Artwork colour as an ambient glow only (see pitfall 1) |
| Bigger artwork, thicker scrubber | YouTube Music [S-9] | Easier to see and to grab | Seek bar grows on touch; large rounded artwork |
| Queue reachable from Now Playing | YouTube Music [S-8], Spotify [S-12] | "What's next" is the most common follow-up action | Swipe-up sheet with Up Next and Lyrics tabs |
| Key actions emphasised by size, colour, shape, containment | Material 3 Expressive [S-20] | Found faster by all ages | One large contained play button; accent used only for primary action and current state |
| Pins at the top of the library | Apple Music [S-2] | Shortens the path to daily favourites | Pinned row in Library |
| Shuffle / repeat / sleep timer near the queue | Spotify [S-12] | Controls sit where the decision is made | Queue sheet header carries these controls |

---

## 5. Pitfalls to avoid

1. **Text on artwork colour.** Tracklists placed on vivid artwork colours drew accessibility and readability complaints [S-5]. Keep text on neutral surfaces.
2. **Burying lyrics or the queue.** Users noticed when lyrics moved away from the player [S-16] and when the direct route to the full queue disappeared [S-8].
3. **Relocating core controls.** Moving controls breaks muscle memory [S-10]. Keep the transport row in the same place on every version of the player.
4. **Controls out of thumb reach.** Extra cards that push the transport controls up the screen frustrate users [S-17] [S-18].
5. **Spending a bottom-bar slot on a non-destination.** A "Create" button in the tab bar was unwelcome [S-16].
6. **Dark-only.** Some users need or prefer light [S-15] [S-33].
7. **Feature creep on Now Playing.** The simplicity audience leaves when the player fills up [S-17].

---

## 6. Colour, theme and ergonomics evidence

| Topic | Finding | Source |
|---|---|---|
| Dark vs light | Dark screens emit less light and may extend battery life. For people with normal vision, light mode tends to give better visual performance. NN/g recommends letting users switch. | [S-33] |
| Dark surface colour | Material recommends dark grey rather than black for surfaces (#121212): it shows elevation and depth better and is easier on the eyes. | [S-34] |
| Text on dark | Pure white text can appear to vibrate or bleed on dark backgrounds; use a slightly softened white. | [S-35] |
| True black | Pure black backgrounds draw the least power on OLED screens, which argues for an optional true-black mode. | [S-36] |
| Thumb reach | In field observation 49% of people used a one-handed grip. The bottom of the screen is the comfortable zone and thumbs drive most interactions. | [S-37] [S-38] |
| Contrast and targets | WCAG 2.2 asks for 4.5:1 on body text, 3:1 on large text and UI parts, and a minimum 24 × 24 px target; platform guidance is larger (44–48). | [S-39] |
| Brand hues in use | Apple Music moved from red to blue on Android [S-7]. Green, red, blue, purple and orange are each strongly associated with an existing music service (general product knowledge, not sourced here). | [S-7] |

---

## 7. Implications for Offbeat

| ID | Implication | From |
|---|---|---|
| I-1 | Dark-first, with a real light theme and a user switch. | N9, §6 |
| I-2 | Tinted near-black surfaces and off-white text; optional true-black mode in the advanced variant. | §6 |
| I-3 | Artwork colour is atmosphere only. Text always sits on a neutral surface or scrim, with contrast checked. | Pitfall 1 |
| I-4 | One luminous accent, reserved for the primary action and the "current" state. | §2.4 |
| I-5 | Primary controls live in the lower half of the screen; touch targets ≥ 48; the play button is the largest contained element. | N10, §2.4 |
| I-6 | Floating translucent navigation; the mini-player is always visible while music plays. | §4 |
| I-7 | Queue and lyrics are each one gesture from Now Playing, in fixed places. | Pitfall 2 |
| I-8 | Now Playing stays calm: artwork, title, seek, transport. Extras are opt-in (A) or grouped in one tools row (B). | N1, Pitfall 7 |
| I-9 | Large artwork, expressive type and shape, and a thick seek bar that grows on touch. | §4 |
| I-10 | Pinned favourites at the top of the Library. | N12 |
| I-11 | Two audiences, two variants. A = "just listen". B = power tools: equalizer, crossfade, sleep timer, multiple queues, folders, tags, formats, stats. | N1, N8, N11 |
| I-12 | Add-to-playlist is one tap plus a sheet. | N6 |
| I-13 | Search is forgiving: recent searches, browse tiles, lyrics search; voice in B. | N7 |
| I-14 | The core skeleton (navigation position, transport row) is identical in both variants. | Pitfall 3 |
| I-15 | Motion is purposeful and respects the system "reduce motion" setting. | §2.4 |
| I-16 | Bottom-bar slots are destinations only. | Pitfall 5 |
| I-17 | Tablet and foldable layouts are a later feature; the design should not block a two-pane layout. | §2.3 |

---

## 8. Limits of this research

- No first-hand user testing was done. Forum posts and reader comments are single voices and are marked `A`.
- [S-30] and [S-31] are vendor blog studies with small samples; [S-32] is from 2021 and its figures are behind a paywall.
- India-specific services were not studied separately.
- Coverage of design-community concept work (Dribbble, Behance) is light; it shows taste, not validated behaviour.

---

## 9. Sources

| ID | Source | Date |
|---|---|---|
| S-1 | TechCrunch — [Apple redesigns its operating systems with Liquid Glass](https://techcrunch.com/2025/06/09/apple-redesigns-its-operating-systems-with-liquid-glass/) | 2025-06-09 |
| S-2 | TechRadar — [Apple Music just got 3 huge new upgrades at WWDC](https://www.techradar.com/audio/apple-music/apple-music-is-getting-automix-and-music-pins-plus-lyrics-translation-pronunciation-and-your-iphone-can-become-a-mic-in-sing-on-tvos) | 2025-06 |
| S-3 | 9to5Mac — [iOS 26 Lock Screen artwork and animations](https://9to5mac.com/2025/06/09/ios-26-lock-screen-liquid-glass-animations/) | 2025-06-09 |
| S-4 | 9to5Mac — [Apple Music in iOS 26.4 has new design for albums, playlists](https://9to5mac.com/2026/03/25/apple-music-in-ios-26-4-has-new-design-for-albums-playlists-and-more/) | 2026-03-25 |
| S-5 | TechRadar — [Apple Music's 5 new upgrades… its new UI has users begging for simplicity](https://www.techradar.com/audio/apple-music/apple-musics-5-new-upgrades-are-just-what-the-platform-needs-to-one-up-spotify-but-its-new-ui-has-users-begging-for-simplicity) | 2026 |
| S-6 | 9to5Google — [Apple Music 7.0 beta brings Liquid Glass redesign to Android](https://9to5google.com/2026/09/30/apple-music-7-0-redesign-liquid-glass/) | 2026-09-30 |
| S-7 | 9to5Google — [Apple Music 7.0 rolling out with Liquid Glass redesign for Android](https://9to5google.com/?p=735251) | 2026-10 |
| S-8 | 9to5Google — [YouTube Music rolls out split-view Now Playing redesign](https://9to5google.com/2026/04/23/youtube-music-split-now-playing-redesign/) | 2026-04-23 |
| S-9 | Android Headlines — [YouTube Music rolls out major 'Now Playing' redesign](https://www.androidheadlines.com/2026/04/youtube-music-now-playing-screen-redesign-ui-makeover.html) | 2026-04 |
| S-10 | Android Authority — [YouTube Music's Now Playing redesign is here](https://www.androidauthority.com/youtube-music-now-playing-redesign-3597405/) | 2025-09-12 |
| S-11 | Android Authority — [YouTube Music album and playlist redesign test](https://androidauthority.com/youtube-music-album-playlist-redesign-3720792) | 2026 |
| S-12 | TechCrunch — [Spotify's latest update gives users more control over their listening experience](https://techcrunch.com/2025/05/07/spotifys-latest-update-gives-users-more-control-over-their-listening-experience) | 2025-05-07 |
| S-13 | 9to5Google — [Spotify rolls out redesigned app for tablets, works on most foldables too](https://9to5google.com/2026/04/16/spotify-tablet-foldable-redesign-update/) | 2026-04-16 |
| S-14 | Spotify Newsroom — [App design: a smarter, smoother experience for tablets](https://newsroom.spotify.com/tag/app-design/) | 2026-04 |
| S-15 | GSMArena — [Spotify gains a new UI for Android tablets](https://www.gsmarena.com/spotify_gains_a_new_ui_for_android_tablets-news-71126.php) (article and reader comments) | 2026-01-15 |
| S-16 | Spotify Community — [Idea: Improve Spotify Mobile UX (Buttons, Search, Playback, and Now Playing)](https://community.spotify.com/t5/Live-Ideas/Improve-Spotify-Mobile-UX-Buttons-Search-Playback-and-Now/idi-p/7044196) | 2025 |
| S-17 | Spotify Community — [Android app now playing new layout](https://community.spotify.com/t5/Android/Android-app-now-playing-new-layout/m-p/7056766/highlight/true) | 2025 |
| S-18 | Spotify Community — [Bring back the Artist/Song name location on the Now Playing screen](https://community.spotify.com/t5/iOS-iPhone-iPad/iOS-Other-Bring-back-the-Artist-Song-name-location-on-the-Now/td-p/5503223) | 2023 |
| S-19 | Trend Hunter — [The Qobuz music player introduces real-time lyrics](https://www.trendhunter.com/trends/qobuz) | 2026-07-24 |
| S-20 | Google Design — [Better, Easier, Emotional UX (Material 3 Expressive research)](https://design.google/library/expressive-material-design-google-research) | 2025 |
| S-21 | Dezeen — [Google ushers in age of "expressive" interfaces with Material Design update](https://dezeen.com/2025/05/28/google-ushers-in-age-of-expressive-interfaces-with-material-design-update/) | 2025-05-28 |
| S-22 | Fast Company — [Google's Material 3 Expressive design kit](https://www.fastcompany.com/91333562/google-maximalist-new-material-design-kit) | 2025 |
| S-23 | Android Developers — [Benefits of expressive design](https://developer.android.com/design/ui/wear/guides/get-started/benefits) | 2025 |
| S-24 | MockFlow — [10 UI/UX design trends to watch for in 2026](https://mockflow.com/blog/ui-design-trends) | 2026-07-17 |
| S-25 | Muzli — [Mobile app design trends 2026: UI patterns](https://muz.li/blog/whats-changing-in-mobile-app-design-ui-patterns-that-matter-in-2026/) | 2026-04-06 |
| S-26 | GeekChamp — [12 best music players on Android in 2026](https://geekchamp.com/?p=243926) | 2026 |
| S-27 | iTechGuides — [The best music player apps for Android in 2026](https://www.itechguides.com/the-best-music-player-apps-for-android-in-2026/) | 2026 |
| S-28 | Android Authority — [15 best music and MP3 player apps for Android in 2026](https://www.androidauthority.com/best-android-music-players-208990/) | 2026-01-21 |
| S-29 | Lilach Bullock — [Best music player for Android (2026): 10 offline players](https://www.lilachbullock.com/?p=153468) | 2026 |
| S-30 | FreeYourMusic — [Micro-study: user interaction with music streaming platforms](https://freeyourmusic.com/blog/mikro-studie-benutzer-interaktion-musik-streaming-plattformen) | upd. 2026-07 |
| S-31 | FreeYourMusic — [Music streaming user needs](https://freeyourmusic.com/pt/blog/music-streaming-user-needs) | 2025–26 |
| S-32 | Statista / Milieu Insight — [Most demanded features for music streaming apps, Southeast Asia](https://www.statista.com/statistics/1292272/sea-most-wanted-music-app-features-by-country/) | 2021 |
| S-33 | Nielsen Norman Group — [Dark mode vs. light mode: which is better?](https://www.nngroup.com/articles/dark-mode/) | 2020 |
| S-34 | Material Design — [Dark theme](https://m2.material.io/design/color/dark-theme) | — |
| S-35 | Google Codelabs — [Design a dark theme with Material and Figma](https://codelabs.developers.google.com/codelabs/design-material-darktheme/) | — |
| S-36 | Android Developers (Medium) — [Dark Theme with MDC](https://medium.com/androiddevelopers/dark-theme-with-mdc-4c6fc357d956) | 2019 |
| S-37 | UXmatters — [How do users really hold mobile devices?](https://www.uxmatters.com/mt/archives/2013/02/how-do-users-really-hold-mobile-devices.php) (Hoober) | 2013 |
| S-38 | Smashing Magazine — [The thumb zone: designing for mobile users](https://smashingmagazine.com/2016/09/the-thumb-zone-designing-for-mobile-users) | 2016 |
| S-39 | W3C — [WCAG 2.2](https://www.w3.org/TR/WCAG22/) (standard; cited from prior knowledge, not re-read in this session) | 2023 |
