import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_table.dart';
import '../../../../design/components/controls/top_bar.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../playlists/domain/playlist.dart';
import '../../../settings/domain/settings_values.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../studio/studio_playlist_editor_view.dart';
import 'playlist_controller.dart';
import 'playlist_editor.dart';
import 'playlist_parts.dart';

// New / Edit playlist as routes (S-63; WI-035): `new-playlist` and
// `playlist/:playlistId/edit` below a tab. Studio's is the full editor;
// Simple's is the name sheet (the Library opens it as a sheet; this page
// shows it when the route is reached otherwise, e.g. switching from
// Studio's editor).

/// The location of the playlist [playlistId] below [base].
String playlistLocation(String base, int playlistId) =>
    ShellScreens.playlist.locationUnder(base, {'playlistId': '$playlistId'});

/// New playlist (no [playlistId]) or Edit playlist, opened below [base]
/// (for Edit: the playlist's own location). Creating goes on to the new
/// playlist (in place of this screen); saving or closing goes back.
class PlaylistEditorPage extends ConsumerWidget {
  const PlaylistEditorPage({
    super.key,
    required this.mode,
    required this.base,
    this.playlistId,
  });

  final AppMode mode;

  /// Where the screen was opened: the tab (`/x/library`) for New, the
  /// playlist (`/x/library/playlist/7`) for Edit.
  final String base;

  /// The playlist being edited (the route's id); null for New.
  final String? playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = playlistId;
    if (id == null) return _Editor(mode: mode, base: base, content: null);
    final content = ref.watch(playlistControllerProvider(id));
    final value = content.value;
    final c = Theme.of(context).extension<OffbeatColors>()!;
    if (value == null || value.subject is! AppPlaylistSubject) {
      // Loading, failed, gone, or not an app playlist: nothing to edit.
      return ColoredBox(
        color: c.bg,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
              sliver: SliverToBoxAdapter(
                child: OffbeatTopBar(onBack: () => context.pop()),
              ),
            ),
            ...playlistStatusSlivers(
              context,
              content.hasValue && value?.subject is! AppPlaylistSubject
                  ? const AsyncData(null)
                  : content,
              _retryActions(
                () => ref.invalidate(playlistControllerProvider(id)),
              ),
              isMix: false,
            ),
          ],
        ),
      );
    }
    return _Editor(key: ValueKey(id), mode: mode, base: base, content: value);
  }
}

PlaylistActions _retryActions(VoidCallback retry) => PlaylistActions(
  onBack: () {},
  onPlay: () {},
  onShuffle: () {},
  onPlayAt: (_) {},
  onTrackOptions: (_) {},
  onSort: () {},
  onMove: (_, _) {},
  onRemove: (_) {},
  onRetry: retry,
);

class _Editor extends ConsumerStatefulWidget {
  const _Editor({
    super.key,
    required this.mode,
    required this.base,
    required this.content,
  });

  final AppMode mode;
  final String base;

  /// The playlist being edited, with its songs (for the mosaic); null for
  /// New.
  final PlaylistContent? content;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final Playlist? _playlist = switch (widget.content?.subject) {
    AppPlaylistSubject(:final playlist) => playlist,
    _ => null,
  };
  late final TextEditingController _name = TextEditingController(
    text: _playlist?.name ?? '',
  )..addListener(_changed);
  late final TextEditingController _description = TextEditingController(
    text: _playlist?.description ?? '',
  );
  String? _pickedCover;
  bool _saving = false;
  String? _error;

  void _changed() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _canSave => !_saving && PlaylistEditing.nameOf(_name.text) != null;

  Future<void> _changeCover() async {
    final l10n = AppLocalizations.of(context);
    try {
      final picked = await ref.read(playlistCoverPickerProvider)();
      if (picked == null || !mounted) return;
      setState(() {
        _pickedCover = picked;
        _error = null;
      });
    } on Exception {
      if (mounted) setState(() => _error = l10n.playlistCoverFailed);
    }
  }

  /// Studio's Create / Save, and Simple's name sheet's confirm.
  Future<void> _save({String? name}) async {
    final l10n = AppLocalizations.of(context);
    final editing = ref.read(playlistEditingProvider);
    final playlist = _playlist;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (playlist == null) {
        final made = await editing.create(
          name: name ?? _name.text,
          description: widget.mode == AppMode.studio ? _description.text : null,
          pickedCover: _pickedCover,
        );
        if (!mounted) return;
        context.pushReplacement(playlistLocation(widget.base, made.id));
      } else {
        await editing.save(
          playlist,
          name: name ?? _name.text,
          description: _description.text,
          keepDescription: widget.mode == AppMode.simple,
          pickedCover: _pickedCover,
        );
        if (!mounted) return;
        context.pop();
      }
    } on Exception {
      if (mounted) setState(() => _error = l10n.playlistSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final editing = _playlist != null;
    if (widget.mode == AppMode.simple) {
      final c = Theme.of(context).extension<OffbeatColors>()!;
      return ColoredBox(
        color: c.bg,
        child: Column(
          children: [
            SizedBox(height: MediaQuery.paddingOf(context).top),
            OffbeatTopBar(onBack: () => context.pop()),
            // Under the bar, not at the bottom: the dock floats there.
            PlaylistNameSheet(
              title: editing ? l10n.playlistRenameTitle : l10n.playlistNewTitle,
              confirmLabel: editing ? l10n.playlistSave : l10n.playlistCreate,
              initialName: _playlist?.name ?? '',
              onConfirm: (name) => _save(name: name),
            ),
            const Spacer(),
          ],
        ),
      );
    }
    final files = ref.watch(albumArtworkFilesProvider);
    ImageProvider? artworkOf(MediaId albumId, {bool large = false}) =>
        files == null ? null : FileImage(files(albumId, large: large));
    final picked = _pickedCover;
    final content = widget.content;
    final chosen = picked != null
        ? FileImage(File(picked))
        : content == null
        ? null
        : playlistChosenCover(content);
    final cover = content == null
        ? PlaylistCover(
            size: StudioPlaylistEditorView.coverSize,
            image: chosen,
            sleeves: const [],
            semanticLabel: l10n.playlistCoverNew,
          )
        : playlistCoverFor(
            content,
            size: StudioPlaylistEditorView.coverSize,
            chosen: chosen,
            artworkOf: artworkOf,
            l10n: l10n,
          );
    return StudioPlaylistEditorView(
      editing: editing,
      cover: cover,
      coverIsMosaic: chosen == null,
      name: _name,
      description: _description,
      canSave: _canSave,
      error: _error,
      onClose: () => context.pop(),
      onSave: () => unawaited(_save()),
      onChangeCover: () => unawaited(_changeCover()),
    );
  }
}
