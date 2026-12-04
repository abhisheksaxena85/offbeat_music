# Changelog

Newest first. Every entry references the WI/BUG that produced it. Entries are never edited after the WI closes — add a new entry to correct one.

## Unreleased

### 2026-12-04 — BUG-023: A song with no album tag may show an empty album name
- Checked on the Android emulator and found not to happen, so nothing in the app changed. Android names an untagged song's album after the folder it sits in ("0" for a song at the top of the storage), and Offbeat shows that name. No screen showed an empty album name.
- The bug was suspected from reading the code. Screenshots of the check are in `docs/features/FEAT-002-flutter-app/screenshots/BUG-023/`.

### 2026-12-04 — BUG-022: History and Listening stats show an empty artist when the tag is missing
- A song with no artist tag now reads "Unknown artist" in History and in Listening stats' Top artists, as it already did everywhere else since BUG-010. Before, its History row had an empty second line and its Top artists row had no name.
- A screen reader now reads such a song in Top songs as "title, Unknown artist, N plays"; before, the artist part was empty (", N plays").
- Two new tests check it, and comparison renders are in `docs/features/FEAT-002-flutter-app/screenshots/BUG-022/`. Not checked on the device: the bug was found by reading the code.

### 2026-12-04 — BUG-017: An album cover found by a later scan does not show until the app restarts
- When a scan finds a cover for an album the app already showed without one, the cover now appears at once on every screen that shows the album: Home, the Library, album, artist, genre and playlist pages, Search, History and the rest. Before, those screens kept the empty sleeve until the app was restarted, while the album's name updated.
- The same holds when a scan replaces or removes an album's cover, and the accent colours kept from older covers are dropped then.
- The cause: the phone's image cache remembered the first, failed attempt to load the cover, and a sleeve already on screen never asked again. Each album's cover now carries a number that a scan raises when it changes the cover, so screens load the new one.
- A new test checks it, and it was checked on the Android emulator with a WAV file whose cover arrived after the first scan; screenshots in `docs/features/FEAT-004-studio-extras/screenshots/BUG-017/`.
- Logged for later: BUG-024 (a song already in the queue may keep its old cover in the player and the notification; suspected from the code).

### 2026-12-04 — BUG-016: A blank dark moment between the system splash and S-01 on a cold start
- On Android 12 and later, the Offbeat mark now stays on screen from the system splash to the Launch screen. The splash fades straight into Launch, with no plain dark moment between them (it lasted about a quarter of a second).
- The cause was not what was first logged. The app's first frame already showed the Launch screen. The gap came from Android's own splash exit animation, which removes the mark first and only then reveals the app. The app now ends the splash itself with a short fade (120 ms) over the Launch screen, which is already drawn beneath it.
- The Launch screen now shows in full about 0.15 s sooner. The time to the first frame is unchanged.
- Checked in screen recordings of 8 cold starts on the Android emulator (no blank frames, against 8 of 8 before); frames in `docs/features/FEAT-002-flutter-app/screenshots/BUG-016/`. Widget taps after the app was killed, links, the notification tap and the launcher all work as before.

### 2026-12-04 — BUG-013: A widget tap opens Home, not Now Playing, after the app's process died in Recents
- A tap on a home-screen widget now opens **Now Playing** also when Android had ended the app in the background with the app still in Recents (low memory, or killed). Before, the app opened on Home.
- The cause was not what was first logged. Android does pass the link to the app; it arrived while the app was still starting and was lost. The app now keeps such a link and follows it once its first screen shows. The widgets themselves are unchanged.
- Opening the link from a cold start, from the background, after Back and on first run, the launcher, Recents and the notification tap all work as before, and music keeps playing when the app is reopened. Checked on the Android emulator in both modes.
- The notification needed no change: it disappears when the app's process ends, so there is nothing to tap.

### 2026-12-04 — BUG-010: "Album by" with nothing after it when the artist tag is missing
- A song or album with no artist tag now reads **"Unknown artist"** everywhere an artist is shown. That covers the Library (rows, tiles, Pinned), Search ("Album by Unknown artist", "Song by Unknown artist"), Home, the Album and Artist pages, the dock and mini-player, Now Playing, Up Next, the media notification and lock screen, and the home-screen widgets. No line ends in "Album by" any more.
- The library still keeps the tag blank; only what the screens show changes. One shared helper (`displayArtist`) does this for every screen.
- A new test checks every surface in both modes. Checked on the Android emulator with an untagged song; screenshots in `docs/features/FEAT-002-flutter-app/screenshots/BUG-010/`.
- Logged for later: BUG-022 (History and Listening stats still show an empty artist), BUG-023 (a missing album name, suspected).

### 2026-12-04 — BUG-014: Track info draws text with the yellow fallback underline
- Studio's **Track info** page no longer underlines every line twice in yellow: its text now uses the app's own type in both dark and light themes. The fix gives the page the same surface the tag editor uses.
- A new test checks every line on the page in both themes, so the underline cannot come back unnoticed. Checked on the Android emulator in both themes; screenshots in `docs/features/FEAT-002-flutter-app/screenshots/BUG-014/`.

### 2026-12-04 — WI-063: Cast UI: devices in Output, casting state
- Studio's **Output** sheet (S-37) now lists the Cast devices on the Wi-Fi under the phone's outputs, as the design draws them. A speaker shows as "Wi-Fi speaker", a TV or display as "Cast". Tap one to cast to it. Tap it again, or tap "This phone", to stop casting.
- The device's row shows "Connecting…", then "Connected" with a check. While casting, the Output slider sets the **Cast device's own volume**.
- The first time you cast on Android 17, Android asks for **Nearby devices before anything is sent**, and one line says why. If you refuse, the phone keeps playing, and the line explains how to allow it, with an "Open settings" button.
- One line under the devices says what is going on: looking for devices, none found (with a hint to check the Wi-Fi), no Wi-Fi, couldn't connect, or lost connection. After a lost connection the music is back on the phone, paused. Screen readers hear this line when it changes.
- While casting, the device's name shows on Now Playing's output chip, the Studio tab's Output tile, the mini-player ("Artist · On Living room") and Car mode ("Car mode · On Living room").
- Tested with fake Cast devices, with screenshots of each state. A check on a real phone with a Cast device is listed for the owner.

### 2026-12-04 — WI-062: Cast engine: Google Cast session and local file server
- Studio on Android can now play through a Google Cast device (Chromecast, Cast speakers, TVs). The app finds the devices and connects to them. It hands the queue, the song, the position, the play order, repeat, shuffle and speed to the device, and takes them back paused when casting ends. The device picker and casting screens come in WI-063.
- While casting, the notification, lock screen, widgets and Now Playing all control the Cast device.
- Songs are sent from the phone by a small web server. It runs only while casting, on the Wi-Fi address only. It serves only the queue's songs and pictures, behind a new secret code for each session. It supports seeking within a song (byte ranges) and stops when casting ends.
- Songs the Cast device cannot play (for example ALAC in .m4a files) are skipped, with the message "Skipped … the Cast device can't play its format".
- New permissions: internet, network and Wi-Fi state, and, on Android 17, "Nearby devices / local network". Android asks for the last one the first time a cast starts. If it is refused, casting stops. The README has a new "Privacy and permissions" section.
- Casting stops when the app is closed. Positions sent to the device are whole seconds. Changing the next song while casting can cause a short gap.
- Carried over from WI-060: Settings → Storage now names artwork, waveforms and the visualizer. The visualizer bars are listed among the accent's uses in the design direction.
- Checked on the API 37 emulator: Cast starts and the server works (ranges, wrong code refused, stopped). The emulator has no Cast device, so a check on a real phone with a Cast device is listed. BUG-019 and BUG-020 logged (a waveform test and a spectrum test that each failed once under load).

### 2026-12-03 — WI-060: Visualizer screen (S-39)
- Studio has a full-screen **Visualizer**: 24 bars that move with the music, in the colours of the song's artwork, over its glow. It shows the song's title and artist, a play / pause button, and a close button. Open it from the new **Visualizer** tile on the Studio tab or the **Visualizer** tool on Now Playing. Close goes back to where it was opened.
- The bars come from the song's spectrum, made from the file (WI-059), and are read at the screen's frame rate. Until the spectrum is ready (about 10–12 s for an MP3 on the test emulator), the bars follow the song's loudness as a low arch, then fade over to the spectrum. When paused, they sink to a low line of dots.
- Spectra are made only while the Visualizer is open: first the playing song, then the next one. Closing it stops them.
- The screen stays on while the Visualizer is open. The bars stop drawing when the music is paused and they have settled, or when the screen is covered.
- With Android's "Remove animations" on, the bars change at most 4 times a second and fade between steps instead of moving.
- On the test emulator, frames took 0.7–2.1 ms to build on average (p90 ≤ 4.1 ms) while it played. Over a 3-minute test tone, the bars followed the player's position with no drift that builds up.
- Logged: BUG-018. Between the player's position updates, the shown position can run ahead of the audio when the audio clock is slow: up to 0.75 s on the emulator. The seek bar and lyrics share this. A real-phone check is listed.

### 2026-12-03 — WI-059: Visualizer data: spectrum frames from the file
- Groundwork for the Studio visualizer (WI-060): the app can now work out a song's sound spectrum from the file itself (24 bands from 40 Hz to 16 kHz, 20 times a second). It does not use the microphone, so no microphone permission is asked for (ADR-011).
- Spectra are made in the background, for the playing song first and then the next one, and only while the visualizer needs them. Skipping a song stops its spectrum. Each song's spectrum is kept on the phone (about 144 KB for 5 minutes) until the file changes.
- Settings → Storage counts the spectra, and **Clear cache** removes them too.
- Time to make a 5-minute song's spectrum on the test emulator: MP3 about 11 s, FLAC about 3–8 s. The owner raised the limit from 3 s to 15 s on 2026-12-03. Until a spectrum is ready, the visualizer will show the waveform (ADR-011).
- New Kotlin `Spectrum.kt`, with JVM tests on generated tones. `WaveformPlugin` gains `spectrum` and `cancelSpectrum`, and shares its decoding with the waveform.

