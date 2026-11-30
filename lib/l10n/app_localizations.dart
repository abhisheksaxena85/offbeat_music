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
