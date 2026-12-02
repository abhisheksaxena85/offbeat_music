import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/control_colors.dart';
import '../../../../design/components/controls/pressable.dart';
import '../../../../design/components/controls/text_field.dart';
import '../../../../design/components/music/artwork.dart';
import '../../../../design/components/music/empty_state.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icon.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/motion.dart';
import '../../../../design/tokens/radii.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../playlists/data/like_providers.dart';
import '../../data/library_providers.dart';
import '../../domain/library_sort.dart';
import '../../domain/media_id.dart';
import '../../domain/playlist_summary.dart';
import 'library_parts.dart';
import 'playlist_editor.dart';

part 'add_to_playlist.g.dart';

// Add to playlist (S-35; WI-035), the same sheet in both modes
// (`A-S35-AddToPlaylist` and `B-S35` are alike): one tap adds the song to
// a playlist (P12), a second tap takes that addition back; Liked songs
// likes or unlikes it. Opened as `…/track/:trackId/add-to-playlist` (a
// child of Track options, S-34, which WI-038 builds). WI-039: the same
// sheet adds an album's or an artist's songs (their "More options"); with
// several songs it has no Liked songs row (likes are per song: liking a
// whole album would change Liked songs in bulk).

/// The sheet's key for [songs]: their `MediaId` values joined with
/// [addToPlaylistSongSeparator] (a `MediaId` never holds one).
String addToPlaylistSongsKey(List<MediaId> songs) =>
    [for (final id in songs) id.value].join(addToPlaylistSongSeparator);

const String addToPlaylistSongSeparator = ',';

/// What the sheet has done for its song while it is open.
final class AddToPlaylistState {
  const AddToPlaylistState({this.query = '', this.added = const {}});

  /// The words in "Find a playlist".
  final String query;

  /// Playlists the songs were added to here: playlist id → the new
  /// entries.
  final Map<int, List<int>> added;

  AddToPlaylistState copyWith({String? query, Map<int, List<int>>? added}) =>
      AddToPlaylistState(
        query: query ?? this.query,
        added: added ?? this.added,
      );
}

/// The sheet's state for [songs] (one `MediaId` as the route carries it,
/// or several joined by [addToPlaylistSongsKey]) and what its rows do.
@riverpod
class AddToPlaylistController extends _$AddToPlaylistController {
  @override
  AddToPlaylistState build(String songs) => const AddToPlaylistState();

  /// The playlists' order when the sheet opened (most recently changed
  /// first), kept while it is open so a row does not jump when the song is
  /// added (that changes the playlist); null until the list first loads.
  List<int>? _order;

  /// The songs, in order; null when [songs] is empty or holds an id that
  /// does not parse.
  List<MediaId>? get _songs => addToPlaylistSongsOf(songs);

  void setQuery(String query) => state = state.copyWith(query: query);

  /// The playlists the sheet lists, in the order it opened with: app
  /// playlists that are not smart (a smart playlist's songs come from its
  /// rules), filtered by the query (each word must start a word of the
  /// name, case and accents ignored). New playlists (made here) go first.
  List<PlaylistSummary> listed(List<PlaylistSummary> playlists) {
    final manual = [
      for (final summary in playlists)
        if (!summary.playlist.isSmart) summary,
    ];
    final known = _order ??= [for (final s in manual) s.playlist.id];
    final rank = {for (final (i, id) in known.indexed) id: i};
    manual.sort((a, b) {
      final ra = rank[a.playlist.id], rb = rank[b.playlist.id];
      if (ra == null && rb == null) return 0;
      if (ra == null) return -1;
      if (rb == null) return 1;
      return ra.compareTo(rb);
    });
    final words = sortKeyOf(state.query).split(RegExp(r'\s+'))
      ..removeWhere((w) => w.isEmpty);
    if (words.isEmpty) return manual;
    return [
      for (final summary in manual)
        if (_matches(summary.playlist.name, words)) summary,
    ];
  }