### 2026-12-03 — WI-058: Audio effects: Bass boost, Wider stereo, Mono
- Studio's Equalizer now has **Bass boost** and **Wider stereo** ("For headphones") switches under the summary. Each is remembered for the output you play to (speaker, each pair of headphones), like the equalizer, and comes back when the app starts.
- They use Android's own effects at fixed strengths (Bass boost 600 / 1000, Wider stereo 700 / 1000), on both players, so they keep playing through a crossfade. A switch only shows if the phone has that effect. They play whether the equalizer is on or off. "Reset to flat" leaves them as they are.
- Playback settings now has **Mono audio**. Android has no mono setting for one app, so the row shows the phone's own Mono audio setting (on or off) and a tap opens Accessibility settings, where it is changed. The row updates when you come back. If the phone does not report the setting, the row is a plain link to Accessibility settings.
- New Kotlin `EffectsPlugin` (channel `offbeat/effects`). Effect settings are stored under `settings.effectsByRoute` (ADR-011). Checked on the API 37 emulator; how it sounds on headphones is listed as a phone check.

### 2026-12-03 — WI-057: WAV tags: read RIFF INFO and ID3 chunks
- Tagged WAV files now show their real title, artist, album, album artist, genre, year, track and disc numbers, and cover, instead of the file name, no artist and the folder name. The app reads both kinds of WAV tags (the `INFO` list and an embedded ID3 tag); when both are present the ID3 value wins. Accented text in older WAV tags (Latin-1) shows correctly.
- WAV songs join the artist of the same name from your other files. WAVs by an artist with no other files form that artist's own entry (ADR-015). They are no longer all filed under one "unknown" artist.
- Existing libraries: the first scan after the update reads every WAV file once more (database schema v7, no table change). Volume levels (ReplayGain) in WAV files are read too.
- Scan speed: about 7 µs more work per WAV file. Reading a WAV's tags takes one read of the file. Full-scan time stays the same within measurement (a check on a real phone is listed for the owner).
- Logged: BUG-017, an album cover found by a later scan shows only after the app restarts.

### 2026-12-03 — WI-056: Icon package: upgrade or remove cupertino_icons
- Removed the unused `cupertino_icons` package (1.0.9, left over from the Flutter template). Nothing in the app used Cupertino icons; its icons are Lucide (ADR-007). So the package no longer needs the 2.0.0 upgrade.
- The release bundle no longer ships the Cupertino icon font: `app-release.aab` went from 72,938,202 to 72,937,067 bytes (−1,135). No screen changes.

