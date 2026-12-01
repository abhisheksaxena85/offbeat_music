import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/text_field.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/list_row.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../library/presentation/shared/undo_bar.dart';
import '../../../settings/domain/settings_values.dart';
import '../../domain/saved_queue.dart';
import '../shared/lyrics_parts.dart';
import '../shared/now_playing_controller.dart';
import '../shared/up_next_controller.dart';
import '../shared/up_next_parts.dart';

/// Studio's Up Next (`B-S32-UpNext`): Simple's sheet, and under the rows
/// "Save queue" and "Clear" (44 px pills on `surface-3`); then the saved
/// queues, each played by a tap (not drawn on the artboard: the design
/// saves queues but shows no place to play them again, so they are listed
/// here, under the button that makes them).
class StudioUpNextView extends StatelessWidget {
  const StudioUpNextView({
    super.key,
    required this.tab,
    required this.onTab,
    required this.navigation,
  });

  final UpNextTab tab;
  final ValueChanged<UpNextTab> onTab;
  final UpNextNavigation navigation;

  @override
  Widget build(BuildContext context) {
    return UpNextSheetFrame(
      header: UpNextHeader(tab: tab, onTab: onTab, navigation: navigation),
      slivers: switch (tab) {
        UpNextTab.upNext => const [
          UpNextQueue(),
          SliverToBoxAdapter(child: StudioUpNextButtons()),
          StudioSavedQueues(),
        ],
        // `B-S33-Lyrics`: the words and "Share lines" (no Translate,
        // ADR-008).
        UpNextTab.lyrics => [LyricsView(onShare: navigation.openLyricShare)],
      },
    );
  }
}

/// "Save queue" (list-plus) and "Clear" side by side (`padding: 12px 20px
/// 0`, 8 apart). Save is off with nothing queued, Clear with nothing after
/// the current track.
class StudioUpNextButtons extends ConsumerWidget {
  const StudioUpNextButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final queued = ref.watch(nowPlayingTrackProvider) != null;
    final upNext = ref.watch(upNextEntriesProvider).isNotEmpty;
    final actions = ref.watch(upNextActionsProvider);
    void announce(String message) => SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );

    return Padding(
      // 12 above the pills, less the 2 px their 48 px target adds.
      padding: const EdgeInsets.fromLTRB(
        OffbeatSpacing.screenMargin,
        10,
        OffbeatSpacing.screenMargin,
        0,
      ),
      child: Wrap(
        spacing: OffbeatSpacing.s8,
        children: [
          OffbeatPillButton(
            label: l10n.upNextSaveQueue,
            icon: OffbeatIcons.listPlus,
            size: OffbeatPillSize.small,
            variant: OffbeatPillVariant.secondaryOnSheet,
            onPressed: !queued
                ? null
                : () => unawaited(
                    showStudioSaveQueueSheet(context, (name) async {
                      final saved = await actions.saveQueue(name);
                      announce(l10n.upNextQueueSaved(saved.name));
                    }),
                  ),
          ),
          OffbeatPillButton(
            label: l10n.upNextClear,
            size: OffbeatPillSize.small,
            variant: OffbeatPillVariant.secondaryOnSheet,
            onPressed: !upNext
                ? null
                : () async {
                    await actions.clear();
                    announce(l10n.upNextCleared);
                  },
          ),
        ],
      ),
    );
  }
}

/// The saved queues, newest first, under "Saved queues": the name and how
/// many songs; a tap plays the queue from its first song (songs no longer
/// in the library are left out). Each has a bin; a deleted queue can be
/// brought back with "Undo" until the bar goes. Nothing shows while none is
/// saved.
class StudioSavedQueues extends ConsumerStatefulWidget {
  const StudioSavedQueues({super.key});

  @override
  ConsumerState<StudioSavedQueues> createState() => _StudioSavedQueuesState();
}

class _StudioSavedQueuesState extends ConsumerState<StudioSavedQueues> {
  /// Deleted with "Undo" still offered: hidden, deleted when the bar goes.
  final _hidden = <int>{};

