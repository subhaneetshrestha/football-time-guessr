import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Football Time Guessr'**
  String get appTitle;

  /// Sticker next to the game name
  ///
  /// In en, this message translates to:
  /// **'Daily round'**
  String get dailyRoundBadge;

  /// No description provided for @photoProgress.
  ///
  /// In en, this message translates to:
  /// **'Photo {current} of {total}'**
  String photoProgress(int current, int total);

  /// No description provided for @roundTrackerLabel.
  ///
  /// In en, this message translates to:
  /// **'Round progress, photo {current} of {total}'**
  String roundTrackerLabel(int current, int total);

  /// No description provided for @photoLabel.
  ///
  /// In en, this message translates to:
  /// **'Football photo {number}'**
  String photoLabel(int number);

  /// No description provided for @photoLoadError.
  ///
  /// In en, this message translates to:
  /// **'This photo could not be loaded.'**
  String get photoLoadError;

  /// Start of the photo credit, ending where the licence name follows
  ///
  /// In en, this message translates to:
  /// **'Photo by {artist} · '**
  String photoCredit(String artist);

  /// Screen reader label of the licence link in the photo credit
  ///
  /// In en, this message translates to:
  /// **'Licence {license}. Opens the photo\'s source page.'**
  String licenceLinkLabel(String license);

  /// No description provided for @linkOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the link.'**
  String get linkOpenFailed;

  /// No description provided for @mapLabel.
  ///
  /// In en, this message translates to:
  /// **'World map. Tap to drop your pin.'**
  String get mapLabel;

  /// No description provided for @mapLabelLocked.
  ///
  /// In en, this message translates to:
  /// **'World map with your pin and the answer.'**
  String get mapLabelLocked;

  /// No description provided for @mapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to drop a pin'**
  String get mapHint;

  /// No description provided for @mapLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The map didn\'t load. Check your connection.'**
  String get mapLoadFailed;

  /// No description provided for @mapAttribution.
  ///
  /// In en, this message translates to:
  /// **'OpenFreeMap © OpenMapTiles Data from OpenStreetMap'**
  String get mapAttribution;

  /// No description provided for @yearSliderLabel.
  ///
  /// In en, this message translates to:
  /// **'Your year'**
  String get yearSliderLabel;

  /// No description provided for @previousYear.
  ///
  /// In en, this message translates to:
  /// **'One year earlier'**
  String get previousYear;

  /// No description provided for @nextYear.
  ///
  /// In en, this message translates to:
  /// **'One year later'**
  String get nextYear;

  /// No description provided for @yearValue.
  ///
  /// In en, this message translates to:
  /// **'{year}'**
  String yearValue(int year);

  /// No description provided for @lockInGuess.
  ///
  /// In en, this message translates to:
  /// **'Lock in guess'**
  String get lockInGuess;

  /// No description provided for @nextPhoto.
  ///
  /// In en, this message translates to:
  /// **'Next photo'**
  String get nextPhoto;

  /// No description provided for @seeFullTime.
  ///
  /// In en, this message translates to:
  /// **'Blow the final whistle'**
  String get seeFullTime;

  /// No description provided for @loadingRound.
  ///
  /// In en, this message translates to:
  /// **'Warming up the pitch…'**
  String get loadingRound;

  /// No description provided for @failureNetwork.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the game server. Check your connection and try again.'**
  String get failureNetwork;

  /// No description provided for @failureInvalidData.
  ///
  /// In en, this message translates to:
  /// **'The server sent a round we couldn\'t read. Try again in a moment.'**
  String get failureInvalidData;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @fullTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Full time'**
  String get fullTimeTitle;

  /// No description provided for @failureTitle.
  ///
  /// In en, this message translates to:
  /// **'Off the post'**
  String get failureTitle;

  /// No description provided for @guessCaption.
  ///
  /// In en, this message translates to:
  /// **'Where and when was this taken?'**
  String get guessCaption;

  /// No description provided for @noPinHint.
  ///
  /// In en, this message translates to:
  /// **'No pin yet. Tap the pitch to drop one, then lock in.'**
  String get noPinHint;

  /// No description provided for @answerMarkerLabel.
  ///
  /// In en, this message translates to:
  /// **'Answer: {year}'**
  String answerMarkerLabel(int year);

  /// No description provided for @answerTitle.
  ///
  /// In en, this message translates to:
  /// **'The answer'**
  String get answerTitle;

  /// No description provided for @timeUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Time\'s up'**
  String get timeUpTitle;

  /// No description provided for @timeUpMessage.
  ///
  /// In en, this message translates to:
  /// **'The whistle went before you locked in. Here\'s where and when it was.'**
  String get timeUpMessage;

  /// No description provided for @answerYearVenue.
  ///
  /// In en, this message translates to:
  /// **'{year} at {venue}'**
  String answerYearVenue(int year, String venue);

  /// No description provided for @timerLabel.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds left'**
  String timerLabel(int seconds);

  /// No description provided for @zoomLevel.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String zoomLevel(int percent);

  /// No description provided for @resetZoom.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetZoom;

  /// No description provided for @zoomHint.
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom'**
  String get zoomHint;

  /// No description provided for @enterFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get enterFullscreen;

  /// No description provided for @exitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get exitFullscreen;

  /// No description provided for @distanceOff.
  ///
  /// In en, this message translates to:
  /// **'{km} km off'**
  String distanceOff(int km);

  /// No description provided for @noPinDistance.
  ///
  /// In en, this message translates to:
  /// **'No pin'**
  String get noPinDistance;

  /// No description provided for @exactYear.
  ///
  /// In en, this message translates to:
  /// **'Exact year'**
  String get exactYear;

  /// No description provided for @yearsOff.
  ///
  /// In en, this message translates to:
  /// **'{years, plural, one{1 year off} other{{years} years off}}'**
  String yearsOff(int years);

  /// No description provided for @locationPoints.
  ///
  /// In en, this message translates to:
  /// **'Location: {points}'**
  String locationPoints(int points);

  /// No description provided for @yearPoints.
  ///
  /// In en, this message translates to:
  /// **'Year: {points}'**
  String yearPoints(int points);

  /// No description provided for @photoPoints.
  ///
  /// In en, this message translates to:
  /// **'This photo: {points} points'**
  String photoPoints(int points);

  /// No description provided for @roundTotalSoFar.
  ///
  /// In en, this message translates to:
  /// **'Round total: {points}'**
  String roundTotalSoFar(int points);

  /// No description provided for @fullTimeScore.
  ///
  /// In en, this message translates to:
  /// **'{points} out of {max} points'**
  String fullTimeScore(int points, int max);

  /// No description provided for @fullTimePhotoScore.
  ///
  /// In en, this message translates to:
  /// **'Photo {number}: {points}'**
  String fullTimePhotoScore(int number, int points);

  /// No description provided for @fullTimeBody.
  ///
  /// In en, this message translates to:
  /// **'That\'s all {count} photos for {date}. Come back tomorrow for a fresh round.'**
  String fullTimeBody(int count, String date);

  /// Name of the Android notification channel for daily round reminders
  ///
  /// In en, this message translates to:
  /// **'Daily round'**
  String get reminderChannelName;

  /// Title of the daily round reminder notification
  ///
  /// In en, this message translates to:
  /// **'Today\'s round is ready'**
  String get reminderTitle;

  /// Body of the daily round reminder notification
  ///
  /// In en, this message translates to:
  /// **'10 new photos. When and where were they taken?'**
  String get reminderBody;

  /// No description provided for @reminderOptInPrompt.
  ///
  /// In en, this message translates to:
  /// **'Remind me when the next round is ready'**
  String get reminderOptInPrompt;

  /// No description provided for @reminderEnable.
  ///
  /// In en, this message translates to:
  /// **'Remind me at {time}'**
  String reminderEnable(String time);

  /// No description provided for @reminderSwitchLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder at {time}'**
  String reminderSwitchLabel(String time);

  /// No description provided for @reminderChange.
  ///
  /// In en, this message translates to:
  /// **'Change time'**
  String get reminderChange;

  /// No description provided for @reminderPickerHelp.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderPickerHelp;

  /// No description provided for @reminderPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked, so no reminder was set. You can allow them in your system settings.'**
  String get reminderPermissionDenied;

  /// No description provided for @reminderScheduleFailed.
  ///
  /// In en, this message translates to:
  /// **'This device wouldn\'t set the reminder. Try again in a moment.'**
  String get reminderScheduleFailed;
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
