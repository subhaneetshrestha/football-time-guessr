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
  String photoCredit(String artist) {
    return 'Photo by $artist · ';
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
  String get mapLoadFailed => 'The map didn\'t load. Check your connection.';

  @override
  String get mapAttribution =>
      'OpenFreeMap © OpenMapTiles Data from OpenStreetMap';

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
  String distanceOff(int km) {
    final intl.NumberFormat kmNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String kmString = kmNumberFormat.format(km);

    return '$kmString km off';
  }

  @override
  String get noPinDistance => 'No pin';

  @override
  String get exactYear => 'Exact year';

  @override
  String yearsOff(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years off',
      one: '1 year off',
    );
    return '$_temp0';
  }

  @override
  String locationPoints(int points) {
    return 'Location: $points';
  }

  @override
  String yearPoints(int points) {
    return 'Year: $points';
  }

  @override
  String photoPoints(int points) {
    return 'This photo: $points points';
  }

  @override
  String roundTotalSoFar(int points) {
    return 'Round total: $points';
  }

  @override
  String fullTimeScore(int points, int max) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);
    final intl.NumberFormat maxNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String maxString = maxNumberFormat.format(max);

    return '$pointsString out of $maxString points';
  }

  @override
  String fullTimePhotoScore(int number, int points) {
    return 'Photo $number: $points';
  }

  @override
  String fullTimeBody(int count, String date) {
    return 'That\'s all $count photos for $date. Come back tomorrow for a fresh round.';
  }

  @override
  String get reminderChannelName => 'Daily round';

  @override
  String get reminderTitle => 'Today\'s round is ready';

  @override
  String get reminderBody => '10 new photos. When and where were they taken?';

  @override
  String get reminderOptInPrompt => 'Remind me when the next round is ready';

  @override
  String reminderEnable(String time) {
    return 'Remind me at $time';
  }

  @override
  String reminderSwitchLabel(String time) {
    return 'Daily reminder at $time';
  }

  @override
  String get reminderChange => 'Change time';

  @override
  String get reminderPickerHelp => 'Reminder time';

  @override
  String get reminderPermissionDenied =>
      'Notifications are blocked, so no reminder was set. You can allow them in your system settings.';

  @override
  String get reminderScheduleFailed =>
      'This device wouldn\'t set the reminder. Try again in a moment.';
}
