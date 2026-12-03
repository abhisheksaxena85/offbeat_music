import '../../../../l10n/app_localizations.dart';

/// The artist [name] as screens show it (BUG-010): "Unknown artist" when
/// it is missing or blank. A missing artist tag is stored blank (WI-022,
/// `trackFromMediaStore`), so every screen that shows an artist's name (a
/// song's, an album's or an artist's own) goes through this. The queue
/// items the media notification and widgets show get the same text
/// (`OffbeatMediaItems.fromTrack`).
String displayArtist(String? name, AppLocalizations l10n) =>
    isBlankArtist(name) ? l10n.unknownArtist : name!;

/// Whether [name] is a missing artist tag (null, empty or only spaces).
bool isBlankArtist(String? name) => name == null || name.trim().isEmpty;
