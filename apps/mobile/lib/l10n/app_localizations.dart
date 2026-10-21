import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
  ];

  /// This language's name in itself. Shown in the language sheet (01.1) and the language pill (01).
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageNativeName;

  /// This language's name in English. Shown under the native name when the two differ (01.1).
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishName;

  /// The wordmark under the logo (01).
  ///
  /// In en, this message translates to:
  /// **'Frndu'**
  String get brandName;

  /// No description provided for @splashHeadline.
  ///
  /// In en, this message translates to:
  /// **'Talk to someone who gets you.'**
  String get splashHeadline;

  /// No description provided for @splashDescription.
  ///
  /// In en, this message translates to:
  /// **'Real conversations with real people, anytime you need a friend.'**
  String get splashDescription;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get getStarted;

  /// Screen-reader label of the language pill (01).
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get changeLanguage;

  /// Legal line under the main button (01, 02). {terms} and {privacy} are links.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our {terms} and {privacy}'**
  String legalAgreement(String terms, String privacy);

  /// No description provided for @termsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get termsLink;

  /// No description provided for @privacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyLink;

  /// No description provided for @languageSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get languageSheetTitle;

  /// Screen-reader label of the back button.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// Screen-reader label of the onboarding step bar.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String stepOf(int step, int total);

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get offlineBanner;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t connect right now. Try again in a moment.'**
  String get genericError;

  /// No description provided for @phoneTitle.
  ///
  /// In en, this message translates to:
  /// **'How should we reach you?'**
  String get phoneTitle;

  /// No description provided for @phoneDescription.
  ///
  /// In en, this message translates to:
  /// **'We\'ll text you a code to confirm it\'s you.'**
  String get phoneDescription;

  /// Hint text drawn inside the empty phone field (02). UI copy, not data.
  ///
  /// In en, this message translates to:
  /// **'98765 43210'**
  String get phoneHint;

  /// No description provided for @phoneFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneFieldLabel;

  /// No description provided for @phoneCountryButton.
  ///
  /// In en, this message translates to:
  /// **'Country code {dialCode}. Change country'**
  String phoneCountryButton(String dialCode);

  /// No description provided for @phoneCountryButtonEmpty.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get phoneCountryButtonEmpty;

  /// No description provided for @phonePrivacy.
  ///
  /// In en, this message translates to:
  /// **'We only use your number to sign you in.'**
  String get phonePrivacy;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send Verification Code'**
  String get sendCode;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'That number doesn\'t look right. Check it and try again.'**
  String get phoneInvalid;

  /// No description provided for @phoneRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again in {time}'**
  String phoneRateLimited(String time);

  /// No description provided for @phoneSendFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send the code right now. Try again in a moment.'**
  String get phoneSendFailed;

  /// PLACEHOLDER copy from the design (PRD D8, tasks.md T-11). Not final.
  ///
  /// In en, this message translates to:
  /// **'This number can\'t be used. Please contact support.'**
  String get phoneBlocked;

  /// No description provided for @countrySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get countrySheetTitle;

  /// No description provided for @countrySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search countries'**
  String get countrySearchHint;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the OTP'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @changeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change number'**
  String get changeNumber;

  /// No description provided for @otpFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get otpFieldLabel;

  /// No description provided for @otpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String otpResendIn(String time);

  /// No description provided for @otpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpResend;

  /// No description provided for @otpResending.
  ///
  /// In en, this message translates to:
  /// **'Sending a new code…'**
  String get otpResending;

  /// No description provided for @otpCodeSent.
  ///
  /// In en, this message translates to:
  /// **'Code sent again'**
  String get otpCodeSent;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @otpWrong.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Try again.'**
  String get otpWrong;

  /// No description provided for @otpLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again in {time}'**
  String otpLocked(String time);

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Request a new one.'**
  String get otpExpired;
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
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