  static bool _matches(String name, List<String> words) {
    final nameWords = sortKeyOf(name)
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true));
    return words.every((w) => nameWords.any((n) => n.startsWith(w)));
  }

  /// Adds the songs to [playlistId], or takes back the addition made here.
  /// Returns whether they are added now.
  Future<bool> toggle(int playlistId) async {
    final songs = _songs;
    if (songs == null) return false;
    final playlists = ref.read(playlistRepositoryProvider);
    final entries = state.added[playlistId];
    if (entries != null) {
      state = state.copyWith(added: {...state.added}..remove(playlistId));
      for (final entry in entries) {
        await playlists.removeEntry(entry);
      }
      return false;
    }
    final made = await playlists.insert(playlistId, songs);
    if (!ref.mounted) return true;
    state = state.copyWith(
      added: {
        ...state.added,
        playlistId: [for (final entry in made) entry.id],
      },
    );
    return true;
  }

  /// Likes or unlikes the song (the Liked songs row, shown for one song
  /// only); returns whether it is liked now.
  Future<bool> toggleLiked() async {
    final songs = _songs;
    if (songs == null || songs.length != 1) return false;
    return ref.read(likeControlsProvider).toggle(songs.single);
  }

  /// "New playlist": makes a playlist named [name] with the songs in it.
  Future<void> createWith(String name) async {
    final songs = _songs;
    if (songs == null) return;
    final made = await ref.read(playlistEditingProvider).create(name: name);
    final entries = await ref
        .read(playlistRepositoryProvider)
        .insert(made.id, songs);
    if (!ref.mounted) return;
    state = state.copyWith(
      added: {
        ...state.added,
        made.id: [for (final entry in entries) entry.id],
      },
    );
  }
}

/// The songs a sheet key ([addToPlaylistSongsKey], or one route id) names;
/// null when it is empty or an id does not parse.
List<MediaId>? addToPlaylistSongsOf(String key) {
  if (key.isEmpty) return null;
  final songs = <MediaId>[];
  for (final part in key.split(addToPlaylistSongSeparator)) {
    final id = MediaId.tryParse(part);
    if (id == null) return null;
    songs.add(id);
  }
  return songs;
}

/// The page that shows [AddToPlaylistSheet] as a modal sheet above
/// everything (the route sits on the root navigator), on the theme's scrim;
/// dragged down or the scrim tapped, it goes back. No slide with reduce
/// motion.
class AddToPlaylistSheetPage extends Page<void> {
  const AddToPlaylistSheetPage({super.key, required this.trackId});

  final String trackId;

  @override
  Route<void> createRoute(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    return ModalBottomSheetRoute<void>(
      settings: this,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      modalBarrierColor: c.scrim,
      barrierLabel: MaterialLocalizations.of(context).scrimLabel,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => AddToPlaylistSheet(trackId: trackId),
    );
  }
}

/// The sheet (`A-S35-AddToPlaylist`): "Add to playlist" and Done; "Find a
/// playlist"; "New playlist"; Liked songs; the playlists, most recently
/// changed first. A row's mark is a circle, ticked (in `text-1`: the
/// accent is not allowed here, design-direction.md §2.2) once the song is
/// in, and its line says "Added"; the change is read out. With several
/// songs ([AddToPlaylistSheet.songs]: an album's or an artist's) a tap adds
/// them all, and Liked songs is not listed.
class AddToPlaylistSheet extends ConsumerWidget {
  const AddToPlaylistSheet({super.key, required String trackId})
    : songs = trackId;

  /// The sheet for several songs, in order.
  AddToPlaylistSheet.songs({super.key, required List<MediaId> ids})
    : songs = addToPlaylistSongsKey(ids);

  /// One `MediaId` value, or several joined by [addToPlaylistSongsKey].
  final String songs;

  /// The rows' height and their sleeve (`min-height: 60px`, 48).
  static const double rowHeight = 60;
  static const double sleeveSize = 48;

