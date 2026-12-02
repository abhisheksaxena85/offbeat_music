import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../player/data/queue_providers.dart';
import '../../data/library_providers.dart';
import '../../data/tag_edits.dart';
import '../studio/studio_tag_editor_view.dart';
import 'playlist_editor.dart';
import 'tag_editor_controller.dart';

// The tag editor's wiring (S-53, Studio only; WI-046): the fields, the
// picked photo, saving. `studio/studio_tag_editor_view.dart` draws it.

/// The tag editor (S-53) of the song [trackId], above the shell. Opened from
/// Track options' "Edit tags" (S-34) and Track info's tag button (S-54);
/// always as `…/track/:trackId/tags`, so Close and Save return to what is
/// below it.
///
/// Save stores the edits (`TagEdits`: lists, search, albums and artists
/// follow, ADR-010) and shows them on the song wherever it is queued (Now
/// Playing, the media notification; `QueueControls.refresh`). Photos are
/// picked with the playlist cover's picker (WI-035).
class TagEditorPage extends ConsumerStatefulWidget {
  const TagEditorPage({super.key, required this.trackId, this.clock});

  final String trackId;

  /// When an edit is made; the wall clock by default.
  final DateTime Function()? clock;

  @override
  ConsumerState<TagEditorPage> createState() => _TagEditorPageState();
}

class _TagEditorPageState extends ConsumerState<TagEditorPage> {
  final TagEditorFields _fields = TagEditorFields();
  bool _filled = false;
  String? _artworkPath;
  String? _picked;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _fields.dispose();
    super.dispose();
  }

  TagEditorValues get _values => TagEditorValues(
    title: _fields.title.text,
    artist: _fields.artist.text,
    album: _fields.album.text,
    year: _fields.year.text,
    trackNumber: _fields.trackNumber.text,
    artworkPath: _artworkPath,
    pickedArtwork: _picked,
  );

  void _fill(TagEditorValues values) {
    _fields.fill(values);
    _artworkPath = values.artworkPath;
    _picked = null;
  }

  Future<void> _changeArtwork() async {
    final l10n = AppLocalizations.of(context);
    try {
      final picked = await ref.read(playlistCoverPickerProvider)();
      if (picked == null || !mounted) return;
      setState(() {
        _picked = picked;
        _error = null;
      });
    } on Exception {
      if (mounted) setState(() => _error = l10n.tagEditorArtworkFailed);
    }
  }

  Future<void> _save(TagEditorSong song) async {
    final l10n = AppLocalizations.of(context);
    final values = _values;
    if (_saving || !values.isValid) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final now = (widget.clock ?? DateTime.now)().toUtc();
      final saved = await ref
          .read(tagEditsProvider)
          .save(
            values.overrideFor(song.file, now),
            pickedArtwork: values.pickedArtwork,
          );
      if (saved != null) await ref.read(queueControlsProvider).refresh(saved);
      if (!mounted) return;
      context.pop();
    } on Exception {
      if (mounted) setState(() => _error = l10n.tagEditorSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final song = ref.watch(tagEditorSongProvider(widget.trackId));
    final data = song.value;
    if (data != null && !_filled) {
      _filled = true;
      _fill(TagEditorValues.of(data.current));
    }
    final files = ref.watch(albumArtworkFilesProvider);

    TagEditorFormState? form;
    if (data != null) {
      final values = _values;
      final own = values.pickedArtwork ?? values.artworkPath;
      final yearError = values.yearError;
      final trackError = values.trackNumberError;
      form = TagEditorFormState(
        hints: TagEditorValues.of(data.file),
        artwork: own != null
            ? FileImage(File(own))
            : files == null
            ? null
            : FileImage(files(data.current.albumId)),
        ownArtwork: values.hasOwnArtwork,
        canSave: !_saving && values.isValid && values.changes(data),
        canReset: !_saving && !values.isFileTags(data.file),
        yearError: yearError == null
            ? null
            : tagFieldErrorText(yearError, l10n),
        trackNumberError: trackError == null
            ? null
            : tagFieldErrorText(trackError, l10n),
        fileLine: tagEditorFileLine(data.file, l10n),
        error: _error,
      );
    }

    // Above the shell, so the shell's status-bar style does not reach it:
    // dark icons on Bone, light on Ink (WI-051, audit A5).
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: StudioTagEditorView(
        fields: _fields,
        form: form,
        loading: song.isLoading,
        failed: song.hasError,
        onRetry: () => ref.invalidate(tagEditorSongProvider(widget.trackId)),
        onClose: () => context.pop(),
        onSave: () {
          if (data != null) unawaited(_save(data));
        },
        onChangeArtwork: () => unawaited(_changeArtwork()),
        onReset: () {
          if (data == null) return;
          setState(() => _fill(TagEditorValues.of(data.file)));
        },
        onChanged: () => setState(() {}),
      ),
    );
  }
}
