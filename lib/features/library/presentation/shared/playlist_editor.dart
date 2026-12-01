import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../design/components/controls/buttons.dart';
import '../../../../design/components/controls/text_field.dart';
import '../../../../design/components/music/sheet.dart';
import '../../../../design/icons/offbeat_icons.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/tokens/spacing.dart';
import '../../../../design/tokens/typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../playlists/data/like_providers.dart';
import '../../../playlists/domain/playlist.dart';
import '../../../playlists/domain/playlist_entry.dart';
import '../../../playlists/domain/playlist_repository.dart';

part 'playlist_editor.g.dart';

// New and edit playlist (S-63; WI-035): what both modes save, and Simple's
// name sheet (`A-S63-NewPlaylist`), which Studio also uses where a name is
// all that is needed (Add to playlist's "New playlist"). Studio's full
// editor is `studio/studio_playlist_editor_view.dart`.

/// Picks a picture for a cover and returns its (temporary) path, or null
/// when nothing was picked.
typedef PlaylistCoverPicker = Future<String?> Function();

/// The phone's photo picker (Android's system picker: no permission
/// needed), scaled to at most [PlaylistEditing.coverPixels] a side.
@Riverpod(keepAlive: true)
PlaylistCoverPicker playlistCoverPicker(Ref ref) => () async {
  final picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: PlaylistEditing.coverPixels,
    maxHeight: PlaylistEditing.coverPixels,
    imageQuality: 90,
  );
  return picked?.path;
};

@riverpod
PlaylistEditing playlistEditing(Ref ref) => PlaylistEditing(
  ref.watch(playlistRepositoryProvider),
  ref.watch(playlistCoverStoreProvider),
);

/// Creates and edits app playlists: names are trimmed and may not be
/// blank; a description of only spaces is none; a picked cover is copied
/// into the cover store and the one it replaces is deleted.
final class PlaylistEditing {
  PlaylistEditing(this._playlists, this._covers);

  final PlaylistRepository _playlists;
  final PlaylistCoverStore _covers;

  /// Longest name and description the fields take.
  static const int nameMaxLength = 100;
  static const int descriptionMaxLength = 300;

  /// The largest side a picked cover is scaled to.
  static const double coverPixels = 1200;

  /// [text] as a name: trimmed; null when blank.
  static String? nameOf(String text) {
    final name = text.trim();
    return name.isEmpty ? null : name;
  }

  static String? _descriptionOf(String? text) {
    final description = text?.trim();
    return description == null || description.isEmpty ? null : description;
  }

  /// Creates a playlist named [name] (trimmed), with [description] and the
  /// picture at [pickedCover] as its cover. Throws [ArgumentError] for a
  /// blank name.
  Future<Playlist> create({
    required String name,
    String? description,
    String? pickedCover,
  }) async {
    final cleanName = nameOf(name);
    if (cleanName == null) {
      throw ArgumentError.value(name, 'name', 'Blank');
    }
    final cover = pickedCover == null ? null : await _covers.keep(pickedCover);
    return _playlists.create(
      name: cleanName,
      description: _descriptionOf(description),
      coverPath: cover,
    );
  }

  /// Saves [name] (and, when given, [description]) for [playlist], and the
  /// picture at [pickedCover] as its new cover (its old one is deleted).
  /// Returns the stored playlist, or null when it is gone. Throws
  /// [ArgumentError] for a blank name.
  Future<Playlist?> save(
    Playlist playlist, {
    required String name,
    String? description,
    bool keepDescription = false,
    String? pickedCover,
  }) async {
    final cleanName = nameOf(name);
    if (cleanName == null) {
      throw ArgumentError.value(name, 'name', 'Blank');
    }
    final cover = pickedCover == null
        ? playlist.coverPath
        : await _covers.keep(pickedCover);
    final saved = await _playlists.update(
      Playlist(
        id: playlist.id,
        name: cleanName,
        description: keepDescription
            ? playlist.description
            : _descriptionOf(description),
        coverPath: cover,
        isSmart: playlist.isSmart,
        createdAt: playlist.createdAt,
        updatedAt: playlist.updatedAt,
      ),
    );
    if (saved == null) {
      if (pickedCover != null) await _covers.discard(cover);
      return null;
    }
    if (pickedCover != null) await _covers.discard(playlist.coverPath);
    return saved;
  }
}

