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
}
