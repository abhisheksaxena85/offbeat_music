import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../design/components/music/track_time.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../history/presentation/shared/history_controller.dart';
import '../../data/library_providers.dart';
import '../../domain/folder_tree.dart';
import '../../domain/media_id.dart';
import '../../domain/replay_gain.dart';
import '../../domain/track.dart';
import 'album_quality.dart';
import 'folders_parts.dart';
import 'display_names.dart';

part 'track_info_controller.g.dart';

// Track info (S-54, Studio only; WI-046): what the page reads and how each
// value is written. Pure formatting below the provider, so it is tested
// without a widget. `track_info_page.dart` wires it,
// `studio/studio_track_info_view.dart` draws it.

/// The song [trackId] with its tag edits applied, kept up to date (a tag
/// edit shows at once); null when it is not a library song (any more).
@riverpod
Stream<Track?> trackInfoTrack(Ref ref, String trackId) {
  final id = MediaId.tryParse(trackId);
  if (id == null) return Stream.value(null);
  return ref.watch(trackRepositoryProvider).watchById(id);
}

/// One line of a group: a name at the left, its value at the right.
final class TrackInfoEntry {
  const TrackInfoEntry(this.label, this.value);

  final String label;
  final String value;

  @override
  bool operator ==(Object other) =>
      other is TrackInfoEntry && other.label == label && other.value == value;

  @override
  int get hashCode => Object.hash(label, value);

  @override
  String toString() => '$label: $value';
}

/// What Track info shows, written out: the header and three groups. A
/// value the library does not know is left out (its line is not shown); a
/// group with no lines is not shown either.
final class TrackInfoViewData {
  const TrackInfoViewData({
    required this.title,
    required this.subtitle,
    required this.file,
    required this.credits,
    required this.listening,
  });

  /// The song's title.
  final String title;

  /// "Artist, Album".
  final String subtitle;

  /// Format, Bitrate, Length, Size, Location, ReplayGain.
  final List<TrackInfoEntry> file;

  /// Album artist, Genre, Track, Released: what the file's tags say.
  final List<TrackInfoEntry> credits;

  /// Plays, Last played, Added.
  final List<TrackInfoEntry> listening;

