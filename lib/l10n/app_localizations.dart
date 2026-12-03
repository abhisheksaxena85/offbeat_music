import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Name of the app, shown by the operating system's task switcher.
  ///
  /// In en, this message translates to:
  /// **'Offbeat'**
  String get appTitle;

  /// Heading of the page shown when the app is asked to open a location it does not have.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get routeNotFoundTitle;

  /// Body of the page shown when the app is asked to open a location it does not have.
  ///
  /// In en, this message translates to:
  /// **'There is nothing at {location}.'**
  String routeNotFoundBody(String location);

  /// Accessible name of the back button in a top bar.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get controlBack;

  /// Label before the compact switch between the two modes (Settings top bar).
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get modeSwitchLabel;

  /// Name of the simple mode, one option of the mode switch.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get modeSimple;

  /// Name of the studio mode, one option of the mode switch.
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get modeStudio;

  /// Accessible name of the mode switch option that is not on; switches the app to that mode.
  ///
  /// In en, this message translates to:
  /// **'Switch to {mode} mode'**
  String modeSwitchTo(String mode);

  /// Read with the track row of the track that is playing (the row also shows animated bars in the accent).
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get trackNowPlaying;

  /// Accessible name of the "more" button at the end of a track row; opens the track options.
  ///
  /// In en, this message translates to:
  /// **'More options for {title}'**
  String trackMoreOptions(String title);

  /// Accessible name of the seek bar.
  ///
  /// In en, this message translates to:
  /// **'Position in track'**
  String get seekLabel;

  /// Spoken value of the seek bar: time played and length of the track.
  ///
  /// In en, this message translates to:
  /// **'{elapsed} of {total}'**
  String seekValue(String elapsed, String total);

  /// Accessible name of the spinning sleeve in the dock; opens the player.
  ///
  /// In en, this message translates to:
  /// **'Open player. {title} by {artist}'**
  String discOpenPlayer(String title, String artist);

  /// Heading of the empty library (artboard S-72).
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get emptyLibraryTitle;

  /// Body of the empty library (artboard S-72).
  ///
  /// In en, this message translates to:
  /// **'Songs you save, or copy onto this phone, show up here.'**
  String get emptyLibraryBody;

  /// Primary button of the empty library; opens Search (artboard S-72).
  ///
  /// In en, this message translates to:
  /// **'Find something to play'**
  String get emptyLibraryFind;

  /// Secondary button of the empty library; scans the phone for music (artboard S-72).
  ///
  /// In en, this message translates to:
  /// **'Scan this phone'**
  String get emptyLibraryScan;

  /// Heading of the general error block, when a screen cannot show its content.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorStateTitle;

  /// Body of the general error block: what happened and how to fix it (design-direction.md §8).
  ///
  /// In en, this message translates to:
  /// **'Offbeat couldn\'t load this. Try again, or restart the app if it keeps happening.'**
  String get errorStateBody;

  /// Button of the general error block; repeats what failed.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get errorStateRetry;

  /// Name of the Android notification channel for the playing music; shown in the phone's notification settings for the app.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playbackChannelName;

  /// Description of the playback notification channel in the phone's notification settings.
  ///
  /// In en, this message translates to:
  /// **'What\'s playing, with controls'**
  String get playbackChannelDescription;

  /// S-01 Launch: the app's name under the mark, also its accessible name while the app starts.
  ///
  /// In en, this message translates to:
  /// **'Offbeat'**
  String get launchLabel;

  /// S-02 Welcome: headline (display-xl).
  ///
  /// In en, this message translates to:
  /// **'Just press play.'**
  String get welcomeTitle;

  /// S-02 Welcome: the line under the headline.
  ///
  /// In en, this message translates to:
  /// **'Offbeat keeps the screen quiet so the music does the talking. The colours come from whatever you put on.'**
  String get welcomeBody;

  /// S-02 Welcome: primary button; opens the mode question (S-06).
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcomeGetStarted;

  /// S-06 Choose your mode: headline (display-xl). The two mode names in the order of the answers below.
  ///
  /// In en, this message translates to:
  /// **'Simple or Studio?'**
  String get chooseModeTitle;

  /// S-06: the line under the headline; says the choice is not final.
  ///
  /// In en, this message translates to:
  /// **'Choose a mode to start. You can switch any time in Settings.'**
  String get chooseModeBody;

  /// S-06: the sentence under the Simple answer; also its accessibility hint.
  ///
  /// In en, this message translates to:
  /// **'Play, search and your library. Nothing else in the way.'**
  String get chooseModeSimpleSentence;

  /// S-06: the sentence under the Studio answer; also its accessibility hint.
  ///
  /// In en, this message translates to:
  /// **'All of Simple, plus an equalizer, stats and more tools.'**
  String get chooseModeStudioSentence;

  /// S-03 Music access: heading (display-l).
  ///
  /// In en, this message translates to:
  /// **'Let Offbeat find your music'**
  String get musicAccessTitle;

  /// S-03: why access is needed.
  ///
  /// In en, this message translates to:
  /// **'Offbeat reads the songs stored on this phone so you can play them here. Nothing leaves your phone.'**
  String get musicAccessBody;

  /// S-03: first point of the list.
  ///
  /// In en, this message translates to:
  /// **'Songs, albums and playlists appear in your Library'**
  String get musicAccessPointLibrary;

  /// S-03: second point of the list.
  ///
  /// In en, this message translates to:
  /// **'New files are picked up when you add them'**
  String get musicAccessPointNewFiles;

  /// S-03: third point of the list.
  ///
  /// In en, this message translates to:
  /// **'You can change this in Settings at any time'**
  String get musicAccessPointSettings;

  /// S-03: primary button; shows the system permission dialog.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get musicAccessAllow;

  /// S-03: link; finishes first run without access and opens Home with an empty library.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get musicAccessNotNow;

  /// S-03 after access was refused (not on the artboards; approved by the owner 2026-12-01): heading.
  ///
  /// In en, this message translates to:
  /// **'No access to your music'**
  String get musicAccessDeniedTitle;

  /// S-03 after access was refused: what happened and how to fix it. 'Music and audio' is Android's name for the permission.
  ///
  /// In en, this message translates to:
  /// **'Offbeat can\'t read the songs on this phone. Open settings, choose Permissions, and allow Music and audio.'**
  String get musicAccessDeniedBody;

  /// S-03 after access was refused: primary button; opens the app's page in the phone's settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get musicAccessOpenSettings;

  /// S-03 scan card: title (title style).
  ///
  /// In en, this message translates to:
  /// **'Finding your music'**
  String get musicAccessScanTitle;

  /// S-03 scan card: accessible name of the progress bar (its value is the percentage).
  ///
  /// In en, this message translates to:
  /// **'Scan progress'**
  String get musicAccessScanProgress;

  /// S-03 scan card while scanning: how much was found so far.
  ///
  /// In en, this message translates to:
  /// **'{songs, plural, =1{1 song} other{{songs} songs}} in {albums, plural, =1{1 album} other{{albums} albums}} so far'**
  String musicAccessScanCountSoFar(int songs, int albums);

  /// S-03 scan card when the scan is done: how much was found.
  ///
  /// In en, this message translates to:
  /// **'{songs, plural, =1{1 song} other{{songs} songs}} in {albums, plural, =1{1 album} other{{albums} albums}}'**
  String musicAccessScanCount(int songs, int albums);

  /// S-03 scan card: primary button; opens Home while the scan goes on.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get musicAccessContinue;

  /// Accessible name of the dock, the floating bar with the tabs and the player (artboard S-31).
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get dockLabel;

  /// Dock, just after the track changes: small line above the new track's title, shown for a moment in place of the tabs (artboard S-31).
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get dockNowPlaying;

  /// Dock tab: the Home screen. Shown next to the icon when the tab is open; otherwise its accessible name.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// Dock tab: the Search screen. Shown next to the icon when the tab is open; otherwise its accessible name.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tabSearch;

  /// Dock tab: the Library screen. Shown next to the icon when the tab is open; otherwise its accessible name.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get tabLibrary;

  /// Studio mode's tab bar: the Studio tab (sound tools: equalizer, visualizer and the like). Shown under its icon (artboard B-S31-Dock).
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get tabStudio;

  /// Studio mode's tab bar: the You tab (listening stats, appearance, settings). Shown under its icon (artboard B-S31-Dock).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get tabYou;

  /// Accessible name of the play button (the dock, the player).
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get controlPlay;

  /// Accessible name of the pause button (the dock, the player).
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get controlPause;

  /// Accessible name of the previous-track button (Studio's mini-player, the player).
  ///
  /// In en, this message translates to:
  /// **'Previous track'**
  String get controlPreviousTrack;

  /// Accessible name of the next-track button (Studio's mini-player, the player).
  ///
  /// In en, this message translates to:
  /// **'Next track'**
  String get controlNextTrack;

  /// Home's heading from 05:00 to 11:59 (S-10).
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// Home's heading from 12:00 to 16:59 (S-10).
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// Home's heading from 17:00 to 04:59 (S-10).
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// Accessible name of the settings button at the top of Home (S-10).
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettings;

  /// Heading of Home's shelf of the newest albums (S-10).
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get homeRecentlyAdded;

  /// Heading of Home's list of the tracks played last (S-10).
  ///
  /// In en, this message translates to:
  /// **'Recently played'**
  String get homeRecentlyPlayed;

  /// Name of the playlist of liked tracks (Home's Jump back in, the Library, S-21).
  ///
  /// In en, this message translates to:
  /// **'Liked songs'**
  String get likedSongs;

  /// Accessible name of the history button at the top of Studio's Home, and the link next to its Recently played heading (S-10).
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get homeHistory;

  /// The first, selected chip on Studio's Home: Home itself (S-10).
  ///
  /// In en, this message translates to:
  /// **'For you'**
  String get homeMoodForYou;

  /// Mood chip on Studio's Home: opens the genres for focusing (S-10, S-23).
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get homeMoodFocus;

  /// Mood chip on Studio's Home: opens the energetic genres (S-10, S-23).
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get homeMoodEnergy;

  /// Mood chip on Studio's Home: opens the calm genres (S-10, S-23).
  ///
  /// In en, this message translates to:
  /// **'Unwind'**
  String get homeMoodUnwind;

  /// Mood chip on Studio's Home: opens the genres for the way to work (S-10, S-23).
  ///
  /// In en, this message translates to:
  /// **'Commute'**
  String get homeMoodCommute;

  /// Heading of Studio Home's shelf of mixes made on the phone each day (S-10).
  ///
  /// In en, this message translates to:
  /// **'Daily mixes'**
  String get homeDailyMixes;

  /// Title of a daily mix of one genre, e.g. "Jazz mix" (S-10).
  ///
  /// In en, this message translates to:
  /// **'{genre} mix'**
  String homeGenreMix(String genre);

  /// Title of a daily mix of tracks from the whole library, numbered from 1 (S-10).
  ///
  /// In en, this message translates to:
  /// **'Daily mix {number}'**
  String homeLibraryMix(int number);

  /// Under a daily mix: its two artists (S-10).
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String homeMixArtistsTwo(String first, String second);

  /// Under a daily mix: its two main artists when it has more (S-10).
  ///
  /// In en, this message translates to:
  /// **'{first}, {second} and more'**
  String homeMixArtistsMore(String first, String second);

  /// Heading of Studio Home's shelf of the albums added last (S-10).
  ///
  /// In en, this message translates to:
  /// **'New for you'**
  String get homeNewForYou;

  /// Link next to the New for you heading: the Library (S-10).
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// Accessible name of the See all link next to New for you (S-10).
  ///
  /// In en, this message translates to:
  /// **'See all albums, newest first'**
  String get homeSeeAllNewForYou;

  /// A listening time of an hour or more (S-10 stats teaser).
  ///
  /// In en, this message translates to:
  /// **'{hours} hr {minutes} min'**
  String homeListenedHoursMinutes(int hours, int minutes);

  /// A listening time of whole hours (S-10 stats teaser).
  ///
  /// In en, this message translates to:
  /// **'{hours} hr'**
  String homeListenedHours(int hours);

  /// A listening time under an hour (S-10 stats teaser).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String homeListenedMinutes(int minutes);

  /// Studio Home's stats teaser: how long the user listened since Monday (S-10).
  ///
  /// In en, this message translates to:
  /// **'{duration} this week'**
  String homeStatsThisWeek(String duration);

  /// Under the stats teaser: the artist listened to most this week (S-10, S-62).
  ///
  /// In en, this message translates to:
  /// **'Mostly {artist}. See your listening stats'**
  String homeStatsMostly(String artist);

  /// Under the stats teaser when nothing was played this week (S-10, S-62).
  ///
  /// In en, this message translates to:
  /// **'See your listening stats'**
  String get homeStatsSee;

  /// S-11 Search: the screen's heading (display-l in Simple).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// Placeholder of the search field (S-11, S-12, S-73).
  ///
  /// In en, this message translates to:
  /// **'Songs, artists or a lyric'**
  String get searchFieldHint;

  /// Accessible name of the search field (S-11, S-12, S-73).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchFieldLabel;

  /// Heading of the recent searches (S-11).
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get searchRecent;

  /// Link next to the Recent heading; removes every recent search (S-11).
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClearRecent;

  /// Accessible name of the Clear link next to Recent (S-11).
  ///
  /// In en, this message translates to:
  /// **'Clear recent searches'**
  String get searchClearRecentLabel;

  /// Heading of the genre tiles (S-11).
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get searchBrowse;

  /// Accessible name of the back button left of the search field on the results (S-12, S-73).
  ///
  /// In en, this message translates to:
  /// **'Back to search'**
  String get searchBack;

  /// Accessible name of the button that empties the search field (S-12, S-73).
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// Heading of the best match (S-12).
  ///
  /// In en, this message translates to:
  /// **'Top result'**
  String get searchTopResult;

  /// Heading of the songs found (S-12).
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get searchSongs;

  /// Heading of the songs whose lyrics match, each with the matching line (S-12).
  ///
  /// In en, this message translates to:
  /// **'In the lyrics'**
  String get searchInTheLyrics;

  /// Heading of the artists found (S-12).
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get searchArtists;

  /// Heading of the albums found (S-12).
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get searchAlbums;

  /// Heading of the playlists found (S-12).
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get searchPlaylists;

  /// What a result is: an artist (S-12, top result and rows).
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get searchArtist;

  /// What a result is: a playlist made in the app (S-12 top result).
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get searchPlaylist;

  /// Before the suggested spellings on No results (S-73).
  ///
  /// In en, this message translates to:
  /// **'Did you mean'**
  String get searchDidYouMean;

  /// First tip on No results (S-73).
  ///
  /// In en, this message translates to:
  /// **'Check the spelling'**
  String get searchTipSpelling;

  /// Second tip on No results (S-73).
  ///
  /// In en, this message translates to:
  /// **'Try a line from the song'**
  String get searchTipLyric;

  /// Third tip on No results (S-73).
  ///
  /// In en, this message translates to:
  /// **'Search by artist or album'**
  String get searchTipArtistAlbum;

  /// Accessible name of the × button of a recent search (S-11).
  ///
  /// In en, this message translates to:
  /// **'Remove {query} from recent searches'**
  String searchRemoveRecent(String query);

  /// What the top result is: an album and its artist (S-12).
  ///
  /// In en, this message translates to:
  /// **'Album by {artist}'**
  String searchAlbumBy(String artist);

  /// What the top result is: a song and its artist (S-12).
  ///
  /// In en, this message translates to:
  /// **'Song by {artist}'**
  String searchSongBy(String artist);

  /// Accessible name of the top result's play button (S-12).
  ///
  /// In en, this message translates to:
  /// **'Play {title}'**
  String searchPlayResult(String title);

  /// Heading of No results with what was searched, in curly quotes (S-73).
  ///
  /// In en, this message translates to:
  /// **'No matches for “{query}”'**
  String searchNoMatches(String query);

  /// Under a playlist found by Search: its number of songs (S-12; as the Library's rows, S-13).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Playlist, 1 song} other{Playlist, {count} songs}}'**
  String searchPlaylistSongs(int count);

  /// Studio's first filter chip on the results: every group (S-12).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get searchFilterAll;

  /// Studio's filter chip for the songs found by their lyrics (S-12).
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get searchFilterLyrics;

  /// Heading of the Library (S-13).
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// Icon button on the Library heading that starts a new playlist (S-13 → S-63).
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get libraryNewPlaylist;

  /// Studio's icon button on the Library heading that opens the sort sheet (S-13).
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get librarySort;

  /// Studio's on/off icon button on the Library heading: the list as a grid of sleeves (S-13).
  ///
  /// In en, this message translates to:
  /// **'Show as grid'**
  String get libraryShowAsGrid;

  /// Library type chip (S-13).
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get libraryPlaylists;

  /// Library type chip (S-13).
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get libraryAlbums;

  /// Library type chip (S-13).
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get libraryArtists;

  /// Library type chip (S-13).
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get librarySongs;

  /// Studio's Library chip that opens the folder browser (S-13 → S-24).
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get libraryFolders;

  /// Heading of the row of pinned albums, artists and playlists at the top of the Library (S-13, I-10).
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get libraryPinned;

  /// Under a playlist in the Library: its number of songs (S-13).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Playlist, 1 song} other{Playlist, {count} songs}}'**
  String libraryPlaylistSongs(int count);

  /// Under a smart playlist in the Library, whose songs come from its rules (S-13).
  ///
  /// In en, this message translates to:
  /// **'Smart playlist'**
  String get librarySmartPlaylist;

  /// Under an album in the Library (S-13).
  ///
  /// In en, this message translates to:
  /// **'Album by {artist}'**
  String libraryAlbumBy(String artist);

  /// Shown in place of an artist's name when the song or album has no artist tag (BUG-010): rows, cards, the dock, Now Playing, the media notification and the widgets. The library keeps the tag blank.
  ///
  /// In en, this message translates to:
  /// **'Unknown artist'**
  String get unknownArtist;

  /// Under an artist in the Library: their number of songs (S-13).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Artist, 1 song} other{Artist, {count} songs}}'**
  String libraryArtistSongs(int count);

  /// Title of Studio's Library sort sheet (S-13).
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get librarySortTitle;

  /// Sort option: most recently played first (playlists: most recently changed), then newest added (S-13).
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get librarySortRecent;

  /// Sort option: by title or name (S-13).
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get librarySortAlphabetical;

  /// Sort option: by artist, then album (S-13; albums and songs).
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get librarySortArtist;

  /// Sort option: newest added first (S-13).
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get librarySortDateAdded;

  /// Screen-reader name of the options sheet of a Library album, artist or playlist (S-13).
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get libraryOptions;

  /// Icon button that closes a Library sheet (S-13).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get libraryClose;

  /// Pins an album, artist or playlist to the top of the Library (S-13, I-10): sheet item and screen-reader action.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get libraryPin;

  /// Removes an album, artist or playlist from the top of the Library (S-13, I-10): sheet item and screen-reader action.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get libraryUnpin;

  /// Read out after a long-press pins an item to the top of the Library (S-13).
  ///
  /// In en, this message translates to:
  /// **'Pinned {title}'**
  String libraryPinnedAnnouncement(String title);

  /// Read out after a long-press unpins an item (S-13).
  ///
  /// In en, this message translates to:
  /// **'Unpinned {title}'**
  String libraryUnpinnedAnnouncement(String title);

  /// The empty Library (S-72) on Android when Offbeat may not read the phone's music yet; the action under it is "Allow access".
  ///
  /// In en, this message translates to:
  /// **'Allow Offbeat to read the songs on this phone, and they show up here.'**
  String get libraryEmptyNoAccessBody;

  /// The empty Library's scan button while a scan runs (S-72); not tappable.
  ///
  /// In en, this message translates to:
  /// **'Scanning this phone…'**
  String get libraryScanning;

  /// Accessible name of the Album screen's large sleeve (S-20).
  ///
  /// In en, this message translates to:
  /// **'Album cover: {title}'**
  String albumCover(String title);

  /// Album screen's primary button: plays the album from its first song, in order (S-20).
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get albumPlay;

  /// Album screen's second button: plays the album shuffled (S-20).
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get albumShuffle;

  /// Under the album's title, after the artist: year, number of songs and length (S-20).
  ///
  /// In en, this message translates to:
  /// **'{year}, {songs, plural, =1{1 song} other{{songs} songs}}, {length}'**
  String albumDetails(String year, int songs, String length);

  /// Under the album's title when the album has no year: number of songs and length (S-20).
  ///
  /// In en, this message translates to:
  /// **'{songs, plural, =1{1 song} other{{songs} songs}}, {length}'**
  String albumDetailsNoYear(int songs, String length);

  /// An album's length under an hour, in whole minutes (S-20).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String albumLengthMinutes(int minutes);

  /// An album's length of whole hours (S-20).
  ///
  /// In en, this message translates to:
  /// **'{hours} hr'**
  String albumLengthHours(int hours);

  /// An album's length of an hour or more (S-20).
  ///
  /// In en, this message translates to:
  /// **'{hours} hr {minutes} min'**
  String albumLengthHoursMinutes(int hours, int minutes);

  /// Album screen when its album is no longer in the library (its songs were removed from the phone, S-20).
  ///
  /// In en, this message translates to:
  /// **'This album isn\'t here any more'**
  String get albumGoneTitle;

  /// Under albumGoneTitle: why the album is gone (S-20).
  ///
  /// In en, this message translates to:
  /// **'Its songs are no longer on this phone.'**
  String get albumGoneBody;

  /// Studio's quality badge on the Album for lossless files: format and bit depth (S-20).
  ///
  /// In en, this message translates to:
  /// **'{format} {bits}-bit'**
  String albumQualityBitDepth(String format, int bits);

  /// Studio's quality badge on the Album for lossy files: format and bitrate (S-20).
  ///
  /// In en, this message translates to:
  /// **'{format} {kbps} kbps'**
  String albumQualityBitrate(String format, int kbps);

  /// Studio's link under the Album's tracklist; opens Track info for the album's first song (S-20, S-54).
  ///
  /// In en, this message translates to:
  /// **'Credits and details'**
  String get albumCredits;

  /// Under the artist's name: how many of their albums and songs are on the phone (S-22).
  ///
  /// In en, this message translates to:
  /// **'{albums, plural, =1{1 album} other{{albums} albums}}, {songs, plural, =1{1 song} other{{songs} songs}} in your library'**
  String artistInLibrary(int albums, int songs);

  /// Artist screen's primary button: plays every song by the artist, in album order (S-22).
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get artistPlay;

  /// Artist screen's shuffle button (Simple: a pill; Studio: an icon button read with this name): plays the artist's songs shuffled (S-22).
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get artistShuffle;

  /// Studio's Artist button while the artist is not followed: pins the artist to the Library (S-22).
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get artistFollow;

  /// Studio's Artist button while the artist is followed (pinned to the Library); tapping it unfollows (S-22).
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get artistFollowing;

  /// Read out after Follow on the Artist screen (S-22).
  ///
  /// In en, this message translates to:
  /// **'Following {artist}. Pinned to your Library'**
  String artistFollowedAnnouncement(String artist);

  /// Read out after unfollowing on the Artist screen (S-22).
  ///
  /// In en, this message translates to:
  /// **'Stopped following {artist}'**
  String artistUnfollowedAnnouncement(String artist);

  /// Heading of the artist's most played songs (S-22).
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get artistPopular;

  /// Heading of the artist's albums shelf (S-22).
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get artistAlbums;

  /// Studio's heading of the artists who share genres with this one in the library (S-22).
  ///
  /// In en, this message translates to:
  /// **'Fans also like'**
  String get artistFansAlsoLike;

  /// Artist screen when the artist is no longer in the library (S-22).
  ///
  /// In en, this message translates to:
  /// **'This artist isn\'t here any more'**
  String get artistGoneTitle;

  /// Under artistGoneTitle: why the artist is gone (S-22).
  ///
  /// In en, this message translates to:
  /// **'Their songs are no longer on this phone.'**
  String get artistGoneBody;

  /// Screen reader label of the playlist's cover (S-21).
  ///
  /// In en, this message translates to:
  /// **'Playlist cover: {name}'**
  String playlistCover(String name);

  /// Under a daily mix's title on the Playlist screen (S-21).
  ///
  /// In en, this message translates to:
  /// **'Made for you'**
  String get playlistMadeForYou;

  /// Under the playlist's title: number of songs and length (S-21).
  ///
  /// In en, this message translates to:
  /// **'{songs, plural, =1{1 song} other{{songs} songs}}, {length}'**
  String playlistDetails(int songs, String length);

  /// Plays the playlist from its first song (S-21).
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playlistPlay;

  /// Plays the playlist shuffled (S-21).
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get playlistShuffle;

  /// Studio: the playlist's own order, which can be changed by dragging (S-21).
  ///
  /// In en, this message translates to:
  /// **'Custom order'**
  String get playlistSortCustom;

  /// Studio: sort a playlist's songs by album (S-21).
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get playlistSortAlbum;

  /// Screen reader label of Studio's sort button on the Playlist screen (S-21).
  ///
  /// In en, this message translates to:
  /// **'Sort by: {order}'**
  String playlistSortButton(String order);

  /// Screen reader action on a playlist song: moves it one place up (S-21).
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get playlistMoveUp;

  /// Screen reader action on a playlist song: moves it one place down (S-21).
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get playlistMoveDown;

  /// Screen reader action on a playlist song: takes it out of the playlist (S-21).
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get playlistRemove;

  /// Screen reader action on a song in Liked songs: unlikes it (S-21).
  ///
  /// In en, this message translates to:
  /// **'Remove from Liked songs'**
  String get likedSongsRemove;

  /// After a song was taken out of a playlist, with Undo (S-21).
  ///
  /// In en, this message translates to:
  /// **'Removed from {name}'**
  String playlistRemoved(String name);

  /// After a song was taken out of Liked songs (unliked), with Undo (S-21).
  ///
  /// In en, this message translates to:
  /// **'Removed from Liked songs'**
  String get likedSongsRemoved;

  /// Puts back the song just taken out (S-21).
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get playlistUndo;

  /// Playlist screen when the playlist has no songs (S-21).
  ///
  /// In en, this message translates to:
  /// **'No songs yet'**
  String get playlistEmptyTitle;

  /// Under playlistEmptyTitle: how to add songs (S-21).
  ///
  /// In en, this message translates to:
  /// **'Add songs with Add to playlist in any song\'s options.'**
  String get playlistEmptyBody;

  /// Liked songs when nothing is liked (S-21).
  ///
  /// In en, this message translates to:
  /// **'No liked songs yet'**
  String get likedSongsEmptyTitle;

  /// Under likedSongsEmptyTitle: how to like a song (S-21).
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a song to keep it here.'**
  String get likedSongsEmptyBody;

  /// Playlist screen when the playlist was deleted (S-21).
  ///
  /// In en, this message translates to:
  /// **'This playlist isn\'t here any more'**
  String get playlistGoneTitle;

  /// Under playlistGoneTitle (S-21).
  ///
  /// In en, this message translates to:
  /// **'It was deleted.'**
  String get playlistGoneBody;

  /// Playlist screen for a daily mix that is not among today's (S-21).
  ///
  /// In en, this message translates to:
  /// **'This mix isn\'t here any more'**
  String get mixGoneTitle;

  /// Under mixGoneTitle (S-21).
  ///
  /// In en, this message translates to:
  /// **'Daily mixes change every day. Today\'s are on Home.'**
  String get mixGoneBody;

  /// Title of the New playlist sheet (Simple) and screen (Studio) (S-63).
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get playlistNewTitle;

  /// Title of Simple's name sheet when renaming a playlist (S-63).
  ///
  /// In en, this message translates to:
  /// **'Rename playlist'**
  String get playlistRenameTitle;

  /// Title of Studio's playlist editor when editing, and the options sheet item that opens it (S-63).
  ///
  /// In en, this message translates to:
  /// **'Edit playlist'**
  String get playlistEditTitle;

  /// Placeholder and name of the name field in the name sheet (S-63).
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistNameHint;

  /// Closes the name sheet without saving (S-63).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get playlistCancel;

  /// Creates the playlist (S-63).
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get playlistCreate;

  /// Saves the playlist's changes (S-63).
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get playlistSave;

  /// Screen reader label of Studio's editor's close button (S-63).
  ///
  /// In en, this message translates to:
  /// **'Close without saving'**
  String get playlistCloseWithoutSaving;

  /// Studio's editor: picks a picture for the playlist's cover (S-63).
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get playlistChangeCover;

  /// Studio's editor, under Change cover while the cover is the songs' sleeves (S-63).
  ///
  /// In en, this message translates to:
  /// **'Made from your songs'**
  String get playlistCoverFromSongs;

  /// Screen reader label of a new playlist's cover in Studio's editor (S-63).
  ///
  /// In en, this message translates to:
  /// **'Playlist cover'**
  String get playlistCoverNew;

  /// Label of the name field in Studio's editor (S-63).
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get playlistNameLabel;

  /// Label of the description field in Studio's editor (S-63).
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get playlistDescriptionLabel;

  /// Studio's editor when the picked picture cannot be read (S-63).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t use that picture. Try another one.'**
  String get playlistCoverFailed;

  /// Under the editor's fields when saving failed (S-63).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the playlist. Try again.'**
  String get playlistSaveFailed;

  /// Screen reader label of the playlist's options button (S-21).
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get playlistMoreOptions;

  /// Screen reader name of the playlist's options sheet (S-21).
  ///
  /// In en, this message translates to:
  /// **'Playlist options'**
  String get playlistOptionsTitle;

  /// Simple: options sheet item that opens the name sheet (S-21).
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get playlistRename;

  /// Title of the Add to playlist sheet (S-35).
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get addToPlaylistTitle;

  /// Closes the Add to playlist sheet (S-35).
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get addToPlaylistDone;

  /// Placeholder of the search field in the Add to playlist sheet (S-35).
  ///
  /// In en, this message translates to:
  /// **'Find a playlist'**
  String get addToPlaylistFind;

  /// Under a playlist's name in the Add to playlist sheet once the song was added to it (S-35).
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get addToPlaylistAdded;

  /// Read out when a song was added to a playlist or liked (S-35).
  ///
  /// In en, this message translates to:
  /// **'Added to {name}'**
  String addToPlaylistAddedTo(String name);

  /// Read out when the addition was taken back, or the song unliked (S-35).
  ///
  /// In en, this message translates to:
  /// **'Taken out of {name}'**
  String addToPlaylistTakenOut(String name);

  /// Add to playlist sheet when no playlist matches the search (S-35).
  ///
  /// In en, this message translates to:
  /// **'No playlist called \"{query}\"'**
  String addToPlaylistNoMatch(String query);

  /// Add to playlist sheet when its song is not in the library (S-35).
  ///
  /// In en, this message translates to:
  /// **'This song isn\'t here any more'**
  String get addToPlaylistGoneTitle;

  /// Under a playlist's name in the Add to playlist sheet: how many songs it has (S-35).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String addToPlaylistSongs(int count);

  /// Options sheet item that deletes the playlist, with Undo (S-21).
  ///
  /// In en, this message translates to:
  /// **'Delete playlist'**
  String get playlistDelete;

  /// After a playlist was deleted, with Undo (S-21).
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String playlistDeleted(String name);

  /// Now Playing's first button (chevron down): closes the player (S-30).
  ///
  /// In en, this message translates to:
  /// **'Close player'**
  String get nowPlayingClose;

  /// Small line above the album at the top of Now Playing (S-30).
  ///
  /// In en, this message translates to:
  /// **'Playing from'**
  String get nowPlayingPlayingFrom;

  /// Accessible name of the link at the top of Now Playing: opens the album the song is from (S-30).
  ///
  /// In en, this message translates to:
  /// **'Playing from {album}. Open album'**
  String nowPlayingPlayingFromAlbum(String album);

  /// Accessible name of the link at the top of Now Playing when the queue was started from a playlist, a daily mix or Liked songs: opens it (S-30).
  ///
  /// In en, this message translates to:
  /// **'Playing from {name}. Open playlist'**
  String nowPlayingPlayingFromPlaylist(String name);

  /// Accessible name of the link at the top of Now Playing when the queue was started from an artist's page: opens the artist (S-30).
  ///
  /// In en, this message translates to:
  /// **'Playing from {name}. Open artist'**
  String nowPlayingPlayingFromArtist(String name);

  /// Accessible name of the sheet over Now Playing with the Up next and Lyrics tabs (S-32, S-33).
  ///
  /// In en, this message translates to:
  /// **'Up next and lyrics'**
  String get upNextSheetLabel;

  /// Tab of the sheet over Now Playing: the queue (S-32).
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get upNextTab;

  /// Tab of the sheet over Now Playing: the song's lyrics (S-33).
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get upNextLyricsTab;

  /// Accessible name of the moon button in the Up next sheet's header: opens the sleep timer (S-32).
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get upNextSleepTimer;

  /// Label above the playing song in Up next (S-32).
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get upNextNowPlaying;

  /// Label above the songs that play next in Up next (S-32).
  ///
  /// In en, this message translates to:
  /// **'Next up'**
  String get upNextNextUp;

  /// Shown under "Next up" when the queue has nothing after the current song (S-32).
  ///
  /// In en, this message translates to:
  /// **'Nothing plays after this song'**
  String get upNextNothingNext;

  /// Screen reader action on a song in Up next: takes it out of the queue (S-32).
  ///
  /// In en, this message translates to:
  /// **'Remove from queue'**
  String get upNextRemove;

  /// Read out after a song was swiped out of Up next (S-32).
  ///
  /// In en, this message translates to:
  /// **'Removed {title} from the queue'**
  String upNextRemoved(String title);

  /// Studio Up next: button that saves the queue by name, and the title of the sheet that asks for the name (S-32).
  ///
  /// In en, this message translates to:
  /// **'Save queue'**
  String get upNextSaveQueue;

  /// Placeholder and name of the name field when saving a queue (S-32).
  ///
  /// In en, this message translates to:
  /// **'Queue name'**
  String get upNextQueueNameHint;

  /// Read out after the queue was saved (S-32).
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String upNextQueueSaved(String name);

  /// Studio Up next: button that removes every song after the current one (S-32).
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get upNextClear;

  /// Read out after Clear removed every song after the current one (S-32).
  ///
  /// In en, this message translates to:
  /// **'Up next cleared'**
  String get upNextCleared;

  /// Studio Up next: label above the saved queues (S-32).
  ///
  /// In en, this message translates to:
  /// **'Saved queues'**
  String get upNextSavedQueues;

  /// Accessible name of the bin button on a saved queue (S-32).
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String upNextDeleteSavedQueue(String name);

  /// Undo bar message after a saved queue was deleted (S-32).
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String upNextSavedQueueDeleted(String name);

  /// Read out when a saved queue was tapped but none of its songs is left in the library (S-32).
  ///
  /// In en, this message translates to:
  /// **'None of these songs are in your library now'**
  String get upNextSavedQueueGone;

  /// Under a saved queue's name: how many songs it has (S-32).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String upNextSavedQueueSongs(int count);

  /// Screen reader hint on a synced lyric line in the Lyrics tab: tapping it seeks there (S-33).
  ///
  /// In en, this message translates to:
  /// **'Plays the song from this line'**
  String get lyricsPlayFromLine;

  /// Studio Lyrics tab: button that opens the lyric share card (S-33 → S-38).
  ///
  /// In en, this message translates to:
  /// **'Share lines'**
  String get lyricsShareLines;

  /// Accessible name of Now Playing's options button (ellipsis, top right): opens the song's options (S-30).
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get nowPlayingMoreOptions;

  /// Accessible description of Now Playing's large sleeve (S-30).
  ///
  /// In en, this message translates to:
  /// **'Album cover: {album}'**
  String nowPlayingAlbumCover(String album);

  /// Accessible name of the heart on Now Playing; read with its on / off state (S-30).
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get nowPlayingLike;

  /// Accessible name of Now Playing's shuffle toggle; read with its on / off state (S-30).
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get nowPlayingShuffle;

  /// Accessible name of Now Playing's repeat button while repeat is off (S-30).
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get nowPlayingRepeat;

  /// Accessible name of Now Playing's repeat button while the whole queue repeats (S-30).
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get nowPlayingRepeatAll;

  /// Accessible name of Now Playing's repeat button while the song repeats (S-30).
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get nowPlayingRepeatOne;

  /// Small line above the next song on Simple's Now Playing (A-S30) and the Up Next tool in Studio's tools row (B-S30).
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get nowPlayingUpNext;

  /// The next song on Simple's Now Playing line (A-S30): its title and artist.
  ///
  /// In en, this message translates to:
  /// **'{title}, {artist}'**
  String nowPlayingUpNextTrack(String title, String artist);

  /// Accessible name of Simple's "Up next" line on Now Playing: opens the Up Next and Lyrics sheet (A-S30).
  ///
  /// In en, this message translates to:
  /// **'Show up next and lyrics'**
  String get nowPlayingShowUpNext;

  /// Now Playing when nothing is queued (e.g. opened from a link).
  ///
  /// In en, this message translates to:
  /// **'Nothing playing'**
  String get nowPlayingNothingPlaying;

  /// Under "Nothing playing" on Now Playing.
  ///
  /// In en, this message translates to:
  /// **'Play a song from your library and it shows here.'**
  String get nowPlayingNothingPlayingBody;

  /// Studio's quality chip on Now Playing: the file's format and bit depth or bitrate, then its sample rate in kHz (B-S30, e.g. "FLAC 24-bit / 96 kHz").
  ///
  /// In en, this message translates to:
  /// **'{quality} / {rate} kHz'**
  String nowPlayingQualityWithRate(String quality, String rate);

  /// Accessible name of Studio's quality chip on Now Playing: opens Track info (B-S30, S-54).
  ///
  /// In en, this message translates to:
  /// **'Track info: {quality}'**
  String nowPlayingTrackInfo(String quality);

  /// Studio's output chip on Now Playing when music plays through the phone's speaker (B-S30).
  ///
  /// In en, this message translates to:
  /// **'Phone speaker'**
  String get nowPlayingOutputSpeaker;

  /// Studio's output chip on Now Playing when music plays through wired headphones (B-S30).
  ///
  /// In en, this message translates to:
  /// **'Headphones'**
  String get nowPlayingOutputWired;

  /// Studio's output chip on Now Playing for a Bluetooth device without a name (B-S30).
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get nowPlayingOutputBluetooth;

  /// Studio's output chip on Now Playing for a USB audio device without a name (B-S30).
  ///
  /// In en, this message translates to:
  /// **'USB audio'**
  String get nowPlayingOutputUsb;

  /// Studio's output chip on Now Playing for any other output (HDMI, a dock, a line out…) (B-S30).
  ///
  /// In en, this message translates to:
  /// **'Other output'**
  String get nowPlayingOutputOther;

  /// Accessible name of Studio's output chip on Now Playing: opens Output (B-S30, S-37).
  ///
  /// In en, this message translates to:
  /// **'Output: {output}'**
  String nowPlayingOutputLabel(String output);

  /// Accessible name of Studio's lyric line on Now Playing: opens Lyrics (B-S30, S-33).
  ///
  /// In en, this message translates to:
  /// **'Open lyrics'**
  String get nowPlayingOpenLyrics;

  /// Studio's lyric line on Now Playing when the song has no lyrics (B-S30).
  ///
  /// In en, this message translates to:
  /// **'No lyrics for this song'**
  String get nowPlayingNoLyrics;

  /// Studio's tools row on Now Playing: opens Output (B-S30, S-37).
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get nowPlayingToolOutput;

  /// Studio's tools row on Now Playing: opens the sleep timer (B-S30, S-36).
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get nowPlayingToolTimer;

  /// Studio's tools row on Now Playing: opens the equalizer (B-S30, S-50).
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get nowPlayingToolEqualizer;

  /// Studio's tools row on Now Playing: opens the full-screen visualizer (B-S30, S-39).
  ///
  /// In en, this message translates to:
  /// **'Visualizer'**
  String get nowPlayingToolVisualizer;

  /// Accessible name of the sheet of a song's options (S-34).
  ///
  /// In en, this message translates to:
  /// **'Track options'**
  String get trackOptionsTitle;

  /// Track options opened for a song that is no longer in the library (S-34).
  ///
  /// In en, this message translates to:
  /// **'This song is not in your library any more'**
  String get trackOptionsGone;

  /// Track options tile: likes the song (S-34).
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get trackOptionsLike;

  /// Track options tile once the song is liked; tapping it unlikes the song (S-34).
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get trackOptionsLiked;

  /// Track options tile: shares the song's title and artist as text (S-34).
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get trackOptionsShare;

  /// The text shared from Track options: the song's title and artist (S-34).
  ///
  /// In en, this message translates to:
  /// **'{title} — {artist}'**
  String trackOptionsShareText(String title, String artist);

  /// Track options item: plays the song after the current one (S-34).
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get trackOptionsPlayNext;

  /// Read out after Play next in Track options (S-34).
  ///
  /// In en, this message translates to:
  /// **'{title} plays next'**
  String trackOptionsPlayingNext(String title);

  /// Track options item: adds the song to the end of the queue (S-34).
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get trackOptionsAddToQueue;

  /// Read out after Add to queue in Track options (S-34).
  ///
  /// In en, this message translates to:
  /// **'Added {title} to the queue'**
  String trackOptionsAddedToQueue(String title);

  /// Track options item: opens the song's album (S-34).
  ///
  /// In en, this message translates to:
  /// **'Go to album'**
  String get trackOptionsGoToAlbum;

  /// Track options item: opens the song's artist (S-34).
  ///
  /// In en, this message translates to:
  /// **'Go to artist'**
  String get trackOptionsGoToArtist;

  /// Studio Track options item: opens the song's details (S-34, S-54).
  ///
  /// In en, this message translates to:
  /// **'Track info'**
  String get trackOptionsTrackInfo;

  /// Studio Track options item: opens the tag editor (S-34, S-53).
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get trackOptionsEditTags;

  /// Title of the sleep timer sheet (S-36).
  ///
  /// In en, this message translates to:
  /// **'Stop playing in'**
  String get sleepTimerTitle;

  /// Sleep timer choice: stop when the current song ends (S-36).
  ///
  /// In en, this message translates to:
  /// **'When this track ends'**
  String get sleepTimerEndOfTrack;

  /// Sleep timer summary when no timer runs (S-36).
  ///
  /// In en, this message translates to:
  /// **'No timer set'**
  String get sleepTimerOffSummary;

  /// Sleep timer summary, and the note on Simple's Now Playing, while it waits for the end of the song (S-36, S-30).
  ///
  /// In en, this message translates to:
  /// **'Music stops when this track ends'**
  String get sleepTimerEndSummary;

  /// Sleep timer summary, and the note on Simple's Now Playing, while it counts down; time is e.g. "24 min" or "1 hr 5 min" (S-36, S-30).
  ///
  /// In en, this message translates to:
  /// **'Music stops in {time}'**
  String sleepTimerCountdownSummary(String time);

  /// Sleep timer button that cancels the timer (S-36).
  ///
  /// In en, this message translates to:
  /// **'Turn timer off'**
  String get sleepTimerTurnOff;

  /// Studio sleep timer: label of the custom length stepper (B-S36).
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get sleepTimerCustom;

  /// Accessible name of the custom stepper's minus button (B-S36).
  ///
  /// In en, this message translates to:
  /// **'Five minutes less'**
  String get sleepTimerLess;

  /// Accessible name of the custom stepper's plus button (B-S36).
  ///
  /// In en, this message translates to:
  /// **'Five minutes more'**
  String get sleepTimerMore;

  /// Studio sleep timer switch (B-S36).
  ///
  /// In en, this message translates to:
  /// **'Fade out'**
  String get sleepTimerFadeOut;

  /// Under the Fade out switch (B-S36).
  ///
  /// In en, this message translates to:
  /// **'Lowers the volume over the last 30 seconds'**
  String get sleepTimerFadeOutBody;

  /// Studio's Timer tool on Now Playing while the timer waits for the end of the song (B-S30).
  ///
  /// In en, this message translates to:
  /// **'Track end'**
  String get sleepTimerToolEnd;

  /// A sleep timer length or time left in minutes (S-36).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String sleepTimerMinutes(int minutes);

  /// A sleep timer length in whole hours (S-36).
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}}'**
  String sleepTimerHours(int hours);

  /// Time left on the sleep timer over an hour (S-36).
  ///
  /// In en, this message translates to:
  /// **'{hours} hr {minutes} min'**
  String sleepTimerHoursMinutes(int hours, int minutes);

  /// Accessible name of the "More options" button in the Album and Artist top bars (S-20, S-22; WI-039); opens the album's or artist's options.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get collectionMoreOptions;

  /// Studio artist options (S-22 "More options", WI-039): stops following the artist (unpins it from the Library).
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get collectionUnfollow;

  /// Heading of Settings (S-60, WI-039), both modes.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// S-60 (Simple) / S-61 caption above the theme control, and its accessible name.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Theme option: follow the phone's light or dark setting.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// Theme option.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// S-60 caption above the playback switches (Simple).
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlayback;

  /// S-60 switch (Simple).
  ///
  /// In en, this message translates to:
  /// **'Crossfade between songs'**
  String get settingsCrossfade;

  /// S-60 switch (Simple).
  ///
  /// In en, this message translates to:
  /// **'Gapless playback'**
  String get settingsGapless;

  /// S-60 switch (Simple).
  ///
  /// In en, this message translates to:
  /// **'Normalise volume'**
  String get settingsNormaliseVolume;

  /// Sub-line of the Normalise volume switch.
  ///
  /// In en, this message translates to:
  /// **'Keeps every song at a similar loudness'**
  String get settingsNormaliseVolumeBody;

  /// B-S51 heading of Studio's Playback settings (S-51).
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get playbackSettingsTitle;

  /// B-S51 label of the Crossfade slider (WI-043).
  ///
  /// In en, this message translates to:
  /// **'Crossfade'**
  String get playbackSettingsCrossfade;

  /// B-S51 value of the Crossfade slider and its right end label: the fade length in seconds (1 to 12).
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String playbackSettingsCrossfadeSeconds(int seconds);

  /// B-S51 value of the Crossfade slider at its left end (no crossfade), and that end's label.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get playbackSettingsCrossfadeOff;

  /// B-S51 caption above the speed steps; also how the steps are read out.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get playbackSettingsSpeed;

  /// B-S51 caption above Resume after a call and Pause when headphones disconnect.
  ///
  /// In en, this message translates to:
  /// **'When something interrupts'**
  String get playbackSettingsInterruptions;

  /// B-S51 switch: playback paused by a call plays again when it ends.
  ///
  /// In en, this message translates to:
  /// **'Resume after a call'**
  String get playbackSettingsResumeAfterCall;

  /// B-S51 switch: playback pauses when headphones are unplugged or a headset goes away.
  ///
  /// In en, this message translates to:
  /// **'Pause when headphones disconnect'**
  String get playbackSettingsPauseOnDisconnect;

  /// B-S51 row (WI-058, ADR-011): shows whether the phone's own Mono audio (Accessibility settings) is on; tapping opens Accessibility settings, as Android has no per-app mono.
  ///
  /// In en, this message translates to:
  /// **'Mono audio'**
  String get playbackSettingsMono;

  /// B-S51 Mono audio row, read by screen readers: what a tap does (the phone's setting, for every app).
  ///
  /// In en, this message translates to:
  /// **'Opens Accessibility settings'**
  String get playbackSettingsMonoHint;

  /// S-60 caption above Music folders and Scan for new music.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsLibrary;

  /// S-60 row: the folders the library reads.
  ///
  /// In en, this message translates to:
  /// **'Music folders'**
  String get settingsMusicFolders;

  /// Value of Music folders while no folder is chosen (the library reads every folder).
  ///
  /// In en, this message translates to:
  /// **'All folders'**
  String get settingsAllFolders;

  /// S-60 row: scans the phone for new or changed music.
  ///
  /// In en, this message translates to:
  /// **'Scan for new music'**
  String get settingsScan;

  /// Value of Scan for new music while a scan runs.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get settingsScanning;

  /// Value of Scan for new music before the first scan.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get settingsScanNever;

  /// Value of Scan for new music when the last scan could not read the music.
  ///
  /// In en, this message translates to:
  /// **'No access to music'**
  String get settingsScanNoAccess;

  /// S-60 caption above Version and Open-source licences (Simple).
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// S-60 row (Simple): the app's version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// S-60 row (Simple): opens the licence page.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get settingsLicences;

  /// Value of Music folders: how many folders are chosen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder} other{{count} folders}}'**
  String settingsFolderCount(int count);

  /// When the last scan finished today; time like "6:40 pm".
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String settingsScanToday(String time);

  /// When the last scan finished yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday, {time}'**
  String settingsScanYesterday(String time);

  /// When the last scan finished, before yesterday: date like "2 Dec", time like "6:40 pm".
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String settingsScanOn(String date, String time);

  /// B-S60 row (Studio): opens Appearance (S-61); its value is the theme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// B-S60 row (Studio): opens Playback settings (S-51).
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlaybackRow;

  /// Sub-line of Studio's Playback row.
  ///
  /// In en, this message translates to:
  /// **'Crossfade, gapless, speed'**
  String get settingsPlaybackRowBody;

  /// B-S60 row (Studio): opens the Equalizer (S-50).
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get settingsEqualizer;

  /// B-S60 row (Studio): opens the sleep timer (S-36).
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get settingsSleepTimer;

  /// Value of Studio's Sleep timer row when no timer runs.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsOff;

  /// B-S60 row (Studio; replaces "Downloads and storage", ADR-008): the music's size; opens Storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// B-S60 caption above Car mode and About Offbeat.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get settingsMore;

  /// B-S60 row (Studio): opens Car mode (S-40).
  ///
  /// In en, this message translates to:
  /// **'Car mode'**
  String get settingsCarMode;

  /// B-S60 row (Studio): the version; opens the licence page.
  ///
  /// In en, this message translates to:
  /// **'About Offbeat'**
  String get settingsAboutOffbeat;

  /// Storage sheet row: what the library's files take.
  ///
  /// In en, this message translates to:
  /// **'Music on this phone'**
  String get settingsStorageMusic;

  /// Storage sheet row: what Offbeat's caches take: artwork, waveforms and the visualizer's data (spectra, WI-059).
  ///
  /// In en, this message translates to:
  /// **'Artwork, waveforms and visualizer'**
  String get settingsStorageCache;

  /// Storage sheet button: empties the artwork and waveform caches.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get settingsStorageClear;

  /// Storage sheet: what Clear cache does: artwork, waveforms and the visualizer's data each come back.
  ///
  /// In en, this message translates to:
  /// **'Artwork comes back as your music is scanned again, waveforms when a song is opened, and the visualizer when you open it.'**
  String get settingsStorageClearBody;

  /// Read out after Clear cache.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared'**
  String get settingsStorageCleared;

  /// A size in GB (Storage).
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String settingsSizeGb(String size);

  /// A size in MB (Storage).
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String settingsSizeMb(String size);

  /// A size in KB (Storage).
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String settingsSizeKb(String size);

  /// B-S61 caption above the colour source, and the group's accessible name.
  ///
  /// In en, this message translates to:
  /// **'Accent colour'**
  String get appearanceAccent;

  /// B-S61 choice: the accent follows the playing song's artwork.
  ///
  /// In en, this message translates to:
  /// **'From the artwork'**
  String get appearanceFromArtwork;

  /// Sub-line of From the artwork.
  ///
  /// In en, this message translates to:
  /// **'The colour follows whatever is playing'**
  String get appearanceFromArtworkBody;

  /// B-S61 choice: one of four colours, whatever plays.
  ///
  /// In en, this message translates to:
  /// **'One fixed colour'**
  String get appearanceFixed;

  /// B-S61 row shown while One fixed colour is chosen: the four colours to pick from.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get appearanceColour;

  /// Fixed accent colour #F2C14E (accessible name of its swatch).
  ///
  /// In en, this message translates to:
  /// **'Brass'**
  String get appearanceBrass;

  /// Fixed accent colour #AEB8FF.
  ///
  /// In en, this message translates to:
  /// **'Periwinkle'**
  String get appearancePeriwinkle;

  /// Fixed accent colour #FF9F85.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get appearanceCoral;

  /// Fixed accent colour #A8DDB5.
  ///
  /// In en, this message translates to:
  /// **'Mint'**
  String get appearanceMint;

  /// B-S61 caption above True black and Reduce motion.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get appearanceDisplay;

  /// B-S61 switch: black background in the dark theme.
  ///
  /// In en, this message translates to:
  /// **'True black background'**
  String get appearanceTrueBlack;

  /// Sub-line of True black background.
  ///
  /// In en, this message translates to:
  /// **'Saves power on OLED screens'**
  String get appearanceTrueBlackBody;

  /// B-S61 switch.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get appearanceReduceMotion;

  /// Sub-line of Reduce motion.
  ///
  /// In en, this message translates to:
  /// **'Stops the turning sleeve and shape changes'**
  String get appearanceReduceMotionBody;

  /// B-S61 caption above the corner control, and its accessible name.
  ///
  /// In en, this message translates to:
  /// **'Sleeve corners'**
  String get appearanceSleeveCorners;

  /// Sleeve corners option.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get appearanceSquare;

  /// Sleeve corners option (default).
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get appearanceSoft;

  /// Sleeve corners option.
  ///
  /// In en, this message translates to:
  /// **'Round'**
  String get appearanceRound;

  /// B-S14 heading of the Studio tab (S-14).
  ///
  /// In en, this message translates to:
  /// **'Studio'**
  String get studioHubTitle;

  /// B-S14 equalizer preview card: opens the Equalizer (S-50).
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get studioHubEqualizer;

  /// B-S14 value of a tool that is off (Equalizer, Crossfade, Sleep timer).
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get studioHubOff;

  /// B-S14 tile: opens Playback settings (S-51).
  ///
  /// In en, this message translates to:
  /// **'Crossfade'**
  String get studioHubCrossfade;

  /// B-S14 value of the Crossfade tile while crossfade is on.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{1 second} other{{seconds} seconds}}'**
  String studioHubCrossfadeSeconds(int seconds);

  /// B-S14 tile: opens the sleep timer (S-36).
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get studioHubSleepTimer;

  /// B-S14 tile: opens Output device (S-37).
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get studioHubOutput;

  /// B-S14 tile: opens Playback settings (S-51).
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get studioHubSpeed;

  /// B-S14 value of the Speed tile at 1×.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get studioHubSpeedNormal;

  /// B-S14 value of the Speed tile at another speed, e.g. 1.25×.
  ///
  /// In en, this message translates to:
  /// **'{speed}×'**
  String studioHubSpeedTimes(String speed);

  /// B-S14 tile: opens Car mode (S-40).
  ///
  /// In en, this message translates to:
  /// **'Car mode'**
  String get studioHubCarMode;

  /// Sub-line of the Car mode tile.
  ///
  /// In en, this message translates to:
  /// **'Big buttons for the road'**
  String get studioHubCarModeBody;

  /// B-S14 tile: opens the full-screen visualizer (S-39).
  ///
  /// In en, this message translates to:
  /// **'Visualizer'**
  String get studioHubVisualizer;

  /// Sub-line of the Visualizer tile.
  ///
  /// In en, this message translates to:
  /// **'Full-screen ambience'**
  String get studioHubVisualizerBody;

  /// B-S15 heading of the You tab (S-15).
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get youTitle;

  /// B-S15 line under the heading (no account in v1, ADR-008).
  ///
  /// In en, this message translates to:
  /// **'Listening on this phone'**
  String get youSubtitle;

  /// B-S15 week card caption above the time listened; the card opens Listening stats (S-62).
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get youThisWeek;

  /// Accessible description of the week card's day bars.
  ///
  /// In en, this message translates to:
  /// **'Listening per day this week. {day} was the longest at {time}.'**
  String youWeekChart(String day, String time);

  /// Accessible description of the week card's day bars before anything was played this week.
  ///
  /// In en, this message translates to:
  /// **'Listening per day this week. Nothing played yet.'**
  String get youWeekChartNone;

  /// B-S15 caption above the links.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get youMore;

  /// B-S15 row: opens Listening stats (S-62).
  ///
  /// In en, this message translates to:
  /// **'Listening stats'**
  String get youListeningStats;

  /// B-S15 row: opens History (S-26).
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get youHistory;

  /// B-S15 row: opens Appearance (S-61); its value is the theme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get youAppearance;

  /// B-S15 row: opens Settings (S-60).
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get youSettings;

  /// B-S50 heading (S-50, Studio).
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get equalizerTitle;

  /// B-S50 top bar switch, read by screen readers: turns the equalizer on or off.
  ///
  /// In en, this message translates to:
  /// **'Equalizer on'**
  String get equalizerOnSwitch;

  /// B-S50 line under the heading: the output these settings are kept for; opens Output (S-37).
  ///
  /// In en, this message translates to:
  /// **'Saved for {output}'**
  String equalizerSavedFor(String output);

  /// B-S50 preset chip.
  ///
  /// In en, this message translates to:
  /// **'Flat'**
  String get equalizerPresetFlat;

  /// B-S50 preset chip.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get equalizerPresetWarm;

  /// B-S50 preset chip.
  ///
  /// In en, this message translates to:
  /// **'Bass boost'**
  String get equalizerPresetBassBoost;

  /// B-S50 preset chip.
  ///
  /// In en, this message translates to:
  /// **'Vocal'**
  String get equalizerPresetVocal;

  /// B-S50 preset chip.
  ///
  /// In en, this message translates to:
  /// **'Bright'**
  String get equalizerPresetBright;

  /// B-S50: the name of a curve set band by band (no preset chip selected); also on the Studio tab and in Settings.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get equalizerCustom;

  /// B-S50 line under the bands: the biggest boost of the curve.
  ///
  /// In en, this message translates to:
  /// **'{preset}: up to +{db} dB'**
  String equalizerSummaryUpTo(String preset, int db);

  /// B-S50 line under the bands when the curve only cuts (WI-041; not on the artboard).
  ///
  /// In en, this message translates to:
  /// **'{preset}: cuts up to −{db} dB'**
  String equalizerSummaryCuts(String preset, int db);

  /// B-S50 line under the bands for a flat curve.
  ///
  /// In en, this message translates to:
  /// **'{preset}: no change to the sound'**
  String equalizerSummaryFlat(String preset);

  /// B-S50 line under the bands while the equalizer is off.
  ///
  /// In en, this message translates to:
  /// **'Equalizer is off'**
  String get equalizerSummaryOff;

  /// B-S50 switch under the summary (WI-058): Android's bass boost effect on the sound, kept per output. Shown only when the phone has the effect.
  ///
  /// In en, this message translates to:
  /// **'Bass boost'**
  String get equalizerBassBoost;

  /// B-S50 switch (WI-058): Android's virtualizer, which widens the stereo image, kept per output. Shown only when the phone has the effect.
  ///
  /// In en, this message translates to:
  /// **'Wider stereo'**
  String get equalizerWiderStereo;

  /// B-S50 line under Wider stereo: where the effect is heard best.
  ///
  /// In en, this message translates to:
  /// **'For headphones'**
  String get equalizerWiderStereoBody;

  /// B-S50 button: sets every band to 0 dB (the Flat preset).
  ///
  /// In en, this message translates to:
  /// **'Reset to flat'**
  String get equalizerReset;

  /// B-S50 scale beside the bands: the top (+12 dB).
  ///
  /// In en, this message translates to:
  /// **'+12'**
  String get equalizerScalePlus;

  /// B-S50 scale beside the bands: the middle (0 dB).
  ///
  /// In en, this message translates to:
  /// **'0'**
  String get equalizerScaleZero;

  /// B-S50 scale beside the bands: the bottom (−12 dB).
  ///
  /// In en, this message translates to:
  /// **'-12'**
  String get equalizerScaleMinus;

  /// B-S50 band slider, read by screen readers: the band's frequency as shown under it ("230", "3.6k", "31–63").
  ///
  /// In en, this message translates to:
  /// **'{frequency} hertz'**
  String equalizerBandLabel(String frequency);

  /// B-S50 band slider's value, read by screen readers: the gain with its sign ("+4", "0", "-2").
  ///
  /// In en, this message translates to:
  /// **'{db} decibels'**
  String equalizerBandValue(String db);

  /// B-S14 equalizer card's line while the equalizer is on: the preset and the output it is kept for.
  ///
  /// In en, this message translates to:
  /// **'{preset}, for {output}'**
  String studioHubEqualizerFor(String preset, String output);

  /// B-S37 Output sheet heading (S-37, Studio).
  ///
  /// In en, this message translates to:
  /// **'Play on'**
  String get outputTitle;

  /// B-S37 Output sheet's name for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Output device'**
  String get outputSheetLabel;

  /// B-S37 row: the phone's own speaker.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get outputThisPhone;

  /// B-S37 row: a Bluetooth output that has no name.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth device'**
  String get outputBluetoothDevice;

  /// B-S37 row's second line: the phone's speaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get outputKindSpeaker;

  /// B-S37 row's second line: wired headphones or a headset.
  ///
  /// In en, this message translates to:
  /// **'Wired'**
  String get outputKindWired;

  /// B-S37 row's second line: a Bluetooth device.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get outputKindBluetooth;

  /// B-S37 row's second line: a USB audio device.
  ///
  /// In en, this message translates to:
  /// **'USB'**
  String get outputKindUsb;

  /// B-S37 row's second line: any other output (HDMI, a dock, a line out).
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get outputKindOther;

  /// B-S37 row under the outputs: opens Android's output switcher, where sound is moved to another device (S-37).
  ///
  /// In en, this message translates to:
  /// **'Choose another device'**
  String get outputChooseAnother;

  /// B-S40 Car mode's label at the top of the screen (S-40, Studio).
  ///
  /// In en, this message translates to:
  /// **'Car mode'**
  String get carModeTitle;

  /// B-S40 Car mode's close button, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Leave car mode'**
  String get carModeLeave;

  /// Accessible name of Car mode's Up next tile: opens Up next; {title} is the song that plays next (B-S40).
  ///
  /// In en, this message translates to:
  /// **'Up next: {title}'**
  String carModeUpNextLabel(String title);

  /// B-S39 Visualizer's close button at the top right, read by screen readers (S-39, Studio).
  ///
  /// In en, this message translates to:
  /// **'Close visualizer'**
  String get visualizerClose;

  /// B-S37 volume slider, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get outputVolume;

  /// B-S37 volume slider's value, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String outputVolumeValue(int percent);

  /// WI-063 B-S37 Cast device row's second line: a speaker with Cast (Nest Audio, Google Home).
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi speaker'**
  String get outputCastKindSpeaker;

  /// WI-063 B-S37 Cast device row's second line: a TV, Chromecast or display with Cast.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get outputCastKindScreen;

  /// WI-063 B-S37 Cast device row's second line while the phone connects to it.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get outputCastConnecting;

  /// WI-063 B-S37 Cast device row's second line while music plays on it.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get outputCastConnected;

  /// WI-063 B-S37 Cast device row's second line while casting stops.
  ///
  /// In en, this message translates to:
  /// **'Disconnecting…'**
  String get outputCastDisconnecting;

  /// WI-063 B-S37 what tapping a Cast device row does, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Cast to this device'**
  String get outputCastHintConnect;

  /// WI-063 B-S37 what tapping the Cast device in use does, read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Stop casting'**
  String get outputCastHintDisconnect;

  /// WI-063 B-S37 what tapping a phone output row does while casting (stops casting), read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Play on this phone'**
  String get outputPhoneHint;

  /// WI-063 B-S37 line under the outputs while no Cast device has been found yet.
  ///
  /// In en, this message translates to:
  /// **'Looking for Cast devices on your Wi-Fi…'**
  String get outputCastSearching;

  /// WI-063 B-S37 line when no Cast device was found.
  ///
  /// In en, this message translates to:
  /// **'No Cast devices found. Check that the phone and the device are on the same Wi-Fi.'**
  String get outputCastNoneFound;

  /// WI-063 B-S37 line when the phone has no Wi-Fi for the Cast device to fetch music from.
  ///
  /// In en, this message translates to:
  /// **'Connect the phone to Wi-Fi to cast.'**
  String get outputCastNoWifi;

  /// WI-063 B-S37 line after the Nearby devices permission was refused; the phone plays on.
  ///
  /// In en, this message translates to:
  /// **'Casting needs the Nearby devices permission. Allow it in Settings › Permissions.'**
  String get outputCastRefused;

  /// WI-063 B-S37 button after the Nearby devices permission was refused: opens the app's page in the phone's settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get outputCastOpenSettings;

  /// WI-063 B-S37 one-line reason shown while Android asks for the Nearby devices permission, before casting to {device}.
  ///
  /// In en, this message translates to:
  /// **'Offbeat needs Nearby devices to reach {device} on your Wi-Fi.'**
  String outputCastAsking(String device);

  /// WI-063 B-S37 line when the Cast device did not take the session.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect to {device}.'**
  String outputCastFailed(String device);

  /// WI-063 B-S37 line when casting ended without being asked to (device off, Wi-Fi lost).
  ///
  /// In en, this message translates to:
  /// **'Lost connection to {device}. The music is back on this phone, paused.'**
  String outputCastLost(String device);

  /// WI-063 B-S37 volume slider while casting: it sets the Cast device's own volume; read by screen readers.
  ///
  /// In en, this message translates to:
  /// **'Volume on {device}'**
  String outputCastVolume(String device);

  /// WI-063 Now Playing's output chip and the Studio tab's Output tile while casting: the Cast device's name.
  ///
  /// In en, this message translates to:
  /// **'{device}'**
  String nowPlayingOutputCast(String device);

  /// WI-063 Studio mini-player's second line while casting, after the artist.
  ///
  /// In en, this message translates to:
  /// **'On {device}'**
  String dockCastingTo(String device);

  /// WI-063 B-S40 Car mode's label while casting to {device}.
  ///
  /// In en, this message translates to:
  /// **'Car mode · On {device}'**
  String carModeCastingTo(String device);

  /// S-24: the phone's own storage, first crumb and top folder (B-S24-Folders).
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get foldersPhone;

  /// S-24: a memory card or USB drive, when there is one.
  ///
  /// In en, this message translates to:
  /// **'SD card'**
  String get foldersSdCard;

  /// S-24: one of two or more memory cards.
  ///
  /// In en, this message translates to:
  /// **'SD card {number}'**
  String foldersSdCardNumber(int number);

  /// S-24: how many folders a folder holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder} other{{count} folders}}'**
  String foldersFolderCount(int count);

  /// S-24: how many songs a folder holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String foldersSongCount(int count);

  /// S-24 header under the folder name: "5 folders, 2 songs".
  ///
  /// In en, this message translates to:
  /// **'{folders}, {songs}'**
  String foldersSummary(String folders, String songs);

  /// S-24 folder row: the one artist of every song below it and the song count: "Mira Solanke, 8 songs".
  ///
  /// In en, this message translates to:
  /// **'{artist}, {songs}'**
  String foldersArtistSongs(String artist, String songs);

  /// S-24 button: plays every song in the folder and the folders below it.
  ///
  /// In en, this message translates to:
  /// **'Play folder'**
  String get foldersPlay;

  /// S-24 top bar button (icon only): looks for new or changed music.
  ///
  /// In en, this message translates to:
  /// **'Scan this folder again'**
  String get foldersScanAgain;

  /// S-24 file row's more button (icon only).
  ///
  /// In en, this message translates to:
  /// **'More options for {name}'**
  String foldersFileOptions(String name);

  /// S-24 file row: format and size: "FLAC, 28.4 MB".
  ///
  /// In en, this message translates to:
  /// **'{format}, {size}'**
  String foldersFileDetails(String format, String size);

  /// S-24 file size in MB (decimal units, as Android).
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String foldersSizeMb(String size);

  /// S-24 file size in KB.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String foldersSizeKb(String size);

  /// S-24 switch: whether this folder's music is in the library (off: left out, subfolders too).
  ///
  /// In en, this message translates to:
  /// **'Include in library'**
  String get foldersInclude;

  /// S-24: a folder whose music is left out (switch off).
  ///
  /// In en, this message translates to:
  /// **'Left out of your library'**
  String get foldersLeftOut;

  /// Read out when a folder is left out.
  ///
  /// In en, this message translates to:
  /// **'{name} left out of your library'**
  String foldersLeftOutAnnouncement(String name);

  /// Read out when a folder is taken back in.
  ///
  /// In en, this message translates to:
  /// **'{name} is back in your library'**
  String foldersIncludedAnnouncement(String name);

  /// S-24 when the library has no folders.
  ///
  /// In en, this message translates to:
  /// **'No music folders yet'**
  String get foldersEmptyTitle;

  /// S-24 empty state body.
  ///
  /// In en, this message translates to:
  /// **'Folders with songs on this phone show up here.'**
  String get foldersEmptyBody;

  /// Simple's Music folders sheet row: where the folder is and its songs: "Phone, 120 songs".
  ///
  /// In en, this message translates to:
  /// **'{volume}, {songs}'**
  String foldersVolumeDetails(String volume, String songs);

  /// Simple's Music folders sheet row of a folder left out of the library.
  ///
  /// In en, this message translates to:
  /// **'{volume}, left out'**
  String foldersVolumeLeftOut(String volume);

  /// Simple's Music folders sheet: the line under its title.
  ///
  /// In en, this message translates to:
  /// **'Turn a folder off to leave its songs out of your library.'**
  String get settingsMusicFoldersBody;

  /// Value of Music folders when folders are left out of the library.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 left out} other{{count} left out}}'**
  String settingsFoldersLeftOut(int count);

  /// Line under a genre's name on Studio's Genre screen: how many artists and songs of the genre are on the phone (S-23).
  ///
  /// In en, this message translates to:
  /// **'{artists, plural, =1{1 artist} other{{artists} artists}}, {songs, plural, =1{1 song} other{{songs} songs}} in your library'**
  String genreInLibrary(int artists, int songs);

  /// Line under "Focus" on the Genre screen opened from Studio Home's mood chip (S-23).
  ///
  /// In en, this message translates to:
  /// **'Calm songs to think to.'**
  String get genreMoodFocusBody;

  /// Line under "Energy" on the Genre screen opened from Studio Home's mood chip (S-23).
  ///
  /// In en, this message translates to:
  /// **'Loud, quick songs to get you moving.'**
  String get genreMoodEnergyBody;

  /// Line under "Unwind" on the Genre screen opened from Studio Home's mood chip (S-23).
  ///
  /// In en, this message translates to:
  /// **'Slow songs for the end of the day.'**
  String get genreMoodUnwindBody;

  /// Line under "Commute" on the Genre screen opened from Studio Home's mood chip (S-23).
  ///
  /// In en, this message translates to:
  /// **'Songs for the way there and back.'**
  String get genreMoodCommuteBody;

  /// Chip on the Genre screen: shows only the genre's new albums (S-23).
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get genreFilterNew;

  /// Chip on the Genre screen: shows only the genre's most played songs, more of them (S-23).
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get genreFilterPopular;

  /// Chip on the Genre screen: shows only the genre's artists (S-23).
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get genreFilterArtists;

  /// Heading of the Genre screen's shelf of albums, the one with a song added last first (S-23).
  ///
  /// In en, this message translates to:
  /// **'New albums'**
  String get genreNewAlbums;

  /// Heading of the Genre screen's most played songs (S-23).
  ///
  /// In en, this message translates to:
  /// **'Popular songs'**
  String get genrePopularSongs;

  /// Heading of the Genre screen's shelf of artists, under the Artists chip (S-23).
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get genreArtists;

  /// Title when the genre opened has no songs on the phone any more (S-23).
  ///
  /// In en, this message translates to:
  /// **'This genre is gone'**
  String get genreGoneTitle;

  /// Body under genreGoneTitle (S-23).
  ///
  /// In en, this message translates to:
  /// **'No song on this phone is tagged with it now.'**
  String get genreGoneBody;

  /// Title when no song on the phone has a genre that fits the mood opened from Studio Home (S-23).
  ///
  /// In en, this message translates to:
  /// **'Nothing for this mood yet'**
  String get genreMoodEmptyTitle;

  /// Body under genreMoodEmptyTitle (S-23).
  ///
  /// In en, this message translates to:
  /// **'Moods gather your songs by their genre tags. None of your songs has a genre that fits this one.'**
  String get genreMoodEmptyBody;

  /// Title of the History screen (S-26).
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// Top bar button of History: clears every play after a confirmation (S-26).
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get historyClear;

  /// Spoken name of History's "Clear" button (S-26).
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get historyClearSemantics;

  /// History heading over today's plays (S-26).
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyToday;

  /// History heading over yesterday's plays (S-26).
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyYesterday;

  /// History with no plays (S-26).
  ///
  /// In en, this message translates to:
  /// **'Nothing played yet'**
  String get historyEmptyTitle;

  /// Body under historyEmptyTitle (S-26).
  ///
  /// In en, this message translates to:
  /// **'Songs you listen to show up here, by day.'**
  String get historyEmptyBody;

  /// Title of the confirmation sheet before History is cleared (S-26).
  ///
  /// In en, this message translates to:
  /// **'Clear history?'**
  String get historyClearTitle;

  /// Body of the confirmation sheet before History is cleared (S-26).
  ///
  /// In en, this message translates to:
  /// **'Every play on this phone is removed. Play counts, Recently played, your daily mixes and listening stats start again from nothing.'**
  String get historyClearBody;

  /// The confirming button of the sheet before History is cleared (S-26).
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get historyClearConfirm;

  /// Closes the confirmation sheet without clearing History (S-26).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get historyClearCancel;

  /// Read out once History has been cleared (S-26).
  ///
  /// In en, this message translates to:
  /// **'History cleared'**
  String get historyCleared;

  /// B-S54 top bar icon button: opens the tag editor for this song (S-53).
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get trackInfoEditTags;

  /// B-S54 line under the song's title.
  ///
  /// In en, this message translates to:
  /// **'{artist}, {album}'**
  String trackInfoSubtitle(String artist, String album);

  /// B-S54 row name: the file format and its samples.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get trackInfoFormat;

  /// B-S54 row name.
  ///
  /// In en, this message translates to:
  /// **'Bitrate'**
  String get trackInfoBitrate;

  /// B-S54 row name: the song's length.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get trackInfoLength;

  /// B-S54 row name: the file's size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get trackInfoSize;

  /// B-S54 row name: the folders and file name of the song.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get trackInfoLocation;

  /// B-S54 row name: the loudness tags of the file (WI-042). Product term, not translated.
  ///
  /// In en, this message translates to:
  /// **'ReplayGain'**
  String get trackInfoReplayGain;

  /// B-S54 caption above what the file's tags say.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get trackInfoCredits;

  /// B-S54 row name.
  ///
  /// In en, this message translates to:
  /// **'Album artist'**
  String get trackInfoAlbumArtist;

  /// B-S54 row name.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get trackInfoGenre;

  /// B-S54 row name: the song's number on its album.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get trackInfoTrack;

  /// B-S54 row name: the year of the song's tags.
  ///
  /// In en, this message translates to:
  /// **'Released'**
  String get trackInfoReleased;

  /// B-S54 caption above the play history of the song.
  ///
  /// In en, this message translates to:
  /// **'Your listening'**
  String get trackInfoListening;

  /// B-S54 row name: how many times the song was played.
  ///
  /// In en, this message translates to:
  /// **'Plays'**
  String get trackInfoPlays;

  /// B-S54 row name.
  ///
  /// In en, this message translates to:
  /// **'Last played'**
  String get trackInfoLastPlayed;

  /// B-S54 row name: when the song came into the library.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get trackInfoAdded;

  /// B-S54 Format value: the format's name and its samples.
  ///
  /// In en, this message translates to:
  /// **'{format}, {quality}'**
  String trackInfoFormatWith(String format, String quality);

  /// B-S54 Format value: bit depth and sample rate of a lossless file.
  ///
  /// In en, this message translates to:
  /// **'{bitDepth} / {sampleRate}'**
  String trackInfoQuality(String bitDepth, String sampleRate);

  /// B-S54 Format value: bits per sample.
  ///
  /// In en, this message translates to:
  /// **'{bits}-bit'**
  String trackInfoBitDepth(int bits);

  /// B-S54 Format value: the sample rate in kilohertz.
  ///
  /// In en, this message translates to:
  /// **'{khz} kHz'**
  String trackInfoSampleRate(String khz);

  /// B-S54 Bitrate value, in whole kilobits per second.
  ///
  /// In en, this message translates to:
  /// **'{kbps} kbps'**
  String trackInfoKbps(String kbps);

  /// B-S54 Size value under 1 MB (decimal units, as Android).
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String trackInfoSizeKb(String size);

  /// B-S54 Size value (decimal units, as Android).
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String trackInfoSizeMb(String size);

  /// B-S54 Size value (decimal units, as Android).
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String trackInfoSizeGb(String size);

  /// B-S54 ReplayGain value: a gain that turns the song up.
  ///
  /// In en, this message translates to:
  /// **'+{db} dB'**
  String trackInfoGainUp(String db);

  /// B-S54 ReplayGain value: a gain that turns the song down.
  ///
  /// In en, this message translates to:
  /// **'−{db} dB'**
  String trackInfoGainDown(String db);

  /// B-S54 ReplayGain value: the track gain and the album gain.
  ///
  /// In en, this message translates to:
  /// **'Track {track}, album {album}'**
  String trackInfoReplayGainBoth(String track, String album);

  /// B-S54 ReplayGain value: only a track gain.
  ///
  /// In en, this message translates to:
  /// **'Track {track}'**
  String trackInfoReplayGainTrack(String track);

  /// B-S54 ReplayGain value: only an album gain.
  ///
  /// In en, this message translates to:
  /// **'Album {album}'**
  String trackInfoReplayGainAlbum(String album);

  /// B-S54 Track value when the album has more than one disc.
  ///
  /// In en, this message translates to:
  /// **'Disc {disc}, track {track}'**
  String trackInfoDiscTrack(int disc, int track);

  /// B-S54 Last played value: the day as History heads it, then the time.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String trackInfoDayTime(String day, String time);

  /// B-S54 when the song is no longer in the library.
  ///
  /// In en, this message translates to:
  /// **'This song isn\'t in your library any more'**
  String get trackInfoGoneTitle;

  /// B-S54 under the gone title.
  ///
  /// In en, this message translates to:
  /// **'Its file is no longer on this phone.'**
  String get trackInfoGoneBody;

  /// B-S53 top bar title (S-53 Tag editor, Studio).
  ///
  /// In en, this message translates to:
  /// **'Edit tags'**
  String get tagEditorTitle;

  /// B-S53 close button (icon only): leaves without saving the edits.
  ///
  /// In en, this message translates to:
  /// **'Close without saving'**
  String get tagEditorClose;

  /// B-S53 primary button: saves the edits.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get tagEditorSave;

  /// B-S53 the 96 px artwork, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Current artwork'**
  String get tagEditorArtwork;

  /// B-S53 button: picks a photo as the song's artwork.
  ///
  /// In en, this message translates to:
  /// **'Change artwork'**
  String get tagEditorChangeArtwork;

  /// B-S53 under Change artwork while the song shows its album's artwork.
  ///
  /// In en, this message translates to:
  /// **'Taken from the album'**
  String get tagEditorArtworkFromAlbum;

  /// B-S53 under Change artwork once a photo is chosen for the song.
  ///
  /// In en, this message translates to:
  /// **'Chosen for this song'**
  String get tagEditorArtworkChosen;

  /// B-S53 field label.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get tagEditorTitleLabel;

  /// B-S53 field label.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get tagEditorArtistLabel;

  /// B-S53 field label.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get tagEditorAlbumLabel;

  /// B-S53 field label.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get tagEditorYearLabel;

  /// B-S53 field label: the song's number on its album.
  ///
  /// In en, this message translates to:
  /// **'Track'**
  String get tagEditorTrackLabel;

  /// B-S53 under Year when it is not a year from 1 to 9999.
  ///
  /// In en, this message translates to:
  /// **'Use a year like 2025'**
  String get tagEditorYearInvalid;

  /// B-S53 under Track when it is not a whole number from 1 to 999.
  ///
  /// In en, this message translates to:
  /// **'Use a number from 1 to 999'**
  String get tagEditorTrackInvalid;

  /// B-S53 button: puts the file's own tags (and its album's artwork) back in the fields; Save then removes the edits.
  ///
  /// In en, this message translates to:
  /// **'Reset to file tags'**
  String get tagEditorReset;

  /// B-S53 when saving failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the tags. Try again.'**
  String get tagEditorSaveFailed;

  /// B-S53 when the photo picker failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t use that picture. Try another one.'**
  String get tagEditorArtworkFailed;

  /// B-S53 line at the bottom: the file's name and size.
  ///
  /// In en, this message translates to:
  /// **'{name}, {size}'**
  String tagEditorFile(String name, String size);

  /// B-S13 / B-S21 tool button (list-checks): opens Select mode (S-75) on the songs.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectButton;

  /// Screen reader action on a Studio Library song row: opens Select mode (S-75) with that song selected (what a long-press does).
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectLongPressAction;

  /// B-S75 close button.
  ///
  /// In en, this message translates to:
  /// **'Leave select mode'**
  String get selectLeave;

  /// B-S75 top bar: how many songs are selected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectCount(int count);

  /// B-S75 top bar: selects every song in the list.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// B-S75 top bar once every song is selected: clears the selection.
  ///
  /// In en, this message translates to:
  /// **'Select none'**
  String get selectNone;

  /// B-S75 line under the title: the selected songs' total length.
  ///
  /// In en, this message translates to:
  /// **'{length} selected'**
  String selectLength(String length);

  /// B-S75 length under a minute.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String selectLengthSeconds(int seconds);

  /// B-S75 length under an hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min {seconds} s'**
  String selectLengthMinutes(int minutes, int seconds);

  /// B-S75 length from an hour.
  ///
  /// In en, this message translates to:
  /// **'{hours} hr {minutes} min'**
  String selectLengthHours(int hours, int minutes);

  /// B-S75 bulk bar, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Actions for 1 selected song} other{Actions for {count} selected songs}}'**
  String selectActions(int count);

  /// B-S75 bulk bar: opens Add to playlist (S-35) for the selected songs.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get selectAddToPlaylist;

  /// B-S75 bulk bar: the selected songs play after the current one.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get selectPlayNext;

  /// B-S75 bulk bar: the selected songs go to the end of the queue.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get selectAddToQueue;

  /// B-S75 bulk bar: likes every selected song.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get selectLike;

  /// B-S75 bulk bar when every selected song is liked: unlikes them.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get selectUnlike;

  /// Read out after Play next in Select mode.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song plays next} other{{count} songs play next}}'**
  String selectPlayingNext(int count);

  /// Read out after Add to queue in Select mode.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song added to the queue} other{{count} songs added to the queue}}'**
  String selectAddedToQueue(int count);

  /// Read out after Like in Select mode.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song liked} other{{count} songs liked}}'**
  String selectLiked(int count);

  /// Read out after Unlike in Select mode.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song unliked} other{{count} songs unliked}}'**
  String selectUnliked(int count);

  /// B-S75 bulk bar on a playlist (not smart) and Liked songs: takes the selected songs out (unlikes them in Liked songs), with Undo. Owner decision 2026-12-02.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get selectRemove;

  /// B-S75 after Remove, with Undo (and read out).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Removed 1 song from {name}} other{Removed {count} songs from {name}}}'**
  String selectRemoved(int count, String name);

  /// B-S75 when a bulk action failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t do that. Try again.'**
  String get selectActionFailed;

  /// B-S75 row for screen readers (a checkbox).
  ///
  /// In en, this message translates to:
  /// **'{title}, {artist}'**
  String selectSongRow(String title, String artist);

  /// S-21 button (circle-plus): opens the Library's songs in Select mode to add some to this playlist.
  ///
  /// In en, this message translates to:
  /// **'Add songs'**
  String get playlistAddSongs;

  /// Select mode from S-21's Add songs: the one action, adding the selected songs to the playlist.
  ///
  /// In en, this message translates to:
  /// **'Add to {playlist}'**
  String addSongsAddTo(String playlist);

  /// Read out after adding songs from Add songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song added to {playlist}} other{{count} songs added to {playlist}}}'**
  String addSongsAdded(int count, String playlist);

  /// S-52 Smart playlist (B-S52; WI-047): the screen's name in its top bar.
  ///
  /// In en, this message translates to:
  /// **'Smart playlist'**
  String get smartTitle;

  /// S-52 Smart playlist (B-S52; WI-047): the x in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Close without saving'**
  String get smartClose;

  /// S-52 Smart playlist (B-S52; WI-047): saves the playlist and its rules.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get smartSave;

  /// S-52 Smart playlist (B-S52; WI-047): the name field's label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get smartNameLabel;

  /// S-52 Smart playlist (B-S52; WI-047): before the All / Any switch.
  ///
  /// In en, this message translates to:
  /// **'Include songs that match'**
  String get smartMatchLabel;

  /// S-52 Smart playlist (B-S52; WI-047): every rule must hold.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get smartMatchAll;

  /// S-52 Smart playlist (B-S52; WI-047): one rule is enough.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get smartMatchAny;

  /// S-52 Smart playlist (B-S52; WI-047): the dashed button under the rules.
  ///
  /// In en, this message translates to:
  /// **'Add a rule'**
  String get smartAddRule;

  /// S-52 Smart playlist (B-S52; WI-047): the x at the end of a rule row.
  ///
  /// In en, this message translates to:
  /// **'Remove rule: {rule}'**
  String smartRemoveRule(String rule);

  /// S-52 Smart playlist (B-S52; WI-047): a rule read as one line (screen readers).
  ///
  /// In en, this message translates to:
  /// **'{field} {operator} {value}'**
  String smartRule(String field, String operator, String value);

  /// S-52 Smart playlist (B-S52; WI-047): a rule's first part.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get smartFieldGenre;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's first part.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get smartFieldYear;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's first part.
  ///
  /// In en, this message translates to:
  /// **'Plays'**
  String get smartFieldPlays;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's first part.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get smartFieldAdded;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's first part.
  ///
  /// In en, this message translates to:
  /// **'Liked'**
  String get smartFieldLiked;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's second part.
  ///
  /// In en, this message translates to:
  /// **'is'**
  String get smartOperatorIs;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's second part.
  ///
  /// In en, this message translates to:
  /// **'is not'**
  String get smartOperatorIsNot;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's second part.
  ///
  /// In en, this message translates to:
  /// **'between'**
  String get smartOperatorBetween;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's second part.
  ///
  /// In en, this message translates to:
  /// **'fewer than'**
  String get smartOperatorFewerThan;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's second part.
  ///
  /// In en, this message translates to:
  /// **'more than'**
  String get smartOperatorMoreThan;

  /// S-52 Smart playlist (B-S52; WI-047): a rule's second part.
  ///
  /// In en, this message translates to:
  /// **'within'**
  String get smartOperatorWithin;

  /// S-52 Smart playlist (B-S52; WI-047): a Year rule's years.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to}'**
  String smartYearRange(String from, String to);

  /// S-52 Smart playlist (B-S52; WI-047): an Added within rule's period.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String smartDays(int count);

  /// S-52 Smart playlist (B-S52; WI-047): an Added within rule's period.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week} other{{count} weeks}}'**
  String smartWeeks(int count);

  /// S-52 Smart playlist (B-S52; WI-047): an Added within rule's period.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String smartMonths(int count);

  /// S-52 Smart playlist (B-S52; WI-047): Liked is Yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get smartLikedYes;

  /// S-52 Smart playlist (B-S52; WI-047): Liked is No (not liked).
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get smartLikedNo;

  /// S-52 Smart playlist (B-S52; WI-047): the limit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Up to 1 song} other{Up to {count} songs}}'**
  String smartLimit(int count);

  /// S-52 Smart playlist (B-S52; WI-047): no limit.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get smartNoLimit;

  /// S-52 Smart playlist (B-S52; WI-047): an order of the playlist's songs.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get smartSortNewestFirst;

  /// S-52 Smart playlist (B-S52; WI-047): an order of the playlist's songs.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get smartSortOldestFirst;

  /// S-52 Smart playlist (B-S52; WI-047): an order of the playlist's songs.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get smartSortTitle;

  /// S-52 Smart playlist (B-S52; WI-047): an order of the playlist's songs.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get smartSortArtist;

  /// S-52 Smart playlist (B-S52; WI-047): an order of the playlist's songs.
  ///
  /// In en, this message translates to:
  /// **'Most played'**
  String get smartSortMostPlayed;

  /// S-52 Smart playlist (B-S52; WI-047): an order of the playlist's songs.
  ///
  /// In en, this message translates to:
  /// **'Least played'**
  String get smartSortLeastPlayed;

  /// S-52 Smart playlist (B-S52; WI-047): an order of the playlist's songs.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get smartSortRandom;

  /// S-52 Smart playlist (B-S52; WI-047): the live count over the songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No songs match} =1{1 song matches} other{{count} songs match}}'**
  String smartMatchCount(int count);

  /// S-52 Smart playlist (B-S52; WI-047): beside the live count.
  ///
  /// In en, this message translates to:
  /// **'Updates as you listen'**
  String get smartUpdates;

  /// S-52 Smart playlist (B-S52; WI-047): the sheet of a rule's first part.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get smartChooseRule;

  /// S-52 Smart playlist (B-S52; WI-047): the sheet of an Added rule's period.
  ///
  /// In en, this message translates to:
  /// **'Added within'**
  String get smartChooseAdded;

  /// S-52 Smart playlist (B-S52; WI-047): the sheet of a Year rule's years.
  ///
  /// In en, this message translates to:
  /// **'Years'**
  String get smartChooseYears;

  /// S-52 Smart playlist (B-S52; WI-047): the first year's field.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get smartYearFrom;

  /// S-52 Smart playlist (B-S52; WI-047): the last year's field.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get smartYearTo;

  /// S-52 Smart playlist (B-S52; WI-047): under the year fields.
  ///
  /// In en, this message translates to:
  /// **'Enter years from 1 to 9999, the first not after the second'**
  String get smartYearError;

  /// S-52 Smart playlist (B-S52; WI-047): under the plays field.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 0 to 99999'**
  String get smartPlaysError;

  /// S-52 Smart playlist (B-S52; WI-047): the limit's sheet.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get smartChooseLimit;

  /// S-52 Smart playlist (B-S52; WI-047): the order's sheet.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get smartChooseSort;

  /// S-52 Smart playlist (B-S52; WI-047): confirms a sheet.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get smartDone;

  /// S-52 Smart playlist (B-S52; WI-047): closes a sheet without a change.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get smartCancel;

  /// S-52 Smart playlist (B-S52; WI-047): when saving failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the playlist. Try again.'**
  String get smartSaveFailed;

  /// S-21 a smart playlist's options (Studio): opens S-52 (WI-047).
  ///
  /// In en, this message translates to:
  /// **'Edit rules'**
  String get smartEditRules;

  /// Studio Library, Playlists list: opens S-52 (WI-047).
  ///
  /// In en, this message translates to:
  /// **'New smart playlist'**
  String get libraryNewSmartPlaylist;

  /// S-21 a smart playlist with no songs (WI-047).
  ///
  /// In en, this message translates to:
  /// **'Songs that match its rules show up here.'**
  String get smartPlaylistEmptyBody;

  /// S-62 Listening stats: a grid line's label in whole hours (WI-048).
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String statsAxisHours(int hours);

  /// S-62 Listening stats: a grid line's label under an hour (WI-048).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String statsAxisMinutes(int minutes);

  /// S-62 Listening stats: the zero line's label (WI-048).
  ///
  /// In en, this message translates to:
  /// **'0'**
  String get statsAxisZero;

  /// S-62 Listening stats (WI-048): the title.
  ///
  /// In en, this message translates to:
  /// **'Listening stats'**
  String get statsTitle;

  /// S-62 Listening stats (WI-048): what the Week / Month / Year control is called to a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get statsPeriods;

  /// S-62 Listening stats (WI-048): period option.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get statsPeriodWeek;

  /// S-62 Listening stats (WI-048): period option.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get statsPeriodMonth;

  /// S-62 Listening stats (WI-048): period option.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get statsPeriodYear;

  /// S-62 Listening stats (WI-048): the caption over the total when no day is picked.
  ///
  /// In en, this message translates to:
  /// **'{period, select, week{This week} month{This month} other{This year}}'**
  String statsThisPeriod(String period);

  /// S-62 Listening stats (WI-048): the change against the period before, up.
  ///
  /// In en, this message translates to:
  /// **'{time} more than {period, select, week{last week} month{last month} other{last year}}'**
  String statsMoreThanLast(String time, String period);

  /// S-62 Listening stats (WI-048): the change against the period before, down.
  ///
  /// In en, this message translates to:
  /// **'{time} less than {period, select, week{last week} month{last month} other{last year}}'**
  String statsLessThanLast(String time, String period);

  /// S-62 Listening stats (WI-048): no change against the period before (to the minute).
  ///
  /// In en, this message translates to:
  /// **'Same as {period, select, week{last week} month{last month} other{last year}}'**
  String statsSameAsLast(String period);

  /// S-62 Listening stats (WI-048): the line under the total when nothing was played in this period or the one before.
  ///
  /// In en, this message translates to:
  /// **'Nothing played yet'**
  String get statsNothingYet;

  /// S-62 Listening stats (WI-048): what the column chart says to a screen reader.
  ///
  /// In en, this message translates to:
  /// **'Listening per {period, select, year{month this year} week{day this week} other{day this month}}. {name} was the longest at {time}.'**
  String statsChart(String period, String name, String time);

  /// S-62 Listening stats (WI-048): what the column chart says before anything was played.
  ///
  /// In en, this message translates to:
  /// **'Listening per {period, select, year{month this year} week{day this week} other{day this month}}. Nothing played yet.'**
  String statsChartNone(String period);

  /// S-62 Listening stats (WI-048): section heading.
  ///
  /// In en, this message translates to:
  /// **'Top artists'**
  String get statsTopArtists;

  /// S-62 Listening stats (WI-048): section heading (the artboard draws no top tracks; the WI asks for them).
  ///
  /// In en, this message translates to:
  /// **'Top songs'**
  String get statsTopSongs;

  /// S-62 Listening stats (WI-048): how many different songs were played in the period, beside Top songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song played} other{{count} songs played}}'**
  String statsSongsPlayed(int count);

  /// S-62 Listening stats (WI-048): a top song's plays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 play} other{{count} plays}}'**
  String statsPlays(int count);

  /// S-62 Listening stats (WI-048): section heading.
  ///
  /// In en, this message translates to:
  /// **'When you listen'**
  String get statsWhenYouListen;

  /// S-62 Listening stats (WI-048): part of the day, 5 am to noon.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get statsMorning;

  /// S-62 Listening stats (WI-048): part of the day, noon to 5 pm.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get statsAfternoon;

  /// S-62 Listening stats (WI-048): part of the day, 5 pm to 10 pm.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get statsEvening;

  /// S-62 Listening stats (WI-048): part of the day, 10 pm to 5 am.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get statsNight;

  /// S-62 Listening stats (WI-048): a part of the day's share of the time.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String statsPercent(int percent);

  /// S-62 Listening stats (WI-048): under the chart when nothing was played in the period.
  ///
  /// In en, this message translates to:
  /// **'Play some music and your top artists, songs and times show up here.'**
  String get statsEmptyBody;

  /// Studio Lyrics tab (WI-049): the Share lines button once lines are picked; opens the lyric share card (S-38) with them.
  ///
  /// In en, this message translates to:
  /// **'Share {count, plural, =1{1 line} other{{count} lines}}'**
  String lyricsShareSelected(int count);

  /// Screen reader hint for the long-press action on a lyric line in Studio's Lyrics tab (WI-049): picks or unpicks the line for the lyric share card (S-38).
  ///
  /// In en, this message translates to:
  /// **'Picks this line for a share card'**
  String get lyricsSelectLine;

  /// Screen reader value of a lyric line picked for the share card in Studio's Lyrics tab (WI-049).
  ///
  /// In en, this message translates to:
  /// **'Picked for sharing'**
  String get lyricsLineSelected;

  /// S-38 Lyric share card (WI-049): the title in the top bar.
  ///
  /// In en, this message translates to:
  /// **'Share lines'**
  String get lyricShareTitle;

  /// S-38 Lyric share card (WI-049): accessible name of the close button (back to the lyrics).
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get lyricShareClose;

  /// S-38 Lyric share card (WI-049): the primary button that shares the card as an image.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get lyricShareShare;

  /// S-38 Lyric share card (WI-049): accessible name of the card's preview (its lines, title and artist are read inside it).
  ///
  /// In en, this message translates to:
  /// **'Card preview'**
  String get lyricShareCardPreview;

  /// S-38 Lyric share card (WI-049): accessible name of the group of four style swatches.
  ///
  /// In en, this message translates to:
  /// **'Card style'**
  String get lyricShareStyleGroup;

  /// S-38 Lyric share card (WI-049): style in the song's colours.
  ///
  /// In en, this message translates to:
  /// **'Sleeve'**
  String get lyricShareStyleSleeve;

  /// S-38 Lyric share card (WI-049): style in the song's colours, swapped.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get lyricShareStyleReversed;

  /// S-38 Lyric share card (WI-049): dark style.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get lyricShareStyleNight;

  /// S-38 Lyric share card (WI-049): light style.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get lyricShareStylePaper;

  /// S-38 Lyric share card (WI-049): card format chip (4:5).
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get lyricShareFormatPortrait;

  /// S-38 Lyric share card (WI-049): card format chip (1:1).
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get lyricShareFormatSquare;

  /// S-38 Lyric share card (WI-049): card format chip (16:9).
  ///
  /// In en, this message translates to:
  /// **'Wide'**
  String get lyricShareFormatWide;

  /// S-38 Lyric share card (WI-049): shown under the options when the card could not be made or handed to the share sheet.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share the card. Try again.'**
  String get lyricShareFailed;

  /// WI-052 error state: one song of the queue could not be played (file gone, moved or unreadable) and was skipped; shown above the dock.
  ///
  /// In en, this message translates to:
  /// **'Skipped “{title}”: its file is missing or can\'t be read.'**
  String playbackSkippedOne(String title);

  /// WI-052 error state: several songs of the queue could not be played and were skipped; shown above the dock.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Skipped 1 song: its file is missing or can\'t be read.} other{Skipped {count} songs: their files are missing or can\'t be read.}}'**
  String playbackSkippedMany(int count);

  /// WI-052 error state: no song of the queue can be played, so playback stopped; shown above the dock.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Can\'t play this song: its file is missing or can\'t be read.} other{Can\'t play these songs: their files are missing or can\'t be read.}}'**
  String playbackNothingPlayable(int count);

  /// WI-062: while casting, one song of the queue is in a format the Cast device can't play (e.g. ALAC) and was skipped; shown above the dock.
  ///
  /// In en, this message translates to:
  /// **'Skipped “{title}”: the Cast device can\'t play its format.'**
  String castSkippedOne(String title);

  /// WI-062: while casting, several songs the Cast device can't play were skipped; shown above the dock.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Skipped 1 song: the Cast device can\'t play its format.} other{Skipped {count} songs: the Cast device can\'t play their format.}}'**
  String castSkippedMany(int count);

  /// WI-062: while casting, nothing left in the queue can be played by the Cast device, so playback stopped; shown above the dock.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Can\'t cast this song: the Cast device can\'t play its format.} other{Can\'t cast these songs: the Cast device can\'t play their format.}}'**
  String castNothingPlayable(int count);

  /// WI-052 error state: banner at the top of the Library when access to the phone's music was taken away while songs are stored (with "Allow access", or "Open settings" after a refusal).
  ///
  /// In en, this message translates to:
  /// **'Offbeat can\'t read your music any more. Your songs and playlists are kept, but nothing plays until you allow access again.'**
  String get libraryAccessLostBanner;

  /// WI-052 error state: banner at the top of the Library when the last scan could not store album covers (storage full); its action scans the phone again.
  ///
  /// In en, this message translates to:
  /// **'Your phone is out of space, so some album covers weren\'t saved. Free up some space, then try again.'**
  String get libraryArtworkNotSavedBanner;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
