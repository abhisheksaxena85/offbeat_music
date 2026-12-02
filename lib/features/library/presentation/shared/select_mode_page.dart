import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/library_sort.dart';
import '../../domain/media_id.dart';
import '../../domain/track.dart';
import '../simple/simple_select_view.dart';
import '../studio/studio_select_view.dart';
import 'add_to_playlist.dart';
import 'library_controller.dart';
import 'library_parts.dart';
import 'playlist_controller.dart';
import 'playlist_parts.dart';
import 'select_mode.dart';
import 'select_parts.dart';
import 'undo_bar.dart';

// Select mode's wiring, once for both modes (S-75; WI-046): what it lists,
// what is selected, what the bar does. Each mode's layout draws it:
// `simple/` and `studio/`.
//
// Select mode is a state of a list (WI-027's route table), so it has no
// route: it opens as a page on the root navigator, as the sheets do, and
// covers the dock with its bulk bar (`B-S75`: the bar where the dock was).

/// Which songs Select mode lists.
sealed class SelectSource {
  const SelectSource();
}

/// The Library's Songs list, in the mode's Songs order.
final class SelectLibrarySongs extends SelectSource {
  const SelectLibrarySongs();
}

/// A playlist's songs as it shows them ([playlistId] as S-21's route
/// carries it: a number, `liked`, `mix:<id>`), in Studio's chosen order.
final class SelectPlaylistSongs extends SelectSource {
  const SelectPlaylistSongs(this.playlistId);

  final String playlistId;
}

/// A playlist's "Add songs" (owner decision 2026-12-02): the playlist the
/// selected songs go to.
final class AddSongsTarget {
  const AddSongsTarget({required this.playlistId, required this.name});

  final int playlistId;
  final String name;
}

/// The key of a Library song's row.
String selectSongKey(Track track) => 'track:${track.id.value}';

