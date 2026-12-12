// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Football Time Guessr';

  @override
  String get dailyRoundBadge => 'Daily round';

  @override
  String photoProgress(int current, int total) {
    return 'Photo $current of $total';
  }

  @override
  String roundTrackerLabel(int current, int total) {
    return 'Round progress, photo $current of $total';
  }

  @override
  String photoLabel(int number) {
    return 'Football photo $number';
  }

  @override
  String get photoLoadError => 'This photo could not be loaded.';

  @override
  String photoAttribution(String artist, String license) {
    return 'Photo by $artist · $license';
  }

  @override
  String licenceLinkLabel(String license) {
    return 'Licence $license. Opens the photo\'s source page.';
  }

  @override
  String get linkOpenFailed => 'Couldn\'t open the link.';

  @override
  String get mapLabel => 'World map. Tap to drop your pin.';

  @override
  String get mapLabelLocked => 'World map with your pin and the answer.';

  @override
  String get mapHint => 'Tap the map to drop a pin';

  @override
  String get yearSliderLabel => 'Your year';

  @override
  String get previousYear => 'One year earlier';

  @override
  String get nextYear => 'One year later';

  @override
  String yearValue(int year) {
    return '$year';
  }

  @override
  String get lockInGuess => 'Lock in guess';

  @override
  String get nextPhoto => 'Next photo';

  @override
  String get seeFullTime => 'Blow the final whistle';

  @override
  String get loadingRound => 'Warming up the pitch…';

  @override
  String get failureNetwork =>
      'Can\'t reach the game server. Check your connection and try again.';

  @override
  String get failureInvalidData =>
      'The server sent a round we couldn\'t read. Try again in a moment.';

  @override
  String get retry => 'Try again';

  @override
  String get fullTimeTitle => 'Full time';

  @override
  String get failureTitle => 'Off the post';

  @override
  String get guessCaption => 'Where and when was this taken?';

  @override
  String get noPinHint =>
      'No pin yet. Tap the pitch to drop one, then lock in.';

  @override
  String answerMarkerLabel(int year) {
    return 'Answer: $year';
  }

  @override
  String get answerTitle => 'The answer';

  @override
  String get timeUpTitle => 'Time\'s up';

  @override
  String get timeUpMessage =>
      'The whistle went before you locked in. Here\'s where and when it was.';

  @override
  String answerYearVenue(int year, String venue) {
    return '$year at $venue';
  }

  @override
  String timerLabel(int seconds) {
    return '$seconds seconds left';
  }

  @override
  String zoomLevel(int percent) {
    return '$percent%';
  }

  @override
  String get resetZoom => 'Reset';

  @override
  String get zoomHint => 'Pinch to zoom';

  @override
  String get enterFullscreen => 'Full screen';

  @override
  String get exitFullscreen => 'Exit full screen';

  @override
  String fullTimeBody(int count, String date) {
    return 'That\'s all $count photos for $date. Come back tomorrow for a fresh round.';
  }
}
