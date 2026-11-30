/// Which audio sources can be opened now (WI-024, owner decision
/// 2026-12-01, option A).
///
/// just_audio 0.10.6 never finishes loading a playlist with a missing file
/// after its first item, and reports no error, so `OffbeatAudioHandler`
/// leaves unopenable items out before the queue reaches the engine. The
/// app's implementation is `ChannelSourceAvailability` (Android); tests use
/// a fake.
abstract interface class SourceAvailability {
  /// One answer per source, in order: true when it can be opened for
  /// reading.
  Future<List<bool>> canOpen(List<Uri> sources);
}
