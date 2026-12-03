# test_driver

Host side of `flutter drive` runs (WI-052).

| File | What |
|---|---|
| `perf_driver.dart` | Driver for `integration_test/large_library_perf_test.dart`: writes each traced action as `build/<key>.timeline_summary.json` and the rest of the report (scan, search, frame timings) as `build/large_library_perf.json`. |
