# assets/branding

Offbeat's mark and icon sources (WI-053). Not bundled into the app (not listed under `flutter: assets:` in `pubspec.yaml`).

| File | What it is |
|---|---|
| `offbeat-mark.svg` | The S-01 Launch mark (artboard `A-S01-Launch`): a 140 × 92 box, the brass record (`#F2C14E`, circle of 92 at x 48) behind the text-1 sleeve (`#F4EEE6`, 92 × 92, corners 12). The same geometry as `OffbeatMark` (`lib/app/first_run/launch_page.dart`) and `splash_mark.xml` |
| `offbeat-icon-512.png` | The Play Store listing icon: the mark at 68 % of the width on the dark bg (`#131110`), full square (Play applies its own mask) |
| `generate_icons.py` | Draws `offbeat-icon-512.png` and the launcher PNGs for Android before API 26 (`android/app/src/main/res/mipmap-*/ic_launcher.png`: a rounded square of bg with the mark). Pure Python, no packages. Run from the repository root: `python3 -I assets/branding/generate_icons.py` |

The adaptive icon (API 26+) is not generated: it is vector XML in `android/app/src/main/res/` (`mipmap-anydpi-v26/ic_launcher.xml`, `drawable/ic_launcher_foreground.xml`, `drawable/ic_launcher_monochrome.xml`). If the mark changes, change those, `splash_mark.xml`, `ic_stat_offbeat.xml`, `OffbeatMark` and this folder together.
