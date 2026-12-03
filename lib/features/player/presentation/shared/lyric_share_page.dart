import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../studio/studio_lyric_share_view.dart';
import 'lyric_share_controller.dart';
import 'lyrics_controller.dart';
import 'now_playing_controller.dart';
import '../../../library/presentation/shared/display_names.dart';

/// The Lyric share card (S-38, Studio only; WI-049), opened by "Share
/// lines" in the Lyrics tab: the lines picked there (or, with none picked,
/// three from the line sung now) on a card in the playing song's colours,
/// with its title, artist and sleeve. Share renders the card to a PNG at
/// 3× and hands it to the system share sheet.
///
/// The lines are fixed when the page opens without a pick, so the card
/// does not move on while the song plays.
class LyricSharePage extends ConsumerStatefulWidget {
  const LyricSharePage({super.key});

  @override
  ConsumerState<LyricSharePage> createState() => _LyricSharePageState();
}

class _LyricSharePageState extends ConsumerState<LyricSharePage> {
  final _cardKey = GlobalKey();
  var _style = LyricCardStyle.sleeve;
  var _format = LyricCardFormat.portrait;
  var _sharing = false;
  String? _error;

  /// The line sung when the page opened (read once).
  late final int? _startLine = ref.read(lyricsCurrentLineProvider);

  Future<void> _share() async {
    final boundary = _cardKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;
    final failed = AppLocalizations.of(context).lyricShareFailed;
    final share = ref.read(imageSharerProvider);
    setState(() {
      _sharing = true;
      _error = null;
    });
    try {
      final png = await LyricShare.render(boundary);
      await share(png, LyricShare.fileName);
    } on Object {
      if (mounted) setState(() => _error = failed);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final track = ref.watch(nowPlayingTrackProvider);
    final lyrics = ref.watch(lyricsLinesProvider);
    final selected = ref.watch(lyricsSelectionProvider);
    final lines = track == null || lyrics == null
        ? const <String>[]
        : LyricShare.linesFor(lyrics, selected, current: _startLine);
    // Above the shell, so the shell's status-bar style does not reach it:
    // dark icons on Bone, light on Ink (WI-051, audit A5).
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: StudioLyricShareView(
        cardKey: _cardKey,
        values: LyricShareValues(
          lines: lines,
          title: track?.title ?? '',
          artist: track == null
              ? ''
              : displayArtist(track.artist, AppLocalizations.of(context)),
          image: track?.image,
          palette: ref.watch(nowPlayingAccentProvider),
          style: _style,
          format: _format,
          error: _error,
        ),
        actions: LyricShareActions(
          onClose: () => context.pop(),
          onShare: lines.isEmpty || _sharing ? null : () => unawaited(_share()),
          onStyle: (style) => setState(() => _style = style),
          onFormat: (format) => setState(() => _format = format),
        ),
      ),
    );
  }
}