  /// The most the sheet takes of the screen's height.
  static const double maxHeightShare = 0.9;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final provider = addToPlaylistControllerProvider(songs);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final found = addToPlaylistSongsOf(songs);
    // Liked songs only for one song (likes are per song).
    final track = found != null && found.length == 1 ? found.single : null;
    final playlists = ref.watch(libraryPlaylistsProvider(LibrarySort.recent));
    final likedCount = track == null
        ? null
        : ref.watch(likedSongsProvider).value?.length;
    final liked =
        track != null && (ref.watch(isLikedProvider(track)).value ?? false);
    final listed = playlists.hasValue
        ? controller.listed(playlists.value!)
        : const <PlaylistSummary>[];

    void announce(String message) => SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    );

    Future<void> toggle(PlaylistSummary summary) async {
      unawaited(HapticFeedback.lightImpact());
      final added = await controller.toggle(summary.playlist.id);
      if (!context.mounted) return;
      announce(
        added
            ? l10n.addToPlaylistAddedTo(summary.playlist.name)
            : l10n.addToPlaylistTakenOut(summary.playlist.name),
      );
    }

    Future<void> toggleLiked() async {
      unawaited(HapticFeedback.lightImpact());
      final now = await controller.toggleLiked();
      if (!context.mounted) return;
      announce(
        now
            ? l10n.addToPlaylistAddedTo(l10n.likedSongs)
            : l10n.addToPlaylistTakenOut(l10n.likedSongs),
      );
    }

    Future<void> newPlaylist() => showLibrarySheet(
      context,
      (sheet) => PlaylistNameSheet(
        title: l10n.playlistNewTitle,
        confirmLabel: l10n.playlistCreate,
        onConfirm: (name) async {
          await controller.createWith(name);
          if (sheet.mounted) Navigator.of(sheet).pop();
          if (context.mounted) announce(l10n.addToPlaylistAddedTo(name));
        },
      ),
    );

    final screen = MediaQuery.sizeOf(context).height;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screen * maxHeightShare),
        child: OffbeatSheet.slivers(
          semanticLabel: l10n.addToPlaylistTitle,
          bottomPadding: math.max(30, MediaQuery.viewPaddingOf(context).bottom),
          header: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  OffbeatSpacing.screenMargin,
                  OffbeatSpacing.s4 - 2,
                  OffbeatSpacing.screenMargin,
                  14 - 2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.addToPlaylistTitle,
                          style: OffbeatType.title.copyWith(color: c.text1),
                        ),
                      ),
                    ),
                    OffbeatPillButton(
                      label: l10n.addToPlaylistDone,
                      variant: OffbeatPillVariant.primary,
                      size: OffbeatPillSize.small,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
              if (found != null)
                OffbeatTextField(
                  hintText: l10n.addToPlaylistFind,
                  textInputAction: TextInputAction.search,
                  onChanged: controller.setQuery,
                ),
              const SizedBox(height: OffbeatSpacing.s8),
            ],
          ),
          slivers: [
            if (found == null)
              SliverToBoxAdapter(
                child: OffbeatEmptyState.error(
                  title: l10n.addToPlaylistGoneTitle,
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: AddToPlaylistNewRow(onPressed: newPlaylist),
              ),
              if (track != null && state.query.trim().isEmpty)
                SliverToBoxAdapter(
                  child: AddToPlaylistRow(
                    title: l10n.likedSongs,
                    subtitle: likedCount == null
                        ? null
                        : l10n.addToPlaylistSongs(likedCount),
                    artwork: likedSongsCover,
                    added: liked,
                    onPressed: () => unawaited(toggleLiked()),
                  ),
                ),
              SliverList.builder(
                itemCount: listed.length,
                itemBuilder: (context, i) {
                  final summary = listed[i];
                  final added = state.added.containsKey(summary.playlist.id);
                  final count = summary.trackCount ?? 0;
                  final cover = summary.playlist.coverPath;
                  return AddToPlaylistRow(
                    key: ValueKey(summary.playlist.id),
                    title: summary.playlist.name,
                    subtitle: added
                        ? l10n.addToPlaylistAdded
                        : l10n.addToPlaylistSongs(count),
                    artwork: cover == null ? null : FileImage(File(cover)),
                    added: added,
                    onPressed: () => unawaited(toggle(summary)),
                  );
                },
              ),
              if (playlists.hasValue &&
                  listed.isEmpty &&
                  state.query.trim().isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      OffbeatSpacing.screenMargin,
                      OffbeatSpacing.s12,
                      OffbeatSpacing.screenMargin,
                      0,
                    ),
                    child: Text(
                      l10n.addToPlaylistNoMatch(state.query.trim()),
                      style: OffbeatType.body.copyWith(color: c.text2),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "New playlist" (`min-height: 60px; padding: 0 20px; margin-top: 8px`):
/// a 48 px `surface-3` square with the plus, then the words in body-l.
class AddToPlaylistNewRow extends StatelessWidget {
  const AddToPlaylistNewRow({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    final l10n = AppLocalizations.of(context);
    return OffbeatPressable(
      onPressed: onPressed,
      semanticLabel: l10n.playlistNewTitle,
      excludeChildSemantics: true,
      builder: (context, states) => AnimatedContainer(
        duration: OffbeatMotion.micro,
        constraints: const BoxConstraints(
          minHeight: AddToPlaylistSheet.rowHeight,
        ),
        color: states.contains(WidgetState.pressed)
            ? colors.pressedSurface
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: OffbeatSpacing.screenMargin,
        ),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: t.surface3,
                borderRadius: BorderRadius.circular(
                  OffbeatRadii.sleeveFor(AddToPlaylistSheet.sleeveSize),
                ),
              ),
              child: SizedBox.square(
                dimension: AddToPlaylistSheet.sleeveSize,
                child: Center(
                  child: OffbeatIcon(
                    OffbeatIcons.plus,
                    size: 22,
                    color: t.text1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: OffbeatSpacing.s12),
            Expanded(
              child: Text(
                l10n.playlistNewTitle,
                style: OffbeatType.bodyL.copyWith(color: t.text1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A playlist row of the sheet (`padding: 0 12px 0 20px`, 60 px): its
/// cover, name and [subtitle] ("Added" once the song is in), then the
/// mark: a circle in `text-3`, or a ticked circle in `text-1`. The whole
/// row is one toggle for screen readers.
class AddToPlaylistRow extends StatelessWidget {
  const AddToPlaylistRow({
    super.key,
    required this.title,
    required this.added,
    required this.onPressed,
    this.subtitle,
    this.artwork,
  });

  final String title;
  final String? subtitle;
  final ImageProvider? artwork;
  final bool added;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ControlColors.of(context);
    final t = colors.tokens;
    return OffbeatPressable(
      onPressed: onPressed,
      selected: added,
      semanticLabel: subtitle == null ? title : '$title, $subtitle',
      excludeChildSemantics: true,
      builder: (context, states) => AnimatedContainer(
        duration: OffbeatMotion.micro,
        constraints: const BoxConstraints(
          minHeight: AddToPlaylistSheet.rowHeight,
        ),
        color: states.contains(WidgetState.pressed)
            ? colors.pressedSurface
            : Colors.transparent,
        padding: const EdgeInsetsDirectional.only(
          start: OffbeatSpacing.screenMargin,
          end: OffbeatSpacing.s12,
        ),
        child: Row(
          children: [
            OffbeatArtwork(
              image: artwork,
              size: AddToPlaylistSheet.sleeveSize,
              placeholderIcon: OffbeatIcons.listMusic,
            ),
            const SizedBox(width: OffbeatSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OffbeatType.bodyL.copyWith(color: t.text1),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      style: OffbeatType.label.copyWith(
                        fontWeight: FontWeight.w400,
                        color: t.text2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox.square(
              dimension: 44,
              child: Center(
                child: OffbeatIcon(
                  added ? OffbeatIcons.circleCheck : OffbeatIcons.circle,
                  size: 24,
                  color: added ? t.text1 : t.text3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
