// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Offbeat';

  @override
  String get routeNotFoundTitle => 'Page not found';

  @override
  String routeNotFoundBody(String location) {
    return 'There is nothing at $location.';
  }

  @override
  String get controlBack => 'Back';

  @override
  String get modeSwitchLabel => 'Mode';

  @override
  String get modeSimple => 'Simple';

  @override
  String get modeStudio => 'Studio';

  @override
  String modeSwitchTo(String mode) {
    return 'Switch to $mode mode';
  }

  @override
  String get trackNowPlaying => 'Now playing';

  @override
  String trackMoreOptions(String title) {
    return 'More options for $title';
  }

  @override
  String get seekLabel => 'Position in track';

  @override
  String seekValue(String elapsed, String total) {
    return '$elapsed of $total';
  }

  @override
  String discOpenPlayer(String title, String artist) {
    return 'Open player. $title by $artist';
  }

  @override
  String get emptyLibraryTitle => 'Nothing here yet';

  @override
  String get emptyLibraryBody =>
      'Songs you save, or copy onto this phone, show up here.';

  @override
  String get emptyLibraryFind => 'Find something to play';

  @override
  String get emptyLibraryScan => 'Scan this phone';

  @override
  String get errorStateTitle => 'Something went wrong';

  @override
  String get errorStateBody =>
      'Offbeat couldn\'t load this. Try again, or restart the app if it keeps happening.';

  @override
  String get errorStateRetry => 'Try again';

  @override
  String get playbackChannelName => 'Playback';

  @override
  String get playbackChannelDescription => 'What\'s playing, with controls';

  @override
  String get launchLabel => 'Offbeat';

  @override
  String get welcomeTitle => 'Just press play.';

  @override
  String get welcomeBody =>
      'Offbeat keeps the screen quiet so the music does the talking. The colours come from whatever you put on.';

  @override
  String get welcomeGetStarted => 'Get started';

  @override
  String get chooseModeTitle => 'Simple or Studio?';

  @override
  String get chooseModeBody =>
      'Choose a mode to start. You can switch any time in Settings.';

  @override
  String get chooseModeSimpleSentence =>
      'Play, search and your library. Nothing else in the way.';

  @override
  String get chooseModeStudioSentence =>
      'All of Simple, plus an equalizer, stats and more tools.';

  @override
  String get musicAccessTitle => 'Let Offbeat find your music';

  @override
  String get musicAccessBody =>
      'Offbeat reads the songs stored on this phone so you can play them here. Nothing leaves your phone.';

  @override
  String get musicAccessPointLibrary =>
      'Songs, albums and playlists appear in your Library';

  @override
  String get musicAccessPointNewFiles =>
      'New files are picked up when you add them';

  @override
  String get musicAccessPointSettings =>
      'You can change this in Settings at any time';

  @override
  String get musicAccessAllow => 'Allow access';

  @override
  String get musicAccessNotNow => 'Not now';

  @override
  String get musicAccessDeniedTitle => 'No access to your music';

  @override
  String get musicAccessDeniedBody =>
      'Offbeat can\'t read the songs on this phone. Open settings, choose Permissions, and allow Music and audio.';

  @override
  String get musicAccessOpenSettings => 'Open settings';

  @override
  String get musicAccessScanTitle => 'Finding your music';

  @override
  String get musicAccessScanProgress => 'Scan progress';

  @override
  String musicAccessScanCountSoFar(int songs, int albums) {
    final intl.NumberFormat songsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String songsString = songsNumberFormat.format(songs);
    final intl.NumberFormat albumsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String albumsString = albumsNumberFormat.format(albums);

    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songsString songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      albums,
      locale: localeName,
      other: '$albumsString albums',
      one: '1 album',
    );
    return '$_temp0 in $_temp1 so far';
  }

  @override
  String musicAccessScanCount(int songs, int albums) {
    final intl.NumberFormat songsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String songsString = songsNumberFormat.format(songs);
    final intl.NumberFormat albumsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String albumsString = albumsNumberFormat.format(albums);

    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songsString songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      albums,
      locale: localeName,
      other: '$albumsString albums',
      one: '1 album',
    );
    return '$_temp0 in $_temp1';
  }

  @override
  String get musicAccessContinue => 'Continue';

  @override
  String get dockLabel => 'Main';

  @override
  String get dockNowPlaying => 'Now playing';

  @override
  String get tabHome => 'Home';

  @override
  String get tabSearch => 'Search';

  @override
  String get tabLibrary => 'Library';

  @override
  String get tabStudio => 'Studio';

  @override
  String get tabYou => 'You';

  @override
  String get controlPlay => 'Play';

  @override
  String get controlPause => 'Pause';

  @override
  String get controlPreviousTrack => 'Previous track';

  @override
  String get controlNextTrack => 'Next track';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeSettings => 'Settings';

  @override
  String get homeRecentlyAdded => 'Recently added';

  @override
  String get homeRecentlyPlayed => 'Recently played';

  @override
  String get likedSongs => 'Liked songs';

  @override
  String get homeHistory => 'History';

  @override
  String get homeMoodForYou => 'For you';

  @override
  String get homeMoodFocus => 'Focus';

  @override
  String get homeMoodEnergy => 'Energy';

  @override
  String get homeMoodUnwind => 'Unwind';

  @override
  String get homeMoodCommute => 'Commute';

  @override
  String get homeDailyMixes => 'Daily mixes';

  @override
  String homeGenreMix(String genre) {
    return '$genre mix';
  }

  @override
  String homeLibraryMix(int number) {
    return 'Daily mix $number';
  }

  @override
  String homeMixArtistsTwo(String first, String second) {
    return '$first and $second';
  }

  @override
  String homeMixArtistsMore(String first, String second) {
    return '$first, $second and more';
  }

  @override
  String get homeNewForYou => 'New for you';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeSeeAllNewForYou => 'See all albums, newest first';

  @override
  String homeListenedHoursMinutes(int hours, int minutes) {
    return '$hours hr $minutes min';
  }

  @override
  String homeListenedHours(int hours) {
    return '$hours hr';
  }

  @override
  String homeListenedMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String homeStatsThisWeek(String duration) {
    return '$duration this week';
  }

  @override
  String homeStatsMostly(String artist) {
    return 'Mostly $artist. See your listening stats';
  }

  @override
  String get homeStatsSee => 'See your listening stats';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchFieldHint => 'Songs, artists or a lyric';

  @override
  String get searchFieldLabel => 'Search';

  @override
  String get searchRecent => 'Recent';

  @override
  String get searchClearRecent => 'Clear';

  @override
  String get searchClearRecentLabel => 'Clear recent searches';

  @override
  String get searchBrowse => 'Browse';

  @override
  String get searchBack => 'Back to search';

  @override
  String get searchClear => 'Clear search';

  @override
  String get searchTopResult => 'Top result';

  @override
  String get searchSongs => 'Songs';

  @override
  String get searchInTheLyrics => 'In the lyrics';

  @override
  String get searchArtists => 'Artists';

  @override
  String get searchAlbums => 'Albums';

  @override
  String get searchPlaylists => 'Playlists';

  @override
  String get searchArtist => 'Artist';

  @override
  String get searchPlaylist => 'Playlist';

  @override
  String get searchDidYouMean => 'Did you mean';

  @override
  String get searchTipSpelling => 'Check the spelling';

  @override
  String get searchTipLyric => 'Try a line from the song';

  @override
  String get searchTipArtistAlbum => 'Search by artist or album';

  @override
  String searchRemoveRecent(String query) {
    return 'Remove $query from recent searches';
  }

  @override
  String searchAlbumBy(String artist) {
    return 'Album by $artist';
  }

  @override
  String searchSongBy(String artist) {
    return 'Song by $artist';
  }

  @override
  String searchPlayResult(String title) {
    return 'Play $title';
  }

  @override
  String searchNoMatches(String query) {
    return 'No matches for “$query”';
  }

  @override
  String searchPlaylistSongs(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Playlist, $countString songs',
      one: 'Playlist, 1 song',
    );
    return '$_temp0';
  }

  @override
  String get searchFilterAll => 'All';

  @override
  String get searchFilterLyrics => 'Lyrics';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryNewPlaylist => 'New playlist';

  @override
  String get librarySort => 'Sort';

  @override
  String get libraryShowAsGrid => 'Show as grid';

  @override
  String get libraryPlaylists => 'Playlists';

  @override
  String get libraryAlbums => 'Albums';

  @override
  String get libraryArtists => 'Artists';

  @override
  String get librarySongs => 'Songs';

  @override
  String get libraryFolders => 'Folders';

  @override
  String get libraryPinned => 'Pinned';

  @override
  String libraryPlaylistSongs(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Playlist, $countString songs',
      one: 'Playlist, 1 song',
    );
    return '$_temp0';
  }

  @override
  String get librarySmartPlaylist => 'Smart playlist';

  @override
  String libraryAlbumBy(String artist) {
    return 'Album by $artist';
  }

  @override
  String get unknownArtist => 'Unknown artist';

  @override
  String libraryArtistSongs(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Artist, $countString songs',
      one: 'Artist, 1 song',
    );
    return '$_temp0';
  }

  @override
  String get librarySortTitle => 'Sort by';

  @override
  String get librarySortRecent => 'Recent';

  @override
  String get librarySortAlphabetical => 'A to Z';

  @override
  String get librarySortArtist => 'Artist';

  @override
  String get librarySortDateAdded => 'Date added';

  @override
  String get libraryOptions => 'Options';

  @override
  String get libraryClose => 'Close';

  @override
  String get libraryPin => 'Pin';

  @override
  String get libraryUnpin => 'Unpin';

  @override
  String libraryPinnedAnnouncement(String title) {
    return 'Pinned $title';
  }

  @override
  String libraryUnpinnedAnnouncement(String title) {
    return 'Unpinned $title';
  }

  @override
  String get libraryEmptyNoAccessBody =>
      'Allow Offbeat to read the songs on this phone, and they show up here.';

  @override
  String get libraryScanning => 'Scanning this phone…';

  @override
  String albumCover(String title) {
    return 'Album cover: $title';
  }

  @override
  String get albumPlay => 'Play';

  @override
  String get albumShuffle => 'Shuffle';

  @override
  String albumDetails(String year, int songs, String length) {
    final intl.NumberFormat songsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String songsString = songsNumberFormat.format(songs);

    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songsString songs',
      one: '1 song',
    );
    return '$year, $_temp0, $length';
  }

  @override
  String albumDetailsNoYear(int songs, String length) {
    final intl.NumberFormat songsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String songsString = songsNumberFormat.format(songs);

    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songsString songs',
      one: '1 song',
    );
    return '$_temp0, $length';
  }

  @override
  String albumLengthMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String albumLengthHours(int hours) {
    return '$hours hr';
  }

  @override
  String albumLengthHoursMinutes(int hours, int minutes) {
    return '$hours hr $minutes min';
  }

  @override
  String get albumGoneTitle => 'This album isn\'t here any more';

  @override
  String get albumGoneBody => 'Its songs are no longer on this phone.';

  @override
  String albumQualityBitDepth(String format, int bits) {
    return '$format $bits-bit';
  }

  @override
  String albumQualityBitrate(String format, int kbps) {
    return '$format $kbps kbps';
  }

  @override
  String get albumCredits => 'Credits and details';

  @override
  String artistInLibrary(int albums, int songs) {
    final intl.NumberFormat albumsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String albumsString = albumsNumberFormat.format(albums);
    final intl.NumberFormat songsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String songsString = songsNumberFormat.format(songs);

    String _temp0 = intl.Intl.pluralLogic(
      albums,
      locale: localeName,
      other: '$albumsString albums',
      one: '1 album',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songsString songs',
      one: '1 song',
    );
    return '$_temp0, $_temp1 in your library';
  }

  @override
  String get artistPlay => 'Play';

  @override
  String get artistShuffle => 'Shuffle';

  @override
  String get artistFollow => 'Follow';

  @override
  String get artistFollowing => 'Following';

  @override
  String artistFollowedAnnouncement(String artist) {
    return 'Following $artist. Pinned to your Library';
  }

  @override
  String artistUnfollowedAnnouncement(String artist) {
    return 'Stopped following $artist';
  }

  @override
  String get artistPopular => 'Popular';

  @override
  String get artistAlbums => 'Albums';

  @override
  String get artistFansAlsoLike => 'Fans also like';

  @override
  String get artistGoneTitle => 'This artist isn\'t here any more';

  @override
  String get artistGoneBody => 'Their songs are no longer on this phone.';

  @override
  String playlistCover(String name) {
    return 'Playlist cover: $name';
  }

  @override
  String get playlistMadeForYou => 'Made for you';

  @override
  String playlistDetails(int songs, String length) {
    final intl.NumberFormat songsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String songsString = songsNumberFormat.format(songs);

    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songsString songs',
      one: '1 song',
    );
    return '$_temp0, $length';
  }

  @override
  String get playlistPlay => 'Play';

  @override
  String get playlistShuffle => 'Shuffle';

  @override
  String get playlistSortCustom => 'Custom order';

  @override
  String get playlistSortAlbum => 'Album';

  @override
  String playlistSortButton(String order) {
    return 'Sort by: $order';
  }

  @override
  String get playlistMoveUp => 'Move up';

  @override
  String get playlistMoveDown => 'Move down';

  @override
  String get playlistRemove => 'Remove from playlist';

  @override
  String get likedSongsRemove => 'Remove from Liked songs';

  @override
  String playlistRemoved(String name) {
    return 'Removed from $name';
  }

  @override
  String get likedSongsRemoved => 'Removed from Liked songs';

  @override
  String get playlistUndo => 'Undo';

  @override
  String get playlistEmptyTitle => 'No songs yet';

  @override
  String get playlistEmptyBody =>
      'Add songs with Add to playlist in any song\'s options.';

  @override
  String get likedSongsEmptyTitle => 'No liked songs yet';

  @override
  String get likedSongsEmptyBody => 'Tap the heart on a song to keep it here.';

  @override
  String get playlistGoneTitle => 'This playlist isn\'t here any more';

  @override
  String get playlistGoneBody => 'It was deleted.';

  @override
  String get mixGoneTitle => 'This mix isn\'t here any more';

  @override
  String get mixGoneBody =>
      'Daily mixes change every day. Today\'s are on Home.';

  @override
  String get playlistNewTitle => 'New playlist';

  @override
  String get playlistRenameTitle => 'Rename playlist';

  @override
  String get playlistEditTitle => 'Edit playlist';

  @override
  String get playlistNameHint => 'Playlist name';

  @override
  String get playlistCancel => 'Cancel';

  @override
  String get playlistCreate => 'Create';

  @override
  String get playlistSave => 'Save';

  @override
  String get playlistCloseWithoutSaving => 'Close without saving';

  @override
  String get playlistChangeCover => 'Change cover';

  @override
  String get playlistCoverFromSongs => 'Made from your songs';

  @override
  String get playlistCoverNew => 'Playlist cover';

  @override
  String get playlistNameLabel => 'Name';

  @override
  String get playlistDescriptionLabel => 'Description';

  @override
  String get playlistCoverFailed =>
      'Couldn\'t use that picture. Try another one.';

  @override
  String get playlistSaveFailed => 'Couldn\'t save the playlist. Try again.';

  @override
  String get playlistMoreOptions => 'More options';

  @override
  String get playlistOptionsTitle => 'Playlist options';

  @override
  String get playlistRename => 'Rename';

  @override
  String get addToPlaylistTitle => 'Add to playlist';

  @override
  String get addToPlaylistDone => 'Done';

  @override
  String get addToPlaylistFind => 'Find a playlist';

  @override
  String get addToPlaylistAdded => 'Added';

  @override
  String addToPlaylistAddedTo(String name) {
    return 'Added to $name';
  }

  @override
  String addToPlaylistTakenOut(String name) {
    return 'Taken out of $name';
  }

  @override
  String addToPlaylistNoMatch(String query) {
    return 'No playlist called \"$query\"';
  }

  @override
  String get addToPlaylistGoneTitle => 'This song isn\'t here any more';

  @override
  String addToPlaylistSongs(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get playlistDelete => 'Delete playlist';

  @override
  String playlistDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String get nowPlayingClose => 'Close player';

  @override
  String get nowPlayingPlayingFrom => 'Playing from';

  @override
  String nowPlayingPlayingFromAlbum(String album) {
    return 'Playing from $album. Open album';
  }

  @override
  String nowPlayingPlayingFromPlaylist(String name) {
    return 'Playing from $name. Open playlist';
  }

  @override
  String nowPlayingPlayingFromArtist(String name) {
    return 'Playing from $name. Open artist';
  }

  @override
  String get upNextSheetLabel => 'Up next and lyrics';

  @override
  String get upNextTab => 'Up next';

  @override
  String get upNextLyricsTab => 'Lyrics';

  @override
  String get upNextSleepTimer => 'Sleep timer';

  @override
  String get upNextNowPlaying => 'Now playing';

  @override
  String get upNextNextUp => 'Next up';

  @override
  String get upNextNothingNext => 'Nothing plays after this song';

  @override
  String get upNextRemove => 'Remove from queue';

  @override
  String upNextRemoved(String title) {
    return 'Removed $title from the queue';
  }

  @override
  String get upNextSaveQueue => 'Save queue';

  @override
  String get upNextQueueNameHint => 'Queue name';

  @override
  String upNextQueueSaved(String name) {
    return 'Saved $name';
  }

  @override
  String get upNextClear => 'Clear';

  @override
  String get upNextCleared => 'Up next cleared';

  @override
  String get upNextSavedQueues => 'Saved queues';

  @override
  String upNextDeleteSavedQueue(String name) {
    return 'Delete $name';
  }

  @override
  String upNextSavedQueueDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String get upNextSavedQueueGone =>
      'None of these songs are in your library now';

  @override
  String upNextSavedQueueSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String get lyricsPlayFromLine => 'Plays the song from this line';

  @override
  String get lyricsShareLines => 'Share lines';

  @override
  String get nowPlayingMoreOptions => 'More options';

  @override
  String nowPlayingAlbumCover(String album) {
    return 'Album cover: $album';
  }

  @override
  String get nowPlayingLike => 'Like';

  @override
  String get nowPlayingShuffle => 'Shuffle';

  @override
  String get nowPlayingRepeat => 'Repeat';

  @override
  String get nowPlayingRepeatAll => 'Repeat all';

  @override
  String get nowPlayingRepeatOne => 'Repeat one';

  @override
  String get nowPlayingUpNext => 'Up next';

  @override
  String nowPlayingUpNextTrack(String title, String artist) {
    return '$title, $artist';
  }

  @override
  String get nowPlayingShowUpNext => 'Show up next and lyrics';

  @override
  String get nowPlayingNothingPlaying => 'Nothing playing';

  @override
  String get nowPlayingNothingPlayingBody =>
      'Play a song from your library and it shows here.';

  @override
  String nowPlayingQualityWithRate(String quality, String rate) {
    return '$quality / $rate kHz';
  }

  @override
  String nowPlayingTrackInfo(String quality) {
    return 'Track info: $quality';
  }

  @override
  String get nowPlayingOutputSpeaker => 'Phone speaker';

  @override
  String get nowPlayingOutputWired => 'Headphones';

  @override
  String get nowPlayingOutputBluetooth => 'Bluetooth';

  @override
  String get nowPlayingOutputUsb => 'USB audio';

  @override
  String get nowPlayingOutputOther => 'Other output';

  @override
  String nowPlayingOutputLabel(String output) {
    return 'Output: $output';
  }

  @override
  String get nowPlayingOpenLyrics => 'Open lyrics';

  @override
  String get nowPlayingNoLyrics => 'No lyrics for this song';

  @override
  String get nowPlayingToolOutput => 'Output';

  @override
  String get nowPlayingToolTimer => 'Timer';

  @override
  String get nowPlayingToolEqualizer => 'Equalizer';

  @override
  String get nowPlayingToolVisualizer => 'Visualizer';

  @override
  String get trackOptionsTitle => 'Track options';

  @override
  String get trackOptionsGone => 'This song is not in your library any more';

  @override
  String get trackOptionsLike => 'Like';

  @override
  String get trackOptionsLiked => 'Liked';

  @override
  String get trackOptionsShare => 'Share';

  @override
  String trackOptionsShareText(String title, String artist) {
    return '$title — $artist';
  }

  @override
  String get trackOptionsPlayNext => 'Play next';

  @override
  String trackOptionsPlayingNext(String title) {
    return '$title plays next';
  }

  @override
  String get trackOptionsAddToQueue => 'Add to queue';

  @override
  String trackOptionsAddedToQueue(String title) {
    return 'Added $title to the queue';
  }

  @override
  String get trackOptionsGoToAlbum => 'Go to album';

  @override
  String get trackOptionsGoToArtist => 'Go to artist';

  @override
  String get trackOptionsTrackInfo => 'Track info';

  @override
  String get trackOptionsEditTags => 'Edit tags';

  @override
  String get sleepTimerTitle => 'Stop playing in';

  @override
  String get sleepTimerEndOfTrack => 'When this track ends';

  @override
  String get sleepTimerOffSummary => 'No timer set';

  @override
  String get sleepTimerEndSummary => 'Music stops when this track ends';

  @override
  String sleepTimerCountdownSummary(String time) {
    return 'Music stops in $time';
  }

  @override
  String get sleepTimerTurnOff => 'Turn timer off';

  @override
  String get sleepTimerCustom => 'Custom';

  @override
  String get sleepTimerLess => 'Five minutes less';

  @override
  String get sleepTimerMore => 'Five minutes more';

  @override
  String get sleepTimerFadeOut => 'Fade out';

  @override
  String get sleepTimerFadeOutBody =>
      'Lowers the volume over the last 30 seconds';

  @override
  String get sleepTimerToolEnd => 'Track end';

  @override
  String sleepTimerMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String sleepTimerHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String sleepTimerHoursMinutes(int hours, int minutes) {
    return '$hours hr $minutes min';
  }

  @override
  String get collectionMoreOptions => 'More options';

  @override
  String get collectionUnfollow => 'Unfollow';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsPlayback => 'Playback';

  @override
  String get settingsCrossfade => 'Crossfade between songs';

  @override
  String get settingsGapless => 'Gapless playback';

  @override
  String get settingsNormaliseVolume => 'Normalise volume';

  @override
  String get settingsNormaliseVolumeBody =>
      'Keeps every song at a similar loudness';

  @override
  String get playbackSettingsTitle => 'Playback';

  @override
  String get playbackSettingsCrossfade => 'Crossfade';

  @override
  String playbackSettingsCrossfadeSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get playbackSettingsCrossfadeOff => 'Off';

  @override
  String get playbackSettingsSpeed => 'Speed';

  @override
  String get playbackSettingsInterruptions => 'When something interrupts';

  @override
  String get playbackSettingsResumeAfterCall => 'Resume after a call';

  @override
  String get playbackSettingsPauseOnDisconnect =>
      'Pause when headphones disconnect';

  @override
  String get playbackSettingsMono => 'Mono audio';

  @override
  String get playbackSettingsMonoHint => 'Opens Accessibility settings';

  @override
  String get settingsLibrary => 'Library';

  @override
  String get settingsMusicFolders => 'Music folders';

  @override
  String get settingsAllFolders => 'All folders';

  @override
  String get settingsScan => 'Scan for new music';

  @override
  String get settingsScanning => 'Scanning…';

  @override
  String get settingsScanNever => 'Never';

  @override
  String get settingsScanNoAccess => 'No access to music';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsLicences => 'Open-source licences';

  @override
  String settingsFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '1 folder',
    );
    return '$_temp0';
  }

  @override
  String settingsScanToday(String time) {
    return 'Today, $time';
  }

  @override
  String settingsScanYesterday(String time) {
    return 'Yesterday, $time';
  }

  @override
  String settingsScanOn(String date, String time) {
    return '$date, $time';
  }

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsPlaybackRow => 'Playback';

  @override
  String get settingsPlaybackRowBody => 'Crossfade, gapless, speed';

  @override
  String get settingsEqualizer => 'Equalizer';

  @override
  String get settingsSleepTimer => 'Sleep timer';

  @override
  String get settingsOff => 'Off';

  @override
  String get settingsStorage => 'Storage';

  @override
  String get settingsMore => 'More';

  @override
  String get settingsCarMode => 'Car mode';

  @override
  String get settingsAboutOffbeat => 'About Offbeat';

  @override
  String get settingsStorageMusic => 'Music on this phone';

  @override
  String get settingsStorageCache => 'Artwork, waveforms and visualizer';

  @override
  String get settingsStorageClear => 'Clear cache';

  @override
  String get settingsStorageClearBody =>
      'Artwork comes back as your music is scanned again, waveforms when a song is opened, and the visualizer when you open it.';

  @override
  String get settingsStorageCleared => 'Cache cleared';

  @override
  String settingsSizeGb(String size) {
    return '$size GB';
  }

  @override
  String settingsSizeMb(String size) {
    return '$size MB';
  }

  @override
  String settingsSizeKb(String size) {
    return '$size KB';
  }

  @override
  String get appearanceAccent => 'Accent colour';

  @override
  String get appearanceFromArtwork => 'From the artwork';

  @override
  String get appearanceFromArtworkBody =>
      'The colour follows whatever is playing';

  @override
  String get appearanceFixed => 'One fixed colour';

  @override
  String get appearanceColour => 'Colour';

  @override
  String get appearanceBrass => 'Brass';

  @override
  String get appearancePeriwinkle => 'Periwinkle';

  @override
  String get appearanceCoral => 'Coral';

  @override
  String get appearanceMint => 'Mint';

  @override
  String get appearanceDisplay => 'Display';

  @override
  String get appearanceTrueBlack => 'True black background';

  @override
  String get appearanceTrueBlackBody => 'Saves power on OLED screens';

  @override
  String get appearanceReduceMotion => 'Reduce motion';

  @override
  String get appearanceReduceMotionBody =>
      'Stops the turning sleeve and shape changes';

  @override
  String get appearanceSleeveCorners => 'Sleeve corners';

  @override
  String get appearanceSquare => 'Square';

  @override
  String get appearanceSoft => 'Soft';

  @override
  String get appearanceRound => 'Round';

  @override
  String get studioHubTitle => 'Studio';

  @override
  String get studioHubEqualizer => 'Equalizer';

  @override
  String get studioHubOff => 'Off';

  @override
  String get studioHubCrossfade => 'Crossfade';

  @override
  String studioHubCrossfadeSeconds(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String get studioHubSleepTimer => 'Sleep timer';

  @override
  String get studioHubOutput => 'Output';

  @override
  String get studioHubSpeed => 'Speed';

  @override
  String get studioHubSpeedNormal => 'Normal';

  @override
  String studioHubSpeedTimes(String speed) {
    return '$speed×';
  }

  @override
  String get studioHubCarMode => 'Car mode';

  @override
  String get studioHubCarModeBody => 'Big buttons for the road';

  @override
  String get studioHubVisualizer => 'Visualizer';

  @override
  String get studioHubVisualizerBody => 'Full-screen ambience';

  @override
  String get youTitle => 'You';

  @override
  String get youSubtitle => 'Listening on this phone';

  @override
  String get youThisWeek => 'This week';

  @override
  String youWeekChart(String day, String time) {
    return 'Listening per day this week. $day was the longest at $time.';
  }

  @override
  String get youWeekChartNone =>
      'Listening per day this week. Nothing played yet.';

  @override
  String get youMore => 'More';

  @override
  String get youListeningStats => 'Listening stats';

  @override
  String get youHistory => 'History';

  @override
  String get youAppearance => 'Appearance';

  @override
  String get youSettings => 'Settings';

  @override
  String get equalizerTitle => 'Equalizer';

  @override
  String get equalizerOnSwitch => 'Equalizer on';

  @override
  String equalizerSavedFor(String output) {
    return 'Saved for $output';
  }

  @override
  String get equalizerPresetFlat => 'Flat';

  @override
  String get equalizerPresetWarm => 'Warm';

  @override
  String get equalizerPresetBassBoost => 'Bass boost';

  @override
  String get equalizerPresetVocal => 'Vocal';

  @override
  String get equalizerPresetBright => 'Bright';

  @override
  String get equalizerCustom => 'Custom';

  @override
  String equalizerSummaryUpTo(String preset, int db) {
    return '$preset: up to +$db dB';
  }

  @override
  String equalizerSummaryCuts(String preset, int db) {
    return '$preset: cuts up to −$db dB';
  }

  @override
  String equalizerSummaryFlat(String preset) {
    return '$preset: no change to the sound';
  }

  @override
  String get equalizerSummaryOff => 'Equalizer is off';

  @override
  String get equalizerBassBoost => 'Bass boost';

  @override
  String get equalizerWiderStereo => 'Wider stereo';

  @override
  String get equalizerWiderStereoBody => 'For headphones';

  @override
  String get equalizerReset => 'Reset to flat';

  @override
  String get equalizerScalePlus => '+12';

  @override
  String get equalizerScaleZero => '0';

  @override
  String get equalizerScaleMinus => '-12';

  @override
  String equalizerBandLabel(String frequency) {
    return '$frequency hertz';
  }

  @override
  String equalizerBandValue(String db) {
    return '$db decibels';
  }

  @override
  String studioHubEqualizerFor(String preset, String output) {
    return '$preset, for $output';
  }

  @override
  String get outputTitle => 'Play on';

  @override
  String get outputSheetLabel => 'Output device';

  @override
  String get outputThisPhone => 'This phone';

  @override
  String get outputBluetoothDevice => 'Bluetooth device';

  @override
  String get outputKindSpeaker => 'Speaker';

  @override
  String get outputKindWired => 'Wired';

  @override
  String get outputKindBluetooth => 'Bluetooth';

  @override
  String get outputKindUsb => 'USB';

  @override
  String get outputKindOther => 'Connected';

  @override
  String get outputChooseAnother => 'Choose another device';

  @override
  String get carModeTitle => 'Car mode';

  @override
  String get carModeLeave => 'Leave car mode';

  @override
  String carModeUpNextLabel(String title) {
    return 'Up next: $title';
  }

  @override
  String get visualizerClose => 'Close visualizer';

  @override
  String get outputVolume => 'Volume';

  @override
  String outputVolumeValue(int percent) {
    return '$percent%';
  }

  @override
  String get outputCastKindSpeaker => 'Wi-Fi speaker';

  @override
  String get outputCastKindScreen => 'Cast';

  @override
  String get outputCastConnecting => 'Connecting…';

  @override
  String get outputCastConnected => 'Connected';

  @override
  String get outputCastDisconnecting => 'Disconnecting…';

  @override
  String get outputCastHintConnect => 'Cast to this device';

  @override
  String get outputCastHintDisconnect => 'Stop casting';

  @override
  String get outputPhoneHint => 'Play on this phone';

  @override
  String get outputCastSearching => 'Looking for Cast devices on your Wi-Fi…';

  @override
  String get outputCastNoneFound =>
      'No Cast devices found. Check that the phone and the device are on the same Wi-Fi.';

  @override
  String get outputCastNoWifi => 'Connect the phone to Wi-Fi to cast.';

  @override
  String get outputCastRefused =>
      'Casting needs the Nearby devices permission. Allow it in Settings › Permissions.';

  @override
  String get outputCastOpenSettings => 'Open settings';

  @override
  String outputCastAsking(String device) {
    return 'Offbeat needs Nearby devices to reach $device on your Wi-Fi.';
  }

  @override
  String outputCastFailed(String device) {
    return 'Couldn\'t connect to $device.';
  }

  @override
  String outputCastLost(String device) {
    return 'Lost connection to $device. The music is back on this phone, paused.';
  }

  @override
  String outputCastVolume(String device) {
    return 'Volume on $device';
  }

  @override
  String nowPlayingOutputCast(String device) {
    return '$device';
  }

  @override
  String dockCastingTo(String device) {
    return 'On $device';
  }

  @override
  String carModeCastingTo(String device) {
    return 'Car mode · On $device';
  }

  @override
  String get foldersPhone => 'Phone';

  @override
  String get foldersSdCard => 'SD card';

  @override
  String foldersSdCardNumber(int number) {
    return 'SD card $number';
  }

  @override
  String foldersFolderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '1 folder',
    );
    return '$_temp0';
  }

  @override
  String foldersSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String foldersSummary(String folders, String songs) {
    return '$folders, $songs';
  }

  @override
  String foldersArtistSongs(String artist, String songs) {
    return '$artist, $songs';
  }

  @override
  String get foldersPlay => 'Play folder';

  @override
  String get foldersScanAgain => 'Scan this folder again';

  @override
  String foldersFileOptions(String name) {
    return 'More options for $name';
  }

  @override
  String foldersFileDetails(String format, String size) {
    return '$format, $size';
  }

  @override
  String foldersSizeMb(String size) {
    return '$size MB';
  }

  @override
  String foldersSizeKb(String size) {
    return '$size KB';
  }

  @override
  String get foldersInclude => 'Include in library';

  @override
  String get foldersLeftOut => 'Left out of your library';

  @override
  String foldersLeftOutAnnouncement(String name) {
    return '$name left out of your library';
  }

  @override
  String foldersIncludedAnnouncement(String name) {
    return '$name is back in your library';
  }

  @override
  String get foldersEmptyTitle => 'No music folders yet';

  @override
  String get foldersEmptyBody =>
      'Folders with songs on this phone show up here.';

  @override
  String foldersVolumeDetails(String volume, String songs) {
    return '$volume, $songs';
  }

  @override
  String foldersVolumeLeftOut(String volume) {
    return '$volume, left out';
  }

  @override
  String get settingsMusicFoldersBody =>
      'Turn a folder off to leave its songs out of your library.';

  @override
  String settingsFoldersLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count left out',
      one: '1 left out',
    );
    return '$_temp0';
  }

  @override
  String genreInLibrary(int artists, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      artists,
      locale: localeName,
      other: '$artists artists',
      one: '1 artist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs songs',
      one: '1 song',
    );
    return '$_temp0, $_temp1 in your library';
  }

  @override
  String get genreMoodFocusBody => 'Calm songs to think to.';

  @override
  String get genreMoodEnergyBody => 'Loud, quick songs to get you moving.';

  @override
  String get genreMoodUnwindBody => 'Slow songs for the end of the day.';

  @override
  String get genreMoodCommuteBody => 'Songs for the way there and back.';

  @override
  String get genreFilterNew => 'New';

  @override
  String get genreFilterPopular => 'Popular';

  @override
  String get genreFilterArtists => 'Artists';

  @override
  String get genreNewAlbums => 'New albums';

  @override
  String get genrePopularSongs => 'Popular songs';

  @override
  String get genreArtists => 'Artists';

  @override
  String get genreGoneTitle => 'This genre is gone';

  @override
  String get genreGoneBody => 'No song on this phone is tagged with it now.';

  @override
  String get genreMoodEmptyTitle => 'Nothing for this mood yet';

  @override
  String get genreMoodEmptyBody =>
      'Moods gather your songs by their genre tags. None of your songs has a genre that fits this one.';

  @override
  String get historyTitle => 'History';

  @override
  String get historyClear => 'Clear';

  @override
  String get historyClearSemantics => 'Clear history';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historyEmptyTitle => 'Nothing played yet';

  @override
  String get historyEmptyBody => 'Songs you listen to show up here, by day.';

  @override
  String get historyClearTitle => 'Clear history?';

  @override
  String get historyClearBody =>
      'Every play on this phone is removed. Play counts, Recently played, your daily mixes and listening stats start again from nothing.';

  @override
  String get historyClearConfirm => 'Clear history';

  @override
  String get historyClearCancel => 'Cancel';

  @override
  String get historyCleared => 'History cleared';

  @override
  String get trackInfoEditTags => 'Edit tags';

  @override
  String trackInfoSubtitle(String artist, String album) {
    return '$artist, $album';
  }

  @override
  String get trackInfoFormat => 'Format';

  @override
  String get trackInfoBitrate => 'Bitrate';

  @override
  String get trackInfoLength => 'Length';

  @override
  String get trackInfoSize => 'Size';

  @override
  String get trackInfoLocation => 'Location';

  @override
  String get trackInfoReplayGain => 'ReplayGain';

  @override
  String get trackInfoCredits => 'Credits';

  @override
  String get trackInfoAlbumArtist => 'Album artist';

  @override
  String get trackInfoGenre => 'Genre';

  @override
  String get trackInfoTrack => 'Track';

  @override
  String get trackInfoReleased => 'Released';

  @override
  String get trackInfoListening => 'Your listening';

  @override
  String get trackInfoPlays => 'Plays';

  @override
  String get trackInfoLastPlayed => 'Last played';

  @override
  String get trackInfoAdded => 'Added';

  @override
  String trackInfoFormatWith(String format, String quality) {
    return '$format, $quality';
  }

  @override
  String trackInfoQuality(String bitDepth, String sampleRate) {
    return '$bitDepth / $sampleRate';
  }

  @override
  String trackInfoBitDepth(int bits) {
    return '$bits-bit';
  }

  @override
  String trackInfoSampleRate(String khz) {
    return '$khz kHz';
  }

  @override
  String trackInfoKbps(String kbps) {
    return '$kbps kbps';
  }

  @override
  String trackInfoSizeKb(String size) {
    return '$size KB';
  }

  @override
  String trackInfoSizeMb(String size) {
    return '$size MB';
  }

  @override
  String trackInfoSizeGb(String size) {
    return '$size GB';
  }

  @override
  String trackInfoGainUp(String db) {
    return '+$db dB';
  }

  @override
  String trackInfoGainDown(String db) {
    return '−$db dB';
  }

  @override
  String trackInfoReplayGainBoth(String track, String album) {
    return 'Track $track, album $album';
  }

  @override
  String trackInfoReplayGainTrack(String track) {
    return 'Track $track';
  }

  @override
  String trackInfoReplayGainAlbum(String album) {
    return 'Album $album';
  }

  @override
  String trackInfoDiscTrack(int disc, int track) {
    return 'Disc $disc, track $track';
  }

  @override
  String trackInfoDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get trackInfoGoneTitle => 'This song isn\'t in your library any more';

  @override
  String get trackInfoGoneBody => 'Its file is no longer on this phone.';

  @override
  String get tagEditorTitle => 'Edit tags';

  @override
  String get tagEditorClose => 'Close without saving';

  @override
  String get tagEditorSave => 'Save';

  @override
  String get tagEditorArtwork => 'Current artwork';

  @override
  String get tagEditorChangeArtwork => 'Change artwork';

  @override
  String get tagEditorArtworkFromAlbum => 'Taken from the album';

  @override
  String get tagEditorArtworkChosen => 'Chosen for this song';

  @override
  String get tagEditorTitleLabel => 'Title';

  @override
  String get tagEditorArtistLabel => 'Artist';

  @override
  String get tagEditorAlbumLabel => 'Album';

  @override
  String get tagEditorYearLabel => 'Year';

  @override
  String get tagEditorTrackLabel => 'Track';

  @override
  String get tagEditorYearInvalid => 'Use a year like 2025';

  @override
  String get tagEditorTrackInvalid => 'Use a number from 1 to 999';

  @override
  String get tagEditorReset => 'Reset to file tags';

  @override
  String get tagEditorSaveFailed => 'Couldn\'t save the tags. Try again.';

  @override
  String get tagEditorArtworkFailed =>
      'Couldn\'t use that picture. Try another one.';

  @override
  String tagEditorFile(String name, String size) {
    return '$name, $size';
  }

  @override
  String get selectButton => 'Select';

  @override
  String get selectLongPressAction => 'Select';

  @override
  String get selectLeave => 'Leave select mode';

  @override
  String selectCount(int count) {
    return '$count selected';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get selectNone => 'Select none';

  @override
  String selectLength(String length) {
    return '$length selected';
  }

  @override
  String selectLengthSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String selectLengthMinutes(int minutes, int seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String selectLengthHours(int hours, int minutes) {
    return '$hours hr $minutes min';
  }

  @override
  String selectActions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Actions for $count selected songs',
      one: 'Actions for 1 selected song',
    );
    return '$_temp0';
  }

  @override
  String get selectAddToPlaylist => 'Add to playlist';

  @override
  String get selectPlayNext => 'Play next';

  @override
  String get selectAddToQueue => 'Add to queue';

  @override
  String get selectLike => 'Like';

  @override
  String get selectUnlike => 'Unlike';

  @override
  String selectPlayingNext(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs play next',
      one: '1 song plays next',
    );
    return '$_temp0';
  }

  @override
  String selectAddedToQueue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs added to the queue',
      one: '1 song added to the queue',
    );
    return '$_temp0';
  }

  @override
  String selectLiked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs liked',
      one: '1 song liked',
    );
    return '$_temp0';
  }

  @override
  String selectUnliked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs unliked',
      one: '1 song unliked',
    );
    return '$_temp0';
  }

  @override
  String get selectRemove => 'Remove';

  @override
  String selectRemoved(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count songs from $name',
      one: 'Removed 1 song from $name',
    );
    return '$_temp0';
  }

  @override
  String get selectActionFailed => 'Couldn\'t do that. Try again.';

  @override
  String selectSongRow(String title, String artist) {
    return '$title, $artist';
  }

  @override
  String get playlistAddSongs => 'Add songs';

  @override
  String addSongsAddTo(String playlist) {
    return 'Add to $playlist';
  }

  @override
  String addSongsAdded(int count, String playlist) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs added to $playlist',
      one: '1 song added to $playlist',
    );
    return '$_temp0';
  }

  @override
  String get smartTitle => 'Smart playlist';

  @override
  String get smartClose => 'Close without saving';

  @override
  String get smartSave => 'Save';

  @override
  String get smartNameLabel => 'Name';

  @override
  String get smartMatchLabel => 'Include songs that match';

  @override
  String get smartMatchAll => 'All';

  @override
  String get smartMatchAny => 'Any';

  @override
  String get smartAddRule => 'Add a rule';

  @override
  String smartRemoveRule(String rule) {
    return 'Remove rule: $rule';
  }

  @override
  String smartRule(String field, String operator, String value) {
    return '$field $operator $value';
  }

  @override
  String get smartFieldGenre => 'Genre';

  @override
  String get smartFieldYear => 'Year';

  @override
  String get smartFieldPlays => 'Plays';

  @override
  String get smartFieldAdded => 'Added';

  @override
  String get smartFieldLiked => 'Liked';

  @override
  String get smartOperatorIs => 'is';

  @override
  String get smartOperatorIsNot => 'is not';

  @override
  String get smartOperatorBetween => 'between';

  @override
  String get smartOperatorFewerThan => 'fewer than';

  @override
  String get smartOperatorMoreThan => 'more than';

  @override
  String get smartOperatorWithin => 'within';

  @override
  String smartYearRange(String from, String to) {
    return '$from–$to';
  }

  @override
  String smartDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String smartWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String smartMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String get smartLikedYes => 'Yes';

  @override
  String get smartLikedNo => 'No';

  @override
  String smartLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Up to $count songs',
      one: 'Up to 1 song',
    );
    return '$_temp0';
  }

  @override
  String get smartNoLimit => 'No limit';

  @override
  String get smartSortNewestFirst => 'Newest first';

  @override
  String get smartSortOldestFirst => 'Oldest first';

  @override
  String get smartSortTitle => 'Title';

  @override
  String get smartSortArtist => 'Artist';

  @override
  String get smartSortMostPlayed => 'Most played';

  @override
  String get smartSortLeastPlayed => 'Least played';

  @override
  String get smartSortRandom => 'Random';

  @override
  String smartMatchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs match',
      one: '1 song matches',
      zero: 'No songs match',
    );
    return '$_temp0';
  }

  @override
  String get smartUpdates => 'Updates as you listen';

  @override
  String get smartChooseRule => 'Rule';

  @override
  String get smartChooseAdded => 'Added within';

  @override
  String get smartChooseYears => 'Years';

  @override
  String get smartYearFrom => 'From';

  @override
  String get smartYearTo => 'To';

  @override
  String get smartYearError =>
      'Enter years from 1 to 9999, the first not after the second';

  @override
  String get smartPlaysError => 'Enter a number from 0 to 99999';

  @override
  String get smartChooseLimit => 'Limit';

  @override
  String get smartChooseSort => 'Sort by';

  @override
  String get smartDone => 'Done';

  @override
  String get smartCancel => 'Cancel';

  @override
  String get smartSaveFailed => 'Couldn\'t save the playlist. Try again.';

  @override
  String get smartEditRules => 'Edit rules';

  @override
  String get libraryNewSmartPlaylist => 'New smart playlist';

  @override
  String get smartPlaylistEmptyBody =>
      'Songs that match its rules show up here.';

  @override
  String statsAxisHours(int hours) {
    return '$hours h';
  }

  @override
  String statsAxisMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get statsAxisZero => '0';

  @override
  String get statsTitle => 'Listening stats';

  @override
  String get statsPeriods => 'Period';

  @override
  String get statsPeriodWeek => 'Week';

  @override
  String get statsPeriodMonth => 'Month';

  @override
  String get statsPeriodYear => 'Year';

  @override
  String statsThisPeriod(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'This week',
      'month': 'This month',
      'other': 'This year',
    });
    return '$_temp0';
  }

  @override
  String statsMoreThanLast(String time, String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'last week',
      'month': 'last month',
      'other': 'last year',
    });
    return '$time more than $_temp0';
  }

  @override
  String statsLessThanLast(String time, String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'last week',
      'month': 'last month',
      'other': 'last year',
    });
    return '$time less than $_temp0';
  }

  @override
  String statsSameAsLast(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'week': 'last week',
      'month': 'last month',
      'other': 'last year',
    });
    return 'Same as $_temp0';
  }

  @override
  String get statsNothingYet => 'Nothing played yet';

  @override
  String statsChart(String period, String name, String time) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'year': 'month this year',
      'week': 'day this week',
      'other': 'day this month',
    });
    return 'Listening per $_temp0. $name was the longest at $time.';
  }

  @override
  String statsChartNone(String period) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'year': 'month this year',
      'week': 'day this week',
      'other': 'day this month',
    });
    return 'Listening per $_temp0. Nothing played yet.';
  }

  @override
  String get statsTopArtists => 'Top artists';

  @override
  String get statsTopSongs => 'Top songs';

  @override
  String statsSongsPlayed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count songs played',
      one: '1 song played',
    );
    return '$_temp0';
  }

  @override
  String statsPlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plays',
      one: '1 play',
    );
    return '$_temp0';
  }

  @override
  String get statsWhenYouListen => 'When you listen';

  @override
  String get statsMorning => 'Morning';

  @override
  String get statsAfternoon => 'Afternoon';

  @override
  String get statsEvening => 'Evening';

  @override
  String get statsNight => 'Night';

  @override
  String statsPercent(int percent) {
    return '$percent%';
  }

  @override
  String get statsEmptyBody =>
      'Play some music and your top artists, songs and times show up here.';

  @override
  String lyricsShareSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return 'Share $_temp0';
  }

  @override
  String get lyricsSelectLine => 'Picks this line for a share card';

  @override
  String get lyricsLineSelected => 'Picked for sharing';

  @override
  String get lyricShareTitle => 'Share lines';

  @override
  String get lyricShareClose => 'Close';

  @override
  String get lyricShareShare => 'Share';

  @override
  String get lyricShareCardPreview => 'Card preview';

  @override
  String get lyricShareStyleGroup => 'Card style';

  @override
  String get lyricShareStyleSleeve => 'Sleeve';

  @override
  String get lyricShareStyleReversed => 'Reversed';

  @override
  String get lyricShareStyleNight => 'Night';

  @override
  String get lyricShareStylePaper => 'Paper';

  @override
  String get lyricShareFormatPortrait => 'Portrait';

  @override
  String get lyricShareFormatSquare => 'Square';

  @override
  String get lyricShareFormatWide => 'Wide';

  @override
  String get lyricShareFailed => 'Couldn\'t share the card. Try again.';

  @override
  String playbackSkippedOne(String title) {
    return 'Skipped “$title”: its file is missing or can\'t be read.';
  }

  @override
  String playbackSkippedMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Skipped $countString songs: their files are missing or can\'t be read.',
      one: 'Skipped 1 song: its file is missing or can\'t be read.',
    );
    return '$_temp0';
  }

  @override
  String playbackNothingPlayable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Can\'t play these songs: their files are missing or can\'t be read.',
      one: 'Can\'t play this song: its file is missing or can\'t be read.',
    );
    return '$_temp0';
  }

  @override
  String castSkippedOne(String title) {
    return 'Skipped “$title”: the Cast device can\'t play its format.';
  }

  @override
  String castSkippedMany(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Skipped $countString songs: the Cast device can\'t play their format.',
      one: 'Skipped 1 song: the Cast device can\'t play its format.',
    );
    return '$_temp0';
  }

  @override
  String castNothingPlayable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Can\'t cast these songs: the Cast device can\'t play their format.',
      one: 'Can\'t cast this song: the Cast device can\'t play its format.',
    );
    return '$_temp0';
  }

  @override
  String get libraryAccessLostBanner =>
      'Offbeat can\'t read your music any more. Your songs and playlists are kept, but nothing plays until you allow access again.';

  @override
  String get libraryArtworkNotSavedBanner =>
      'Your phone is out of space, so some album covers weren\'t saved. Free up some space, then try again.';
}