  /// [track]'s details as the page writes them. [plays] and [lastPlayed]
  /// come from the play history; [today] is local midnight (for "Today").
  factory TrackInfoViewData.of(
    Track track, {
    required int plays,
    required DateTime? lastPlayed,
    required DateTime today,
    required AppLocalizations l10n,
  }) {
    final locale = l10n.localeName;
    final format = trackInfoFormat(track, l10n);
    final bitrate = trackInfoBitrate(track.bitrate, l10n);
    final size = track.sizeBytes;
    final location = trackInfoLocation(track, l10n);
    final gain = trackInfoReplayGain(track.replayGain, l10n);
    final albumArtist = track.albumArtist?.trim();
    final genre = track.genre?.trim();
    final number = trackInfoTrackNumber(track, l10n);
    final year = track.year;
    return TrackInfoViewData(
      title: track.title,
      subtitle: l10n.trackInfoSubtitle(
        displayArtist(track.artist, l10n),
        track.album,
      ),
      file: [
        if (format != null) TrackInfoEntry(l10n.trackInfoFormat, format),
        if (bitrate != null) TrackInfoEntry(l10n.trackInfoBitrate, bitrate),
        if (track.duration > Duration.zero)
          TrackInfoEntry(l10n.trackInfoLength, formatTrackTime(track.duration)),
        if (size != null && size > 0)
          TrackInfoEntry(l10n.trackInfoSize, trackInfoSizeText(size, l10n)),
        if (location != null) TrackInfoEntry(l10n.trackInfoLocation, location),
        if (gain != null) TrackInfoEntry(l10n.trackInfoReplayGain, gain),
      ],
      credits: [
        if (albumArtist != null &&
            albumArtist.isNotEmpty &&
            albumArtist != track.artist)
          TrackInfoEntry(l10n.trackInfoAlbumArtist, albumArtist),
        if (genre != null && genre.isNotEmpty)
          TrackInfoEntry(l10n.trackInfoGenre, genre),
        if (number != null) TrackInfoEntry(l10n.trackInfoTrack, number),
        if (year != null && year > 0)
          TrackInfoEntry(l10n.trackInfoReleased, '$year'),
      ],
      listening: [
        TrackInfoEntry(
          l10n.trackInfoPlays,
          NumberFormat.decimalPattern(locale).format(plays),
        ),
        if (lastPlayed != null)
          TrackInfoEntry(
            l10n.trackInfoLastPlayed,
            trackInfoLastPlayedText(lastPlayed, today, l10n),
          ),
        TrackInfoEntry(
          l10n.trackInfoAdded,
          DateFormat('d MMMM y', locale).format(track.dateAdded.toLocal()),
        ),
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TrackInfoViewData &&
      other.title == title &&
      other.subtitle == subtitle &&
      _sameEntries(other.file, file) &&
      _sameEntries(other.credits, credits) &&
      _sameEntries(other.listening, listening);

  @override
  int get hashCode => Object.hash(
    title,
    subtitle,
    Object.hashAll(file),
    Object.hashAll(credits),
    Object.hashAll(listening),
  );
}

bool _sameEntries(List<TrackInfoEntry> a, List<TrackInfoEntry> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// "Format": the format's name and what its samples are, as the artboard
/// writes it: "FLAC, 24-bit / 96 kHz" (a lossless file: bit depth and
/// sample rate), "MP3, 44.1 kHz" (lossy: the sample rate; the bitrate has
/// its own line). A format the app does not name goes by the file's
/// extension ("MKA"); null when neither is known.
String? trackInfoFormat(Track track, AppLocalizations l10n) {
  final format = AudioFormat.ofMimeType(track.mimeType);
  final name = format?.label ?? _extensionOf(track.fileName);
  if (name == null) return null;
  final bits = track.bitsPerSample;
  final depth = format != null && format.lossless && bits != null && bits > 0
      ? l10n.trackInfoBitDepth(bits)
      : null;
  final rate = track.sampleRate;
  final sampleRate = rate != null && rate > 0
      ? l10n.trackInfoSampleRate(_khz(rate, l10n.localeName))
      : null;
  final quality = switch ((depth, sampleRate)) {
    (final String d, final String r) => l10n.trackInfoQuality(d, r),
    (final String d, null) => d,
    (null, final String r) => r,
    (null, null) => null,
  };
  return quality == null ? name : l10n.trackInfoFormatWith(name, quality);
}

/// The file name's extension in capitals ("song.mka" → "MKA"); null when
/// there is none.
String? _extensionOf(String? fileName) {
  if (fileName == null) return null;
  final dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot == fileName.length - 1) return null;
  return fileName.substring(dot + 1).toUpperCase();
}

/// Hertz as kilohertz, with a decimal only when it has one: 96000 → "96",
/// 44100 → "44.1", 88200 → "88.2".
String _khz(int hertz, String locale) =>
    NumberFormat('0.#', locale).format(hertz / 1000);

/// "Bitrate": bits per second in whole kbps ("2,812 kbps"); null when not
/// known.
String? trackInfoBitrate(int? bitsPerSecond, AppLocalizations l10n) {
  if (bitsPerSecond == null || bitsPerSecond <= 0) return null;
  final kbps = (bitsPerSecond / 1000).round();
  return l10n.trackInfoKbps(
    NumberFormat.decimalPattern(l10n.localeName).format(kbps),
  );
}

/// "Size" in decimal units as Android writes them, with one decimal under
/// 100: "78.2 MB", "1.2 GB", "820 KB".
String trackInfoSizeText(int bytes, AppLocalizations l10n) {
  String number(double value) => NumberFormat(
    value >= 100 ? '#,##0' : '#,##0.0',
    l10n.localeName,
  ).format(value);
  const kilo = 1000;
  const mega = kilo * kilo;
  const giga = mega * kilo;
  if (bytes >= giga) return l10n.trackInfoSizeGb(number(bytes / giga));
  if (bytes >= mega) return l10n.trackInfoSizeMb(number(bytes / mega));
  return l10n.trackInfoSizeKb(
    NumberFormat('#,##0', l10n.localeName).format((bytes / kilo).ceil()),
  );
}

/// "Location": where the file is, folder by folder and then its name
/// ("Music / Mira Solanke / Low Tide Radio / salt-in-the-wiring.flac").
/// The phone's own storage is not named; a memory card is ("SD card /
/// Music / …"). Null when neither the folder nor the name is known.
String? trackInfoLocation(Track track, AppLocalizations l10n) {
  final folder = track.folderPath;
  final segments = <String>[];
  if (folder != null && folder.isNotEmpty) {
    final parts = folder.split('/').where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty) {
      final volume = parts.first;
      if (volume != StorageVolume.internalId) {
        segments.add(
          storageVolumeName(StorageVolume.of(volume, [volume]), l10n),
        );
      }
      segments.addAll(parts.skip(1));
    }
  }
  final name = track.fileName;
  if (name != null && name.isNotEmpty) segments.add(name);
  return segments.isEmpty ? null : segments.join(' / ');
}

/// "ReplayGain" (WI-042): the track and album gains the file's tags carry
/// ("Track −6.5 dB, album −7.1 dB"); null when it has none.
String? trackInfoReplayGain(ReplayGain gain, AppLocalizations l10n) {
  String db(double value) {
    final text = NumberFormat('0.0', l10n.localeName).format(value.abs());
    return value < 0
        ? l10n.trackInfoGainDown(text)
        : l10n.trackInfoGainUp(text);
  }

  final track = gain.trackGainDb;
  final album = gain.albumGainDb;
  return switch ((track, album)) {
    (final double t, final double a) => l10n.trackInfoReplayGainBoth(
      db(t),
      db(a),
    ),
    (final double t, null) => l10n.trackInfoReplayGainTrack(db(t)),
    (null, final double a) => l10n.trackInfoReplayGainAlbum(db(a)),
    (null, null) => null,
  };
}

/// "Track": its number, with the disc when the album has more than one
/// ("Disc 2, track 7"); null when the tags give no number.
String? trackInfoTrackNumber(Track track, AppLocalizations l10n) {
  final number = track.trackNumber;
  if (number == null || number <= 0) return null;
  final disc = track.discNumber;
  return disc != null && disc > 1
      ? l10n.trackInfoDiscTrack(disc, number)
      : '$number';
}

/// "Last played": the day as History heads it and the time ("Today, 9:42
/// pm", "Monday, 8:05 am", "12 November, 7:30 pm"), in local time.
String trackInfoLastPlayedText(
  DateTime playedAt,
  DateTime today,
  AppLocalizations l10n,
) {
  final local = playedAt.toLocal();
  final day = DateTime(local.year, local.month, local.day);
  return l10n.trackInfoDayTime(
    historyDayLabel(day, today, l10n),
    historyTimeLabel(playedAt, l10n),
  );
}