/// Opens Select mode on [source] in [mode], above the shell. [selectedKey]:
/// the row selected to begin with (a long-pressed song). [addTo]: the
/// playlist's "Add songs", whose bar has one action, "Add to `playlist`".
/// With reduce motion it fades in over 120 ms.
Future<void> openSelectMode(
  BuildContext context, {
  required AppMode mode,
  required SelectSource source,
  String? selectedKey,
  AddSongsTarget? addTo,
}) {
  Widget page(BuildContext _) => SelectModePage(
    mode: mode,
    source: source,
    selectedKey: selectedKey,
    addTo: addTo,
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  if (MediaQuery.disableAnimationsOf(context)) {
    return navigator.push(
      PageRouteBuilder<void>(
        transitionDuration: OffbeatMotion.micro,
        reverseTransitionDuration: OffbeatMotion.micro,
        pageBuilder: (context, _, _) => page(context),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }
  return navigator.push(MaterialPageRoute<void>(builder: page));
}

/// Select mode (S-75): checkboxes on [source]'s songs, the count and
/// length, Select all, and the bulk bar: Add to playlist (S-35 for the
/// selected songs), Play next, Add to queue, Like (Unlike when every
/// selected song is liked) and, on a playlist whose songs can be taken out
/// (an app playlist that is not smart, Liked songs), Remove in `danger`
/// with Undo (owner decision 2026-12-02). With [addTo] the bar has one action, "Add to
/// `playlist`". Play next, Add to queue, Like and Add to leave Select
/// mode once done, and say what they did to screen readers.
class SelectModePage extends ConsumerStatefulWidget {
  const SelectModePage({
    super.key,
    required this.mode,
    required this.source,
    this.selectedKey,
    this.addTo,
  });

  final AppMode mode;
  final SelectSource source;
  final String? selectedKey;
  final AddSongsTarget? addTo;

  @override
  ConsumerState<SelectModePage> createState() => _SelectModePageState();
}

class _SelectModePageState extends ConsumerState<SelectModePage> {
  late SongSelection _selection = widget.selectedKey == null
      ? const SongSelection()
      : SongSelection.of(widget.selectedKey!);
  bool _busy = false;

  void _announce(String message) => SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );

  void _leave() => Navigator.of(context).pop();

  /// Runs [action] on the selected songs, then reads out [done] and leaves
  /// Select mode; a failure is read out and Select mode stays.
  Future<void> _run(
    Future<String> Function() action, {
    bool leave = true,
  }) async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final done = await action();
      if (!mounted) return;
      _announce(done);
      if (leave) _leave();
    } on Exception {
      if (mounted) _announce(l10n.selectActionFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// "Remove": takes [items] out of the playlist (unlikes them in Liked
  /// songs) and offers Undo over the playlist once Select mode has gone.
  Future<void> _remove(String name, List<PlaylistItem> items) async {
    final source = widget.source;
    if (source is! SelectPlaylistSongs || items.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final overlay = Overlay.of(context, rootOverlay: true);
    final removals = await ref
        .read(playlistControllerProvider(source.playlistId).notifier)
        .removeItems(items);
    if (removals.isEmpty) return;
    UndoBar.show(
      overlay,
      mode: widget.mode,
      message: l10n.selectRemoved(removals.length, name),
      onUndo: () => undoRemovals(
        container.read(playlistRepositoryProvider),
        container.read(likeRepositoryProvider),
        removals,
      ),
    );
  }

  /// The rows and the list's name; null rows while they load. For a
  /// playlist whose songs can be taken out (an app playlist that is not
  /// smart, Liked songs), also each row's song of the playlist, by key, for
  /// "Remove" (owner decision 2026-12-02); null for every other list.
  (String, List<SelectItem>?, Map<String, PlaylistItem>?) _list(
    AppLocalizations l10n,
  ) {
    switch (widget.source) {
      case SelectLibrarySongs():
        final sort = ref.watch(
          libraryControllerProvider.select(
            (all) => all[widget.mode]!.sortOf(LibraryList.songs),
          ),
        );
        final songs = ref.watch(librarySongsProvider(sort)).value;
        return (
          widget.addTo == null ? l10n.librarySongs : l10n.playlistAddSongs,
          songs == null
              ? null
              : [
                  for (final track in songs)
                    SelectItem(key: selectSongKey(track), track: track),
                ],
          null,
        );
      case SelectPlaylistSongs(:final playlistId):
        final content = ref.watch(playlistControllerProvider(playlistId)).value;
        if (content == null) return ('', null, null);
        final chosen = widget.mode == AppMode.studio
            ? ref.watch(playlistSortChoiceProvider(playlistId))
            : null;
        final sort = playlistSortShown(content, chosen);
        String keyOf(PlaylistItem item) => item.entry == null
            ? selectSongKey(item.track)
            : 'entry:${item.entry!.id}';
        final shown = content.itemsIn(sort);
        return (
          playlistTitle(content.subject, l10n),
          [
            for (final item in shown)
              SelectItem(key: keyOf(item), track: item.track),
          ],
          content.subject.canRemove
              ? {for (final item in shown) keyOf(item): item}
              : null,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, items, removable) = _list(l10n);
    final files = ref.watch(albumArtworkFilesProvider);
    final liked = <MediaId>{
      for (final track in ref.watch(likedSongsProvider).value ?? const [])
        track.id,
    };
    final actions = ref.read(selectModeActionsProvider);
    final rows = items ?? const <SelectItem>[];
    final selected = _selection.tracksIn(rows);
    final count = selected.length;
    final on = count > 0 && !_busy;
    final allLiked = selectAllLiked(selected, liked);

    ImageProvider? artworkOf(MediaId albumId, {bool large = false}) =>
        files == null ? null : FileImage(files(albumId, large: large));

    final addTo = widget.addTo;
    final barActions = addTo != null
        ? [
            SelectBarAction(
              icon: OffbeatIcons.circlePlus,
              label: l10n.addSongsAddTo(addTo.name),
              onPressed: on
                  ? () => unawaited(
                      _run(() async {
                        await actions.addTo(addTo.playlistId, selected);
                        return l10n.addSongsAdded(count, addTo.name);
                      }),
                    )
                  : null,
            ),
          ]
        : [
            SelectBarAction(
              icon: OffbeatIcons.circlePlus,
              label: l10n.selectAddToPlaylist,
              isLink: true,
              onPressed: on
                  ? () => unawaited(
                      showLibrarySheet(
                        context,
                        (_) => AddToPlaylistSheet.songs(
                          ids: [for (final track in selected) track.id],
                        ),
                      ),
                    )
                  : null,
            ),
            SelectBarAction(
              icon: OffbeatIcons.listStart,
              label: l10n.selectPlayNext,
              onPressed: on
                  ? () => unawaited(
                      _run(() async {
                        await actions.playNext(selected);
                        return l10n.selectPlayingNext(count);
                      }),
                    )
                  : null,
            ),
            SelectBarAction(
              icon: OffbeatIcons.listPlus,
              label: l10n.selectAddToQueue,
              onPressed: on
                  ? () => unawaited(
                      _run(() async {
                        await actions.addToQueue(selected);
                        return l10n.selectAddedToQueue(count);
                      }),
                    )
                  : null,
            ),
            SelectBarAction(
              icon: OffbeatIcons.heart,
              label: allLiked ? l10n.selectUnlike : l10n.selectLike,
              selected: allLiked,
              onPressed: on
                  ? () => unawaited(
                      _run(() async {
                        if (allLiked) {
                          return l10n.selectUnliked(
                            await actions.unlike(selected),
                          );
                        }
                        return l10n.selectLiked(
                          await actions.like(selected, liked),
                        );
                      }),
                    )
                  : null,
            ),
            if (removable != null)
              SelectBarAction(
                icon: OffbeatIcons.trash,
                label: l10n.selectRemove,
                danger: true,
                onPressed: on
                    ? () => unawaited(
                        _run(() async {
                          await _remove(title, [
                            for (final item in _selection.selectedIn(rows))
                              ?removable[item.key],
                          ]);
                          return l10n.selectRemoved(count, title);
                        }),
                      )
                    : null,
              ),
          ];

    final data = SelectModeData(
      title: title,
      items: items,
      selection: _selection,
      actions: barActions,
      onLeave: _leave,
      onToggle: (item) =>
          setState(() => _selection = _selection.toggle(item.key)),
      onSelectAll: () => setState(
        () => _selection = _selection.coversAll(rows)
            ? _selection.clear()
            : _selection.allOf(rows),
      ),
      artworkOf: artworkOf,
      revealKey: widget.selectedKey,
    );
    return switch (widget.mode) {
      AppMode.simple => SimpleSelectView(data: data),
      AppMode.studio => StudioSelectView(data: data),
    };
  }
}
