# WI-062 — Cast engine: Google Cast session and local file server

> Platforms: Android only (ADR-009). Never touch `ios/`, `windows/`, `linux/` or `web/`.

| Field | Value |
|---|---|
| Feature | FEAT-004 |
| Status | Done |
| Depends on | WI-060 |
| Prompt | `../prompts/WI-062.prompt.md` |
| Related ADR | ADR-013, ADR-008 |
| Created | 2026-12-03 |
| Started | 2026-12-04 |
| Closed | 2026-12-04 |

## 1. Objective

The app can send the current queue to a Chromecast or Cast-enabled speaker on the same Wi-Fi and control it, with playback handed back to the phone when casting stops.

## 2. Scope

**In scope**
- `flutter_chrome_cast` (latest stable, Android) with the Default Media Receiver (app id `CC1AD845`), discovery, session start/stop, remote media client.
- A small HTTP server in Kotlin that streams the track's `content://` URI and its artwork with Range support, bound to the Wi-Fi address, URLs carrying a random per-session token, running only while a cast session is active.
- Hand-over: on connect the phone pauses and the remote loads the queue (Cast queue items) at the current position; transport, seek, next/previous, shuffle and repeat go to the remote; the notification and lock screen (audio_service) show the remote state; on disconnect the phone takes the queue back at the remote position, paused.
- Formats the Default Media Receiver plays (MP3, AAC, FLAC, Ogg/Opus, WAV); a track it cannot play (e.g. ALAC) is skipped with a message, never silently.
- Permissions: `INTERNET` (needed for local sockets; release builds have none today, WI-053), `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`; check what Android 16/17 require for local-network access and add it with a reason if needed. Record the permission change in the README's privacy notes.

**Out of scope**
- The device picker and UI (WI-063).
- Casting video, DLNA / AirPlay, casting from Simple mode (Variant A has no output screen).

## 3. Files allowed to change

