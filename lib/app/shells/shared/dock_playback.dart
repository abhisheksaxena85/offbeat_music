import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart' show MediaItem;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/library/presentation/shared/display_names.dart';
import '../../../features/player/data/cast_providers.dart';
import '../../../features/player/data/playback_providers.dart';
import '../../../l10n/app_localizations.dart';

/// The track a dock's player part shows.
@immutable
final class DockTrack {
  const DockTrack({
    required this.title,
    required this.artist,
    this.artwork,
    this.castingTo,
  });

  final String title;
  final String artist;

  /// The sleeve; null shows the placeholder.
  final ImageProvider? artwork;

  /// The Cast device's name while casting (WI-063); Studio's mini-player
  /// names it after the artist.
  final String? castingTo;

  @override
  bool operator ==(Object other) =>
      other is DockTrack &&
      other.title == title &&
      other.artist == artist &&
      other.artwork == artwork &&
      other.castingTo == castingTo;

  @override
  int get hashCode => Object.hash(title, artist, artwork, castingTo);
}

/// How long a dock shows that the track has changed ("the dock shows the
/// new title for a moment", `variant-a-acoustic.md`; the design gives no
/// duration: WI-028 chose it, the owner kept it for both modes, WI-029).
const Duration trackTitleDuration = Duration(seconds: 3);

/// What both modes' docks show of the playback (WI-025's providers).
@immutable
final class DockPlayback {
  const DockPlayback({
    required this.track,
    required this.playing,
    required this.progress,
    required this.showTrackTitle,
  });

  /// The current track; null when nothing is queued.
  final DockTrack? track;

  /// Whether music plays (the button shows pause).
  final bool playing;

  /// Share of the current track played, 0–1.
  final double progress;

  /// The track just changed from one track to another, within the last
  /// [trackTitleDuration] (not when a queue starts from nothing).
  final bool showTrackTitle;
}

/// Builds a dock from the playback providers: the current track, playing or
/// paused, how far it has played, and whether it has just changed. Shared
/// by the Simple and Studio shells so both read the playback the same way.
class DockPlaybackBuilder extends ConsumerStatefulWidget {
  const DockPlaybackBuilder({required this.builder, super.key});

  final Widget Function(BuildContext context, DockPlayback playback) builder;

  @override
  ConsumerState<DockPlaybackBuilder> createState() =>
      _DockPlaybackBuilderState();
}

class _DockPlaybackBuilderState extends ConsumerState<DockPlaybackBuilder> {
  Timer? _titleTimer;
  bool _showTitle = false;

  void _trackChanged(MediaItem? previous, MediaItem? next) {
    _titleTimer?.cancel();
    final changed = previous != null && next != null && previous != next;
    setState(() => _showTitle = changed);
    if (changed) {
      _titleTimer = Timer(trackTitleDuration, () {
        if (mounted) setState(() => _showTitle = false);
      });
    }
  }

  @override
  void dispose() {
    _titleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MediaItem?>(currentTrackProvider, _trackChanged);
    final item = ref.watch(currentTrackProvider);
    final playing = ref.watch(
      playbackStatusProvider.select((s) => s.showsPause),
    );
    // The position ticks only while something listens: only with a track.
    final progress = item == null
        ? 0.0
        : ref.watch(playbackPositionProvider.select((p) => p.fraction ?? 0.0));
    final artUri = item?.artUri;
    final castingTo = item == null ? null : ref.watch(castTargetProvider)?.name;
    return widget.builder(
      context,
      DockPlayback(
        track: item == null
            ? null
            : DockTrack(
                title: item.title,
                artist: displayArtist(
                  item.artist,
                  AppLocalizations.of(context),
                ),
                artwork: artUri != null && artUri.scheme == 'file'
                    ? FileImage(File.fromUri(artUri))
                    : null,
                castingTo: castingTo,
              ),
        playing: playing,
        progress: progress,
        showTrackTitle: item != null && _showTitle,
      ),
    );
  }
}
