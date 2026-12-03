import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/music/notice_bar.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/playback_notices.dart';

/// The message about songs the player skipped or could not play (WI-052:
/// "file missing or unreadable: skip + message"), above the dock. Empty
/// until a notice arrives; each notice shows for [showFor], a newer one
/// takes its place.
class PlaybackNoticeSlot extends ConsumerStatefulWidget {
  const PlaybackNoticeSlot({super.key});

  /// How long a notice stays.
  static const Duration showFor = Duration(seconds: 6);

  /// The message for [notice].
  static String messageOf(AppLocalizations l10n, PlaybackNotice notice) {
    final count = notice.titles.length;
    if (notice.notCastable) {
      if (notice.stopped) return l10n.castNothingPlayable(count);
      if (count == 1) return l10n.castSkippedOne(notice.titles.single);
      return l10n.castSkippedMany(count);
    }
    if (notice.stopped) return l10n.playbackNothingPlayable(count);
    if (count == 1) return l10n.playbackSkippedOne(notice.titles.single);
    return l10n.playbackSkippedMany(count);
  }

  @override
  ConsumerState<PlaybackNoticeSlot> createState() => _PlaybackNoticeSlotState();
}

class _PlaybackNoticeSlotState extends ConsumerState<PlaybackNoticeSlot> {
  PlaybackNotice? _notice;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _show(PlaybackNotice notice) {
    _timer?.cancel();
    _timer = Timer(PlaybackNoticeSlot.showFor, () {
      if (mounted) setState(() => _notice = null);
    });
    setState(() => _notice = notice);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playbackNoticesProvider, (_, next) {
      if (next case AsyncData(:final value)) _show(value);
    });
    final notice = _notice;
    if (notice == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: OffbeatSpacing.s12),
      child: OffbeatNoticeBar(
        message: PlaybackNoticeSlot.messageOf(
          AppLocalizations.of(context),
          notice,
        ),
      ),
    );
  }
}
