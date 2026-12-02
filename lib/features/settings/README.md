# features/settings

The settings store (`domain/`, `data/`; WI-021, ADR-004: one typed setting
each on `shared_preferences`, a keep-alive provider each, described in
`docs/architecture/ARCHITECTURE.md` §3) and the Settings screen (S-60;
WI-039). One page and one set of providers for both modes; Simple's and
Studio's Settings differ only as layouts (ADR-001).

| File | What |
|---|---|
| `domain/app_version.dart` | WI-039. `offbeatVersion` ("1.0.0"), the version Settings and the licence page show; a test keeps it equal to `pubspec.yaml`'s |
| `domain/settings_repository.dart`, `data/…` | WI-021; WI-039 adds `lastScanAt` (`settings.lastScanAt`, ISO 8601 UTC; `LastScanAtSetting`), written by `libraryScannerProvider` whenever a scan that could read the music finishes |
| `presentation/shared/settings_controller.dart` (+ `.g.dart`) | WI-039. `settingsNowProvider` (clock), `SettingsScanStep`, `SettingsScan` / `settingsScanProvider` ("Scan for new music": an incremental scan; another running scan is not an error; no access → `noAccess`), `settingsFoldersText` ("All folders", "2 folders"), `settingsSizeText` ("4.2 GB", decimal), `settingsSleepTimerText`, `settingsCacheBytesProvider` (no retry), `clearSettingsCaches` / `settingsClearCacheProvider`, `SettingsScan.scan(full:)`, `settingsScanText` ("Today, 6:40 pm", "Yesterday, …", "30 Nov, …", "Never", "Scanning…", "No access to music") |
| `presentation/shared/settings_parts.dart` | What both layouts draw: `SettingsValues`, `SettingsActions`, `SettingsLook`, `SettingsScaffold` (top bar with back and the Mode switch at the right, the heading, the rows, room for the dock), `SettingsCaption`, `SettingsThemeControl` (System / Dark / Light), `showOffbeatLicences` (Flutter's `LicensePage` in the app's colours, over the shell) |
| `presentation/shared/settings_page.dart` | The wiring, once for both modes: `SettingsPage(mode, base)` reads the settings, writes them at once (a refused write leaves the control as it was), switches mode through WI-027's `ModeSwitch` (stays on Settings; playback untouched), opens S-24 Folders where the mode has it, scans, opens the licences; Studio: Appearance, Playback, Equalizer, Sleep timer (S-36 sheet), Car mode below the same tab, Storage as a sheet |
| `presentation/shared/storage_sheet.dart` | WI-039 session 2. `StorageSheet` (Studio's Storage, ADR-008 in place of "Downloads and storage"): "Music on this phone" (`librarySizeBytesProvider`), "Artwork and waveforms" (`settingsCacheBytesProvider`), Clear cache (`clearSettingsCaches`: empties both caches, then a full scan makes the artwork again) |
| `presentation/studio/studio_settings_view.dart` | `StudioSettingsView` (`B-S60-Settings`): display-m heading; Appearance (theme), Playback, Equalizer (no value until WI-041), Sleep timer (Off / time left / Track end); Library: Music folders (S-24), Storage, Scan for new music; More: Car mode (S-40), About Offbeat (version; licences). Account hidden (ADR-008) |
| `presentation/simple/simple_settings_view.dart` | `SimpleSettingsView` (`A-S60-Settings`): display-l heading; Theme; Playback: three switches; Library: Music folders (information only until WI-045), Scan for new music; About: Version, Open-source licences |
| `presentation/shared/appearance_page.dart` | WI-039 session 3. `AppearancePage` (S-61, Studio; Simple's location goes to Settings, WI-027): reads the six Appearance settings and stores each change at once (`storeSetting`, from `settings_page.dart`) |
| `presentation/studio/studio_appearance_view.dart` | `StudioAppearanceView` (`B-S61-Appearance`), `AppearanceValues`, `AppearanceActions`, `AppearanceRadioRow` (60 px radio rows; marks in `text-1`, §2.2), `AppearanceSwatch` (ring drawn outside the dot), `AppearanceColourRow` (shown while "One fixed colour" is on: four 48 px swatch radios read out by name), `fixedAccentName` |

The look follows these settings live: `OffbeatApp` (`lib/app/app.dart`) builds its themes with `OffbeatTheme.darkWith(trueBlack:, sleeveScale:)` / `lightWith(sleeveScale:)` (`SleeveCorners.scale`: 0, 1, 2) and turns `MediaQuery.disableAnimations` on with "Reduce motion"; `accentPaletteProvider` (`features/player`) gives `FixedAccent.palette` while the source is "One fixed colour".
