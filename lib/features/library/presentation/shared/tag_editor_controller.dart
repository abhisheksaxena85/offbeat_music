import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/library_providers.dart';
import '../../domain/media_id.dart';
import '../../domain/tag_override.dart';
import '../../domain/track.dart';
import 'track_info_controller.dart';

part 'tag_editor_controller.g.dart';

// Tag editor (S-53, Studio only; WI-046): what the page reads and the
// form's rules, pure so they are tested without a widget.
// `tag_editor_page.dart` wires it, `studio/studio_tag_editor_view.dart`
// draws it, `data/tag_edits.dart` saves.

/// The song being edited: as it reads now (its edits applied) and as its
/// file has it.
typedef TagEditorSong = ({Track current, Track file});

/// The song [trackId], read once when the editor opens; null when it is not
/// a library song (any more).
@riverpod
Future<TagEditorSong?> tagEditorSong(Ref ref, String trackId) async {
  final id = MediaId.tryParse(trackId);
  if (id == null) return null;
  final tracks = ref.watch(trackRepositoryProvider);
  final current = await tracks.byId(id);
  final file = await tracks.fileTrack(id);
  if (current == null || file == null) return null;
  return (current: current, file: file);
}

/// What is wrong with a field.
enum TagFieldError {
  /// Year: not a whole number from 1 to [TagEditorValues.maxYear].
  year,

  /// Track: not a whole number from 1 to [TagEditorValues.maxTrackNumber].
  trackNumber,
}

/// What the editor's fields and artwork hold.
///
/// Rules: text is trimmed; a field left empty goes back to the file's tag
/// (the field shows that tag as its hint), so nothing is ever blanked;
/// Year and Track take whole numbers (1–9999, 1–999). The artwork is the
/// picture chosen for the song ([artworkPath], already in the app's folder),
/// a photo just picked ([pickedArtwork], copied when saved), or neither
/// (the album's artwork).
final class TagEditorValues {
  const TagEditorValues({
    required this.title,
    required this.artist,
    required this.album,
    required this.year,
    required this.trackNumber,
    this.artworkPath,
    this.pickedArtwork,
  });

  /// The values [track] reads with (the form when it opens; the file's tags
  /// for "Reset to file tags").
  factory TagEditorValues.of(Track track) => TagEditorValues(
    title: track.title,
    artist: track.artist,
    album: track.album,
    year: track.year?.toString() ?? '',
    trackNumber: track.trackNumber?.toString() ?? '',
    artworkPath: track.artworkPath,
  );

  static const int maxYear = 9999;
  static const int maxTrackNumber = 999;

  /// Longest text a name field takes.
  static const int textMaxLength = 200;

  final String title;
  final String artist;
  final String album;
  final String year;
  final String trackNumber;
  final String? artworkPath;
  final String? pickedArtwork;

  /// True when a picture (chosen before or just picked) replaces the
  /// album's artwork.
  bool get hasOwnArtwork => pickedArtwork != null || artworkPath != null;

  /// What is wrong with Year, or null.
  TagFieldError? get yearError =>
      year.trim().isNotEmpty && _number(year, maxYear) == null
      ? TagFieldError.year
      : null;

  /// What is wrong with Track, or null.
  TagFieldError? get trackNumberError =>
      trackNumber.trim().isNotEmpty &&
          _number(trackNumber, maxTrackNumber) == null
      ? TagFieldError.trackNumber
      : null;

  /// True when the values can be saved.
  bool get isValid => yearError == null && trackNumberError == null;

  /// The edits these values make to [file] (`TagOverride.between`: a value
  /// equal to the file's is no edit). Call only when [isValid].
  TagOverride overrideFor(Track file, DateTime at) => TagOverride.between(
    file,
    updatedAt: at,
    title: _text(title) ?? file.title,
    artist: _text(artist) ?? file.artist,
    album: _text(album) ?? file.album,
    year: _number(year, maxYear) ?? file.year,
    trackNumber: _number(trackNumber, maxTrackNumber) ?? file.trackNumber,
    artworkPath: artworkPath,
  );

  /// True when saving would change what [song] reads now.
  bool changes(TagEditorSong song) {
    if (pickedArtwork != null) return true;
    if (!isValid) return false;
    final now = overrideFor(song.file, DateTime.utc(2000)).applyTo(song.file);
    final current = song.current;
    return now.title != current.title ||
        now.artist != current.artist ||
        now.album != current.album ||
        now.year != current.year ||
        now.trackNumber != current.trackNumber ||
        now.artworkPath != current.artworkPath;
  }

  /// True when the values read as the file's tags (nothing to reset).
  bool isFileTags(Track file) =>
      pickedArtwork == null &&
      isValid &&
      overrideFor(file, DateTime.utc(2000)).isEmpty;

  TagEditorValues copyWith({
    String? title,
    String? artist,
    String? album,
    String? year,
    String? trackNumber,
  }) => TagEditorValues(
    title: title ?? this.title,
    artist: artist ?? this.artist,
    album: album ?? this.album,
    year: year ?? this.year,
    trackNumber: trackNumber ?? this.trackNumber,
    artworkPath: artworkPath,
    pickedArtwork: pickedArtwork,
  );

  /// With the photo at [path] just picked.
  TagEditorValues withPicked(String path) => TagEditorValues(
    title: title,
    artist: artist,
    album: album,
    year: year,
    trackNumber: trackNumber,
    artworkPath: artworkPath,
    pickedArtwork: path,
  );

  static String? _text(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  // Digits only (no sign, no spaces inside), 1 to [max].
  static int? _number(String value, int max) {
    final text = value.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(text)) return null;
    final number = int.tryParse(text);
    return number == null || number < 1 || number > max ? null : number;
  }
}

/// The message under a field with [error].
String tagFieldErrorText(TagFieldError error, AppLocalizations l10n) =>
    switch (error) {
      TagFieldError.year => l10n.tagEditorYearInvalid,
      TagFieldError.trackNumber => l10n.tagEditorTrackInvalid,
    };

/// The line at the bottom: the file's name and size ("chai.flac, 28.4 MB");
/// the name alone without a size, null without a name.
String? tagEditorFileLine(Track file, AppLocalizations l10n) {
  final name = file.fileName;
  if (name == null || name.isEmpty) return null;
  final size = file.sizeBytes;
  return size == null || size <= 0
      ? name
      : l10n.tagEditorFile(name, trackInfoSizeText(size, l10n));
}
