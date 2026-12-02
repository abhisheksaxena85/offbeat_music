import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../player/data/playback_providers.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../simple/simple_playlist_view.dart';
import '../studio/studio_playlist_view.dart';
import 'library_parts.dart';
import 'playlist_controller.dart';
import 'playlist_editor.dart';
import 'playlist_parts.dart';
import 'select_mode_page.dart';
import 'undo_bar.dart';

// The Playlist's wiring, once for both modes (ADR-001; WI-035): what it
// reads, where taps go, the sheets and the undo bar. Each mode's layout
// draws it: `simple/` and `studio/`.

/// Playlist (S-21): the list a route's [playlistId] names (an app
/// playlist's number, `liked`, or `mix:<mix id>`), opened below the tab at
/// [base] (`/s/library`), where the screens it opens go too.
class PlaylistPage extends ConsumerStatefulWidget {
  const PlaylistPage({
    super.key,
    required this.mode,
    required this.playlistId,
    required this.base,
  });

  final AppMode mode;
  final String playlistId;
  final String base;

  /// How long "Undo" stays offered ([UndoBar.showFor]).
  static const Duration undoTime = UndoBar.showFor;

  @override
  ConsumerState<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends ConsumerState<PlaylistPage> {
  String get _id => widget.playlistId;

  /// Takes the song out and offers Undo (the bar stays if the screen goes).
  Future<void> _remove(PlaylistSort? sort, int index, String message) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final removal = await ref
        .read(playlistControllerProvider(_id).notifier)
        .remove(sort, index);
    if (removal == null || !mounted) return;
    UndoBar.show(
      Overlay.of(context, rootOverlay: true),
      mode: widget.mode,
      message: message,
      onUndo: () => undoRemoval(
        container.read(playlistRepositoryProvider),
        container.read(likeRepositoryProvider),
        removal,
      ),
    );
  }

  /// "Delete playlist": back to where the playlist was opened from, then
  /// delete it and offer Undo there (it comes back with its id, songs,
  /// pins and plays). The cover file goes once the bar goes without Undo.
  Future<void> _delete(AppPlaylistSubject subject) async {
    final l10n = AppLocalizations.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final mode = widget.mode;
    final overlay = Overlay.of(context, rootOverlay: true);
    context.pop();
    final editing = container.read(playlistEditingProvider);
    final deleted = await editing.delete(subject.playlist);
    if (deleted == null) return;
    UndoBar.show(
      overlay,
      mode: mode,
      message: l10n.playlistDeleted(subject.playlist.name),
      onUndo: () => container.read(playlistEditingProvider).restore(deleted),
      onExpired: () async {
        try {
          await container.read(playlistEditingProvider).forget(deleted);
        } on Exception {
          // A cover left behind is only a stray file.
        }
      },
    );
  }

  Future<void> _openSort(PlaylistContent content, PlaylistSort sort) {
    return showLibrarySheet(
      context,
      (sheetContext) => PlaylistSortSheet(
        sorts: content.subject.sorts,
        sort: sort,
        ruleSort: content.subject.ruleSort,
        onSort: (chosen) {
          ref.read(playlistSortChoiceProvider(_id).notifier).choose(chosen);
          Navigator.of(sheetContext).pop();
        },
      ),
    );
  }

  /// "More options": the playlist's options sheet. Simple renames in the
  /// name sheet; Studio opens the editor (`edit` below the playlist).
  Future<void> _openOptions(
    PlaylistContent content,
    LibraryArtworkOf artworkOf,
  ) {
    final subject = content.subject;
    if (subject is! AppPlaylistSubject) return Future.value();
    final l10n = AppLocalizations.of(context);
    final location = GoRouterState.of(context).uri.path;
    return showLibrarySheet(
      context,
      (sheet) => PlaylistOptionsSheet(
        content: content,
        cover: playlistCoverFor(
          content,
          size: PlaylistOptionsSheet.coverSize,
          chosen: playlistChosenCover(content),
          artworkOf: artworkOf,
          l10n: l10n,
        ),
        onClose: () => Navigator.of(sheet).pop(),
        items: [
          switch (widget.mode) {
            AppMode.simple => LibrarySheetItem(
              label: l10n.playlistRename,
              icon: OffbeatIcons.tag,
              onPressed: () {
                Navigator.of(sheet).pop();
                unawaited(_rename(subject));
              },
            ),
            AppMode.studio => LibrarySheetItem(
              label: l10n.playlistEditTitle,
              icon: OffbeatIcons.tag,
              onPressed: () {
                Navigator.of(sheet).pop();
                unawaited(
                  context.push(
                    ShellScreens.playlistEdit.locationUnder(location),
                  ),
                );
              },
            ),
          },
          // WI-047: a smart playlist's rules (S-52, Studio only).
          if (widget.mode == AppMode.studio && subject.playlist.isSmart)
            LibrarySheetItem(
              label: l10n.smartEditRules,
              icon: OffbeatIcons.slidersVertical,
              onPressed: () {
                Navigator.of(sheet).pop();
                unawaited(
                  context.push(
                    ShellScreens.smartPlaylistRules.locationUnder(location),
                  ),
                );
              },
            ),
          LibrarySheetItem(
            label: l10n.playlistDelete,
            icon: OffbeatIcons.trash,
            onPressed: () {
              Navigator.of(sheet).pop();
              unawaited(_delete(subject));
            },
          ),
        ],
      ),
    );
  }

