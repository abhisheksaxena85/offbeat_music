import 'pin.dart';

/// Stores the Library's pins (S-13 "Pinned", I-10; ADR-004).
///
/// Pins are user data: a pin whose album, artist or playlist is not in the
/// library stays stored (the album may come back with the next scan) but is
/// left out of [pinned].
abstract interface class PinRepository {
  /// The pinned items that exist, oldest pin first. Emits at once and again
  /// whenever pins or their targets change.
  Stream<List<PinnedItem>> pinned();

  /// Whether [target] is pinned. Emits at once and on every change.
  Stream<bool> isPinned(PinTarget target);

  /// Pins [target] at the end of the row, as of [at]. Pinning a target that
  /// is already pinned keeps its place.
  Future<void> pin(PinTarget target, {required DateTime at});

  /// Removes the pin on [target]. Returns false when there was none.
  Future<bool> unpin(PinTarget target);
}
