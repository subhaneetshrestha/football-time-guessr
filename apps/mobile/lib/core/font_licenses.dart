import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _fontLicenses = {
  'Lilita One': 'assets/fonts/OFL-lilitaone.txt',
  'Fredoka': 'assets/fonts/OFL-fredoka.txt',
  'Nunito': 'assets/fonts/OFL-nunito.txt',
};

/// Lists the bundled fonts' SIL Open Font Licences on the app's licence page.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: family, value: asset) in _fontLicenses.entries) {
      yield LicenseEntryWithLineBreaks([
        family,
      ], await rootBundle.loadString(asset));
    }
  });
}