/// A deleted playlist with its entries, kept so "Undo" can put it back.
final class DeletedPlaylist {
  const DeletedPlaylist(this.playlist, this.entries);

  final Playlist playlist;
  final List<PlaylistEntry> entries;
}

/// Deleting with undo (WI-035): [PlaylistEditing.delete] keeps what
/// [PlaylistEditing.restore] needs; the cover file stays until
/// [PlaylistEditing.forget] (the undo bar went without Undo).
extension PlaylistDeleting on PlaylistEditing {
  /// Deletes [playlist] (its entries go with it) and returns it with its
  /// entries; null when it was already gone.
  Future<DeletedPlaylist?> delete(Playlist playlist) async {
    final entries = await _playlists.entries(playlist.id);
    final deleted = await _playlists.delete(playlist.id);
    return deleted ? DeletedPlaylist(playlist, entries) : null;
  }

  /// Puts [deleted] back with its id, so its pins and plays find it again.
  Future<void> restore(DeletedPlaylist deleted) =>
      _playlists.restore(deleted.playlist, deleted.entries);

  /// The delete is final: removes the cover file it kept for Undo.
  Future<void> forget(DeletedPlaylist deleted) =>
      _covers.discard(deleted.playlist.coverPath);
}

/// The name sheet (`A-S63-NewPlaylist`): [title] in title type, the name
/// field with the list icon (focused, the accent outline), then Cancel and
/// [confirmLabel] side by side, 52 px. [confirmLabel] is off while the name
/// is blank; the keyboard's done key confirms too. [onConfirm] gets the
/// trimmed name and closes the sheet when it completes.
class PlaylistNameSheet extends StatefulWidget {
  const PlaylistNameSheet({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.onConfirm,
    this.initialName = '',
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final Future<void> Function(String name) onConfirm;

  /// Space between the field and the buttons (`padding: 16px 20px 0`).
  static const double buttonsTop = OffbeatSpacing.s16;

  /// The artboard's space under the buttons (`pb: 40`).
  static const double bottomPadding = 40;

  @override
  State<PlaylistNameSheet> createState() => _PlaylistNameSheetState();
}

class _PlaylistNameSheetState extends State<PlaylistNameSheet> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initialName,
  )..addListener(_changed);
  bool _saving = false;

  void _changed() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canConfirm =>
      !_saving && PlaylistEditing.nameOf(_name.text) != null;

  Future<void> _confirm() async {
    final name = PlaylistEditing.nameOf(_name.text);
    if (name == null || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.onConfirm(name);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<OffbeatColors>()!;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: OffbeatSheet(
        semanticLabel: widget.title,
        bottomPadding: PlaylistNameSheet.bottomPadding,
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
              widget.title,
              style: OffbeatType.title.copyWith(color: c.text1),
            ),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PlaylistNameField(
              controller: _name,
              onSubmitted: (_) => _confirm(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                OffbeatSpacing.screenMargin,
                PlaylistNameSheet.buttonsTop,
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
                      label: widget.confirmLabel,
                      variant: OffbeatPillVariant.primary,
                      onPressed: _canConfirm ? _confirm : null,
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

/// The name field of the name sheet: the list icon, "Playlist name",
/// focused when it shows, at most [PlaylistEditing.nameMaxLength] letters.
class PlaylistNameField extends StatelessWidget {
  const PlaylistNameField({
    super.key,
    required this.controller,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _MaxLength(
      controller: controller,
      child: OffbeatTextField(
        hintText: l10n.playlistNameHint,
        icon: OffbeatIcons.listMusic,
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: onSubmitted,
      ),
    );
  }
}

/// Keeps [controller]'s text at most [PlaylistEditing.nameMaxLength] long
/// (the design's field has no counter, so longer text is cut as typed).
class _MaxLength extends StatefulWidget {
  const _MaxLength({required this.controller, required this.child});

  final TextEditingController controller;
  final Widget child;

  @override
  State<_MaxLength> createState() => _MaxLengthState();
}

class _MaxLengthState extends State<_MaxLength> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_clip);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_clip);
    super.dispose();
  }

  void _clip() {
    final value = widget.controller.value;
    const max = PlaylistEditing.nameMaxLength;
    if (value.text.characters.length <= max) return;
    final text = value.text.characters.take(max).toString();
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