  Future<void> _rename(AppPlaylistSubject subject) {
    final l10n = AppLocalizations.of(context);
    return showLibrarySheet(
      context,
      (sheet) => PlaylistNameSheet(
        title: l10n.playlistRenameTitle,
        confirmLabel: l10n.playlistSave,
        initialName: subject.playlist.name,
        onConfirm: (name) async {
          await ref
              .read(playlistEditingProvider)
              .save(subject.playlist, name: name, keepDescription: true);
          if (sheet.mounted) Navigator.of(sheet).pop();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = ref.watch(playlistControllerProvider(_id));
    final controller = ref.read(playlistControllerProvider(_id).notifier);
    // Simple has no sort: always the list's own order.
    final chosen = widget.mode == AppMode.studio
        ? ref.watch(playlistSortChoiceProvider(_id))
        : null;
    final value = content.value;
    final sort = value == null ? null : playlistSortShown(value, chosen);
    final items = value?.itemsIn(sort) ?? const <PlaylistItem>[];
    final canReorder = value != null && playlistCanReorder(value, sort);
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));
    final goneIsMix = PlaylistSubject.parse(_id) is DailyMixRef;
    final chosenCover = value == null ? null : playlistChosenCover(value);

    ImageProvider? artworkOf(MediaId albumId, {bool large = false}) =>
        files == null ? null : FileImage(files(albumId, large: large));

    final removedMessage = switch (value?.subject) {
      LikedSongsSubject() => l10n.likedSongsRemoved,
      final subject? => l10n.playlistRemoved(playlistTitle(subject, l10n)),
      null => '',
    };

    final actions = PlaylistActions(
      onBack: () => context.pop(),
      onOptions: () {
        if (value == null) return;
        unawaited(_openOptions(value, artworkOf));
      },
      onPlay: () => unawaited(controller.play(sort)),
      onShuffle: () => unawaited(controller.shuffle(sort)),
      onPlayAt: (index) => unawaited(controller.playAt(sort, index)),
      onTrackOptions: (track) => context.push(
        ShellScreens.trackOptions.locationUnder(widget.base, {
          'trackId': track.id.value,
        }),
      ),
      onSort: () {
        if (value == null || sort == null) return;
        unawaited(_openSort(value, sort));
      },
      onSelect: widget.mode == AppMode.studio
          ? () => unawaited(
              openSelectMode(
                context,
                mode: widget.mode,
                source: SelectPlaylistSongs(_id),
              ),
            )
          : null,
      onAddSongs: switch (value?.subject) {
        AppPlaylistSubject(:final playlist) when !playlist.isSmart =>
          () => unawaited(
            openSelectMode(
              context,
              mode: widget.mode,
              source: const SelectLibrarySongs(),
              addTo: AddSongsTarget(
                playlistId: playlist.id,
                name: playlist.name,
              ),
            ),
          ),
        _ => null,
      },
      onMove: (from, to) => unawaited(controller.move(from, to)),
      onRemove: (index) => unawaited(_remove(sort, index, removedMessage)),
      onRetry: () {
        // The queries behind the list too: a failed one stays failed until
        // it is read again.
        switch (PlaylistSubject.parse(_id)) {
          case AppPlaylistRef(:final id):
            ref
              ..invalidate(appPlaylistProvider(id))
              ..invalidate(appPlaylistTracksProvider(id));
          case LikedSongsRef():
            ref.invalidate(likedSongsProvider);
          case DailyMixRef() || null:
            break;
        }
        ref.invalidate(playlistControllerProvider(_id));
      },
    );
    final currentId = current == null ? null : MediaId.tryParse(current);
    final view = switch (widget.mode) {
      AppMode.simple => SimplePlaylistView(
        content: content,
        items: items,
        artworkOf: artworkOf,
        actions: actions,
        canReorder: canReorder,
        chosenCover: chosenCover,
        goneIsMix: goneIsMix,
        currentTrackId: currentId,
        playing: playing,
      ),
      AppMode.studio => StudioPlaylistView(
        content: content,
        items: items,
        artworkOf: artworkOf,
        actions: actions,
        canReorder: canReorder,
        chosenCover: chosenCover,
        sort: sort,
        goneIsMix: goneIsMix,
        currentTrackId: currentId,
        playing: playing,
      ),
    };
    return view;
  }
}
