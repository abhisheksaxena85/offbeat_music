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
}
