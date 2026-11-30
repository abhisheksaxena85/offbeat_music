// WI-019 spike (throwaway): list the phone's music library through a method
// channel, show one embedded artwork and play a tapped track through
// just_audio. Not part of the Offbeat app.

import 'package:flutter/material.dart';

import 'src/library_channel.dart';
import 'src/track_player.dart';

void main() {
  runApp(const SpikeApp());
}

class SpikeApp extends StatelessWidget {
  const SpikeApp({
    super.key,
    this.channel = const LibraryChannel(),
    this.createPlayer = JustAudioTrackPlayer.new,
  });

  final LibraryChannel channel;
  final TrackPlayer Function() createPlayer;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Library access spike',
      theme: ThemeData(colorSchemeSeed: Colors.amber, useMaterial3: true),
      home: SpikePage(channel: channel, createPlayer: createPlayer),
    );
  }
}

class SpikePage extends StatefulWidget {
  const SpikePage({
    super.key,
    required this.channel,
    required this.createPlayer,
  });

  final LibraryChannel channel;
  final TrackPlayer Function() createPlayer;

  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SpikePageState extends State<SpikePage> {
  Map<String, String> _info = const {};
  String _status = 'Tap "Read library" to start.';
  LibraryQuery? _query;
  SpikeTrack? _artworkTrack;
  SpikeArtwork? _artwork;
  bool _busy = false;
  late final TrackPlayer _player;
  SpikeTrack? _playing;
  String? _playStatus;

  @override
  void initState() {
    super.initState();
    _player = widget.createPlayer();
    widget.channel.platformInfo().then((info) {
      if (mounted) setState(() => _info = info);
    });
  }

  Future<void> _read() async {
    setState(() {
      _busy = true;
      _status = 'Asking for access…';
    });
    try {
      final granted = await widget.channel.requestAccess();
      if (!granted) {
        setState(() => _status = 'Access denied.');
        return;
      }
      setState(() => _status = 'Querying…');
      final query = await widget.channel.queryTracks();
      setState(() {
        _query = query;
        _status =
            '${query.tracks.length} of ${query.total} tracks · '
            'query ${query.elapsedMs.toStringAsFixed(1)} ms'
            '${query.skipped > 0 ? ' · ${query.skipped} without asset URL' : ''}';
      });
      // One embedded artwork: the first track that has one.
      for (final track in query.tracks) {
        final art = await widget.channel.artwork(track.id);
        if (art.bytes != null) {
          setState(() {
            _artworkTrack = track;
            _artwork = art;
          });
          break;
        }
      }
    } on Exception catch (e) {
      setState(() => _status = 'Failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  /// Loads [track] by its platform URI and plays it; records the load time.
  Future<void> _play(SpikeTrack track) async {
    setState(() {
      _playing = track;
      _playStatus = 'Loading ${track.uri}…';
    });
    final watch = Stopwatch()..start();
    try {
      final duration = await _player.play(track.uri);
      watch.stop();
      if (!mounted) return;
      setState(() {
        _playStatus =
            'Playing · loaded in ${watch.elapsedMilliseconds} ms · '
            'length ${duration == null ? 'unknown' : formatDuration(duration)}';
      });
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() => _playStatus = 'Playback failed: $e');
    }
  }

  Future<void> _stop() async {
    await _player.stop();
    if (!mounted) return;
    setState(() {
      _playing = null;
      _playStatus = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tracks = _query?.tracks ?? const <SpikeTrack>[];
    final art = _artwork;
    return Scaffold(
      appBar: AppBar(title: const Text('Library access spike')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    _info['os'],
                    _info['device'],
                  ].whereType<String>().join(' · '),
                  key: const Key('platform-info'),
                ),
                const SizedBox(height: 4),
                Text(_status, key: const Key('status')),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy ? null : _read,
                  child: const Text('Read library'),
                ),
              ],
            ),
          ),
          if (art != null && art.bytes != null)
            ListTile(
              key: const Key('artwork'),
              leading: Image.memory(
                art.bytes!,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
              title: Text('Artwork: ${_artworkTrack?.title ?? ''}'),
              subtitle: Text(
                '${art.bytes!.length} bytes · '
                '${art.elapsedMs.toStringAsFixed(1)} ms',
              ),
            ),
          if (_playing case final playing?)
            ListTile(
              key: const Key('now-playing'),
              leading: const Icon(Icons.music_note),
              title: Text(playing.title),
              subtitle: StreamBuilder<Duration>(
                stream: _player.position,
                builder: (context, snapshot) => Text(
                  '${_playStatus ?? ''}\n'
                  'at ${formatDuration(snapshot.data ?? Duration.zero)}',
                  key: const Key('play-status'),
                ),
              ),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Stop',
                icon: const Icon(Icons.stop),
                onPressed: _stop,
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: tracks.length,
              itemBuilder: (context, index) {
                final track = tracks[index];
                return ListTile(
                  key: ValueKey('track-${track.id}'),
                  title: Text(track.title),
                  subtitle: Text('${track.artist} · ${track.album}'),
                  trailing: Text(track.durationLabel),
                  onTap: () => _play(track),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