| File | New / Modify / Delete |
|---|---|
| pubspec.yaml, pubspec.lock | Modify |
| android/app/src/main/** (manifest, Kotlin server, cast options provider) | New / Modify |
| lib/features/player/** (cast service, handler hand-over) | New / Modify |
| lib/l10n/app_en.arb | Modify |
| test/** | New / Modify |
| README.md (privacy / permissions section) | Modify |
| This WI file, `docs/work-items/BACKLOG.md`, `docs/changelog/CHANGELOG.md`; `docs/architecture/ARCHITECTURE.md` (+ snapshot) if the structure changes | Modify |
| `docs/features/FEAT-004-studio-extras/screenshots/WI-062/` | New |

Generated files from an allowed change (`*.g.dart`, `lib/l10n/app_localizations*.dart`, `pubspec.lock`) and the `README.md` of a folder you change count as allowed. Anything else: stop and ask the owner.

## 4. Acceptance criteria

- [x] AC1 — Tests with fake cast and server: hand-over both ways keeps queue, index and position; controls route to the remote while connected; unsupported formats are skipped with a message.
- [x] AC2 — Server tests: Range requests, wrong token rejected, server stops when the session ends.
- [x] AC3 — Real check (owner, phone + Cast device on the same Wi-Fi) listed in the open device checks; on the emulator, discovery and server start are checked as far as the emulator allows (recorded).

## 5. Definition of done

- [x] All acceptance criteria met with evidence
- [x] `dart format` clean, `flutter analyze` no issues, `flutter test` green (emulator closed)
- [x] Tests added/updated for new logic
- [x] CHANGELOG updated; ARCHITECTURE updated (with history snapshot) if structure changed
- [x] BACKLOG status = Done

---

## 6. Before (filled when starting)

Checked 2026-12-04: no other WI In Progress (WI-061 Paused by the owner); WI-060 Done (2026-12-03); ADR-013 and ADR-008 Accepted.

- **Cast:** none. No cast package, no cast code; ADR-008 hides cast targets on S-37 (the Output sheet lists the phone's own outputs, WI-044). `pubspec.yaml` has no network package.
- **`android/app/src/main/AndroidManifest.xml`:** media read, wake lock and foreground-service permissions only; no `INTERNET`, `ACCESS_NETWORK_STATE` or `ACCESS_WIFI_STATE` (release builds have no network access, WI-053). Kotlin plugins registered in `MainActivity.kt`: library, source check, waveform, output, screen, effects. No HTTP server.
- **`android/app/build.gradle.kts`:** dependencies only `testImplementation("junit:junit:4.13.2")` (WI-057).
- **`lib/features/player/**`:** playback through `OffbeatAudioHandler` (audio_service) and `JustAudioEngine` on the phone only; no remote mode.
- **`lib/l10n/app_en.arb` (carry-over from WI-060):** `settingsStorageCache` = "Artwork and waveforms", `settingsStorageClearBody` = "Artwork comes back as your music is scanned again; waveforms when a song is opened." Clear cache also clears the visualizer spectra since WI-059.
- **`design-direction.md` §2.2 (carry-over from WI-060):** the accent list does not include the visualizer bars (WI-060 recorded them as an exception).
- **README.md:** privacy notes say the app makes no network calls.
- **Tests (at WI-060's close, 2026-12-03, emulator closed):** 3181 passed, 2 failed = only the known load-sensitive BUG-006 and BUG-007, each passing alone. `flutter analyze` no issues; `dart format` clean.

Owner approvals 2026-12-04 (files outside §3): `android/app/build.gradle.kts`, to add `implementation("com.google.android.gms:play-services-cast-framework:21.5.0")` so the app's own Cast options provider compiles (the plugin keeps the library `implementation`-scoped); `android/app/src/test/**`, for the file server's JVM tests (session 2). Owner approval 2026-12-03 (session prompt): `docs/features/FEAT-001-music-player-ui-design/design-direction.md` §2.2, the visualizer-bars entry and its revision row only; WI-060's log line.

## 7. Execution log

| Date | Note |
|---|---|
| 2026-12-03 | Planned in FEAT-004 (3 sessions). |
| 2026-12-04 | Session 1/3 done: carry-overs from WI-060 and package, session and discovery. Carry-overs (owner decisions 2026-12-03): (1) `design-direction.md` §2.2 lists "the visualizer bars (S-39)" with a revision row; noted in WI-060's log. (2) `settingsStorageCache` = "Artwork, waveforms and visualizer", `settingsStorageClearBody` = "Artwork comes back as your music is scanned again, waveforms when a song is opened, and the visualizer when you open it." (descriptions updated); `studio_settings_test.dart` checks both; `lib/features/settings/README.md` updated (README of the folder whose strings changed). Package: `flutter_chrome_cast` ^2.0.0 (latest stable, 2026-10-07; 150/160 pub points, ~20k downloads/30 days, BSD-3, 8 releases in 2026). It brings `get`, `marquee` and `permission_handler` 13 (+ platform packages) as transitive dependencies; `permission_handler_android` declares no permissions, and the plugin requests none on Android. `pub get` regenerated `windows/flutter/generated_plugin_registrant.cc` and `generated_plugins.cmake` (permission_handler_windows): generated files, kept, not edited by hand. Android: `player/CastOptionsProvider.kt` named in the manifest (Default Media Receiver; no Cast notification or Cast media session, so audio_service's notification stays the only one; no session resumed after a restart; receiver app stopped with the session). It replaces the plugin's provider, whose `lateinit` options would fail if Cast started before Dart. `build.gradle.kts` + `play-services-cast-framework:21.5.0` (owner approval 2026-12-04); `./gradlew :app:compileDebugKotlin` OK. The Cast framework already merges `ACCESS_NETWORK_STATE` and `FOREGROUND_SERVICE` into the manifest (for session 3's permission work). Dart: `domain/cast.dart` (`CastDevice`, `CastConnection`, `CastSessionState`, port `CastService`), `data/chrome_cast_service.dart` (`ChromeCastService`: set up once, false without Play services and never retried; discovery with an active scan only while `devices()` is listened, shared by listeners; `connect` shows `connecting` at once and ignores an older "no session" replayed meanwhile; `disconnect` stops the receiver; plugin interfaces injectable), `data/cast_providers.dart` (`castServiceProvider`, `castSessionProvider`, `castDevicesProvider` auto-dispose). Decisions (recommended options taken, owner rule): casting stops when the app is closed (`stopCastingOnAppTerminated`), as the file server lives in the app; no session resume after restart. Tests: `test/features/player/data/chrome_cast_service_test.dart` (18, plugin faked: setup once, unavailable phone, missing plugin, nothing before asked, discovery while listened / shared / stops, sorting and blank names, SDK session states, connect in flight + stale replay, already connected, unknown device, refused/failed request, receiver failing, disconnect, refused stop, disconnect when off), `cast_providers_test.dart` (4), shared `test/features/player/support/fake_cast_service.dart`. Verification: `dart format` 763 files 0 changed; `flutter analyze` no issues; `flutter test` (emulator closed) 3204 passed, 1 failed: `waveform_test.dart` "made once from the file … read from the cache", not one of the known load-sensitive tests and not touched by this WI. It passed alone 3 runs in a row; logged as BUG-019 (Deferred, a fixed 100 ms wait for a real file write, like BUG-012), not blocking. Unfinished by design: the Kotlin file server and its JVM tests (session 2); the hand-over, remote controls, notification state, unsupported formats, permissions, README privacy notes, AC1–AC3, emulator check, ARCHITECTURE (+ snapshot, package recorded), CHANGELOG, After, commit (session 3). Next: session 2 — Local file server. |
| 2026-12-04 | Session 2/3 done: the local file server. Kotlin `player/CastFileServer.kt` (plain JVM): HTTP/1.1 bound to one address on a free port; a new 128-bit token each start (kept while it runs on the same address), checked in constant time (403); only registered keys (`[A-Za-z0-9_-]{1,64}`) are served (404 otherwise); GET and HEAD (405 otherwise); 400 when the request is malformed; one byte range (`a-b`, `a-`, `-n`; 206 + `Content-Range`; 416 + `bytes */len` past the end; several ranges or a bad header → the whole file); `Connection: close`, `Accept-Ranges: bytes`, `Access-Control-Allow-Origin: *` (the receiver is a web page); 4 worker threads; `stop()` closes the socket and every open connection and forgets keys and token. `player/CastFormats.kt`: what the Default Media Receiver plays, by MediaStore type; MP4-family files by their codec (AAC, MP3, FLAC, Opus yes; ALAC, AMR no); pictures by first bytes (JPEG, PNG, WebP). `player/CastServerPlugin.kt` (channel `offbeat/cast_server`: start → {host, port} on the Wi-Fi / Ethernet IPv4 address (`noWifi`), serve(entries) → {key, url, contentType, castable}, stop), registered in `MainActivity.kt`. Dart: `domain/cast_media_server.dart` (port `CastMediaServer`, `CastMediaEntry`, `CastServedMedia`, `CastServerUnavailable`), `data/channel_cast_media_server.dart`. Tests: JVM `CastFileServerTest.kt` (19: full GET, HEAD, ranges incl. suffix / open / past the end / empty file, wrong token, unknown key, bad key, method, malformed request, stop refuses and cuts a 64 MB download, restart gives a new token, same-address start keeps it) and `CastFormatsTest.kt` (4); `./gradlew :app:testDebugUnitTest` 58/58 pass. Dart `channel_cast_media_server_test.dart` (3), fake `support/fake_cast_media_server.dart`. Found while testing: an empty file's range answered 200 instead of 416 (fixed in `parseRange` before closing the session). Next: session 3 — Hand-over and remote control. |
| 2026-12-04 | Session 3/3 done: hand-over and remote control. `domain/remote_player.dart` (port `RemotePlayer`, `RemoteItem`, `RemoteStatus`), `data/chrome_cast_remote_player.dart` (over the plugin's remote media client: queue load with repeat single / off, append before item 0 (the plugin's default -1 is not Cast's "no item"), seek keeping play state, rate). `data/cast_engine.dart`: `CastEngine implements PlaybackEngine`, so `OffbeatAudioHandler` and everything above it (notification, lock screen, widgets, Now Playing) are unchanged: queue, play order, shuffle and repeat stay in Dart; the receiver gets the current song and, 15 s before its end, the next castable one (edits that change that next song load again at the position); songs the receiver cannot play are passed over and reported once each (`PlaybackFailureCause.notCastable` → `PlaybackNotice.notCastable` → "Skipped … the Cast device can't play its format" / "… none of these songs"); nothing castable → an error state and playback stops. `OffbeatAudioHandler.castTo` / `endCast` hand queue, index, position, play order, repeat, shuffle and speed over and back (the phone pauses first; it takes back paused). `data/cast_handover.dart` follows the session: connected → server start → `castTo`; any other state → `endCast` → server stop; no Wi-Fi or permission refused → disconnect + `problems` (UI in WI-063). Permissions: Android 17 (target 37) needs `ACCESS_LOCAL_NETWORK` (Nearby devices) for local traffic, incoming included; asked by `CastServerPlugin.start` just before the server opens (`localNetworkDenied`); `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE` added to the manifest; README.md gains "Privacy and permissions". Decisions (recommended options taken, owner instruction 2026-12-04): a small receiver window instead of the whole queue (Cast's 64 KB message limit; costs a short gap on queue edits); repeat one = the receiver's repeat; no volume or ducking on the receiver (its own volume; WI-063's picker may add it); phone audio focus, unplugged headphones and the pause between songs ignored while casting; switching device hands back to the phone paused, then casts to the new one paused; positions in whole seconds (the plugin's limit); the permission asked at server start (WI-063 may ask before connect). Bugs found and fixed in this WI's own code before closing: pause/stop lost the elapsed time (position now read first); a status for a stale URL was applied (ignored now); songs reported twice (once per entry; a final publish no longer hides the error state). Tests: `cast_engine_test.dart` (28), `offbeat_audio_handler_cast_test.dart` (12), `cast_handover_test.dart` (7), `chrome_cast_remote_player_test.dart` (5), `cast_providers_test.dart` (5), `playback_notices_test.dart` + `playback_notice_slot_test.dart` (cast messages); fake `support/fake_remote_player.dart`. Emulator check (Pixel_8 API 37 with Play services, `test/features/player/device/cast_harness.dart`, app data backed up first and restored, md5 identical): Cast started, a 10 s search found 0 devices (no Cast device on the emulator's network); the server started on 10.0.2.17; MP3 (id 40): GET 200 65546 bytes, `Range: bytes=100-199` 206, `bytes=-1000` 206, wrong token 403, after stop connection refused; AAC .m4a (id 160): castable `audio/mp4`, same results; a generated ALAC file: castable false, no URL (removed afterwards); permission revoked: the system Nearby devices dialog appeared (`screenshots/WI-062/local-network-permission-dialog.png`), "Don't allow" → `localNetworkDenied`. Real phone + Cast device check listed in BACKLOG "Open device checks". |
| 2026-12-04 | Closed. Verification: `dart format --set-exit-if-changed .` 777 files, 0 changed; `flutter analyze` no issues; `flutter test` (emulator closed) 3262 passed, 1 failed: `spectrum_test.dart` "SpectrumScheduler made again after Clear cache" (WI-059's test; no code under test changed here). It passed alone 3 runs in a row (24/24); logged as BUG-020 (Deferred, Clear cache racing the cache write), not blocking. `./gradlew :app:testDebugUnitTest` 58/58. ARCHITECTURE v1.63 (snapshot `history/ARCH-065-2026-12-04.md`), CHANGELOG, BACKLOG (Done, open device checks), `lib/features/player/README.md` updated. |

## 8. After (filled when closing)

**Created** — Kotlin: `android/app/src/main/kotlin/com/invospec/offbeatmusic/player/CastOptionsProvider.kt`, `CastFileServer.kt`, `CastFormats.kt`, `CastServerPlugin.kt`; JVM tests `android/app/src/test/kotlin/com/invospec/offbeatmusic/player/CastFileServerTest.kt`, `CastFormatsTest.kt`. Dart: `lib/features/player/domain/cast.dart`, `cast_media_server.dart`, `remote_player.dart`; `lib/features/player/data/chrome_cast_service.dart`, `channel_cast_media_server.dart`, `chrome_cast_remote_player.dart`, `cast_engine.dart`, `cast_handover.dart`, `cast_providers.dart` (+ `.g.dart`). Tests: `test/features/player/data/chrome_cast_service_test.dart`, `cast_providers_test.dart`, `channel_cast_media_server_test.dart`, `chrome_cast_remote_player_test.dart`, `cast_engine_test.dart`, `cast_handover_test.dart`, `offbeat_audio_handler_cast_test.dart`; fakes `test/features/player/support/fake_cast_service.dart`, `fake_cast_media_server.dart`, `fake_remote_player.dart`; device harness `test/features/player/device/cast_harness.dart`. Docs: `docs/features/FEAT-004-studio-extras/screenshots/WI-062/local-network-permission-dialog.png`, `docs/architecture/history/ARCH-065-2026-12-04.md`, BUG-019, BUG-020.

**Modified** — `pubspec.yaml` / `pubspec.lock` (`flutter_chrome_cast` ^2.0.0), `windows/flutter/generated_plugin_registrant.cc` and `generated_plugins.cmake` (regenerated by `pub get`), `android/app/build.gradle.kts` (Cast framework 21.5.0), `AndroidManifest.xml` (options provider, 4 permissions), `MainActivity.kt` (`CastServerPlugin`), `offbeat_audio_handler.dart` (`castTo`, `endCast`, `isCasting`, engine swap), `playback_failure.dart` (`notCastable`), `playback_notices.dart`, `playback_notice_slot.dart`, `app_en.arb` + generated localisations (cast messages; carry-over storage strings), `studio_settings_test.dart`, `playback_notices_test.dart`, `playback_notice_slot_test.dart`, READMEs (`README.md` privacy, `lib/features/player/README.md`, `lib/features/settings/README.md`), `design-direction.md` (carry-over), WI-060 log note, ARCHITECTURE v1.63, CHANGELOG, BACKLOG.

**Deleted** — none.

**Evidence per criterion**
- AC1 — `offbeat_audio_handler_cast_test.dart` (hand-over both ways keeps queue, index, position, play order, repeat, shuffle, speed; controls, queue items and edits go to the receiver; the notification follows it; unplayable songs skipped with one failure each; nothing castable → error state), `cast_engine_test.dart` (28), `cast_handover_test.dart` (7), notice tests for the message.
- AC2 — `CastFileServerTest.kt` (19; ranges, wrong token 403, stop refuses and cuts downloads, new token per start) passing in `./gradlew :app:testDebugUnitTest` (58/58); `cast_handover_test.dart`: the server runs only while a session is connected and stops when it ends or the receiver ends it.
- AC3 — emulator check recorded in the session 3 log line (Cast starts and searches; server on the Wi-Fi address with ranges and token, stops; ALAC refused; permission dialog and refusal). Real phone + Cast device check listed under BACKLOG "Open device checks" → WI-062.

**Verification** — see the closing line of the log (BUG-020 logged, not blocking): `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test` (emulator closed).