  void _delete(SavedQueue queue) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(upNextActionsProvider);
    setState(() => _hidden.add(queue.id));
    UndoBar.show(
      Overlay.of(context, rootOverlay: true),
      mode: AppMode.studio,
      message: l10n.upNextSavedQueueDeleted(queue.name),
      onUndo: () async {
        if (mounted) setState(() => _hidden.remove(queue.id));
      },
      onExpired: () async {
        await actions.deleteSavedQueue(queue.id);
        _hidden.remove(queue.id);
      },
    );
  }

  Future<void> _play(SavedQueue queue) async {
    final l10n = AppLocalizations.of(context);
    final view = View.of(context);
    final direction = Directionality.of(context);
    final played = await ref
        .read(upNextActionsProvider)
        .playSavedQueue(queue.id);
    if (!played) {
      await SemanticsService.sendAnnouncement(
        view,
        l10n.upNextSavedQueueGone,
        direction,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    final queues = [
      for (final queue in ref.watch(upNextSavedQueuesProvider))
        if (!_hidden.contains(queue.id)) queue,
    ];
    if (queues.isEmpty) return const SliverToBoxAdapter();
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: UpNextSectionLabel(
            l10n.upNextSavedQueues,
            top: OffbeatSpacing.s24,
          ),
        ),
        SliverList.builder(
          itemCount: queues.length,
          itemBuilder: (context, i) {
            final queue = queues[i];
            return OffbeatListRow(
              key: ValueKey('savedQueue:${queue.id}'),
              title: queue.name,
              subtitle: l10n.upNextSavedQueueSongs(queue.trackCount),
              lead: OffbeatArtwork(
                image: null,
                size: OffbeatRowDensity.simple.sleeveSize,
              ),
              minHeight: UpNextQueue.rowHeight,
              onTap: () => unawaited(_play(queue)),
              trailing: OffbeatIconButton(
                icon: OffbeatIcons.trash,
                semanticLabel: l10n.upNextDeleteSavedQueue(queue.name),
                iconSize: 20,
                color: t.text2,
                onPressed: () => _delete(queue),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Opens "Save queue" over the sheet; [onSave] gets the trimmed name.
Future<void> showStudioSaveQueueSheet(
  BuildContext context,
  Future<void> Function(String name) onSave,
) {
  final c = Theme.of(context).extension<OffbeatColors>()!;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: c.scrim,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    builder: (context) => StudioSaveQueueSheet(onSave: onSave),
  );
}

/// "Save queue": the title, the name field (list icon, "Queue name",
/// focused), then Cancel and Save, as the playlist name sheet
/// (`A-S63-NewPlaylist`) lays them out. Save is off while the name is
/// blank; the keyboard's done key saves too; the sheet closes once saved.
class StudioSaveQueueSheet extends StatefulWidget {
  const StudioSaveQueueSheet({super.key, required this.onSave});

  final Future<void> Function(String name) onSave;

  /// The most letters a name keeps.
  static const int nameMaxLength = 100;

  @override
  State<StudioSaveQueueSheet> createState() => _StudioSaveQueueSheetState();
}

class _StudioSaveQueueSheetState extends State<StudioSaveQueueSheet> {
  late final TextEditingController _name = TextEditingController()
    ..addListener(_changed);
  bool _saving = false;

  void _changed() {
    if (_name.text.length > StudioSaveQueueSheet.nameMaxLength) {
      _name.text = _name.text.substring(0, StudioSaveQueueSheet.nameMaxLength);
    }
    setState(() {});
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? get _trimmed {
    final name = _name.text.trim();
    return name.isEmpty ? null : name;
  }

  Future<void> _save() async {
    final name = _trimmed;
    if (name == null || _saving) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    try {
      await widget.onSave(name);
      if (mounted) navigator.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = ControlColors.of(context).tokens;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: OffbeatSheet(
        semanticLabel: l10n.upNextSaveQueue,
        bottomPadding: 40,
        header: Padding(
          padding: const EdgeInsets.fromLTRB(
            OffbeatSpacing.screenMargin,
            OffbeatSpacing.s4,
            OffbeatSpacing.screenMargin,
            14,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.upNextSaveQueue,
              style: OffbeatType.title.copyWith(color: t.text1),
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OffbeatTextField(
              hintText: l10n.upNextQueueNameHint,
              icon: OffbeatIcons.listMusic,
              controller: _name,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => unawaited(_save()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                OffbeatSpacing.s16,
                OffbeatSpacing.screenMargin,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OffbeatPillButton(
                      label: l10n.playlistCancel,
                      variant: OffbeatPillVariant.secondaryOnSheet,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OffbeatPillButton(
                      label: l10n.playlistSave,
                      variant: OffbeatPillVariant.primary,
                      onPressed: _trimmed == null || _saving
                          ? null
                          : () => unawaited(_save()),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
