# Offbeat

Offbeat is an offline music player for Android. It plays the music files stored on the phone: nothing is streamed, uploaded or tracked, and the app makes no internet calls. Its only network use is on the local Wi-Fi, while casting to a Chromecast or Cast speaker (see Privacy and permissions).

It has two modes, chosen on first run and switchable in Settings:

- **Simple**: Home, Search and Library, with one floating dock for the tabs and the song playing.
- **Studio**: the same library with more tools: daily mixes made on the phone, an equalizer, crossfade, lyrics and a lyric share card, tag editing, saved queues, listening stats and home-screen widgets.

| | |
|---|---|
| App name | Offbeat |
| Application id | `com.invospec.offbeatmusic` |
| Dart package | `offbeat_music` (import name only; not the Android id) |
| Platforms | Android only for v1 (API 24+; [ADR-009](docs/decisions/)). The `ios/`, web and desktop folders are not built or tested |
| Version | `pubspec.yaml` `version:` (`1.0.0+1`: version name + version code) |

## Privacy and permissions

| Permission | Why |
|---|---|
| `READ_MEDIA_AUDIO` (Android 13+), `READ_EXTERNAL_STORAGE` (up to Android 12) | Read the music files on the phone, to list and play them. Read only. |
| `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Keep playing with the screen off and show the media notification. |
| `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `ACCESS_LOCAL_NETWORK` (Android 17+, asked when you first cast) | Casting (WI-062, [ADR-013](docs/decisions/ADR-013-cast-to-google-cast-devices.md)). Android needs `INTERNET` for any network socket, local ones too. |

Casting stays on your Wi-Fi: while a cast session is active, a small server on the phone sends the songs in the queue and their pictures to the Cast device. It answers only on the phone's Wi-Fi address, serves only the queued files, and each session gets a new random key in its links; it stops when casting stops. Finding Cast devices is done by Google Play services. Nothing goes to the internet from the app.

## Build

Needs the Flutter SDK (stable, 3.47 or newer; Dart ^3.13.2) and the Android SDK with Java 17.

```sh
flutter pub get
dart run build_runner build   # only after changing Riverpod / drift sources (generated files are committed)

flutter run                   # debug, on an emulator or phone
flutter run --profile         # for performance checks
flutter build appbundle --release   # Play Store bundle: build/app/outputs/bundle/release/app-release.aab
flutter build apk --release         # an APK to install by hand
```

Checks every change must pass:

```sh
dart format --set-exit-if-changed .
flutter analyze
flutter test          # run with no emulator attached
```

Integration tests and the large-library performance runs are described in [docs/features/FEAT-002-flutter-app/performance.md](docs/features/FEAT-002-flutter-app/performance.md).

### Release signing

The release build is signed with the upload key named in `android/key.properties` if that file exists, and with the debug key otherwise, so `flutter build appbundle --release` always works. Bundles signed with the debug key cannot be uploaded to Play.

To sign for Play, create an upload keystore once (keep it and its passwords out of git; `*.jks`, `*.keystore` and `key.properties` are ignored):

```sh
keytool -genkey -v -keystore ~/offbeat-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

and write `android/key.properties`:

```properties
storeFile=/absolute/path/to/offbeat-upload.jks
storePassword=…
keyAlias=upload
keyPassword=…
```

Then `flutter build appbundle --release`. Publishing to the store is not part of this repository.

### Icon and splash

- Launcher icon: the S-01 Launch mark (a brass record behind a sleeve) on the dark background. The adaptive icon (API 26+, with a themed monochrome layer for Android 13+) is vector XML in `android/app/src/main/res/`; the PNGs for older Android and the 512 px Play Store icon are drawn by `python3 -I assets/branding/generate_icons.py` (see [assets/branding/README.md](assets/branding/README.md)).
- Splash: the system splash shows the same mark, at the size S-01 Launch draws it, on `#131110` (`splash_mark.xml`, `values-v31/styles.xml`; `launch_background.xml` before Android 12); S-01 then adds the name and the glow. A short blank frame between the two is logged as BUG-016.

## Code

- `lib/app/`: start-up, router, the two mode shells, first run.
- `lib/features/`: one folder per feature (home, library, player, playlists, search, settings, history, widgets), each with `data/` and `presentation/`; see [lib/features/README.md](lib/features/README.md).
- `lib/core/`: the database (drift) and shared services. `lib/design/`: tokens, theme, accent engine, the component kit.
- `android/app/src/main/kotlin/com/invospec/offbeatmusic/`: `MainActivity` and the app's own Android plugins (music library, source check, waveform, output, screen) and the home-screen widgets.

The current architecture, packages and conventions are in [docs/architecture/ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md).

## How the project is run

Every change is planned and recorded under `docs/` before or alongside the code, as [CLAUDE.md](CLAUDE.md) sets out:

- A request becomes a feature (`docs/features/FEAT-NNN-*`) with a requirement, work items (`WI-NNN`) with acceptance criteria, and one prompt per work item.
- One work item is in progress at a time; it is closed only when `dart format`, `flutter analyze` and `flutter test` are clean and every acceptance criterion has evidence. One commit per work item: `WI-NNN: <title>`.
- Bugs are logged as `BUG-NNN` items. Decisions are ADRs in `docs/decisions/`; the architecture's earlier versions are kept in `docs/architecture/history/`.
- [docs/work-items/BACKLOG.md](docs/work-items/BACKLOG.md) is the single source of truth for status; [docs/changelog/CHANGELOG.md](docs/changelog/CHANGELOG.md) lists every closed item.

More in [docs/README.md](docs/README.md).

## Licences

Offbeat's own licence is for its owner to set; no licence file is included yet. The app shows the licences of everything it bundles on its licence page (Settings → "Open-source licences" in Simple, "About Offbeat" in Studio): Flutter and the Dart packages, the Bricolage Grotesque font (SIL OFL 1.1) and the Lucide icons (ISC).