### 2026-12-03 — WI-053: Release readiness: identity, icon, splash, store builds
- The app is now **Offbeat**, application id `com.invospec.offbeatmusic` (chosen by the owner). It installs as a new app beside any old `com.example.offbeat_music` build, so uninstall that one first.
- New launcher icon from the Launch screen's mark (a brass record behind a sleeve on the dark background): adaptive, with a themed version for Android 13+, plus a 512 px icon for the Play listing (`assets/branding/`).
- Checked the splash and Launch screen against the design; reviewed the permission texts (no changes needed). Release builds ask for no internet access.
- `flutter build appbundle --release` works: signed with the owner's upload key when `android/key.properties` exists, otherwise with the debug key. How to set up signing is in the README.
- README rewritten: what the app is, how to build and sign it, how the project is run.
- Logged: BUG-015 (Studio's first scan of a large library is slowed by daily mixes) and BUG-016 (a blank moment between the splash and the Launch screen). iOS: not applicable (ADR-009).

### 2026-12-03 — WI-052: Large-library performance, error states and integration tests
- Measured on a 10 000-song library (`docs/features/FEAT-002-flutter-app/performance.md`) and made faster: the Albums list loads in 57 ms instead of 1.3 s; a rescan when nothing changed takes 1.6–1.8 s instead of 6–7 s (and 1.6 s instead of about 5 minutes after the phone rebuilds its music index); the first scan of 10 000 files takes about 110 s instead of 192 s (files read four at a time); scrolling the Library builds each frame in 8.5–9.1 ms (90th percentile); the first frame shows in 1.3–1.7 s.
- Songs that can't be played are now explained: a message above the player bar says which song was skipped (or how many), or that nothing could be played.
- If access to the phone's music is taken away while songs are stored, the Library keeps them and shows a banner with "Allow access" (then "Open settings"); allowing again reads only what changed.
- If the phone runs out of space, the scan carries on without album covers and the Library says so, with "Try again".
- Integration tests on an Android emulator: the first run in each mode, play / pause / skip, switching mode while playing, a new playlist with a song, search and play; plus a profiling run for 10 000 songs. iOS: not applicable (ADR-009).
- Phone checks that could not be run here (no phone) are listed for the owner in the WI's §9.

### 2026-12-03 — WI-051: Light theme and accessibility pass
- Accessibility audit of every screen in both modes, dark and light, at text sizes 1.0 and 2.0 (`docs/features/FEAT-002-flutter-app/accessibility-audit.md`), kept as a test that runs with the suite: touch targets (48 × 48), contrast, labels, status-bar icons, layout errors.
- Fixes: a tap anywhere in a text field's box now focuses it (search, playlist editor, Add to playlist, tag editor); the album details line is darker in the light theme; Track info, the tag editor and the lyric share card set the status-bar icons for the theme; at large text the Studio dock's tab names and the Equalizer's frequencies no longer run together; screen readers read Now Playing's title before the artist.
- Checked, no change needed: reduce motion and high contrast; Devanagari and Tamil titles through Android's font fallback.
- Every screen saved in light (62 renders) and compared with the light artboards on the Android emulator; the differences are intentional.
- Logged: BUG-014 (Studio's Track info draws its text with a yellow double underline).
- 21 new tests (3045 in total). No package added. ARCHITECTURE.md unchanged (no change of structure). iOS N/A (ADR-009).

### 2026-12-03 — WI-050: Home-screen widgets
- Home-screen widgets (S-71, Android): Small in both modes (artwork, play / pause, title and artist); in Studio also Wide (artwork, progress bar, previous, play / pause, next) and Large (with the next three songs). They follow the song, play state, progress and the song's colour, and tapping one opens Now Playing.
- Their buttons reach the player through the media session, so they work with the app's screen closed. After the app's process has ended they show the last song paused and open the app instead. Switching to Simple removes Wide and Large.
- Not built: the Like button drawn on Wide. Logged: BUG-013 (a widget tap after the app's process ended opens where the app was, not Now Playing).
- Package `home_widget` 0.10.0. 28 new tests (3024 in total). Checked on the Android emulator. ARCHITECTURE.md v1.55 (snapshot `ARCH-057`). iOS N/A (ADR-009).

### 2026-12-03 — WI-049: Lyric share card
- Lyric share card (S-38, Studio; from "Share lines" in the Lyrics tab): the picked lines (or three from the line sung now) on a card with the song's title, artist and sleeve, in four styles (Sleeve and Reversed in the song's colours, Night, Paper) and three shapes (Portrait, Square, Wide); Share sends it as a picture (1080 × 1350, 1080 × 1080 or 1920 × 1080) to the phone's share sheet. Plain lyrics can be shared too.
- Lyrics tab (Studio): long-press a line to pick it for the card, then tap to pick more or unpick; the button counts them ("Share 2 lines"). Screen readers get a "pick" action.
- Removed `listeningPerDay`, which no screen used since WI-048 (owner decision 2026-12-03).
- 16 strings. 59 new tests, 5 removed (2996 in total). Checked on the Android emulator, including the real share sheet. ARCHITECTURE.md v1.54 (snapshot `ARCH-056`). No package added. iOS N/A (ADR-009).

### 2026-12-03 — WI-048: Listening stats
- Listening stats (S-62, Studio; from You's week card and row and Studio Home's teaser): Week, Month or Year; the time listened and how it compares with the period before ("48 min more than last week"); a column per day (per month for a year) in the sleeve's data tone, tap or drag to see a day's time; top artists, top songs with how many songs were played, and when you listen (morning, afternoon, evening, night).
- Plays count on the local day and hour they started, across time zones and clock changes; You's "This week" now comes from the same numbers, so both screens always agree; clearing History empties the stats.
- Screen readers hear each chart as a table (each day with its time).
- A smart playlist's sort row and sort sheet now name its rule's order ("Newest first") instead of "Custom order" (owner decision 2026-12-03).
- 26 strings. 64 new tests (2942 in total). Checked on the Android emulator.

### 2026-12-03 — WI-047: Smart playlists
- Smart playlists (S-52, Studio): from the Library's Playlists list ("New smart playlist") or a smart playlist's options ("Edit rules"), build a playlist from rules: genre is / is not, year between, plays fewer / more than, added within, liked yes / no; match all or any; a limit and a sort (newest / oldest first, title, artist, most / least played, random). The count of matching songs and the songs themselves update live as you change the rules, and the playlist keeps updating as you listen. Year rules use your tag edits; plays follow Clear history.
- A smart playlist's page lists the songs its rules give; playing it records the playlist as where the plays came from.
- Select mode: on a playlist (not smart) and on Liked songs, the bar adds Remove (in red), with Undo; Liked songs are unliked.
- 55 strings. 58 new tests (2878 in total), including every rule type and every combination of up to three rules in All and Any against a seeded library. Checked on the Android emulator. No schema change. ARCHITECTURE.md v1.52 (snapshot `ARCH-054`). No package added. iOS N/A (ADR-009).

### 2026-12-02 — WI-046: Track info, tag editor and select mode
- Track info (S-54, Studio; from Track options, Studio Album's "Credits and details" and Now Playing's quality chip): format, bitrate and sample rate, size, where the file is, date added, plays and last played, ReplayGain when the file has it, and the credits the tags give (album artist, genre, track, year).
- Tag editor (S-53, Studio; from Track options' "Edit tags" and Track info): title, artist, album, year, track number and a picture of your own for the song. Edits show at once in lists, search, Now Playing and the media notification; a song edited into another album or artist moves there, or forms a new one (ADR-010). Edits stay after a rescan, and "Reset to file tags" brings the file's own tags back. Disc and genre are not editable yet.
- Select mode (S-75): in Studio, long-press a song in the Library's Songs (or use Select there or on a playlist) to tick several songs, see how many and how long, Select all, then Add to playlist, Play next, Add to queue or Like (Unlike when all are liked). A playlist's new "Add songs" button (both modes) opens your songs to tick and add to it.
- 77 strings. 94 new tests (2820 in total). Checked on the Android emulator (Select mode, light theme). ARCHITECTURE.md v1.51 (snapshot `ARCH-053`); ADR-010 added. No package added. iOS N/A (ADR-009).

### 2026-12-02 — WI-045: Folders, genre and history
- Folders (S-24, Studio; from the Library's Folders chip): the phone's storage (Phone, SD card) and its folders with breadcrumbs, subfolders and files; "Play folder" plays everything in and below the folder; a file plays its folder from it; "Scan this folder again" checks the library for changes. Back goes up one folder.
- Include or leave out a folder ("Include in library" on Folders; Simple: Settings' "Music folders" now opens a sheet with a switch per folder). A folder left out is taken out of the library at once, with every song below it, and stays out on later scans; switching it back brings its songs back. Left-out folders stay listed so they can be taken back.
- Genre and mood (S-23, Studio): Studio Search's browse tiles open the genre, and Studio Home's mood chips (Focus, Energy, Unwind, Commute) open the mood, which gathers every genre of the library that fits it. Each shows its name with a line about it, New albums, Popular songs, and the chips New / Popular / Artists to see one list alone. The glow behind takes the colour of the genre's newest album. Editorial playlists are not shown (ADR-008).
- History (S-26, Studio; from Home's and You's History links): every play by day (Today, Yesterday, the weekday, then the date) with the time it started; a row plays History from that song. "Clear" asks first, then removes every play (play counts, Recently played, daily mixes and listening stats start again).
- Checked on the Android emulator (light theme): Folders, Genre (Bossa, Artists chip), the Unwind mood and History with its Clear sheet; no errors. 50 strings. 78 new tests (2726 in total). ARCHITECTURE.md v1.50 (snapshot `ARCH-052`). No package added. iOS N/A (ADR-009).

### 2026-12-02 — WI-044: Output device and car mode
- Output (S-37, Studio; a sheet from Now Playing's output chip and Output tool, the Studio tab and the Equalizer's "Saved for …"): "Play on" lists the outputs connected now (this phone's speaker, wired headphones, Bluetooth and USB devices by name) with the one in use checked, live as devices connect and go; a slider sets the phone's media volume as it moves and follows the phone's own buttons. No cast targets (ADR-008).
- "Choose another device" opens Android's output switcher, the supported way for each version: MediaRouter2's system output switcher on Android 14+, System UI's media output dialog on 12–13, Settings' media output panel on 11, and Bluetooth settings otherwise. Checked on the Android 17 (API 37) and Android 11 (API 30) emulators.
- Car mode (S-40, Studio; from the Studio tab and Settings): the song's title very large over the artist, its progress, very large previous / play-pause / next buttons, Like, and Up next with the next song (opens Up Next). The screen stays on while Car mode is open and turns off normally again after Leave. No voice search (ADR-008).
- Two small Kotlin plugins (`OutputPlugin`, `ScreenPlugin`), no package added. 15 strings.

### 2026-12-02 — WI-043: Crossfade
- Crossfade between songs: the end of one song blends into the next over 1–12 seconds (Studio: the Crossfade slider on Playback settings, S-51, from Off to 12 s; Simple: the "Crossfade between songs" switch, 6 seconds). Off by default (ADR-006); with it off, songs still run into each other with no gap, exactly as before.
- The next song becomes the current one as its fade starts: the player, notification and lock screen show it from then on. Both songs keep their own normalised volume through the fade; speed and the equalizer apply to both.
- During a fade: next, previous, a seek or picking a song end it at once (the old song goes quiet in 150 ms, no click); pause pauses both songs and play carries on with the fade; removing the next song (the one fading in) cancels the fade and the old song plays on; other queue changes leave the fade alone.
- With Gapless playback on, consecutive tracks of the same album play gaplessly instead of crossfading.
- Checked on the Android emulator with two real players (hand-over, equal-power levels, skip, pause, remove, off, album); listening on a phone is added to WI-052's checks. 4 strings, one design component (`OffbeatSliderRow`). 76 new tests (2607 in total). ARCHITECTURE.md v1.48 (snapshot `ARCH-050`). No package added. iOS N/A (ADR-009).

### 2026-12-02 — WI-042: Playback settings: gapless, speed, normalise volume
- Playback settings (S-51, Studio): Gapless playback, Normalise volume, Speed (0.75×, Normal, 1.25×, 1.5×), Resume after a call and Pause when headphones disconnect; every change applies at once. Reached from Studio Settings' Playback row and the Studio tab's Crossfade and Speed tiles. The Crossfade slider comes with WI-043; Mono and Quality are not shown (ADR-008). Simple's three switches on Settings now drive playback too (crossfade from WI-043).
- Normalise volume uses each song's ReplayGain tags, read during the library scan (MP3 ID3, FLAC, Ogg Vorbis, Opus, MP4/M4A): the album gain while an album plays in order, else the track gain; never louder than the song's peak allows (no clipping); songs that need to be louder go through Android's loudness enhancer. Songs without tags play as they are.
- Speed 0.5–2.0 keeps the pitch; the notification and lock screen follow it.
- Gapless off: a 2-second pause between songs that run into each other (not on a skip).
- Database schema v6 (ReplayGain on tracks); after the update, the next scan reads the tags of every song once.

### 2026-12-02 — WI-041: Equalizer
- Equalizer (S-50, Studio): five presets (Flat, Warm, Bass boost, Vocal, Bright), on / off, bands you drag or tap, "Reset to flat", and "Saved for <output>" (opens Output). It uses the phone's own equalizer bands, shown in the designed layout with the phone's frequencies; presets sound alike on phones with 5 or 10 bands (ADR-006). Bass boost and Wider stereo switches are not shown (ADR-008).
- Each output keeps its own settings (the phone speaker, wired headphones, each Bluetooth or USB device), and they apply as soon as the output changes and again after a restart.
- The Studio tab's equalizer card shows the current curve and "Warm, for Studio Buds"; Studio Settings' Equalizer row shows the preset or Off.
- Hearing the change and plugging headphones in are left for a phone (added to WI-052's checks). 20 strings (one removed). 53 new tests (2464 in total). ARCHITECTURE.md v1.46 (snapshot `ARCH-048`). No package added. iOS N/A (ADR-009).

### 2026-12-02 — WI-040: Studio tab and You tab
- Studio tab (S-14): the equalizer card with its seven bands, and tiles for Crossfade ("6 seconds" or Off), Sleep timer (Off, the time left or Track end), Output (where the music goes, as on Now Playing), Speed (Normal or "1.25×") and Car mode, each opening its screen (placeholders until WI-041 to WI-044). The equalizer card shows Off until WI-041 knows each output's settings. No Visualizer (ADR-008).
- You tab (S-15): "This week" with the time listened and a bar per day in the colour of the playing music (updates as you listen), and links to Listening stats, History, Appearance (with the theme) and Settings. No Sign in (ADR-008).
- The Library remembers, for each mode, the list you chose, each list's order and the grid or list view across restarts (carried over from WI-033 / WI-039; owner decision 2026-12-01). Each mode now keeps its own list instead of sharing one.
- 23 strings. 53 new tests (2411 in total). ARCHITECTURE.md v1.45 (snapshot `ARCH-047`). No package added. iOS N/A (ADR-009).

### 2026-12-02 — WI-039: Settings (with the Mode switch) and appearance
- Settings (S-60) in both modes, with the Mode switch in the top bar at the same place: switching keeps you on Settings and the music plays on (the switch now also works from a Settings opened with a push, as Home's button does).
- Simple: Theme (System, Dark, Light, live), Crossfade, Gapless and Normalise volume switches, Music folders, Scan for new music (shows when the library was last scanned, kept across launches), Version, Open-source licences (in the app's colours).
- Studio: Appearance, Playback, Equalizer, Sleep timer, Music folders, Storage (music size, artwork and waveform caches, Clear cache; ADR-008), Scan for new music, Car mode, About Offbeat; Account hidden (ADR-008).
- Appearance (S-61, Studio): theme, accent from the artwork or one of four fixed colours, true black background, reduce motion, sleeve corners; every change shows at once across the app.
- Album and Artist "More options" (carried over from WI-034 / WI-038): Play next, Add to queue, Add to playlist for all the songs, Pin / Unpin (Studio artist: Follow / Unfollow), Go to artist. No album heart in v1.
- BUG-011 logged (two unexplained navigation glitches, Deferred). 81 new tests (2358 in total). ARCHITECTURE.md v1.44 (snapshot `ARCH-046`). No package added.

### 2026-12-02 — WI-038: Track options and sleep timer
- Track options (S-34) for every song, both modes: the song with Close; Like (filled heart in the accent once liked), Add to playlist (opens the Add to playlist sheet over it) and Share ("Title — Artist" to Android's share sheet); Play next and Add to queue (the sheet closes, the change is read out); Go to album and Go to artist (below the tab; from Now Playing they close the player); Sleep timer. Studio adds Track info and Edit tags (placeholders until WI-046); Download is hidden (ADR-008).
- Sleep timer (S-36), both modes: 15, 30, 45 min, 1 hour, 90 min, 2 hours, or "When this track ends"; the running choice is filled and the summary says "Music stops in 24 min"; "Turn timer off". Studio adds a Custom length (5 min steps, remembered) and Fade out (lowers the volume over the last 30 seconds, remembered). The timer lives with the player, so it works with the app in the background or the screen off.
- Now Playing shows the time left: Simple under the "Up next" line, Studio on its Timer tool.
- Swipe up on Now Playing opens Up next and Lyrics in both modes, also when nothing plays next; swipe down and the seek bar work as before.
- 29 strings. 71 new tests (2277 in total). ARCHITECTURE.md v1.43 (snapshot `ARCH-045`). Package added: `share_plus` 13.3.1. iOS N/A (ADR-009).

### 2026-12-02 — WI-037: Up Next and lyrics
- Up Next (S-32) and Lyrics (S-33) are one sheet over Now Playing in both modes, with the tabs "Up next" and "Lyrics" (a selection tick on change), shuffle, repeat and the sleep timer in its header. Simple opens it from the "Up next" line, Studio from its Up next tool and lyric line.
- Up next: "Now playing" (the song in the accent, with the equalizer bars) and "Next up" in play order. Tap a song to play it; drag it by its grip (or a long press) to a new place, with a tick when picked up, at each song it passes and when dropped; swipe it toward the start to take it out of the queue. Screen readers get Move up, Move down and Remove from queue. Studio adds "Save queue" (by name), "Clear", and the saved queues under them (a tap plays one again; the bin deletes it, with Undo).
- Lyrics: synced lyrics follow the song: the line sung now in the accent, the lines sung before dimmer, the current line slid to a fixed reading position (at once with reduce motion); a tap on a line plays from it. Plain lyrics scroll as text; without lyrics: "No lyrics for this song". Studio adds "Share lines" (the share card comes with WI-049); Translate stays hidden (ADR-008).
- The LRC reader drops malformed lines (broken times, seconds past 59), takes enhanced-LRC word timings out of the words, ignores bad offsets and reads a file with no timed line as plain lyrics.
- Now Playing's "Playing from" names where the queue was started: the playlist, the daily mix, Liked songs or the artist, and opens it; for an album or anything else it shows the song's album, as before (also when the playlist was deleted).
- Tapping the media notification opens Now Playing (from the background, after Back and on a cold start), not the Home.
- 23 strings. 69 new tests (2206 in total). ARCHITECTURE.md v1.42 (snapshot `ARCH-044`). No package added. iOS N/A (ADR-009). Logged `Proposed`: reaching Up Next in Simple when nothing plays next.

### 2026-12-02 — WI-036: Now Playing (both modes)
- Session 1: Now Playing (S-30) opens from the dock in both modes in place of the placeholder: the sleeve grows into the large sleeve, with the next track's sleeve peeking beside it (tap = next), "Playing from" the album (link), the title, the artist (link), like, the seek bar, and shuffle, previous, play / pause (76 px; round while playing, a rounded square when paused), next and repeat (off → all → one). The transport sits at the same height in both modes. The screen carries the song's accent and glow and cross-fades them over 600 ms (120 ms with reduce motion) when the track changes. Shuffle and repeat "on" are shown as a selected toggle, not in the accent (`design-direction.md` §2.2).
- Ten strings. 45 new tests (2082 in total). ARCHITECTURE.md v1.37 (snapshot `ARCH-039`). No package added. iOS N/A (ADR-009).
- Session 2: Simple's Now Playing adds the "Up next" line under the transport (the next song's sleeve, title and artist; opens Up Next, S-32, built in WI-037), hidden on the last song. Both modes close with a swipe down (the screen follows the finger and springs back on a short pull; it does not move with reduce motion). Opened with nothing queued it says "Nothing playing". Five strings; 12 new tests (2094). ARCHITECTURE.md v1.38 (snapshot `ARCH-040`).
- Session 3: Studio's Now Playing: under the title a quality chip (format, bit depth or bitrate, sample rate; opens Track info) and an output chip (the phone's speaker, wired headphones, or a Bluetooth or USB device by its name, following the phone; opens Output); the seek is the waveform seek, showing the plain bar until the waveform is ready; under the transport the lyric line (the line sung now for synced lyrics, the first line otherwise, "No lyrics for this song" without; opens Lyrics) and the tools Up next, Output, Timer and Equalizer (the Visualizer stays hidden, ADR-008). Lyrics are read from the file once and kept (they also feed lyric search). Thirteen strings; 28 new tests (2122). ARCHITECTURE.md v1.39 (snapshot `ARCH-041`).
- Session 4: the waveform. Each track's waveform is made on the phone in the background by the app's own decoder (Android's MediaExtractor / MediaCodec on a worker thread; no package added) and kept on the phone, so it is made once per file; the waveform seek shows the plain bar until it is ready. A 5-minute track takes 1.6–1.7 s (MP3) or about 0.5 s (FLAC) on the API 37 emulator, with the screen running smoothly meanwhile. 10 new tests (2132).
- Session 5: comparison renders of the four artboards (dark and light, both modes) and emulator screenshots; the kill-and-relaunch check left from WI-026 was done through the screens. 5 new tests (2137 in total, from 2037). ARCHITECTURE.md v1.40 and v1.41 (snapshots `ARCH-042`, `ARCH-043`). iOS N/A (ADR-009). Logged `Proposed`: "Playing from" naming where the queue was started.

### 2026-12-02 — WI-035: Playlists: playlist, new/edit, add to playlist
- Playlist (S-21) in both modes for app playlists, Liked songs and Studio Home's daily mixes: the chosen cover or a mosaic of the first four sleeves, title, songs and length, Play (in order), Shuffle, and the songs. A long press drags a song to a new place (the playlist's own order); a swipe takes it out, with Undo. Liked songs: a swipe unlikes, Undo likes again in place; no reordering (likes keep their order). A daily mix is read-only. Studio adds a sort (Custom order, A to Z, Artist, Album, Date added). Download and collaborators are left out (ADR-008).
- New and edit playlist (S-63): Simple's name sheet from the Library and a playlist's "More options" → Rename; Studio's editor (cover from the phone's photo picker, name, description) at New playlist and "Edit playlist". Creating opens the new playlist.
- Add to playlist (S-35), one sheet for both modes: find a playlist, New playlist, Liked songs, the playlists most recently changed first; one tap adds the song ("Added"), a second tap takes it back. Its entry point, Track options (S-34), comes with WI-038.
- Delete playlist from "More options", with Undo above the dock (the playlist comes back with its id, songs, pins and plays).
- Every queue these screens start carries its source (WI-055): the playlist, Liked songs or the daily mix (new `DailyMixPlaySource`; mixes stay out of "Jump back in", logged `Proposed`). Search's playlist top result now plays it.
- Package `image_picker` 1.2.4 (Studio cover). 87 new tests (2037 in total, from 1950). ARCHITECTURE.md v1.35 and v1.36 (snapshots `ARCH-037`, `ARCH-038`). iOS N/A (ADR-009).
- Left out for an owner decision (BACKLOG `Proposed`): the artboards' "Add songs" button.

### 2026-12-01 — WI-034: Album and artist
- Album (S-20) in both modes: the sleeve over a record with the playing track's glow, title, artist link, year, songs and length, Play (in order, shuffle off), Shuffle (from a random song), and the tracklist with the current track in the accent. Studio adds the quality badge from the files' format and bit depth or bitrate, each song's length and "more" (Track options), and "Credits and details" (Track info, a placeholder until WI-046). No download button (ADR-008).
- Artist (S-22) in both modes: a picture made of the artist's album sleeves (local files carry no photos), albums and songs on the phone, Play, Shuffle, Popular (most played) and the Albums shelf. Studio adds Follow (pins the artist to the Library) and "Fans also like" (artists who share genres in the library). No "About" (ADR-008).
- Every queue these screens start carries the album or artist as its source (WI-055), so plays are recorded with it.
- Design kit (owner approvals): `OffbeatRecordSleeve`, `OffbeatArtistCollage`, `OffbeatBadge`, and an optional row height on the list rows.
- Left out for an owner decision (BACKLOG `Proposed`): the artboards' "More options" on Album and Artist and the album heart.

### 2026-12-01 — WI-055: Record where each play started
- Each counted play now records where its queue was started from: an album, an artist, a playlist, Liked songs, or other (a list of songs, a search result, "Recently played", a saved queue). Database schema v5 adds a nullable source to `play_events` and to the saved session; plays from before keep none, which reads as other. Migration tested with v4 data.
- The queue keeps its source while it plays: shuffle, repeat, play next, add to queue and the Up Next edits keep it, a new queue replaces it, and it survives a kill and relaunch with the rest of the session.
- Home's "Jump back in" (both modes) now shows the playlists, albums and Liked songs people started, one tile each at its latest play; plays with no source (all history so far) still count toward their track's album and Liked songs as before. A deleted playlist leaves it. A playlist tile opens the playlist.
- Search's top-result play button plays an album or an artist as that source; song rows, the Library's Songs list and Home's "Recently played" play as other. The album, artist, playlist and Liked songs screens (WI-034, WI-035) will pass theirs.
- 46 new tests (1871 in total). ARCHITECTURE.md v1.33 (snapshot `ARCH-035`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — WI-033: Library and empty library
- The Library is built in both modes (artboards A/B-S13-Library). Type chips show playlists, albums, artists or songs; Studio adds Folders (opens the folder browser, still a placeholder). The Downloads chips are left out (ADR-008).
- Pins: a long-press on a playlist, album or artist pins it to the top of the Library, or unpins it; the row's "More options" does the same from a small sheet, and screen readers get Pin / Unpin as an action. "Liked songs" leads the Playlists list while it is not pinned, so it can always be reached.
- Studio adds a sort sheet (Recent, A to Z, Artist, Date added; each list keeps its own order) and a grid of sleeves. Simple shows each list in its default order. Choices last while the app runs (keeping them across launches is logged `Proposed`).
- A tapped song plays the list from there. Lists are built lazily, so a large library stays smooth.
- An empty library (S-72) shows one action: "Allow access" (Android's question), then "Open settings" after a refusal (the Library checks again when the app comes back), or "Scan this phone" when access is already given. The library fills while the scan runs.
- Logged `Deferred`: BUG-010 (an album without an artist tag reads "Album by").
- 81 new tests (1825 in total). Renders of the four artboards and six emulator screenshots in `screenshots/WI-033/`. ARCHITECTURE.md v1.32 (snapshots `ARCH-032` to `ARCH-034`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — Process: bugs are fixed after WI-053 (owner rule)
- Every bug is now logged as a `Deferred` BUG item (file with steps to reproduce, evidence, suspected cause and options, plus a BACKLOG row) and fixed in a bug-fix phase after WI-053, in the order the owner sets then. A bug that stops the current WI's acceptance criteria being met is the exception: stop and ask the owner. CLAUDE.md §1 ("Bug report") and §5, and BACKLOG's status list, gain `Deferred`. BACKLOG has a new section "Bugs — fixed after WI-053".
- Opened `Deferred`: BUG-007 (the search benchmark, WI-023 AC3, fails on a loaded machine; moved from "Proposed / parked"), BUG-008 (`OffbeatChip` never wraps its label, so a long "Did you mean" chip scrolls sideways), BUG-009 (search results don't refresh while a scan changes the library). Set `Deferred`: BUG-001 and BUG-006 (BUG-006 now has its own file).
- BUG-005 stays Done (owner decision): it was already committed when the rule came in, so it is not reverted or deferred. No code or test changed.

### 2026-12-01 — BUG-005: WI-016's timing test fails on a loaded machine
- The accent engine's "quantising runs in a background isolate" test (WI-016 AC4) no longer fails at random on a busy machine. It used to compare one run's longest UI-isolate gap against a fixed 16.7 ms frame: 18/20 passes alone, 6/20 under load. It now measures the same work on the UI isolate and in the background isolate over five interleaved rounds and asserts that the background median stays under a quarter of the UI-isolate median (largest ratio seen: 0.058). The median is also checked against one 16.7 ms frame whenever the machine runs at normal speed (UI-isolate median ≤ 450 ms; owner decision). Now 50/50 alone, 19/20 and 20/20 under load (the full suite running in parallel); full suite +1744, all passed.
- A test-only switch (`--dart-define=ACCENT_TIMING_ON_UI=true`) forces the quantising onto the UI isolate; the test then fails every time (10/10). The accent engine is unchanged; no other test changed.
- Logged `Proposed`: BUG-006, two loaded-run failures of this test with an unknown cause (one before it measured anything); WI-032's search benchmark (50 ms) fails the same way under heavy load.

### 2026-12-01 — WI-032: Search, results and no results
- Search is built in both modes (artboards A/B-S11-Search, A/B-S12-Results, A/B-S73-NoResults). Search shows recent searches and browse tiles for the library's genres; the field opens Results ready to type. Results appear 150 ms after typing stops: a top result with a play button, then songs, lyric matches with the matching words highlighted, artists, albums and playlists. Studio adds filter chips (All, Songs, Albums, Artists, Playlists, Lyrics) and song lengths.
- When nothing matches, Results says so and offers "Did you mean" spellings found in the library ("scna albm" → "scan album"). Searches are remembered when submitted, opened or played, not on every keystroke.
- A browse tile shows that genre's songs, albums and artists in Simple, and opens the genre screen in Studio (still a placeholder).
- Features now import only the app's routes from `lib/app/` (ARCHITECTURE §5); the dock's position moved to `OffbeatDockGeometry` in the design kit. New design components: browse tile, top-result card, and highlighted sub-lines in list rows.
- 106 new tests (1744 in total). Renders of the six artboards and eight emulator screenshots in `screenshots/WI-032/`. ARCHITECTURE.md v1.29 (snapshots `ARCH-029` to `ARCH-031`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — WI-054: First-run mode previews show a filled Home
- S-06 Choose your mode now shows each mode's Home filled, as the artboard's miniatures do, on a fresh install too: the design's sample sleeves and titles in the real Simple and Studio Home layouts, "Good evening", and each mode's dock playing Second Summer. Before, first run reached S-06 with no music yet, so the previews showed an empty Home. The previews read nothing (library, player, clock), stay hidden from screen readers and ignore touch.
- The real Homes are unchanged (WI-030 / WI-031 tests and screenshots identical). The design's sample sleeves moved from `lib/app/first_run/` to `lib/design/components/sleeves/`, so Home no longer imports them from `lib/app/`; Home's imports of the routes and the docks' geometry remain, logged `Proposed` (owner narrowed AC3 to the sleeves).
- Six new tests (1638 in total); five WI-026 tests find the "Studio" answer by a finder that skips the preview's dock tab. Renders and an emulator shot in `screenshots/WI-054/`. ARCHITECTURE.md v1.26 (snapshot `ARCH-028`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — WI-031: Home: Studio, with locally generated mixes
- Studio's Home is built (artboards B-S10-Home, B-S76a-LightHome): the greeting with History and Settings, mood chips ("For you" and the moods the library's genres fit: Focus, Energy, Unwind, Commute), four "Jump back in" tiles, "Daily mixes", "New for you" (the albums added last, "See all" → Library), a stats teaser ("6 hr 12 min this week", "Mostly … See your listening stats") and "Recently played" with track lengths and a "History" link. An empty library shows the same "Nothing here yet" block as Simple.
- Daily mixes are made on the phone: up to 6 mixes of 25 tracks, one per genre with at least 10 tracks (most played genres first), then "Daily mix n" from the rest; weighted by play counts, the same all day (plays count up to midnight), none for a library under 30 tracks. The mood-chip → genre table is in WI-031 §7.
- Card titles that are a hair too wide now narrow slightly (at most 3 % on the font's width axis) instead of losing their last letter ("Rain on the window" no longer shows as "Rain on the windo…"; BUG-001 regression).
- Recommended options taken (owner instruction): `router.dart` and three app tests changed for the new Home; `OffbeatCard` uses the new `OffbeatFitText`. Two items logged `Proposed`: S-21 / S-23 must open mixes and moods; mixes on very large libraries. No package added.

### 2026-12-01 — WI-030: Home: Simple and the shared parts
- Simple's Home is built (artboards A-S10-Home, A-S76a-LightHome): the greeting by time of day ("Good morning" from 05:00, "Good afternoon" from 12:00, "Good evening" from 17:00; it changes by itself while Home is open) with Settings, "Jump back in" as a 2 × 3 grid of tiles, a "Recently added" shelf of albums and a "Recently played" list, all from the real library and refreshed after scans, counted plays and likes.
- "Jump back in" shows the albums played last and "Liked songs" when a liked track was played (owner decision: plays do not record where they started, so app playlists wait for that, logged `Proposed`). The shelf shows the newest albums in place of the artboard's "Made for you" (mixes are Studio, WI-031) and the list is "Recently played" (owner decision).
- Tiles and cards open the album or "Liked songs" (`playlist/liked`, owner decision); a track row plays the list from that track and is marked in the accent while it is the current one; "more" opens Track options; Settings opens Settings. An empty library shows "Nothing here yet" with "Find something to play" (Search) and "Scan this phone" (Music access).
- One Home controller for both modes (`lib/features/home/presentation/shared/`), ready for Studio's Home (WI-031); four new library queries (recently added albums, recently played tracks and albums, when a liked song was last played). Seven strings in `app_en.arb`.
- Test harness (owner go-ahead): the app's fake start-up closes drift streams synchronously and gives Home a fake timer; three app tests that expected the Home placeholder now expect Simple Home.
- 67 new tests (1541 in total). Screenshots: comparison renders and emulator shots (dark, light, playing) in `screenshots/WI-030/`. ARCHITECTURE.md v1.24 (snapshot `ARCH-026`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — WI-029: Studio mode shell: five tabs and the mini-player
- The Studio shell has its dock (`kit.js` `K.dockB`, artboard B-S31-Dock): the mini-player row (sleeve, title and artist as one link to Now Playing; previous, play / pause, next) and a 2 px progress line in the accent above the five-tab bar (Home, Search, Library, Studio, You), in one frosted panel with 28 px corners, 12 px from the sides and 22 px from the bottom (above a taller system navigation bar).
- Four states: playing; paused (the button squares off over 220 ms); track changed (the new track cross-fades in and "Now playing" shows in place of the artist for 3 s, the same moment as Simple's; owner decision, the artboard draws no such state); nothing queued (the tab bar only). Every 44 px button has a 48 × 48 target with its circle where the artboard draws it. Selection tick on a tab change, light tap on play / pause; reduce motion: nothing moves, 120 ms fades.
- Gestures: swipe the mini-player left for the next track, right for the previous one (the track follows the finger; 48 px or a quick fling); tap the track to open Now Playing above the open tab while its square sleeve grows into the large sleeve (Hero, 360 ms; the flight now starts from the dock sleeve's own corners, owner approval for `placeholder_pages.dart`). Each tab keeps its own stack; the open tab again goes to its first screen.
- The shell carries the playing track's accent and sets the status-bar icons per theme (closes the BACKLOG item from WI-026). Both shells now share their frame and playback reading (`lib/app/shells/shared/`) and the dock's surface and play / pause button (`lib/design/components/music/dock_parts.dart`, moved out of Simple's dock; Simple's renders are unchanged). Four strings added: "Studio", "You", "Previous track", "Next track". Checked on the API 37 emulator (dark and light).

### 2026-12-01 — WI-028: Simple mode shell: three tabs and the fused dock
- The Simple shell has its dock (`kit.js` `K.dockA`, artboard A-S31-Dock): Home, Search and Library, the spinning sleeve in its progress ring and play / pause in one translucent bar (surface-2 at 78 % over a 24 px blur; solid with reduce transparency), 16 px from the sides and 22 px from the bottom (above a taller system navigation bar).
- Four states: playing; paused (the sleeve stops, the button squares off over 220 ms); track changed (the open tab, "Now playing" and the new title for 3 s, then the tabs; the design gives no duration); nothing queued (tabs only, centred, about 226 px at 390 px). The open tab is a pill with its label, icon only when the label does not fit. Selection tick on a tab change, light tap on play / pause; reduce motion: nothing moves, 120 ms fades.
- Each tab keeps its own stack; the open tab again goes to its first screen. Tapping the sleeve pushes Now Playing above the open tab while the sleeve grows into its large sleeve (Hero, 360 ms; owner approval for `disc.dart`, `shell_routes.dart` and `placeholder_pages.dart`); Now Playing stays a placeholder with that sleeve until WI-036.
- The shell carries the playing track's accent, and sets the status-bar icons per theme: dark on Bone, light on Ink (owner decision; checked on the API 37 emulator).
- Six dock strings in `app_en.arb`, plus `dockNowPlaying` (owner exception). Two WI-027 mode-switch tests now run with reduce motion, as the turning sleeve never lets them settle (owner exception).
- 84 new tests (1410 in total). ARCHITECTURE.md v1.22 (snapshot `ARCH-024`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — BUG-004: The offbeat://now-playing link opens Home on a cold start
- Fixed (found in WI-027 session 1; owner decision: fix now, before WI-028): `offbeat://now-playing` opened the Home instead of Now Playing when the app was not running, and when the app had been closed with Back while music played. `MainActivity` now hands the whole link to Flutter on a cold start and passes it on when the app's screen opens over the music service that is already running. The Dart side was already ready for both; no Dart change.
- On the API 37 emulator, in Simple and Studio: cold start, closed with Back (playing, and not playing), and in the background all open Now Playing in the mode's shell; with first run unfinished the link opens Launch, then Welcome; a launcher start, a notification tap and a relaunch from Recents open the Home as before. Screenshots in `screenshots/BUG-004/`.
- 1326 tests pass (unchanged; WI-027's deep link and redirect tests untouched). ARCHITECTURE.md v1.21 (snapshot `ARCH-023`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — WI-027: Mode-aware router and mode switching
- Two shells (ADR-003): Simple (Home, Search, Library) and Studio (+ Studio, You), each tab with its own stack; placeholders until WI-028 / WI-029. Every screen of the inventory that is a route (§9 of the WI, with the entries that are not and why) is a placeholder below every tab of each shell that has it, so a screen has the same path in both shells; Now Playing, the sheets and car mode cover the shell.
- Redirects: until start-up and first run are finished every location opens Launch (`/start`), which decides Welcome or the Home as before; a location in the other mode's shell opens the same screen in the stored mode's; Studio-only screens in Simple open Simple Home, or Settings for Appearance and Playback settings.
- Mode switching keeps the person on the same screen (Settings stays Settings), stores the mode for the next launch and does not touch playback (tested: no pause, stop or queue change). The Mode switch control comes with Settings (WI-039).
- Deep link `offbeat://now-playing` (owner approval: one intent filter in the Android manifest): opens Now Playing in the stored mode's shell while the app runs (checked on the API 37 emulator). Not yet on a cold start or when the app's activity was closed while the process ran: needs `MainActivity.kt`, waiting for the owner (BACKLOG).
- Paths follow the existing folders (owner decision): `lib/app/routes/` (`routes.dart` re-exports it), `lib/app/shells/`; WI-028 / WI-029 file lists corrected to `lib/app/shells/`.
- 35 new tests (1326 in total). ARCHITECTURE.md v1.20 (snapshots `ARCH-020` to `ARCH-022`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — WI-026: First run: Launch, Welcome, Choose your mode, Music access
- Start-up off the first frame (owner approval for `main.dart` and the app bootstrap): S-01 Launch shows at once, then the app opens the database, loads the settings store and starts the audio service (the database alongside the other two), restores the last session (paused), starts recording plays, and, only when access to the music library is already granted, rescans it in the background; it never asks for permission at start-up. If start-up fails, S-01 explains and offers "Try again" (only what failed runs again).
- The app shows the stored theme (owner approval: the in-memory theme controller is retired); S-01 is always dark, like the native splash.
- S-01 Launch: the mark and the name on the glow; Android native splash in the app's dark background with the same mark (Android 12+ splash API and older versions). S-02 Welcome: the fan of three sample sleeves, "Just press play.", the line and "Get started" (opens the mode question, a placeholder until session 2); one version for both modes, no sign-in link (ADR-008).
- S-06 Choose your mode (session 2): "Simple or Studio?" with two equal answers, each one button (the mode's name read as its label, the sentence as its hint) showing that mode's real Home in miniature (the Home placeholders until the Homes are built); nothing is pre-selected; one tap stores the mode and opens Music access; back returns to Welcome; closing the app before first run is finished asks again.
- S-03 Music access (session 3): why access is needed, "Allow access" (the only place the app asks) and "Not now"; after a refusal it says so and offers "Open settings", which opens the app's page in the phone's settings (owner approval: a method in the app's own plugin), and notices access given there when the person comes back; "Not now" opens the chosen mode's Home with an empty library.
- S-03 scan card (session 4): after "Allow access" the first scan runs with progress and "N songs in M albums so far" (grouped numbers, plurals); "Continue" opens the chosen mode's Home while the scan goes on, and the next launch opens there; a failed scan says so and offers "Try again". On the API 37 emulator: 62 test files, 13 albums. The artboards' brass on S-03's icon, check marks and progress bar is `text-1` (accent only where `design-direction.md` §2.2 allows).
- Providers for the music source and the library scanner (owner approval). `SampleSleeve` moved from the debug gallery to `lib/app/first_run/` (owner approval).
- Measured on the API 37 emulator (profile build): S-01 0.52–0.61 s after `main()`, ready 0.58–0.75 s; first run (database created) 0.66 s / 1.72 s; `am start` "Displayed" 1.36–1.64 s (1.55–1.59 s before). Start-up rescan of 59 files: 1.3 s after ready the first time, 0.15–0.2 s after that. Last session restored paused at its place; killed while playing → back 5 s. Found: a restored shuffle order was sometimes reshuffled (BUG-003, fixed right after this session).
- 80 new tests (1291 in total, with BUG-003's 6). ARCHITECTURE.md v1.17 (snapshots `ARCH-016` to `ARCH-019`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — BUG-003: A restored or rebuilt shuffle order is replaced by a random one
- Fixed (found in WI-026 session 1, owner decision: fix now): just_audio 0.10.6 reshuffles every playlist it loads, so the shuffle order of a restored session (WI-025) or of a playlist rebuilt after a deleted file (BUG-002) came back random on the phone; with three tracks it matched by chance half the time (3 of 6 launches on the API 37 emulator). The loaded order now survives that reshuffle; new shuffled queues, turning shuffle on and queue edits are unchanged.
- On the API 37 emulator: 15 of 15 launches restored the stored order (3 and 8 tracks); playback harness 8/9 (gapless, missing files, deleted file rebuild, shuffle, repeat one, queue edits; the ninth needs `CHECK_URIS`). 6 new tests (1246 in total). No structure change.

### 2026-12-01 — WI-025: Playback state, queue, history and likes
- Fixed first (owner decision, BUG-002 follow-up): a seek, skip or jump into a file deleted after the queue was set now always completes, without an error, once the stall watchdog rebuilds the playlist (also when a new queue, stop or dispose replaces or releases the player); the state then shows where playback really is. Before, just_audio 0.10.6 never answered it.
- Playback for screens (`lib/features/player/data/`), so screens never touch the audio handler: current track, playback status (playing, phase, error), position (moves every 200 ms while playing, only while something listens), the queue and Up Next in play order (wrapping with repeat all), shuffle and repeat, controls, and the accent palette of the current artwork (WI-016, cached per album, Brass when there is none; the previous palette stays while the next is computed).
- Queue operations without a break in playback: play next, add to queue, move in Up Next, remove, clear (everything but the current track). With shuffle on they keep the shuffled order and place new tracks in it (play next: right after the current track; add: at the end). Files that cannot be opened are left out and reported. Queue changes run one at a time in the order asked, so a song added right after an album was started is not lost.
- Studio's saved queues (save in play order, play, rename, delete; tracks gone from the library are left out) and the last session: queue, current track, position, shuffle order and repeat are kept while the app runs (position every 10 s while playing) and restored paused (owner decisions: stored in drift, schema v4 with `saved_queues`, `saved_queue_entries`, `playback_sessions`; restored at start-up from WI-026, which opens the database and also makes the manual kill-and-relaunch check).
- History: a play counts once 30 s or half the track has been heard, whichever comes first (time heard: pauses, buffering and seeks forward do not count; each repeat-one loop is a play); the heard time is written when the play ends; play counts per track. Likes: like, unlike, toggle, a watched heart, and the "Liked songs" list (liked tracks still in the library, newest like first).
- Fixed on the way (owner decision): turning shuffle on mid-queue (WI-024) never reached Android's player, so Up Next and skips followed one order while playback moved through another: just_audio 0.10.6's `shuffle()` does not send the new order to the player itself. The order is now sent with a move of the current track onto its own place, as is every Up Next move with shuffle on. Checked on the API 37 emulator (playback harness, new "queue edits" case): every edit took 151–157 ms with playback ready and playing throughout, and at each track end the player moved to the track Up Next showed first, also right after shuffle was turned on.
- Library providers for the player (owner decision): `trackRepositoryProvider`, `artworkCacheProvider`, `albumArtworkFinderProvider`. 146 new tests (1205 in total). ARCHITECTURE.md v1.13 (snapshot `ARCH-015`). No package added. iOS N/A (ADR-009).

### 2026-12-01 — BUG-002: Playback stalls when a queued file is deleted after the queue was set
- Fixed (WI-024 AC1, owner decision: before WI-025): a file deleted after its queue was set could leave playback stuck for good, because just_audio 0.10.6 stays loading or buffering on it with no error (or reports it only after about 3 s per file). `OffbeatAudioHandler` now has a stall watchdog: when playback has made no progress for 3.5 s on a local file (timed from when it stopped, also across items), it checks the queue again, and if files are gone it stops the stuck engine, rebuilds the playlist without them at the same item and position (or the next playable item in play order, keeping the shuffle order and repeat mode), reports each gone item once on `failures`, and plays on; when nothing playable follows, it stops with an error state. A file that is still there is never skipped, only checked again.
- The limit comes from measurements on the API 37 emulator: 10 files in five formats (3 and 10 minutes) loaded, sought and joined in at most 0.55–0.72 s idle and 1.9 s with the device fully busy; never near 3.5 s, and the watchdog never fired on them.
- On the emulator, deleting the playing file and then the next one with `adb` and seeking near the end left playback stuck 3.54 s (`content://`) and 3.55 s (`file:`), then the next file played, each deleted file reported once (before: stuck for good, or 6.1–6.2 s with the first versions of the fix). Without a seek, the deleted playing file plays to its end and just_audio reports the deleted next one at the join (skipped in 35 ms). Gapless joins and every WI-024 test unchanged.
- `PlaybackEngine.setSources` takes an optional play order (`StartFirstShuffleOrder(order:)`); `JustAudioEngine` ignores just_audio's aborted loads (not a failed file). 25 new tests (1059 in total): deleted current item, deleted next item at a gapless join, shuffle, repeat, every remaining item deleted, slow but present file, one stall across items, no double report. Device harness `stall_harness.dart` with `push_stall_audio.py`; evidence in `screenshots/BUG-002/`. ARCHITECTURE.md v1.12 (snapshot `ARCH-014`).

### 2026-12-01 — WI-024: Audio engine: background playback, media controls, lock screen
- Background audio (`lib/features/player/`, ADR-006): `OffbeatAudioHandler` (audio_service) is the only code that drives the player, one just_audio `AudioPlayer` behind `PlaybackEngine` (tests use a fake). Set queue (start item and position), play, pause, seek, stop, skip next / previous in play order (previous restarts the track after 3 s), skip to a queue item, play from an index; shuffle starts at the chosen track (`StartFirstShuffleOrder`); repeat off / all / one (repeat one loops on its own, skips move on); after the end of the queue, play starts it again.
- Gapless: the queue is one just_audio playlist; the handler sends nothing when one track runs into the next. Checked with a generated sine wave cut in two at a peak: one AudioTrack and 0 underruns over 21 joins on the API 37 emulator.
- Missing files (owner decision, option A): every file is checked before the queue reaches just_audio (Kotlin `SourceCheckPlugin`, channel `offbeat/player_sources`: one MediaStore query per volume plus a file check, 1000 tracks in 172–394 ms on the API 30 emulator), because just_audio 0.10.6 never finishes loading a playlist with a missing file after the first one and reports nothing; files that cannot be opened are left out and reported on `failures`; a track that fails while playing is skipped. Known limit (`Proposed`): a file deleted after its queue was set still stalls just_audio.
- Interruptions (audio_session, set up for music): a call pauses and, with "Resume after a call" on, playback resumes after it; another music app pauses it for good; ducking on Android 7 and older (newer Android ducks itself); unplugged headphones pause with "Pause when headphones disconnect" on. just_audio's own handling is off so the S-51 settings apply.
- Android: `MainActivity` now extends `AudioServiceActivity` (owner decision; a plain activity made audio_service run `main()` a second time); foreground service of type `mediaPlayback`, media-button receiver, wake-lock and foreground-service permissions; notification icon from the S-01 mark (placeholder until WI-053); `res/raw/keep.xml` (owner decision) so release builds keep the notification icons; the service stays in the foreground while paused (Android 12+ refuses to bring it back from the background after a call). Notification channel "Playback" with its description in `app_en.arb` (owner decision). `main.dart` loads the settings store, starts audio and overrides `audioHandlerProvider`. Queue items come from library tracks (`OffbeatMediaItems.fromTrack`: title, artist, album, length, local artwork file).
- Checked on the Pixel 8 emulator (API 37): notification and lock-screen controls, media and headset keys, 10 minutes with the screen off, ringing and answered calls with the screen locked, swiping the app away while playing / paused, a release build. iOS N/A (ADR-009). Left for a phone (`Proposed`): unplugging headphones, listening at the join.
- Packages: `just_audio` 0.10.6, `audio_service` 0.18.19, `audio_session` 0.2.4. Device harnesses in `test/features/player/device/`. 112 new tests (1034 in total). ARCHITECTURE.md v1.11 (snapshot `ARCH-013`).

### 2026-11-30 — WI-023: Library queries and search
- Library lists for the screens (`lib/features/library/`): playlists, albums, artists and songs in the orders the Library offers (recent = last played, then newest added; A–Z; artist; date added; the artist order for songs and albums only), genres, recently added; album tracks, an artist's albums, popular tracks by play count and all tracks; a genre's tracks, popular tracks, new albums and artists. A–Z folds case and Latin accents ("Élan" sorts with E, not after Z). Every list is a stream that refreshes when the library, plays, likes, playlists or tag edits change, with a Riverpod provider each.
- Folder tree: one root per storage volume, named by kind (internal storage or removable, numbered when there are several) and never by the raw volume id; the same relative folder on the phone and on a card stays two folders. Each folder lists its subfolders (songs below, subfolders, the artist when all songs share one) and its own tracks.
- Pins (owner decision 2026-11-30): new table `pins` (drift schema v3, migration tested) for Liked songs, albums, artists and playlists, oldest first; a pin whose album or playlist is gone stays stored but is not shown. `appDatabaseProvider` in `lib/core/database/` (owner decision), overridden with the opened database.
- Search (`lib/features/search/`, new): every word matches the start of a word, case and accents ignored, on FTS5 prefixes; results ranked exact > prefix > contains > all words > found by artist or album; a top result (best match; artist, album, playlist, song on a tie; none for a lyrics-only search) and groups for songs, albums, artists, playlists and lyrics; a lyric match returns its line with the matched words to highlight (LRC tags removed; the words must be on one line). Recent searches: newest first, one per query ignoring case, accents and punctuation, at most 10, remove one or clear all.
- Benchmark (AC3): search over 10 000 tracks with 2 000 lyrics, median of 7 per query on a desktop test run: 3.7–31.9 ms ("s", the broadest, 31.9 ms; budget 50 ms). Got there by reading songs found only by artist or album only when title matches leave room, folding ASCII text without per-character work and a hand-written word scanner.
- 150 new tests (922 in total), on a seeded library of 240 fictional tracks. ARCHITECTURE.md v1.10 (snapshot `ARCH-012`). No package added. iOS N/A (ADR-009).

### 2026-11-30 — WI-022: Library scanner (platform channels, permission, artwork)
- `lib/features/library/data/source/`: `MusicSource` interface (check / request access without and with the system dialog, scan as a stream of batches ending in the list of every item present, artwork and lyrics on demand) and `MusicAccess` granted / limited / denied / revoked (denied becomes revoked when the library already holds tracks; a scan without access touches nothing).
- Android plugin inside the app (`android/.../library/`, channel `offbeat/music_library`, added in `MainActivity` with the owner's OK): permission request (`READ_MEDIA_AUDIO` on API 33+, `READ_EXTERNAL_STORAGE` up to 32), a cheap listing of every music item, full rows read by id in pages, and a per-file pass with `MediaMetadataRetriever` for new or changed files: genre on API 24–29 (no `GENRE` column there), year when MediaStore has none (FLAC and OGG `DATE`), one embedded picture per album scaled to 256 and 1024 px. Read only; no audio file is ever written.
- `LibraryScanner`: progress events, writes only tracks that differ (250 per transaction; a rescan with no changes writes nothing), removes tracks that are gone, derives albums, artists, genres and folders, and rescans incrementally by `DATE_MODIFIED` plus MediaStore generations with volume marks kept in a new table (drift schema v2, `library_scan_marks`, migration tested; owner review). A scan stopped part-way loses nothing.
- Album artwork thumbnails in `<app support>/artwork` (`ArtworkCache`), stored before their tracks, removed with their album or, after a full scan, when no file has a picture any more. Lyrics: the sidecar `.lrc` next to the file (Android exposes no embedded lyrics; `requestLegacyExternalStorage` for Android 10). Folders start with their storage volume, so the same folder on the phone and on a memory card stays two folders (owner decision).
- Checked on API 30 and API 37 emulators with a generated 1000-track library in MP3, FLAC, M4A, OGG and WAV (plus 50 tracks on an emulated memory card, and the API 24–29 / 28 column paths emulated): every track stored with its tags and every album with a picture gets thumbnails; full scan 10.0–10.4 s on API 30, rescan about 0.03 s. WAV tags do not come through (Android reads none); logged `Proposed` with a faster per-file pass. Real-phone checks are left to WI-051. iOS parts N/A (ADR-009).
- Device harness `test/features/library/data/source/device/` (scan harness and test-library generator). 105 new tests (772 in total). ARCHITECTURE.md v1.9 (snapshot `ARCH-011`). No package added.

### 2026-11-30 — WI-021: Settings store
- `lib/features/settings/`: every setting drawn on the Settings, Appearance, Playback, Equalizer and Sleep timer artboards has a typed getter and setter on `SettingsRepository` (on `shared_preferences`, ADR-004) and a keep-alive Riverpod provider: mode (unanswered until "Simple or Studio?"), first run, theme, accent source, fixed colour, true black, reduce motion, sleeve corners, crossfade on/off and length, gapless, normalise volume, speed, resume after a call, pause when headphones disconnect, equalizer per output route (`eqSettingProvider(routeId)`), sleep-timer custom length and fade-out, included and excluded music folders.
- Defaults as drawn (dark theme, crossfade on at 6 s, gapless on, speed Normal, sleeve corners Soft, sleep timer 25 min with fade-out) and, where the artboards disagree or show sample data, as the owner decided on 2026-11-30: normalise volume off; the equalizer off on Flat for every route.
- Owner decision 2026-11-30: "One fixed colour" is a choice of the four `B-S61` swatches (`FixedAccent`, default Brass); light-theme accents at HCT tone 40 (periwinkle `#505A9A`, coral `#944934`, mint `#386848`; Brass keeps `#7A5A00`), all passing the §9 contrast rules.
- Settings are read synchronously from a store loaded once before the first frame; a change is stored before listeners hear it, and they hear it once; unreadable or out-of-range stored values read as the default; a refused write throws `SettingsWriteException` and leaves the old value. Not stored (deferred, ADR-008): mono, bass boost, wider stereo, streaming and download quality.
- `lib/core/README.md` and `lib/features/README.md` brought up to date (owner decision). 71 new tests (667 in total). ARCHITECTURE.md v1.8 (snapshot `ARCH-010`). No package added.

### 2026-11-30 — WI-020: Domain models and local database
- Domain models (pure Dart, value equality) in `lib/features/{library,playlists,history,player}/domain/`: `MediaId` (`ms:<MediaStore id>`, stable across rescans), Track, Album, Artist, Genre, Folder, TagOverride, LyricsCacheEntry, RecentSearch, Playlist, PlaylistEntry, SmartPlaylistRule (sealed conditions), Like, PlayEvent, EqPreset (7 bands ±12 dB, five built-ins). `EqPreset` lives in `features/player/` (owner exception to the file list).
- drift schema v1 in `lib/core/database/`: 14 tables, 12 indices, foreign keys on (cascade only for playlist entries and rules; no foreign key from user data to `tracks`, so a rescan never drops likes, history or edits), dates as ISO-8601 text written in UTC with whole milliseconds. `build.yaml` (owner approvals): `store_date_time_values_as_text`, `sqlite_modules: [fts5]`.
- FTS5 search table over title, artist, album (tag overrides applied) and cached lyrics, case- and accent-insensitive, kept in sync by triggers on tracks, overrides and lyrics; user input is quoted word by word, so search syntax cannot be injected. Checked on the Android emulator: the bundled SQLite 3.53.4 has FTS5 and every search check passed.
- Repository interfaces in `domain/`, drift implementations in `data/` returning domain models only: tracks with tag overrides applied on read, albums, artists, genres, folders, lyrics cache, recent searches, search, playlists with ordered entries (insert / move / remove keep positions 0…n-1), smart rules, likes, play history, EQ presets.
- Migration harness on drift's schema tools (`test/core/database/migration_test.dart`, exported schema v1). Found and fixed on the way: drift's schema validation skips anything named `<fts table>_…`, so the search view and triggers are named `search_source` / `search_sync_*` and a test proves validation catches a missing one.
- 146 new tests (596 in total). ARCHITECTURE.md v1.7 (snapshot `ARCH-009`). No package added.

### 2026-11-30 — WI-019: Spike: reading the music library on Android and iOS
- Throwaway spike app `spikes/library_access/` (own pubspec; the main app does not import it): a Kotlin method channel asks for `READ_MEDIA_AUDIO` (`READ_EXTERNAL_STORAGE` up to API 32), lists the first 50 tracks from `MediaStore.Audio` and reads one embedded cover with `MediaMetadataRetriever`; tapping a row plays its `content://` URI through just_audio 0.10.6 (spike only). `tool/make_test_audio.sh` makes 60 fictional sine-wave MP3s for the emulator. 16 tests with fakes.
- Result on an Android 17 (API 37) emulator: 50 of 60 tracks listed with title, artist, album and duration (query 68–143 ms cold, 3–9 ms warm), artwork 40–51 ms cold, playback load 804 ms cold / 117–150 ms warm, whole files played. **ADR-005 holds on Android**; a "Spike result" section was added to ADR-005. Report: `docs/features/FEAT-002-flutter-app/spike-WI-019-library-access.md`.
- iOS: the WI was `Blocked` for lack of an iPhone, then resumed after the owner decided Android only (ADR-009). The Swift channel written in session 2 was never run against a library and is not pursued; the iOS criterion is N/A (ADR-009).
- ARCHITECTURE.md v1.6 (snapshot `ARCH-008`): platforms Android only, `spikes/` recorded. No app code or app package changed.

### 2026-11-30 — WI-018: Component kit 2: music components and component gallery
- `lib/design/components/music/`: artwork (sleeve corners by size, artist circle, placeholder, thumbnails decoded at display size and shared through the image cache), list row and track row (60 / 52 px by mode, current track in the accent, numbers that turn into animated equalizer bars, more / duration / drag trailing), equalizer bars, tile, card, shelf, seek bar (start / change / end callbacks, thickens under the finger, time above the thumb while dragging, slider semantics, arrow keys), frosted surface, sheet scaffold (28 px corners, handle, pinned frosted header), empty / error block (S-72), the dock disc (conic progress ring; turns every 9 s while playing, stops when paused, never with reduce motion), glow (radial wash, at most 60 %) and fade. Ported from `kit.js`; strings in `app_en.arb` (twelve new).
- Debug-only component gallery at `/debug/gallery` (`?section=…&theme=…`): every WI-017 control and every music component, dark and light, with the Low Tide sample accent and the design's sample sleeves painted in code. Checked on the iOS simulator and the Android emulator; screenshots in `screenshots/WI-018/`.
- Owner decisions 2026-11-30: every hit area is at least 48 × 48. The WI-017 controls keep their drawn sizes and grow only their targets; the top bar, segmented control, mode switch and search field shrink their padding so drawn positions stay as on the artboards. The liked heart and the focused text-field outline join the accent list in `design-direction.md` §2.2. `OffbeatApp` registers the Lucide licence.
- "Reduce transparency" is not exposed by Flutter 3.47; frosted surfaces turn solid on `MediaQuery.highContrast` instead (logged as Proposed). 148 new tests (450 in total). ARCHITECTURE.md v1.5 (snapshot `ARCH-007`). No package added.

### 2026-11-30 — WI-017: Component kit 1: controls (buttons, chips, rows, switches, fields)
- `lib/design/icons/`: Lucide icons through `flutter_lucide` 1.84.0 (the Lucide release the artboards use; all 63 design icons present), `OffbeatIcons` names them, `OffbeatIcon` draws them; the five shapes §5 shows filled (heart, play, pause, skip back, skip forward) are painted from the Lucide path data (owner decision 2026-11-30) and checked pixel by pixel against the font glyph. The ISC licence text is ready to register (`registerIconLicences()`, wiring logged as Proposed).
- `lib/design/components/controls/`: pill button (primary = the accent on dark, Ink with a Bone label on light), icon button, text link, chip and chip row (selected = accent fill, both themes), section header, caption, group, segmented control, the compact mode switch, switch, switch row, navigation row, search field and top bar, ported from `kit.js` at its sizes. All share `OffbeatPressable`: ≥ 44 × 44 targets, tap and Enter/Space, semantics, and visible pressed / focused / disabled / selected states. Five default strings in `app_en.arb`. Lays out without overflow at 360 × 640 and 430 × 932, text scale 1 and 2, in both themes. 92 new tests; comparison screenshots in `screenshots/WI-017/`. ARCHITECTURE.md v1.4 (snapshot `ARCH-006`); ADR-007 gained a note under Consequences.

### 2026-11-30 — WI-016: Accent engine: colour from artwork, brass fallback, data tone
- `lib/design/accent/`: `AccentEngine` turns artwork bytes into an `AccentPalette` (accent dark at HCT tone 80, accent light at 40, glow at 14, data tone, on-accent ink) with `material_color_utilities` (quantise → score → seed → HCT tones). Artwork is decoded scaled to ≤ 112 px on the engine's threads, the extraction runs in a background isolate, and results are cached per album. Grey, missing or broken artwork gives Brass (`#F2C14E` / `#7A5A00`). The data tone is a port of `design/gen/datatone.js` and matches all twelve §2.5 values exactly. `AnimatedAccent` cross-fades a theme to a new palette in 600 ms (120 ms with reduce motion); not wired into the app yet (WI-025, WI-036). A 3000 × 3000 artwork is processed in about 75 ms with the UI isolate never blocked for more than 5 ms. Added `material_color_utilities` 0.13.0 (the SDK's pin). 81 new tests. ARCHITECTURE.md v1.3 (snapshot `ARCH-005`).

### 2026-11-30 — Decisions: four open items from WI-014 / WI-015 (no WI)
- Desktop plugin registrants: committed once (`6167f7f`, "Chore: commit regenerated desktop plugin registrants"); from now on they are committed whenever `pub get` changes them. ARCHITECTURE.md v1.2 (snapshot `ARCH-004`).
- Dock translucency stays 78 % as in `design-direction.md`; the design generator is not changed.
- Light theme primary button: Ink fill with a Bone label; `accentFill` only for selected chips. WI-017 gains AC5.
- Script fallback: the platform fallback stays; WI-051 gains a Devanagari and Tamil title check on both platforms (AC4).

### 2026-11-30 — WI-015: Design tokens, typography and themes
- `lib/design/` holds the Lamplight tokens: `OffbeatColors` (`ThemeExtension`, dark and light, every §2.1 value), the eight type styles of §3 in Bricolage Grotesque with the width axis, spacing, radius, elevation and motion. `OffbeatTheme.dark` / `.light` build `ThemeData` with a matching `ColorScheme`. `themeModeControllerProvider` (system / dark / light, default dark) drives `OffbeatApp`. The variable font and its OFL licence are bundled from the official Google Fonts repository and the licence is registered with `LicenseRegistry`. 125 new tests, including all 14 colour rows of §2.1 and all 73 contrast pairs of §9. ARCHITECTURE.md v1.1 (snapshot `ARCH-003`). No package added.

### 2026-11-30 — WI-014: Project skeleton, dependencies and architecture v1
- The counter demo is gone. `main.dart` starts a Riverpod `ProviderScope` and `OffbeatApp` (`MaterialApp.router`) with a generated `routerProvider`: placeholder routes `/start`, `/s/home`, `/x/home` and a localised error page. Feature-first folders from ADR-001 with README placeholders; localisation through `l10n.yaml` and `lib/l10n/app_en.arb`; seven stricter lint rules. Pinned flutter_riverpod 3.5.0, riverpod_annotation 4.0.8, riverpod_generator 4.0.10, go_router 18.1.4, drift 2.35.4, drift_dev 2.35.3, build_runner 2.17.1, shared_preferences 2.5.6, path_provider 2.1.6, intl 0.20.3. Counter test replaced by a 4-test router smoke test. ARCHITECTURE.md v1 (snapshot `ARCH-002`). Android and iOS settings unchanged; they already meet ADR-001.

### 2026-11-30 — Decisions: ADR-001 to ADR-008 accepted (no WI)
- The owner accepted all eight FEAT-002 decisions as written. WI-014 can start.

### 2026-11-30 — WI-013: Initialise git and record the baseline
- The project is under git (branch `main`; baseline commit `3c45d1a` "Project Setup", made by the owner). `.gitignore` now ignores the design generator's `node_modules/` and `project/` output. ARCHITECTURE.md v0.1 records the toolchain (Flutter 3.47.2, Dart 3.13.2) and the baseline check results: format clean, analyze no issues, 1 test passed. Snapshot `ARCH-001`. No app code changed.

### 2026-11-30 — Planning: FEAT-002 (no WI)
- Planned the Flutter build of both modes: `requirement.md`, 41 work items with prompts (WI-013 to WI-053), `RUNBOOK.md`, and ADR-001 to ADR-008 (status `Proposed`, waiting for the owner). No code changed.

### 2026-11-30 — WI-012: Use the owner's names for the two modes on the canvas and in the documents
- The canvas row titles now read "Simple mode: …" and "Studio mode: …" (canvas version `1795989725-9250`; only the text of thirteen notes changed). `design-artifact.md`, the inventory legend and `mode-question.md` state how the modes map to Variant A and B. No app code changed.

### 2026-11-30 — WI-011: Add the mode switch to Settings in both modes
- Settings in both modes has a Mode switch (Simple | Studio) in the top bar; choosing the other mode opens Settings in that mode. No existing Settings row changed. Canvas version `1795984016-d989`. Inventory and `mode-question.md` updated. No app code changed.

### 2026-11-30 — WI-010: Design the mode question (S-06) and wire it into first run
- New screen S-06 "Choose your mode" on the canvas (version `1795983566-ed19`, 74 artboards): asks "Simple or Studio?" once after Welcome and continues in the chosen mode. Welcome and Music access link to it in both blocks. Added `mode-question.md`; updated the screen inventory and the canvas description. BUG-001 logged as Proposed. No app code changed.

### 2026-11-30 — WI-009: Reconcile documents with Variant B details
- `screen-inventory.md` now describes the 7-band equalizer as built; `design-direction.md` gains §2.5, the data-tone rule for chart colours. Earlier wording kept in each document's revision table. No app code changed.

### 2026-11-30 — WI-007: Comparison and variant decision
- Owner's decision recorded in `decision.md` §6: both designs ship as two modes of one app (Simple = Variant A, Studio = Variant B) and the app asks which one the person wants. FEAT-002's description updated to cover both modes. No app code changed.

### 2026-11-30 — WI-006: Design Variant B "Studio" — all screens + prototype
- Designed Variant B "Studio": 46 artboards on the canvas (five tabs, full mini-player, Now Playing with tools, equalizer, stats, folders, tags, downloads and more), linked as a clickable prototype; added `variant-b-studio.md` and previews. No code changed.

### 2026-11-30 — WI-005: Design Variant A "Acoustic" — all screens + prototype
- Designed Variant A "Acoustic": 26 artboards on the canvas (three-tab dock fused with the player, calm Now Playing, queue and lyrics sheet), linked as a clickable prototype; added `variant-a-acoustic.md` and previews. No code changed.

### 2026-11-30 — WI-008: Reconcile the icon family in design-direction.md
- Updated `design-direction.md`: icon family is now Lucide (was Material Symbols Rounded) to match the canvas; change recorded in the document's new revision history. No code changed.

### 2026-11-30 — WI-004: Build the design canvas foundation (tokens, frame, components)
- Created the Design canvas with the Foundations board, the shared Lamplight kit and 24 generated sleeve images; added `design-artifact.md` and the `design/` sources. No code changed.

### 2026-11-30 — WI-003: Screen inventory and navigation map
- Added `screen-inventory.md`: 45 screens, sheets and states with variant scope (A covers 27, B covers 45), navigation maps, feature matrix and a trace to the research implications. No code changed.

### 2026-11-30 — WI-002: Define the design direction (colour, type, shape, motion, UX principles)
- Added `design-direction.md`: the "Lamplight" design language (colour from the music with brass fallback, dark and light tokens, type scale, shape, motion, 13 UX principles); 73 of 73 contrast pairs pass WCAG AA. No code changed.

### 2026-11-30 — WI-001: Research the music-player design landscape and user needs
- Added `research.md`: 2025–26 music-player design landscape, listener needs, patterns, pitfalls, colour evidence and 17 implications, from 39 linked sources. No code changed.

### 2026-11-29 — Project setup (no WI)
- Added `CLAUDE.md`, `.claude/settings.json` (per-message rules hook) and the `docs/` process scaffold.
- Recorded baseline architecture `ARCH-000`.
