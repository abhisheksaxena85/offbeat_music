import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Asset path of the bundled font's licence (SIL OFL 1.1).
const String bricolageLicenceAsset = 'assets/fonts/OFL.txt';

/// Package name under which the licence appears on the licence page.
const String bricolageLicencePackage = 'Bricolage Grotesque';

bool _registered = false;

/// Adds the Bricolage Grotesque licence to [LicenseRegistry], once.
///
/// Safe to call more than once; later calls do nothing.
void registerFontLicences() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(bricolageLicenceAsset);
    yield LicenseEntryWithLineBreaks(const [bricolageLicencePackage], text);
  });
}
