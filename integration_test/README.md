# integration_test

End-to-end tests and profiling (WI-052). They run on an Android emulator or phone, not in `flutter test`.

| File | What |
|---|---|
| `support/synthetic_library.dart` | A deterministic synthetic library of fictional tracks (10 000 by default) and `SyntheticMusicSource`, a `MusicSource` that delivers it to the real scanner. Also used by `test/features/library/data/source/synthetic_library_test.dart`. |
| `large_library_perf_test.dart` | Profile of the app on 10 000 tracks: scan, Library scroll (Songs and Albums, both modes), search. Run: `flutter drive --profile --no-dds --driver=test_driver/perf_driver.dart --target=integration_test/large_library_perf_test.dart -d <device>`; results in `build/large_library_perf.json` and `build/library_scroll_*.timeline_summary.json`. Numbers: `docs/features/FEAT-002-flutter-app/performance.md`. |

The tests start the real app on the same fakes as the widget tests (`test/app/startup/fake_startup.dart`): fake playback engine, mock settings store; no real music is read or committed.
