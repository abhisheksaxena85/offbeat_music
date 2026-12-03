import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/routes/route_table.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../player/data/playback_providers.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../data/source/scan_providers.dart';
import '../../domain/media_id.dart';
import '../../domain/pin.dart';
import '../simple/simple_library_view.dart';
import '../studio/studio_library_view.dart';
import 'library_access_controller.dart';
import 'library_controller.dart';
import 'library_parts.dart';
import 'playlist_editor.dart';
import 'playlist_editor_page.dart';
import 'select_mode_page.dart';

// The Library's wiring, once for both modes (ADR-001; WI-033): what it
// reads, where taps go. Each mode's layout draws it: `simple/` and
// `studio/`.

/// Where [mode]'s Library tab is; the screens the Library opens go below
/// it.
String libraryLocation(AppMode mode) => AppRoutes.tab(mode, ShellTab.library);

/// Library (S-13): the Library tab's page; with no songs and no playlists,
/// the empty Library (S-72). Access is checked again when the app comes
/// back (e.g. from the settings): with songs stored, access taken away
/// shows a banner over them (WI-052), as does artwork that could not be
/// stored.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key, required this.mode});

  final AppMode mode;

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(
        ref.read(libraryAccessControllerProvider.notifier).recheck(),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final choices = ref.watch(
      libraryControllerProvider.select((all) => all[mode]!),
    );
    final controller = ref.read(libraryControllerProvider.notifier);
    final loaded = ref.watch(libraryContentProvider(mode));
    final files = ref.watch(albumArtworkFilesProvider);
    final current = ref.watch(currentTrackProvider)?.id;
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));
    final base = libraryLocation(mode);
    final l10n = AppLocalizations.of(context);

    ImageProvider? artworkOf(MediaId albumId, {bool large = false}) =>
        files == null ? null : FileImage(files(albumId, large: large));

    void push(String location) => context.push(location);

    void open(PinTarget target) => push(switch (target) {
      LikedSongsPin() => ShellScreens.playlist.locationUnder(base, {
        'playlistId': ShellScreens.likedSongsId,
      }),
      PlaylistPin(:final playlistId) => ShellScreens.playlist.locationUnder(
        base,
        {'playlistId': '$playlistId'},
      ),
      AlbumPin(:final albumId) => ShellScreens.album.locationUnder(base, {
        'albumId': albumId.value,
      }),
      ArtistPin(:final artistId) => ShellScreens.artist.locationUnder(base, {
        'artistId': artistId.value,
      }),
    });

    Future<void> togglePin(LibraryEntry entry) async {
      final pinned = await controller.togglePin(entry.target);
      if (!context.mounted) return;
      announceLibrary(
        context,
        pinned
            ? l10n.libraryPinnedAnnouncement(entry.title)
            : l10n.libraryUnpinnedAnnouncement(entry.title),
      );
    }

    void retry() {
      // The lists behind the Library too: a failed list stays failed until
      // it is read again.
      ref
        ..invalidate(libraryPlaylistsProvider)
        ..invalidate(libraryAlbumsProvider)
        ..invalidate(libraryArtistsProvider)
        ..invalidate(librarySongsProvider)
        ..invalidate(recentlyAddedProvider)
        ..invalidate(pinnedItemsProvider)
        ..invalidate(likedSongsProvider)
        ..invalidate(libraryContentProvider(mode));
    }

    final actions = LibraryActions(
      onShowList: (list) => controller.showList(mode, list),
      onOpenFolders: () => push(ShellScreens.folders.locationUnder(base)),
      // Simple: the name sheet over the Library (A-S63); Studio: the full
      // editor (B-S63). Creating opens the new playlist (WI-035).
      onNewPlaylist: () => switch (mode) {
        AppMode.simple => showLibrarySheet(
          context,
          (sheet) => PlaylistNameSheet(
            title: l10n.playlistNewTitle,
            confirmLabel: l10n.playlistCreate,
            onConfirm: (name) async {
              final made = await ref
                  .read(playlistEditingProvider)
                  .create(name: name);
              if (sheet.mounted) Navigator.of(sheet).pop();
              if (context.mounted) push(playlistLocation(base, made.id));
            },
          ),
        ),
        AppMode.studio => push(ShellScreens.newPlaylist.locationUnder(base)),
      },
      // WI-047: S-52 is Studio only.
      onNewSmartPlaylist: mode == AppMode.studio
          ? () => push(ShellScreens.newSmartPlaylist.locationUnder(base))
          : null,
      onSort: () => showLibrarySheet(
        context,
        (sheet) => LibrarySortSheet(
          list: choices.list,
          sort: choices.sortOf(choices.list),
          onSort: (sort) {
            controller.sortBy(mode, sort);
            Navigator.of(sheet).pop();
          },
        ),
      ),
      onToggleLayout: () => controller.toggleLayout(mode),
      onOpen: open,
      onOptions: (entry) => showLibrarySheet(
        context,
        (sheet) => LibraryEntrySheet(
          entry: entry,
          onClose: () => Navigator.of(sheet).pop(),
          onTogglePin: () {
            Navigator.of(sheet).pop();
            unawaited(togglePin(entry));
          },
        ),
      ),
      onTogglePin: (entry) => unawaited(togglePin(entry)),
      onPlaySong: (songs, track) =>
          unawaited(controller.playSongs(songs, track)),
      onTrackOptions: (track) => push(
        ShellScreens.trackOptions.locationUnder(base, {
          'trackId': track.id.value,
        }),
      ),
      onRetry: retry,
      onAllowAccess: () =>
          unawaited(ref.read(libraryAccessControllerProvider.notifier).allow()),
      onOpenSettings: () => unawaited(
        ref.read(libraryAccessControllerProvider.notifier).openSettings(),
      ),
      onScan: () =>
          unawaited(ref.read(libraryAccessControllerProvider.notifier).scan()),
      // WI-046: Select mode (S-75) is Studio's; Simple reaches it only from
      // a playlist's "Add songs".
      onSelectSongs: mode == AppMode.studio
          ? (song) => unawaited(
              openSelectMode(
                context,
                mode: mode,
                source: const SelectLibrarySongs(),
                selectedKey: song == null ? null : selectSongKey(song),
              ),
            )
          : null,
    );

    final content = loaded.value;
    final failed = loaded.hasError && content == null;
    final currentId = current == null ? null : MediaId.tryParse(current);
    // Watched while the Library shows, empty or not (WI-052: access can be
    // taken away from a full Library too).
    final accessStep = ref.watch(libraryAccessControllerProvider);
    final showsEmptyLibrary = content != null && content.libraryIsEmpty;
    final emptyStep = showsEmptyLibrary
        ? accessStep
        : LibraryAccessStep.checking;
    final notice = showsEmptyLibrary
        ? null
        : switch (accessStep) {
            LibraryAccessStep.noAccess => LibraryNotice.accessLost,
            LibraryAccessStep.refused => LibraryNotice.accessRefused,
            _ when ref.watch(artworkNotStoredProvider) =>
              LibraryNotice.artworkNotSaved,
            _ => null,
          };
    return switch (mode) {
      AppMode.simple => SimpleLibraryView(
        list: choices.list,
        content: content,
        failed: failed,
        artworkOf: artworkOf,
        actions: actions,
        currentTrackId: currentId,
        playing: playing,
        emptyStep: emptyStep,
        notice: notice,
      ),
      AppMode.studio => StudioLibraryView(
        list: choices.list,
        content: content,
        failed: failed,
        artworkOf: artworkOf,
        actions: actions,
        layout: choices.layout,
        currentTrackId: currentId,
        playing: playing,
        emptyStep: emptyStep,
        notice: notice,
      ),
    };
  }
}
