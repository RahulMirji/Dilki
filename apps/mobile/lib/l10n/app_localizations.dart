import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_ta.dart';
import 'app_localizations_te.dart';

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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('kn'),
    Locale('ta'),
    Locale('te'),
  ];

  /// Top earners leaderboard screen heading.
  ///
  /// In en, this message translates to:
  /// **'Top Earners'**
  String get leaderboardHeroTitle;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get leaderboardDaily;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get leaderboardWeekly;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get leaderboardMonthly;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Show me on the leaderboard'**
  String get leaderboardVisibility;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Updated {time} IST · Refreshes every 5 min'**
  String leaderboardUpdated(String time);

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update. Please try again.'**
  String get leaderboardActionFailed;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Show more hosts'**
  String get leaderboardShowMore;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Hidden from the leaderboard'**
  String get leaderboardHidden;

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'{amount} to move ahead'**
  String leaderboardNext(String amount);

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'{place}, {name}, {amount} earned'**
  String leaderboardPodiumEarnings(String place, String name, String amount);

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'Rank {rank}, {name}, {amount} earned'**
  String leaderboardRowEarnings(int rank, String name, String amount);

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'You, rank {rank}, {amount} earned'**
  String leaderboardOwnEarnings(int rank, String amount);

  /// Host leaderboard based on settled INR earnings.
  ///
  /// In en, this message translates to:
  /// **'You, unranked, {amount} earned'**
  String leaderboardOwnUnranked(String amount);

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'A Little More.'**
  String get offerPlayfulLineOne;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'A Lot More Fun.'**
  String get offerPlayfulLineTwo;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'Your exclusive diamond deal is here!'**
  String get offerPlayfulSubtitle;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'Your next conversation starts here!'**
  String get offerPlayfulReminderSubtitle;

  /// Actual savings calculated from the backend original and payable offer prices.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} · {percent}% off'**
  String offerTreasureSavings(String amount, String percent);

  /// No description provided for @offerTreasureSecure.
  ///
  /// In en, this message translates to:
  /// **'Secure payment by Razorpay'**
  String get offerTreasureSecure;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'Claim This Offer'**
  String get offerClaim;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'LIMITED-TIME OFFER'**
  String get offerLimitedRibbon;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'DIAMOND OFFER'**
  String get offerStandardRibbon;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'SPECIAL\nDEAL'**
  String get offerSpecialRibbon;

  /// Copy for the crystal promotional Home offer popup.
  ///
  /// In en, this message translates to:
  /// **'DIAMOND\nPACK'**
  String get offerPackageRibbon;

  /// Home offer headline; wallet is highlighted using the brand blue.
  ///
  /// In en, this message translates to:
  /// **'Top Up Your {wallet}'**
  String offerTopUpTitle(String wallet);

  /// No description provided for @purchaseBadge.
  ///
  /// In en, this message translates to:
  /// **'DIAMOND PACKAGE'**
  String get purchaseBadge;

  /// No description provided for @purchaseTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} Package'**
  String purchaseTitle(String name);

  /// No description provided for @purchaseDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Diamond Package'**
  String get purchaseDefaultTitle;

  /// No description provided for @purchaseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get more diamonds, enjoy more!'**
  String get purchaseSubtitle;

  /// No description provided for @purchaseOneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time purchase'**
  String get purchaseOneTime;

  /// No description provided for @purchaseBenefitsTitle.
  ///
  /// In en, this message translates to:
  /// **'What you get'**
  String get purchaseBenefitsTitle;

  /// No description provided for @purchaseBenefitsEquivalentUsage.
  ///
  /// In en, this message translates to:
  /// **'Equivalent usage'**
  String get purchaseBenefitsEquivalentUsage;

  /// No description provided for @purchaseVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice Calls'**
  String get purchaseVoice;

  /// No description provided for @purchaseVideo.
  ///
  /// In en, this message translates to:
  /// **'Video Calls'**
  String get purchaseVideo;

  /// No description provided for @purchaseChat.
  ///
  /// In en, this message translates to:
  /// **'Chat Messages'**
  String get purchaseChat;

  /// No description provided for @purchaseMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String purchaseMinutes(int minutes);

  /// No description provided for @purchaseMinutesSeconds.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min {seconds} sec'**
  String purchaseMinutesSeconds(int minutes, int seconds);

  /// No description provided for @purchaseSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} sec'**
  String purchaseSeconds(int seconds);

  /// No description provided for @purchaseMinuteRate.
  ///
  /// In en, this message translates to:
  /// **'{diamonds} diamonds/min'**
  String purchaseMinuteRate(String diamonds);

  /// No description provided for @purchaseChatRate.
  ///
  /// In en, this message translates to:
  /// **'{diamonds} diamond / {messages} messages'**
  String purchaseChatRate(String diamonds, int messages);

  /// No description provided for @purchaseUsageDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Usage shown is an estimate. Your diamonds can be used across all three services.'**
  String get purchaseUsageDisclaimer;

  /// No description provided for @purchaseContinue.
  ///
  /// In en, this message translates to:
  /// **'Pay {price}'**
  String purchaseContinue(String price);

  /// No description provided for @purchaseSecurePrefix.
  ///
  /// In en, this message translates to:
  /// **'Secure payment powered by'**
  String get purchaseSecurePrefix;

  /// No description provided for @purchasePaymentBrand.
  ///
  /// In en, this message translates to:
  /// **'Razorpay'**
  String get purchasePaymentBrand;

  /// No description provided for @purchaseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Usage estimates are unavailable right now.'**
  String get purchaseUnavailable;

  /// No description provided for @storeLegacyBalance.
  ///
  /// In en, this message translates to:
  /// **'Legacy balance: {amount} diamonds'**
  String storeLegacyBalance(String amount);

  /// No description provided for @storeNewBalance.
  ///
  /// In en, this message translates to:
  /// **'New balance: {amount} diamonds'**
  String storeNewBalance(String amount);

  /// No description provided for @storeWholeDiamondPolicy.
  ///
  /// In en, this message translates to:
  /// **'New packages and charges use whole diamonds. Legacy funds keep their original service rates and exact fractions.'**
  String get storeWholeDiamondPolicy;

  /// No description provided for @chatPaidBlockPrice.
  ///
  /// In en, this message translates to:
  /// **'After your free allowance: {diamonds} diamond(s) per {messages} delivered messages'**
  String chatPaidBlockPrice(int diamonds, int messages);

  /// No description provided for @chatPaidBlockProgress.
  ///
  /// In en, this message translates to:
  /// **'Delivered: {delivered}/{messages} in this paid block'**
  String chatPaidBlockProgress(int delivered, int messages);

  /// No description provided for @hostEarningsApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved earnings'**
  String get hostEarningsApproved;

  /// No description provided for @hostEarningsPending.
  ///
  /// In en, this message translates to:
  /// **'Pending earnings'**
  String get hostEarningsPending;

  /// No description provided for @chatPaidMessagePrice.
  ///
  /// In en, this message translates to:
  /// **'{price} per message after your free allowance'**
  String chatPaidMessagePrice(String price);

  /// No description provided for @incomingIsCalling.
  ///
  /// In en, this message translates to:
  /// **'is calling you'**
  String get incomingIsCalling;

  /// No description provided for @incomingTapToAnswer.
  ///
  /// In en, this message translates to:
  /// **'Tap to answer'**
  String get incomingTapToAnswer;

  /// No description provided for @incomingOneTap.
  ///
  /// In en, this message translates to:
  /// **'One tap to connect'**
  String get incomingOneTap;

  /// No description provided for @callFloatingUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Floating view is unavailable. Keep Dilki open, or continue audio from the ongoing call notification.'**
  String get callFloatingUnavailable;

  /// No description provided for @inCallBackgroundUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Keep Dilki open to continue this call. Background calling is unavailable.'**
  String get inCallBackgroundUnavailable;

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
  /// **'Dilki'**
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

  /// No description provided for @phoneEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Enter phone number'**
  String get phoneEntryHint;

  /// No description provided for @phoneGetOtp.
  ///
  /// In en, this message translates to:
  /// **'Get OTP'**
  String get phoneGetOtp;

  /// 02: what screen readers read for the fixed country segment (India only, it opens nothing)
  ///
  /// In en, this message translates to:
  /// **'Country code {dialCode}'**
  String phoneCountryCode(String dialCode);

  /// No description provided for @phoneFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneFieldLabel;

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

  /// 04 Gender heading.
  ///
  /// In en, this message translates to:
  /// **'Choose your gender'**
  String get genderTitle;

  /// 04 Gender text under the heading.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be changed later, so choose carefully.'**
  String get genderDescription;

  /// 04 Gender card title.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// 04 Gender card text under Female.
  ///
  /// In en, this message translates to:
  /// **'I\'m a woman'**
  String get genderFemaleDescription;

  /// 04 Gender card title.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// 04 Gender card text under Male.
  ///
  /// In en, this message translates to:
  /// **'I\'m a man'**
  String get genderMaleDescription;

  /// 04 Gender banner under the cards before the gender is saved.
  ///
  /// In en, this message translates to:
  /// **'Gender cannot be altered once confirmed. Choose carefully.'**
  String get genderPermanence;

  /// 04 Gender banner when the gender is already saved (back from 05).
  ///
  /// In en, this message translates to:
  /// **'Your gender is locked.'**
  String get genderLocked;

  /// 04 Gender main button.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get genderContinue;

  /// 04 Gender confirm dialog title.
  ///
  /// In en, this message translates to:
  /// **'Confirm Female?'**
  String get genderConfirmFemale;

  /// 04 Gender confirm dialog title.
  ///
  /// In en, this message translates to:
  /// **'Confirm Male?'**
  String get genderConfirmMale;

  /// 04 Gender confirm dialog text.
  ///
  /// In en, this message translates to:
  /// **'This is permanent.'**
  String get genderConfirmBody;

  /// 04 Gender confirm dialog main button: saves the gender.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get genderConfirm;

  /// 04 Gender confirm dialog second button: closes the dialog.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get genderGoBack;

  /// 05 Role Select heading.
  ///
  /// In en, this message translates to:
  /// **'How would you like to use Dilki?'**
  String get roleTitle;

  /// 05 Role Select text under the heading. Proposed copy, needs owner confirmation (design note).
  ///
  /// In en, this message translates to:
  /// **'You can change this later.'**
  String get roleDescription;

  /// 05 Role Select card title.
  ///
  /// In en, this message translates to:
  /// **'Explore as User'**
  String get roleUser;

  /// 05 Role Select card text under Explore as User.
  ///
  /// In en, this message translates to:
  /// **'Talk to hosts and enjoy conversations.'**
  String get roleUserDescription;

  /// 05 Role Select card title.
  ///
  /// In en, this message translates to:
  /// **'Become a Host & Earn'**
  String get roleHost;

  /// 05 Role Select card text under Become a Host & Earn.
  ///
  /// In en, this message translates to:
  /// **'Get verified and earn from your conversations.'**
  String get roleHostDescription;

  /// 05 Role Select main button.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get roleContinue;

  /// 12 Permissions Primer heading.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get you set up'**
  String get permissionsTitle;

  /// 12 Permissions Primer text under the heading.
  ///
  /// In en, this message translates to:
  /// **'We\'ll ask for three permissions so calls and updates work.'**
  String get permissionsDescription;

  /// 12 Permissions Primer row title.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get permissionsCamera;

  /// 12 Permissions Primer row text under Camera.
  ///
  /// In en, this message translates to:
  /// **'So you and your host can see each other on video calls.'**
  String get permissionsCameraDescription;

  /// 12 Permissions Primer row title.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get permissionsMicrophone;

  /// 12 Permissions Primer row text under Microphone.
  ///
  /// In en, this message translates to:
  /// **'So you can talk on voice and video calls.'**
  String get permissionsMicrophoneDescription;

  /// 12 Permissions Primer row title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permissionsNotifications;

  /// 12 Permissions Primer row text under Notifications.
  ///
  /// In en, this message translates to:
  /// **'So you don\'t miss incoming calls and messages.'**
  String get permissionsNotificationsDescription;

  /// 12 Permissions Primer main button: asks for each permission in turn.
  ///
  /// In en, this message translates to:
  /// **'Grant Permissions'**
  String get permissionsGrant;

  /// 12 Permissions Primer second button, and the second button of its permission-off dialogs.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get permissionsNotNow;

  /// 12 dialog title when the camera permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Camera access is off'**
  String get permissionsCameraOffTitle;

  /// 12 dialog text when the camera permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Turn it on in Settings to use video.'**
  String get permissionsCameraOffBody;

  /// 12 dialog title when the microphone permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access is off'**
  String get permissionsMicrophoneOffTitle;

  /// 12 dialog text when the microphone permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Turn it on in Settings to talk on calls.'**
  String get permissionsMicrophoneOffBody;

  /// 12 dialog title when the notification permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get permissionsNotificationsOffTitle;

  /// 12 dialog text when the notification permission is permanently denied.
  ///
  /// In en, this message translates to:
  /// **'Turn them on in Settings so you don\'t miss calls.'**
  String get permissionsNotificationsOffBody;

  /// 12 permission-off dialog main button: opens the app's page in the system settings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get permissionsOpenSettings;

  /// 03A heading
  ///
  /// In en, this message translates to:
  /// **'Your account is scheduled for deletion'**
  String get restoreTitle;

  /// 03A countdown line under the heading. count is days_left from the API, counting today (1 on the last day)
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Last day} other{{count} days left}}'**
  String restoreDaysLeft(int count);

  /// 03A line under the countdown. date is the deletion date from the API, formatted for the app language
  ///
  /// In en, this message translates to:
  /// **'Your account will be permanently deleted on {date}.'**
  String restoreDeletionDate(String date);

  /// 03A summary card row label
  ///
  /// In en, this message translates to:
  /// **'Diamond balance'**
  String get restoreDiamondBalance;

  /// 03A summary card row label
  ///
  /// In en, this message translates to:
  /// **'Host status'**
  String get restoreHostStatus;

  /// 03A host status value for an approved host
  ///
  /// In en, this message translates to:
  /// **'Approved host'**
  String get restoreApprovedHost;

  /// 03A host status value for everyone else
  ///
  /// In en, this message translates to:
  /// **'Not a host'**
  String get restoreNotHost;

  /// 03A summary card row label
  ///
  /// In en, this message translates to:
  /// **'Pending withdrawals'**
  String get restorePendingWithdrawals;

  /// 03A pending withdrawals value when there are none
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get restoreNoPendingWithdrawals;

  /// 03A warning banner under the summary card
  ///
  /// In en, this message translates to:
  /// **'Your profile and app access will be removed. Financial records and unpaid earnings remain linked to your retained account reference.'**
  String get restoreWarning;

  /// 03A primary button
  ///
  /// In en, this message translates to:
  /// **'Restore My Account'**
  String get restoreButton;

  /// 03A ghost button: signs out and keeps the deletion
  ///
  /// In en, this message translates to:
  /// **'Continue with Deletion'**
  String get restoreContinueDeletion;

  /// 03A link to the support page
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get restoreContactSupport;

  /// No description provided for @restoreAdminOnly.
  ///
  /// In en, this message translates to:
  /// **'Only an administrator can cancel this deletion. Contact support if you need help.'**
  String get restoreAdminOnly;

  /// 03A message when the account cannot be restored again (max restores in 12 months)
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached the restore limit. Contact support.'**
  String get restoreLimitReached;

  /// Avatar camera heading
  ///
  /// In en, this message translates to:
  /// **'Look at the camera'**
  String get cameraLookTitle;

  /// Avatar camera text under the heading
  ///
  /// In en, this message translates to:
  /// **'Keep your face inside the circle.'**
  String get cameraFaceCircleBody;

  /// Avatar camera shutter button (accessibility label)
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get cameraShutter;

  /// Camera permission-denied dialog title
  ///
  /// In en, this message translates to:
  /// **'Camera access is off'**
  String get cameraOffTitle;

  /// Camera permission-denied dialog text
  ///
  /// In en, this message translates to:
  /// **'Turn it on in Settings to use the camera.'**
  String get cameraOffBody;

  /// Camera permission-denied dialog primary button: opens system settings
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get cameraOpenSettings;

  /// Camera permission-denied dialog ghost button
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get cameraNotNow;

  /// 06.1 heading
  ///
  /// In en, this message translates to:
  /// **'You must be 18 or older to use this app'**
  String get underageTitle;

  /// 06.1 text under the heading
  ///
  /// In en, this message translates to:
  /// **'Dilki is for adults only. If you think this is a mistake, contact support and we\'ll look into it.'**
  String get underageBody;

  /// 06.1 first button: opens the legal viewer (68)
  ///
  /// In en, this message translates to:
  /// **'Read our policy'**
  String get underageReadPolicy;

  /// 06.1 second button: opens the age verification help page
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get underageContactSupport;

  /// 06.1 last button: signs out, back to 01
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get underageLogOut;

  /// 56 heading of a temporary suspension. {date} is the day it ends, for example 17 Oct 2026.
  ///
  /// In en, this message translates to:
  /// **'Account suspended until {date}'**
  String restrictedSuspendedTitle(String date);

  /// 56 heading of a permanent ban.
  ///
  /// In en, this message translates to:
  /// **'Account permanently banned'**
  String get restrictedBannedTitle;

  /// 56 countdown pill of a suspension with a day or more left, for example 6 days 14 hours left. The hours part (with its leading space) is left out at 0 hours.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}{hours, plural, =0{} =1{ 1 hour} other{ {hours} hours}} left'**
  String restrictedTimeLeftDays(int days, int hours);

  /// 56 countdown pill on the last day of a suspension.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour left} other{{hours} hours left}}'**
  String restrictedTimeLeftHours(int hours);

  /// 56 countdown pill in the last hour of a suspension.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute left} other{{minutes} minutes left}}'**
  String restrictedTimeLeftMinutes(int minutes);

  /// 56 details card, row label.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get restrictedReasonLabel;

  /// 56 details card, row label. The value is the case reference, for example MOD-55120.
  ///
  /// In en, this message translates to:
  /// **'Reference ID'**
  String get restrictedReferenceLabel;

  /// 56 details card, row label: the day the account was restricted.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get restrictedDateLabel;

  /// 56 reason (code INAPPROPRIATE_CONTENT).
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get restrictedReasonInappropriateContent;

  /// 56 reason (code HARASSMENT).
  ///
  /// In en, this message translates to:
  /// **'Harassment or abuse'**
  String get restrictedReasonHarassment;

  /// 56 reason (code FRAUD).
  ///
  /// In en, this message translates to:
  /// **'Fraud or scam'**
  String get restrictedReasonFraud;

  /// 56 reason (code IMPERSONATION).
  ///
  /// In en, this message translates to:
  /// **'Impersonation'**
  String get restrictedReasonImpersonation;

  /// 56 what a suspension means for a user. Draft copy; the wallet wording is PRD open item 25.
  ///
  /// In en, this message translates to:
  /// **'You can’t make or take calls or send messages until then. Your diamonds stay in your wallet.'**
  String get restrictedSuspendedInfo;

  /// 56 what a suspension means for a host.
  ///
  /// In en, this message translates to:
  /// **'You can’t go online until then. Your pending earnings are on hold while we review.'**
  String get restrictedSuspendedHostInfo;

  /// 56 what a permanent ban means.
  ///
  /// In en, this message translates to:
  /// **'You can no longer use Dilki. Contact support if you think this is a mistake.'**
  String get restrictedBannedInfo;

  /// 56 main button, opens the support page.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get restrictedContactSupport;

  /// 56 link to the Community Guidelines (68).
  ///
  /// In en, this message translates to:
  /// **'Community Guidelines'**
  String get restrictedGuidelines;

  /// 56 link, signs out and returns to the welcome screen (01).
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get restrictedLogOut;

  /// 56 error state button: reads the account state again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get restrictedRetry;

  /// 57 severity tag of a warning (no penalty).
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get strikeTagWarning;

  /// 57 severity tag, for example Strike 1 of 3.
  ///
  /// In en, this message translates to:
  /// **'Strike {number} of {limit}'**
  String strikeTagStrike(int number, int limit);

  /// 57 severity tag of the last step before a suspension.
  ///
  /// In en, this message translates to:
  /// **'Final warning'**
  String get strikeTagFinal;

  /// 57 heading.
  ///
  /// In en, this message translates to:
  /// **'We found a problem with a recent call'**
  String get strikeTitle;

  /// 57 details card, row label.
  ///
  /// In en, this message translates to:
  /// **'Violation'**
  String get strikeViolationLabel;

  /// 57 details card, row label. The value is the date and time of the call, for example 9 Oct 2026, 9:41 PM.
  ///
  /// In en, this message translates to:
  /// **'Call on'**
  String get strikeCallLabel;

  /// 57 details card, row label: the day the strike expires.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get strikeExpiresLabel;

  /// 57 violation (code INAPPROPRIATE_CONTENT).
  ///
  /// In en, this message translates to:
  /// **'Inappropriate content'**
  String get strikeViolationInappropriateContent;

  /// 57 violation (code HARASSMENT).
  ///
  /// In en, this message translates to:
  /// **'Harassment or abuse'**
  String get strikeViolationHarassment;

  /// 57 violation (code FRAUD).
  ///
  /// In en, this message translates to:
  /// **'Fraud or scam'**
  String get strikeViolationFraud;

  /// 57 violation (code IMPERSONATION).
  ///
  /// In en, this message translates to:
  /// **'Impersonation'**
  String get strikeViolationImpersonation;

  /// 57 consequence (code NONE). Draft copy.
  ///
  /// In en, this message translates to:
  /// **'This is a warning. No action has been taken on your account.'**
  String get strikeConsequenceNone;

  /// 57 consequence (code SEARCH_REDUCED). Draft copy.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Your profile is shown less in search for 1 day.} other{Your profile is shown less in search for {days} days.}}'**
  String strikeConsequenceSearch(int days);

  /// 57 consequence (code VISIBILITY_REDUCED). Draft copy.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Your profile is shown less for 1 day.} other{Your profile is shown less for {days} days.}}'**
  String strikeConsequenceVisibility(int days);

  /// 57 consequence (code SUSPENSION_NEXT). Draft copy.
  ///
  /// In en, this message translates to:
  /// **'One more strike suspends your account.'**
  String get strikeConsequenceSuspension;

  /// 57 main button: acknowledges the notice.
  ///
  /// In en, this message translates to:
  /// **'I Understand'**
  String get strikeAcknowledge;

  /// 57 link to the Community Guidelines (68).
  ///
  /// In en, this message translates to:
  /// **'Community guidelines'**
  String get strikeGuidelines;

  /// 57 link, opens the support page to appeal.
  ///
  /// In en, this message translates to:
  /// **'Disagree? Appeal'**
  String get strikeAppeal;

  /// 57 error state button: loads the notice again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get strikeRetry;

  /// 57 screen-reader label of the spinner while the notice loads.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get strikeLoading;

  /// 57 screen-reader label of the blurred thumbnail.
  ///
  /// In en, this message translates to:
  /// **'Blurred preview of the flagged content'**
  String get strikeThumbnailLabel;

  /// 06.1 heading. Hindi keeps the line breaks drawn in the 06.1 Hindi frame (draft translation)
  ///
  /// In en, this message translates to:
  /// **'You must be 18 or older to use this app'**
  String get underageHeading;

  /// 06.1 text under the heading. Hindi keeps the line breaks drawn in the 06.1 Hindi frame (draft translation)
  ///
  /// In en, this message translates to:
  /// **'Dilki is for adults only. If you think this is a mistake, contact support and we\'ll look into it.'**
  String get underageMessage;

  /// 64 No-Internet and Retrying: heading
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get systemNoInternetTitle;

  /// 64 No-Internet and Retrying: text under the heading
  ///
  /// In en, this message translates to:
  /// **'Check your Wi-Fi or mobile data and try again.'**
  String get systemNoInternetBody;

  /// 64 No-Internet and Server-Error: primary button, runs the launch checks again
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get systemRetry;

  /// 64 No-Internet: ghost button, opens the system settings
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get systemOpenSettings;

  /// 64 Server-Error: heading
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get systemServerErrorTitle;

  /// 64 Server-Error: text under the heading
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get systemServerErrorBody;

  /// 64 Server-Error: the copyable pill; code is the error code the API returned
  ///
  /// In en, this message translates to:
  /// **'Error code: {code}'**
  String systemErrorCode(String code);

  /// 64 Server-Error: screen reader hint of the error code pill
  ///
  /// In en, this message translates to:
  /// **'Copy error code'**
  String get systemCopyErrorCode;

  /// 64 Maintenance: first sentence of the text, the end of the maintenance from GET /config
  ///
  /// In en, this message translates to:
  /// **'Back by {time}.'**
  String systemMaintenanceBackBy(DateTime time);

  /// 64 Maintenance: sentence after the time
  ///
  /// In en, this message translates to:
  /// **'We will retry automatically.'**
  String get systemMaintenanceAutoRetry;

  /// 64 Maintenance: note at the bottom; seconds is the interval from GET /config
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{Retrying every second} other{Retrying every {seconds} seconds}}'**
  String systemMaintenanceRetryEvery(int seconds);

  /// 64 Force-Update: heading
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get systemForceUpdateTitle;

  /// 64 Force-Update: text under the heading
  ///
  /// In en, this message translates to:
  /// **'This version of Dilki is no longer supported. Update to keep using the app.'**
  String get systemForceUpdateBody;

  /// 64 Force-Update: primary button, opens the store listing
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get systemUpdateNow;

  /// 64 Region-Unavailable: heading
  ///
  /// In en, this message translates to:
  /// **'Dilki isn\'t available in your country'**
  String get systemRegionTitle;

  /// 64 Region-Unavailable: text under the heading
  ///
  /// In en, this message translates to:
  /// **'We hope to be there soon.'**
  String get systemRegionBody;

  /// 64 Region-Unavailable: ghost button, opens the support page
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get systemContactSupport;

  /// 64 Soft-Update-Sheet: heading
  ///
  /// In en, this message translates to:
  /// **'A new version is ready'**
  String get systemSoftUpdateTitle;

  /// 64 Soft-Update-Sheet: text
  ///
  /// In en, this message translates to:
  /// **'Update for the latest fixes and features.'**
  String get systemSoftUpdateBody;

  /// 64 Soft-Update-Sheet: primary button, opens the store listing
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get systemSoftUpdateUpdate;

  /// 64 Soft-Update-Sheet: ghost button, closes the sheet
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get systemSoftUpdateNotNow;

  /// 68 top bar title for the document type terms
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get legalTitleTerms;

  /// 68 top bar title for the document type privacy
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get legalTitlePrivacy;

  /// 68 top bar title for the document type community_guidelines
  ///
  /// In en, this message translates to:
  /// **'Community Guidelines'**
  String get legalTitleCommunityGuidelines;

  /// 68 Blocking: top bar title
  ///
  /// In en, this message translates to:
  /// **'Updated Terms'**
  String get legalUpdatedTitle;

  /// 68 Blocking: checkbox label
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the updated Terms of Service.'**
  String get legalAgreeUpdated;

  /// 68 Blocking: primary button, records the acceptance
  ///
  /// In en, this message translates to:
  /// **'Accept & Continue'**
  String get legalAcceptContinue;

  /// 68: line under the document title; version and date from GET /legal/{type}
  ///
  /// In en, this message translates to:
  /// **'Version {version} · Effective {date}'**
  String legalVersionLine(String version, DateTime date);

  /// 68: link at the bottom, opens the document's web page
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get legalOpenInBrowser;

  /// 68 Offline-Cached: banner above the saved document
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing the saved copy.'**
  String get legalOfflineCached;

  /// 68: banner when the document could not be loaded
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this. Try again.'**
  String get legalLoadFailed;

  /// 68: button that loads the document again after an error
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get legalTryAgain;

  /// 68: the letter on the two text size buttons (drawn small and large)
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get legalTextSizeSymbol;

  /// 68: screen reader label of the small A text size button
  ///
  /// In en, this message translates to:
  /// **'Smaller text'**
  String get legalTextSmaller;

  /// 68: screen reader label of the large A text size button
  ///
  /// In en, this message translates to:
  /// **'Larger text'**
  String get legalTextLarger;

  /// 06 heading
  ///
  /// In en, this message translates to:
  /// **'Set up your profile'**
  String get profileTitle;

  /// 06 text under the heading (user)
  ///
  /// In en, this message translates to:
  /// **'This is how people will see you.'**
  String get profileSubtitle;

  /// 06 text under the heading (host, Host-* frames)
  ///
  /// In en, this message translates to:
  /// **'This is how callers will see you.'**
  String get profileSubtitleHost;

  /// 06 link under the avatar when there is no accepted photo; also the avatar button's screen-reader label
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get profileAddPhoto;

  /// 06 link under the avatar once the photo is accepted
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get profileChangePhoto;

  /// Screen-reader value of the avatar while the photo uploads (Avatar-Uploading)
  ///
  /// In en, this message translates to:
  /// **'Uploading your photo'**
  String get profilePhotoUploading;

  /// 06 Avatar-Rejected message under the avatar
  ///
  /// In en, this message translates to:
  /// **'This photo can\'t be used. Try another one.'**
  String get profilePhotoRejected;

  /// 06 nickname field label
  ///
  /// In en, this message translates to:
  /// **'Nickname'**
  String get profileNicknameLabel;

  /// 06 nickname counter: characters typed / the limit from the server
  ///
  /// In en, this message translates to:
  /// **'{count}/{max}'**
  String profileNicknameCount(int count, int max);

  /// 06 nickname placeholder
  ///
  /// In en, this message translates to:
  /// **'Your nickname'**
  String get profileNicknameHint;

  /// 06 helper under the nickname; also the error when the server says the characters are not allowed
  ///
  /// In en, this message translates to:
  /// **'Letters, numbers, spaces and underscore.'**
  String get profileNicknameHelper;

  /// 06 Nickname-Error (server filter)
  ///
  /// In en, this message translates to:
  /// **'Please keep phone numbers and bad words out of your nickname.'**
  String get profileNicknameRejected;

  /// 06 date of birth label and the date picker title
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get profileDobLabel;

  /// 06 date of birth placeholder
  ///
  /// In en, this message translates to:
  /// **'DD / MM / YYYY'**
  String get profileDobHint;

  /// 06 the chosen date of birth in the field
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String profileDobValue(DateTime date);

  /// 06 pill next to the date: the age worked out from it
  ///
  /// In en, this message translates to:
  /// **'Age {age}'**
  String profileAge(int age);

  /// 06 helper under the date; age is the minimum age from the server
  ///
  /// In en, this message translates to:
  /// **'You must be {age} or older. You can\'t change this later.'**
  String profileDobHelper(int age);

  /// 06 state field label
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get profileStateLabel;

  /// 06 state placeholder
  ///
  /// In en, this message translates to:
  /// **'Select your state'**
  String get profileStateHint;

  /// 06 helper under the state
  ///
  /// In en, this message translates to:
  /// **'You can change this later.'**
  String get profileStateHelper;

  /// 06 languages label
  ///
  /// In en, this message translates to:
  /// **'Languages you speak'**
  String get profileLanguagesLabel;

  /// 06 languages counter; max from the server
  ///
  /// In en, this message translates to:
  /// **'{count} of {max}'**
  String profileLanguagesCount(int count, int max);

  /// 06 languages helper; limits from the server
  ///
  /// In en, this message translates to:
  /// **'Choose {min} to {max}'**
  String profileLanguagesHelper(int min, int max);

  /// 06 Languages-Limit helper
  ///
  /// In en, this message translates to:
  /// **'You can pick up to {max}'**
  String profileLanguagesLimit(int max);

  /// 06 row that opens the referral field
  ///
  /// In en, this message translates to:
  /// **'Have a referral code?'**
  String get profileReferralToggle;

  /// 06 referral placeholder
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get profileReferralHint;

  /// 06 Referral-Error (non-blocking)
  ///
  /// In en, this message translates to:
  /// **'That code doesn\'t look right. You can still continue.'**
  String get profileReferralInvalid;

  /// 06 button (user)
  ///
  /// In en, this message translates to:
  /// **'Complete Setup'**
  String get profileCompleteSetup;

  /// 06 button (host, Host-* frames)
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get profileContinue;

  /// 06 Photo-Sheet title
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhotoSheetTitle;

  /// 06 Photo-Sheet row: camera
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get profileTakePhoto;

  /// Profile photo sheet gallery tile label
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get profileChoosePhoto;

  /// 06 Photo-Sheet row: gallery
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get profileChooseFromGallery;

  /// 06 Photo-Sheet row: back to the default avatar
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get profileRemovePhoto;

  /// 06 Photo-Sheet row: pick from pre-generated avatars
  ///
  /// In en, this message translates to:
  /// **'Choose an avatar'**
  String get profileChooseAvatar;

  /// 06 Date-Picker button
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get profileDatePickerDone;

  /// Screen-reader label of the day wheel
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get profileDatePickerDay;

  /// Screen-reader label of the month wheel
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get profileDatePickerMonth;

  /// Screen-reader label of the year wheel
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get profileDatePickerYear;

  /// 06 State-Picker title
  ///
  /// In en, this message translates to:
  /// **'Choose your state'**
  String get profileStateSheetTitle;

  /// 06 State-Picker search placeholder
  ///
  /// In en, this message translates to:
  /// **'Search states'**
  String get profileStateSearchHint;

  /// Screen-reader label of the close buttons (State-Picker, Crop)
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get profileClose;

  /// 06 Crop hint under the square
  ///
  /// In en, this message translates to:
  /// **'Pinch and drag to adjust'**
  String get profileCropHint;

  /// Screen-reader label of the photo on the crop screen
  ///
  /// In en, this message translates to:
  /// **'Photo to crop'**
  String get profileCropArea;

  /// 06 Crop primary button
  ///
  /// In en, this message translates to:
  /// **'Use photo'**
  String get profileUsePhoto;

  /// 06 Crop ghost button: pick another photo from the gallery
  ///
  /// In en, this message translates to:
  /// **'Choose another'**
  String get profileChooseAnother;

  /// 00 user bottom bar tab label (opens 13).
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// 00 bottom bar tab label (opens 27).
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get navMessages;

  /// 00 user bottom bar tab label (opens 30).
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get navWallet;

  /// 00 bottom bar tab label (user opens 40, host opens 26).
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// 00 host bottom bar tab label (opens 24).
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// 00 host bottom bar tab label (opens 69).
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get navLeaderboard;

  /// 00 host bottom bar tab label (opens 32).
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get navEarnings;

  /// 00 Messages badge when more than 99 chats are unread.
  ///
  /// In en, this message translates to:
  /// **'99+'**
  String get navBadgeOverflow;

  /// 00 screen reader label of a tab with an unread badge.
  ///
  /// In en, this message translates to:
  /// **'{label}, {count} unread'**
  String navUnreadSemantics(String label, int count);

  /// 00.1 drawer: the public user ID under the nickname.
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String drawerUserId(String id);

  /// 00.1 drawer: screen reader label of the copy icon next to the ID.
  ///
  /// In en, this message translates to:
  /// **'Copy ID'**
  String get drawerCopyId;

  /// 00.1 drawer: toast after the ID was copied.
  ///
  /// In en, this message translates to:
  /// **'ID copied'**
  String get drawerIdCopied;

  /// 00.1 drawer: link to 40.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get drawerEditProfile;

  /// 00.1 host drawer: available earnings pill (diamonds).
  ///
  /// In en, this message translates to:
  /// **'Available {amount}'**
  String drawerAvailable(String amount);

  /// 00.1 drawer row (opens 40).
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get drawerProfileSettings;

  /// 00.1 drawer row (opens 30).
  ///
  /// In en, this message translates to:
  /// **'Recharge Diamonds'**
  String get drawerRecharge;

  /// 00.1 drawer row (opens 31).
  ///
  /// In en, this message translates to:
  /// **'Transaction History'**
  String get drawerTransactions;

  /// 00.1 drawer row (opens 41).
  ///
  /// In en, this message translates to:
  /// **'Blocked Users'**
  String get drawerBlocked;

  /// 00.1 drawer row (opens 60).
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get drawerNotifications;

  /// 00.1 drawer row (opens 01.1).
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get drawerLanguage;

  /// 00.1 drawer row (opens 59).
  ///
  /// In en, this message translates to:
  /// **'Safety Center'**
  String get drawerSafety;

  /// 00.1 drawer row (opens 65).
  ///
  /// In en, this message translates to:
  /// **'Help Center'**
  String get drawerHelp;

  /// 00.1 drawer row (opens 63).
  ///
  /// In en, this message translates to:
  /// **'About Dilki'**
  String get drawerAbout;

  /// 00.1 drawer row for an approved host in the user view (opens 24).
  ///
  /// In en, this message translates to:
  /// **'Switch to Host mode'**
  String get drawerSwitchToHost;

  /// 00.1 host drawer row (opens 13).
  ///
  /// In en, this message translates to:
  /// **'Switch to User view'**
  String get drawerSwitchToUser;

  /// 00.1 host drawer row (opens 32).
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get drawerEarnings;

  /// 00.1 host drawer row (opens 25).
  ///
  /// In en, this message translates to:
  /// **'Call History'**
  String get drawerCallHistory;

  /// 00.1 drawer: pinned Log Out row.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get drawerLogOut;

  /// 00.1 drawer: app version footer.
  ///
  /// In en, this message translates to:
  /// **'Dilki v{version}'**
  String drawerVersion(String version);

  /// 00.1 drawer: Log Out confirm dialog title.
  ///
  /// In en, this message translates to:
  /// **'Log out of Dilki?'**
  String get drawerLogOutTitle;

  /// 00.1 drawer: Log Out confirm dialog body.
  ///
  /// In en, this message translates to:
  /// **'You can log in again with your phone number.'**
  String get drawerLogOutBody;

  /// 00.1 drawer: Log Out confirm dialog, keep signed in.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get drawerCancel;

  /// 00.1 drawer: screen reader label of the scrim.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get drawerCloseMenu;

  /// 00.1 drawer: header when the profile summary failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your profile. Tap to try again.'**
  String get drawerLoadError;

  /// Semantics label of the close (x) button of a sheet
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get hostsClose;

  /// 14: section label of the call mode filter
  ///
  /// In en, this message translates to:
  /// **'Call mode'**
  String get hostsCallMode;

  /// 14: call mode filter, all modes
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get hostsModeAll;

  /// 14: call mode filter, video only
  ///
  /// In en, this message translates to:
  /// **'Video Only'**
  String get hostsModeVideo;

  /// 14: call mode filter, voice only
  ///
  /// In en, this message translates to:
  /// **'Voice Only'**
  String get hostsModeVoice;

  /// 14: section label of the language filter
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get hostsLanguage;

  /// 14: link that shows every language
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get hostsShowAll;

  /// 14: section label of the age group filter (Q2)
  ///
  /// In en, this message translates to:
  /// **'Age group'**
  String get hostsAgeGroup;

  /// 14: pill next to the age group label, as the Q2 frame draws it
  ///
  /// In en, this message translates to:
  /// **'Q2'**
  String get hostsAgeGroupBadge;

  /// 14: primary button
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get hostsApplyFilters;

  /// 14: ghost button that clears the filters
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get hostsResetFilters;

  /// 14: error banner
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load filters. Try again in a moment.'**
  String get hostsFiltersError;

  /// 14 and 16: retry button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get hostsTryAgain;

  /// Host status badge
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get hostsStatusOnline;

  /// Host status badge
  ///
  /// In en, this message translates to:
  /// **'Busy'**
  String get hostsStatusBusy;

  /// Host status badge
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get hostsStatusOffline;

  /// 16 Host Profile: plays the intro clip
  ///
  /// In en, this message translates to:
  /// **'Play intro'**
  String get hostsPlayIntro;

  /// 16: public host ID line
  ///
  /// In en, this message translates to:
  /// **'Host ID: {id}'**
  String hostsHostId(String id);

  /// 16: number of languages the host speaks
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 language} other{{count} languages}}'**
  String hostsLanguagesCount(int count);

  /// 16: under the rating in the stats card
  ///
  /// In en, this message translates to:
  /// **'({count} reviews)'**
  String hostsReviewsInBrackets(int count);

  /// 16: total talk time in hours
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String hostsTalkHours(int hours);

  /// 16: caption under the talk time
  ///
  /// In en, this message translates to:
  /// **'talk time'**
  String get hostsTalkTime;

  /// 16: caption under the followers count
  ///
  /// In en, this message translates to:
  /// **'followers'**
  String get hostsFollowersLabel;

  /// 16: expands the bio
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get hostsReadMore;

  /// 16: voice call mode card and button
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get hostsVoice;

  /// 16: video call mode card and button
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get hostsVideo;

  /// 16: call mode card when the host has the mode off
  ///
  /// In en, this message translates to:
  /// **'Not available right now'**
  String get hostsModeNotAvailable;

  /// 16: diamonds per minute
  ///
  /// In en, this message translates to:
  /// **'{rate}/min'**
  String hostsRatePerMin(int rate);

  /// 16: reviews section title
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get hostsReviews;

  /// 16: under the average rating
  ///
  /// In en, this message translates to:
  /// **'{count} reviews'**
  String hostsReviewsTotal(int count);

  /// 16: empty reviews title
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get hostsNoReviewsTitle;

  /// 16: empty reviews body
  ///
  /// In en, this message translates to:
  /// **'Be the first to talk to {name}.'**
  String hostsNoReviewsBody(String name);

  /// 16: loads the next page of reviews
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get hostsShowMore;

  /// 16: review age
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day ago} other{{count} days ago}}'**
  String hostsDaysAgo(int count);

  /// 16: review age
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week ago} other{{count} weeks ago}}'**
  String hostsWeeksAgo(int count);

  /// 16: review written today
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get hostsToday;

  /// 16: above the call bar when the host is offline
  ///
  /// In en, this message translates to:
  /// **'Host is offline right now'**
  String get hostsOfflineNow;

  /// 16: above the call bar when the host is busy
  ///
  /// In en, this message translates to:
  /// **'{name} is on another call'**
  String hostsBusyNow(String name);

  /// 16: toast when chat is off
  ///
  /// In en, this message translates to:
  /// **'This host isn\'t accepting messages'**
  String get hostsChatOff;

  /// 16: toast when the balance is too low, before 30 opens
  ///
  /// In en, this message translates to:
  /// **'Recharge to call'**
  String get hostsRechargeToCall;

  /// 16 overflow sheet row
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get hostsReport;

  /// 16 overflow sheet row
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get hostsBlock;

  /// 16: error banner
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this profile. Try again in a moment.'**
  String get hostsProfileError;

  /// 16: back button semantics
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get hostsBack;

  /// 16: favorite toggle semantics
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get hostsFavorite;

  /// 16: overflow button semantics
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get hostsMore;

  /// 16: message button semantics
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get hostsMessage;

  /// 07 title
  ///
  /// In en, this message translates to:
  /// **'Verify Your Identity to Start Hosting'**
  String get verifyMethodTitle;

  /// 07 description
  ///
  /// In en, this message translates to:
  /// **'A quick video helps us make sure every host is real.'**
  String get verifyMethodDescription;

  /// 07 video method card title
  ///
  /// In en, this message translates to:
  /// **'Video (Fast Track)'**
  String get verifyMethodVideoTitle;

  /// 07 video method card description
  ///
  /// In en, this message translates to:
  /// **'A 15-second video of you reading a short script aloud. Review in 1 to 2 hours.'**
  String get verifyMethodVideoDescription;

  /// 07 privacy card title
  ///
  /// In en, this message translates to:
  /// **'Your privacy matters'**
  String get verifyMethodPrivacyTitle;

  /// 07 privacy card body
  ///
  /// In en, this message translates to:
  /// **'Only our review team sees your video. It is never public and is automatically deleted 7 days after your review is completed.'**
  String get verifyMethodPrivacyBody;

  /// 07 primary button
  ///
  /// In en, this message translates to:
  /// **'Proceed with Selected Method'**
  String get verifyMethodProceed;

  /// 08 title
  ///
  /// In en, this message translates to:
  /// **'Record your\nverification video'**
  String get verifyVideoTitle;

  /// 08 subtitle
  ///
  /// In en, this message translates to:
  /// **'Keep your face inside the guide.'**
  String get verifyVideoSubtitle;

  /// 08 language sheet title
  ///
  /// In en, this message translates to:
  /// **'Choose your script language'**
  String get verifyScriptLanguageTitle;

  /// 08 language sheet hint
  ///
  /// In en, this message translates to:
  /// **'You\'ll read a short script aloud on camera.'**
  String get verifyScriptLanguageBody;

  /// 08 language sheet button
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get verifyScriptLanguageContinue;

  /// 08 language chip (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Change script language, now {language}'**
  String verifyScriptLanguageChange(String language);

  /// 08 instruction 1
  ///
  /// In en, this message translates to:
  /// **'Good lighting'**
  String get verifyScriptStepLight;

  /// 08 step 1 (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Sit facing a light and keep your face inside the guide.'**
  String get verifyScriptStepLightHint;

  /// 08 instruction 2
  ///
  /// In en, this message translates to:
  /// **'Speak clearly'**
  String get verifyScriptStepRead;

  /// 08 step 2 (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Read every line of the script aloud, clearly.'**
  String get verifyScriptStepReadHint;

  /// 08 instruction 3
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds'**
  String verifyScriptStepTime(int seconds);

  /// 08 step 3 (screen reader)
  ///
  /// In en, this message translates to:
  /// **'The recording stops by itself.'**
  String get verifyScriptStepTimeHint;

  /// 08 script card title
  ///
  /// In en, this message translates to:
  /// **'Your script'**
  String get verifyScriptCardTitle;

  /// 08 recording hint above the script
  ///
  /// In en, this message translates to:
  /// **'Read this line now'**
  String get verifyScriptNow;

  /// 08 countdown (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Recording starts in {seconds}'**
  String verifyScriptCountdown(int seconds);

  /// 08 Permission-Denied dialog title (mic)
  ///
  /// In en, this message translates to:
  /// **'Microphone is off'**
  String get verifyMicOffTitle;

  /// 08 Permission-Denied dialog body (mic)
  ///
  /// In en, this message translates to:
  /// **'Turn on the microphone in Settings so our team can hear you read the script.'**
  String get verifyMicOffBody;

  /// 08 Review prompt bar
  ///
  /// In en, this message translates to:
  /// **'All done. Check your video.'**
  String get verifyVideoPromptDone;

  /// 08 Uploading prompt bar
  ///
  /// In en, this message translates to:
  /// **'Sending your video…'**
  String get verifyVideoPromptSending;

  /// 08 pre-check chip
  ///
  /// In en, this message translates to:
  /// **'Face centred'**
  String get verifyVideoCheckFace;

  /// 08 pre-check chip
  ///
  /// In en, this message translates to:
  /// **'Good light'**
  String get verifyVideoCheckLight;

  /// 08 pre-check chip
  ///
  /// In en, this message translates to:
  /// **'Mic on'**
  String get verifyVideoCheckMic;

  /// 08 Precheck-Low-Light banner
  ///
  /// In en, this message translates to:
  /// **'We need better light.'**
  String get verifyVideoLowLight;

  /// 08 Precheck-Face-Off-Centre banner
  ///
  /// In en, this message translates to:
  /// **'Centre your face in the circle.'**
  String get verifyVideoOffCentre;

  /// 08 Face-Lost banner
  ///
  /// In en, this message translates to:
  /// **'We lost your face. Let\'s start again.'**
  String get verifyVideoFaceLost;

  /// 08 Daily-Limit banner
  ///
  /// In en, this message translates to:
  /// **'You\'ve used all your tries for today. Come back tomorrow.'**
  String get verifyVideoDailyLimit;

  /// 08 Upload-Failed banner
  ///
  /// In en, this message translates to:
  /// **'Upload paused. Check your connection.'**
  String get verifyVideoUploadPaused;

  /// 08 start recording button
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get verifyVideoStart;

  /// 08 cancel recording
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get verifyVideoCancel;

  /// 08 Review submit
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get verifyVideoSubmit;

  /// 08 Review retake
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get verifyVideoRetake;

  /// 08 Upload-Failed resume
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get verifyVideoTryAgain;

  /// 08 upload progress label
  ///
  /// In en, this message translates to:
  /// **'Uploading… {percent}%'**
  String verifyVideoUploading(int percent);

  /// 08 Review play button (screen reader)
  ///
  /// In en, this message translates to:
  /// **'Play your video'**
  String get verifyVideoPlay;

  /// 08 Permission-Denied dialog title
  ///
  /// In en, this message translates to:
  /// **'Camera is off'**
  String get verifyCameraOffTitle;

  /// 08 Permission-Denied dialog body
  ///
  /// In en, this message translates to:
  /// **'Turn on the camera in Settings to record your video.'**
  String get verifyCameraOffBody;

  /// 08 dialog button
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get verifyOpenSettings;

  /// 08 dialog button
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get verifyNotNow;

  /// 09A title
  ///
  /// In en, this message translates to:
  /// **'Which languages can you speak?'**
  String get verifyLanguagesTitle;

  /// 09A description; max from the server
  ///
  /// In en, this message translates to:
  /// **'Pick up to {max}. Callers use this to find you.'**
  String verifyLanguagesDescription(int max);

  /// 09A search placeholder
  ///
  /// In en, this message translates to:
  /// **'Search languages'**
  String get verifyLanguagesSearch;

  /// 09A counter
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} selected'**
  String verifyLanguagesCount(int count, int max);

  /// 09A counter at the limit
  ///
  /// In en, this message translates to:
  /// **'{count} of {max} selected · That\'s the maximum'**
  String verifyLanguagesCountLimit(int count, int max);

  /// 09A Load-Failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load languages. Check your connection and try again.'**
  String get verifyLanguagesLoadFailed;

  /// 09A Load-Failed retry
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get verifyLanguagesRetry;

  /// 09A No-Result title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that language'**
  String get verifyLanguagesNoResultTitle;

  /// 09A No-Result body
  ///
  /// In en, this message translates to:
  /// **'Check the spelling or try another name.'**
  String get verifyLanguagesNoResultBody;

  /// 09A continue (full screen)
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get verifyLanguagesContinue;

  /// 09A save (as a sheet)
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get verifyLanguagesSave;

  /// Host card: the first two languages, then how many more
  ///
  /// In en, this message translates to:
  /// **'{languages} +{count}'**
  String hostCardLanguagesMore(String languages, int count);

  /// Host card screen reader label
  ///
  /// In en, this message translates to:
  /// **'{name}, {status}, {languages}, {rate} diamonds per minute'**
  String hostCardSemantics(String name, String status, String languages, int rate);

  /// DiamondPill screen reader label, opens 30
  ///
  /// In en, this message translates to:
  /// **'Diamond balance {balance}. Recharge'**
  String diamondPillSemantics(String balance);

  /// 13: avatar button that opens the side drawer (00.1)
  ///
  /// In en, this message translates to:
  /// **'Open menu'**
  String get homeMenu;

  /// 13: filters button semantics, opens 14
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get homeFilters;

  /// 13: filters button semantics with active filters
  ///
  /// In en, this message translates to:
  /// **'Filters, {count} active'**
  String homeFiltersActive(int count);

  /// 13: category tab
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get homeCategoryPopular;

  /// 13: category tab
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get homeCategoryNew;

  /// 13: category tab
  ///
  /// In en, this message translates to:
  /// **'Video Hosts'**
  String get homeCategoryVideo;

  /// 13: category tab
  ///
  /// In en, this message translates to:
  /// **'Audio Hosts'**
  String get homeCategoryAudio;

  /// 13: category tab (shown only when the server lists it)
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get homeCategoryNearby;

  /// 13: title of the host grid
  ///
  /// In en, this message translates to:
  /// **'All hosts'**
  String get homeAllHosts;

  /// 13: floating button, opens 13.1
  ///
  /// In en, this message translates to:
  /// **'Quick Match'**
  String get homeQuickMatch;

  /// 13 floating pill: new hosts online
  ///
  /// In en, this message translates to:
  /// **'New hosts ↑'**
  String get homeNewHosts;

  /// 13 floating pill screen reader label
  ///
  /// In en, this message translates to:
  /// **'New hosts online, scroll to top'**
  String get homeNewHostsSemantics;

  /// 13: empty feed title
  ///
  /// In en, this message translates to:
  /// **'No hosts available right now.'**
  String get homeEmptyTitle;

  /// 13: empty feed body
  ///
  /// In en, this message translates to:
  /// **'Try Quick Match.'**
  String get homeEmptyBody;

  /// 13: banner while the saved feed is shown offline
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing saved hosts.'**
  String get homeOfflineCached;

  /// 13: banner for a host applicant browsing as a guest
  ///
  /// In en, this message translates to:
  /// **'Host verification in progress'**
  String get homeGuestPending;

  /// 13: banner when the feed failed and nothing is saved
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load hosts. Pull down to try again.'**
  String get homeLoadError;

  /// 13.1 Quick Match sheet title
  ///
  /// In en, this message translates to:
  /// **'How do you want to talk?'**
  String get qmTitle;

  /// 13.1 mode card
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get qmVoice;

  /// 13.1 mode card
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get qmVideo;

  /// 13.1 lowest price per minute, followed by the diamond glyph and qmPerMinute
  ///
  /// In en, this message translates to:
  /// **'from {price}'**
  String qmFrom(int price);

  /// 13.1 after the diamond glyph of the price
  ///
  /// In en, this message translates to:
  /// **'/min'**
  String get qmPerMinute;

  /// 13.1 warning on a mode card, two lines
  ///
  /// In en, this message translates to:
  /// **'Few hosts\nonline'**
  String get qmFewHosts;

  /// 13.1 how long the balance lasts in the selected mode
  ///
  /// In en, this message translates to:
  /// **'Your balance covers about {minutes} min.'**
  String qmBalanceCovers(int minutes);

  /// 13.1 warning when the balance covers less than a minute
  ///
  /// In en, this message translates to:
  /// **'You need at least 1 minute of balance.'**
  String get qmBalanceLow;

  /// 13.1 switch
  ///
  /// In en, this message translates to:
  /// **'Match my languages first'**
  String get qmMatchLanguages;

  /// 13.1 primary button, opens 15
  ///
  /// In en, this message translates to:
  /// **'Start Matching'**
  String get qmStart;

  /// 13.1 primary button when the balance is too low, opens 30
  ///
  /// In en, this message translates to:
  /// **'Recharge to continue'**
  String get qmRecharge;

  /// 15 mode pill
  ///
  /// In en, this message translates to:
  /// **'Video match'**
  String get radarVideoMatch;

  /// 15 mode pill
  ///
  /// In en, this message translates to:
  /// **'Voice match'**
  String get radarVoiceMatch;

  /// 15 title while searching
  ///
  /// In en, this message translates to:
  /// **'Matching with available host…'**
  String get radarSearching;

  /// 15 title after 10 s
  ///
  /// In en, this message translates to:
  /// **'Still looking…'**
  String get radarStillLooking;

  /// 15 title while the match is cancelled
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get radarCancelling;

  /// 15 title while offline
  ///
  /// In en, this message translates to:
  /// **'Waiting for connection…'**
  String get radarWaiting;

  /// 15 body
  ///
  /// In en, this message translates to:
  /// **'This usually takes a few seconds.'**
  String get radarUsually;

  /// 15 body after 10 s
  ///
  /// In en, this message translates to:
  /// **'Hang on, we are checking more hosts.'**
  String get radarStillBody;

  /// 15 secondary button
  ///
  /// In en, this message translates to:
  /// **'Cancel Match'**
  String get radarCancel;

  /// 15 title after 30 s without a match
  ///
  /// In en, this message translates to:
  /// **'No hosts available right now'**
  String get radarNoHostsTitle;

  /// 15 body after 30 s without a match
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get radarNoHostsBody;

  /// 15 primary button, restarts matching
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get radarTryAgain;

  /// 15 ghost button, opens 13
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get radarBackHome;

  /// 10 Verification Pending heading
  ///
  /// In en, this message translates to:
  /// **'Application Under Review'**
  String get pendingTitle;

  /// 10 under the heading while waiting
  ///
  /// In en, this message translates to:
  /// **'Video reviews usually take 1 to 2 hours.'**
  String get pendingUsually;

  /// 10 Taking-Longer copy
  ///
  /// In en, this message translates to:
  /// **'This is taking a little longer than usual. We\'re on it.'**
  String get pendingTakingLonger;

  /// 10 notification card
  ///
  /// In en, this message translates to:
  /// **'Your application updates here once a decision is ready.'**
  String get pendingNotify;

  /// 10 secondary button, opens 13 as a guest
  ///
  /// In en, this message translates to:
  /// **'Explore App as Guest User'**
  String get pendingExploreGuest;

  /// Persistent banner on 13 while host verification is pending
  ///
  /// In en, this message translates to:
  /// **'Host verification in progress'**
  String get pendingBanner;

  /// 11 Approved badge
  ///
  /// In en, this message translates to:
  /// **'Host Mode'**
  String get resultHostMode;

  /// 11 Approved heading
  ///
  /// In en, this message translates to:
  /// **'Verification successful'**
  String get resultVerified;

  /// 11 Approved body
  ///
  /// In en, this message translates to:
  /// **'Your video is approved. Complete the final setup to start hosting.'**
  String get resultWelcome;

  /// 11 Approved button: 11A first time, else 24
  ///
  /// In en, this message translates to:
  /// **'Launch Host Dashboard'**
  String get resultLaunchDashboard;

  /// 11 Approved button: continue to current Host Terms before activation
  ///
  /// In en, this message translates to:
  /// **'Continue setup'**
  String get resultContinueSetup;

  /// 11 Verification rejection: resultRejectedTitle
  ///
  /// In en, this message translates to:
  /// **'Your video needs another try'**
  String get resultRejectedTitle;

  /// 11 Verification rejection: resultReapply
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get resultReapply;

  /// 11 Verification rejection: resultPermanentBody
  ///
  /// In en, this message translates to:
  /// **'No further recordings can be submitted. Contact support if you think this is a mistake.'**
  String get resultPermanentBody;

  /// 11 Permanent rejection link
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get resultContactSupport;

  /// 11 reason POOR_LIGHTING
  ///
  /// In en, this message translates to:
  /// **'The light was too low. Try again in a brighter place.'**
  String get resultReasonPoorLighting;

  /// 11 reason SCRIPT_MISMATCH
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t match what you said to the script. Try again.'**
  String get resultReasonScriptMismatch;

  /// 11 Verification rejection: resultReasonLivenessFailed
  ///
  /// In en, this message translates to:
  /// **'We couldn’t confirm a live recording. Record a new video yourself and follow the script.'**
  String get resultReasonLivenessFailed;

  /// 11 Verification rejection: resultReasonFaceNotVisible
  ///
  /// In en, this message translates to:
  /// **'Keep your whole face clearly visible throughout the recording.'**
  String get resultReasonFaceNotVisible;

  /// 11 reason SUSPECTED_MINOR
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm that you meet our age requirement.'**
  String get resultReasonSuspectedMinor;

  /// 11 reason DUPLICATE_ACCOUNT
  ///
  /// In en, this message translates to:
  /// **'This looks like an account that already exists.'**
  String get resultReasonDuplicateAccount;

  /// 11A top bar title
  ///
  /// In en, this message translates to:
  /// **'Host guidelines'**
  String get tutorialTitle;

  /// 11A H2 heading above the guideline cards
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get tutorialHeading;

  /// 11A Terms-Updated: info banner when the Host Terms version changed
  ///
  /// In en, this message translates to:
  /// **'Our Host Terms have been updated'**
  String get tutorialTermsUpdated;

  /// 11A checkbox label; {terms} is the tutorialTermsLink link text
  ///
  /// In en, this message translates to:
  /// **'I accept the {terms}'**
  String tutorialAccept(String terms);

  /// 11A link inside the checkbox label, opens the Host Terms (68)
  ///
  /// In en, this message translates to:
  /// **'Host Terms & Conditions'**
  String get tutorialTermsLink;

  /// 11A caption under the locked checkbox
  ///
  /// In en, this message translates to:
  /// **'Finish the guidelines to continue'**
  String get tutorialLockedHint;

  /// 11A caption under the video progress while locked; percent from the API
  ///
  /// In en, this message translates to:
  /// **'Watch at least {percent}% to continue'**
  String tutorialVideoHint(int percent);

  /// 11A caption under the video progress once unlocked
  ///
  /// In en, this message translates to:
  /// **'Watched {percent}%. You can continue now.'**
  String tutorialVideoDone(int percent);

  /// 11A screen reader label of the video card play button
  ///
  /// In en, this message translates to:
  /// **'Play the tutorial video'**
  String get tutorialPlayVideo;

  /// 11A primary button, records the acceptance and opens 24
  ///
  /// In en, this message translates to:
  /// **'Proceed to Dashboard'**
  String get tutorialProceed;

  /// 11A button that loads the guidelines again after an error
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tutorialTryAgain;

  /// 17 Outbound Ringing: pill at the top for a video call.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get ringVideoCall;

  /// 17 Outbound Ringing: pill at the top for a voice call.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get ringVoiceCall;

  /// 17 Outbound Ringing: title while the host's phone rings.
  ///
  /// In en, this message translates to:
  /// **'Calling {name}…'**
  String ringCalling(String name);

  /// 17 Outbound Ringing: title while the call is being placed and the host is not known yet.
  ///
  /// In en, this message translates to:
  /// **'Calling…'**
  String get ringCallingNoName;

  /// 17 Outbound Ringing: title after the host picked up, while media connects.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get ringConnecting;

  /// 17 Host-Busy: title.
  ///
  /// In en, this message translates to:
  /// **'{name} is on another call'**
  String ringBusyTitle(String name);

  /// 17 Host-Busy: line under the title.
  ///
  /// In en, this message translates to:
  /// **'Try again in a few minutes.'**
  String get ringBusyBody;

  /// 17 Outbound Ringing: the call's price in Diamonds per minute, after a Diamond glyph.
  ///
  /// In en, this message translates to:
  /// **'{rate}/min, charged from pickup.'**
  String ringRate(int rate);

  /// 17 Host-Unavailable: title (no answer in time or the host went away).
  ///
  /// In en, this message translates to:
  /// **'Host unavailable'**
  String get ringUnavailableTitle;

  /// 17 Host-Unavailable: line under the title.
  ///
  /// In en, this message translates to:
  /// **'You weren\'t charged.'**
  String get ringNotCharged;

  /// 17 Connection-Dropped: title.
  ///
  /// In en, this message translates to:
  /// **'Your connection dropped'**
  String get ringDroppedTitle;

  /// 17 Connection-Dropped: line under the title.
  ///
  /// In en, this message translates to:
  /// **'You weren\'t charged. Check your connection and try again.'**
  String get ringDroppedBody;

  /// 17 Offline: title.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get ringOfflineTitle;

  /// 17 Offline: line under the title.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to call {name}.'**
  String ringOfflineBody(String name);

  /// 17 Offline: line under the title when the host's name is not known yet.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to make this call.'**
  String get ringOfflineBodyNoName;

  /// 17 end states: button back to the host's profile (16).
  ///
  /// In en, this message translates to:
  /// **'Back to profile'**
  String get ringBackToProfile;

  /// Call controls (17, 19, 20): mute the microphone.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get callMute;

  /// 17 Outbound Ringing: red button that stops ringing the host.
  ///
  /// In en, this message translates to:
  /// **'Cancel Call'**
  String get callCancel;

  /// Call controls (17, 20): loudspeaker on or off.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get callSpeaker;

  /// Call screens: screen reader label of the Blue badge next to a verified host's name.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get callVerified;

  /// 17: screen reader label of the rating line "4.8 (120)".
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} from {count} reviews'**
  String callRatingLabel(String rating, int count);

  /// Call screens: screen reader label of the other person's photo.
  ///
  /// In en, this message translates to:
  /// **'Photo of {name}'**
  String callPhotoOf(String name);

  /// 18 Incoming Call: line under the Dilki mark for a video call.
  ///
  /// In en, this message translates to:
  /// **'Incoming Video Call…'**
  String get incomingVideoCall;

  /// 18 Incoming Call: line under the Dilki mark for a voice call.
  ///
  /// In en, this message translates to:
  /// **'Incoming Voice Call…'**
  String get incomingVoiceCall;

  /// 18 Incoming Call: badge with the caller's recharge tier in Diamonds.
  ///
  /// In en, this message translates to:
  /// **'Recharged {amount}+'**
  String incomingRecharged(int amount);

  /// 18 Incoming Call: countdown under the progress bar.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s left to answer'**
  String incomingSecondsLeft(int seconds);

  /// 18 Auto-Declined: title after the countdown ran out.
  ///
  /// In en, this message translates to:
  /// **'Auto-declined'**
  String get incomingAutoDeclined;

  /// 18 Auto-Declined: line under the title.
  ///
  /// In en, this message translates to:
  /// **'You missed this call. We\'ll let you know if they call again.'**
  String get incomingMissedBody;

  /// 18 Auto-Declined: button to the host dashboard (24).
  ///
  /// In en, this message translates to:
  /// **'Back to dashboard'**
  String get incomingBackToDashboard;

  /// 18 Accepting: label under the Accept button while the call connects.
  ///
  /// In en, this message translates to:
  /// **'Accepting…'**
  String get incomingAccepting;

  /// 18 Incoming Call: toast when accepting or declining failed.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get incomingActionFailed;

  /// 18 Incoming Call: button that opens the chat with the caller.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get callMessage;

  /// 18 Incoming Call: red button that declines the call.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// 18 Incoming Call: Blue button that picks up the call.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get callAccept;

  /// 38 Moderation Overlay: title of the warning card over the call.
  ///
  /// In en, this message translates to:
  /// **'Potential policy violation detected'**
  String get moderationTitle;

  /// 38 First-Warning: body of the card.
  ///
  /// In en, this message translates to:
  /// **'Please keep calls respectful. If this continues, the call will end and your account may be restricted.'**
  String get moderationWarningBody;

  /// 38 Own-Camera-Flagged: body of the card.
  ///
  /// In en, this message translates to:
  /// **'Your camera was flagged. Please check what is visible.'**
  String get moderationOwnCameraBody;

  /// 38 Moderation Overlay: button that closes the warning card.
  ///
  /// In en, this message translates to:
  /// **'I understand'**
  String get moderationUnderstand;

  /// 38 Call-Terminated: title.
  ///
  /// In en, this message translates to:
  /// **'This call was ended because of a policy violation.'**
  String get moderationTerminatedTitle;

  /// 38 Call-Terminated: line under the title.
  ///
  /// In en, this message translates to:
  /// **'If you think this is a mistake, contact support.'**
  String get moderationTerminatedBody;

  /// 38 Call-Terminated: button that leaves to the call summary (23).
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get moderationOk;

  /// 24 Host Dashboard: greeting next to the host's avatar in the header.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String dashGreeting(String name);

  /// 24 Host Dashboard: screen reader label of the avatar that opens the side drawer.
  ///
  /// In en, this message translates to:
  /// **'Open menu'**
  String get dashMenu;

  /// 24 Host Dashboard: master card title while the host is offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re Offline'**
  String get dashOfflineTitle;

  /// 24 Host Dashboard: master card title while the host is online.
  ///
  /// In en, this message translates to:
  /// **'You\'re Online'**
  String get dashOnlineTitle;

  /// 24 Host Dashboard: master card title while the host is in a call.
  ///
  /// In en, this message translates to:
  /// **'On a call'**
  String get dashOnCallTitle;

  /// 24 Host Dashboard: master card caption while offline.
  ///
  /// In en, this message translates to:
  /// **'Go online when you’re ready.'**
  String get dashOfflineCaption;

  /// 24 Host Dashboard: master card caption while online.
  ///
  /// In en, this message translates to:
  /// **'Other users can see that you are available.'**
  String get dashOnlineCaption;

  /// 24 Host Dashboard: master card caption while in a call.
  ///
  /// In en, this message translates to:
  /// **'You\'re in a call right now.'**
  String get dashOnCallCaption;

  /// 24 Host Dashboard: screen reader label of the master switch that goes online or offline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get dashMasterSwitch;

  /// 24 Host Dashboard: channel switch label for voice calls.
  ///
  /// In en, this message translates to:
  /// **'Voice Mode'**
  String get dashVoiceMode;

  /// 24 Host Dashboard: channel switch label for video calls.
  ///
  /// In en, this message translates to:
  /// **'Video Mode'**
  String get dashVideoMode;

  /// 24 Host Dashboard: channel switch label for chat.
  ///
  /// In en, this message translates to:
  /// **'Chat Mode'**
  String get dashChatMode;

  /// 24 Host Dashboard: helper line under the channel switches; shown in the error color when both Voice and Video are off.
  ///
  /// In en, this message translates to:
  /// **'Turn on at least Voice or Video to go online.'**
  String get dashChannelsHint;

  /// 24 Host Dashboard: heading of today's numbers.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dashToday;

  /// 24 Host Dashboard: stat label for diamonds earned today.
  ///
  /// In en, this message translates to:
  /// **'Diamonds earned'**
  String get dashDiamondsEarned;

  /// 24 Host Dashboard: stat label for calls completed today.
  ///
  /// In en, this message translates to:
  /// **'Calls completed'**
  String get dashCallsCompleted;

  /// 24 Host Dashboard: stat label for the time spent talking today.
  ///
  /// In en, this message translates to:
  /// **'Talk time'**
  String get dashTalkTime;

  /// 24 Host Dashboard: stat label for calls missed today.
  ///
  /// In en, this message translates to:
  /// **'Missed calls'**
  String get dashMissedCalls;

  /// 24 Host Dashboard: title of the card that checks network, microphone and camera.
  ///
  /// In en, this message translates to:
  /// **'Connection health'**
  String get dashHealthTitle;

  /// 24 Host Dashboard: Connection health subtitle when every check passes.
  ///
  /// In en, this message translates to:
  /// **'Your devices are ready to go'**
  String get dashHealthSubtitle;

  /// 24 Host Dashboard: Connection health subtitle when a check fails.
  ///
  /// In en, this message translates to:
  /// **'Fix the items below to take calls'**
  String get dashHealthSubtitleIssue;

  /// 24 Host Dashboard: Connection health summary pill when every check passes.
  ///
  /// In en, this message translates to:
  /// **'All systems ready'**
  String get dashHealthAllReady;

  /// 24 Host Dashboard: Connection health summary pill when a check fails.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get dashHealthAttention;

  /// 24 Host Dashboard: connection health item for the network.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get dashNetwork;

  /// 24 Host Dashboard: connection health item for the microphone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get dashMicrophone;

  /// 24 Host Dashboard: connection health item for the camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get dashCamera;

  /// 24 Host Dashboard: network status when the device is connected.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get dashHealthGood;

  /// 24 Host Dashboard: microphone or camera status when its permission is granted.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get dashHealthReady;

  /// 24 Host Dashboard: network status when the device is offline.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get dashHealthNoConnection;

  /// 24 Host Dashboard: microphone or camera status when its permission is not granted.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get dashHealthOff;

  /// 24 Host Dashboard: quick link to 25 Host Call History.
  ///
  /// In en, this message translates to:
  /// **'Call history'**
  String get dashLinkCallHistory;

  /// 24 Host Dashboard: quick link to 32 Earnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get dashLinkEarnings;

  /// 24 Host Dashboard: quick link to 26 Host Profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get dashLinkProfile;

  /// 24 Host Dashboard: banner shown on the next open after the server set the host to Offline because of missed calls.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{You were set to Offline after {count} missed call.} other{You were set to Offline after {count} missed calls.}}'**
  String dashAutoOffline(int count);

  /// 24 Host Dashboard: banner above the error state.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your dashboard. Try again in a moment.'**
  String get dashLoadError;

  /// 24 Host Dashboard: title of the error state.
  ///
  /// In en, this message translates to:
  /// **'Something didn\'t load'**
  String get dashErrorTitle;

  /// 24 Host Dashboard: body of the error state.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get dashErrorBody;

  /// 24 Host Dashboard: button of the error state that loads the dashboard again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get dashRetry;

  /// 24 Host Dashboard: banner when a switch change did not reach the server; the switch goes back.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save that change. Try again.'**
  String get dashSaveError;

  /// 24 Host Dashboard: title of the sheet that lists what is missing before the host can go online.
  ///
  /// In en, this message translates to:
  /// **'Before you go online'**
  String get dashBeforeTitle;

  /// 24 Host Dashboard: body of the before-you-go-online sheet.
  ///
  /// In en, this message translates to:
  /// **'Fix these to start receiving calls.'**
  String get dashBeforeBody;

  /// 24 Host Dashboard: checklist row for device permissions.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get dashPermissionsLabel;

  /// 24 Host Dashboard: what the permissions row covers.
  ///
  /// In en, this message translates to:
  /// **'Camera, microphone, notifications'**
  String get dashPermissionsDetail;

  /// 24 Host Dashboard: checklist row for the languages the host speaks.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get dashLanguagesLabel;

  /// 24 Host Dashboard: languages row detail while the host has not chosen any language.
  ///
  /// In en, this message translates to:
  /// **'Choose the languages you speak'**
  String get dashLanguagesDetailEmpty;

  /// 24 Host Dashboard: checklist row for the Host Terms.
  ///
  /// In en, this message translates to:
  /// **'Terms accepted'**
  String get dashTermsLabel;

  /// 24 Host Dashboard: terms row detail.
  ///
  /// In en, this message translates to:
  /// **'Accept the latest Host Terms'**
  String get dashTermsDetail;

  /// 24 Host Dashboard: label on a checklist row that is complete.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get dashDone;

  /// 24 Host Dashboard: action on a checklist row that is not complete.
  ///
  /// In en, this message translates to:
  /// **'Fix'**
  String get dashFix;

  /// 24 Host Dashboard: screen reader label of the Fix action of a checklist row.
  ///
  /// In en, this message translates to:
  /// **'Fix {item}'**
  String dashFixSemantics(String item);

  /// 24 Host Dashboard: screen reader label to close the before-you-go-online sheet.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get dashClose;

  /// 25 Host Call History: title of the tab root.
  ///
  /// In en, this message translates to:
  /// **'Call history'**
  String get callHistoryTitle;

  /// 25 Host Call History: screen reader label of the calendar button, and title of the date range sheet.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get callHistoryDates;

  /// 25 Host Call History: filter chip for all calls.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get callHistoryFilterAll;

  /// 25 Host Call History: filter chip for answered calls.
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get callHistoryFilterAnswered;

  /// 25 Host Call History: filter chip for missed calls, and the label on a missed call row.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get callHistoryFilterMissed;

  /// 25 Host Call History: filter chip for rejected calls, and the label on a rejected call row.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get callHistoryFilterRejected;

  /// 25 Host Call History: date header of today's calls.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get callHistoryToday;

  /// 25 Host Call History: date header of yesterday's calls.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get callHistoryYesterday;

  /// 25 Host Call History: text under the spinner while the next page loads.
  ///
  /// In en, this message translates to:
  /// **'Loading more calls…'**
  String get callHistoryLoadingMore;

  /// 25 Host Call History: banner when the list comes from the saved copy of the last response.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing your last saved calls.'**
  String get callHistoryOfflineCached;

  /// 25 Host Call History: title when the host has no calls.
  ///
  /// In en, this message translates to:
  /// **'No calls yet.'**
  String get callHistoryEmptyTitle;

  /// 25 Host Call History: body when the host has no calls.
  ///
  /// In en, this message translates to:
  /// **'Go online to start receiving calls.'**
  String get callHistoryEmptyBody;

  /// 25 Host Call History: link to 24 when the host has no calls.
  ///
  /// In en, this message translates to:
  /// **'Go to dashboard'**
  String get callHistoryEmptyLink;

  /// 25 Host Call History: title when filters leave no calls.
  ///
  /// In en, this message translates to:
  /// **'No calls match these filters.'**
  String get callHistoryEmptyFilteredTitle;

  /// 25 Host Call History: link that sets the filter to All and clears the dates.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get callHistoryResetFilters;

  /// 25 Host Call History: title of the error state.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your calls'**
  String get callHistoryErrorTitle;

  /// 25 Host Call History: body of the error state.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get callHistoryErrorBody;

  /// 25 Host Call History: retry button of the error state and of a failed page load.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get callHistoryRetry;

  /// 25 Host Call History: quick option in the date range sheet for the last 7 days.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get callHistoryQuick7;

  /// 25 Host Call History: quick option in the date range sheet for the last 30 days.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get callHistoryQuick30;

  /// 25 Host Call History: label of the start date field.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get callHistoryFrom;

  /// 25 Host Call History: label of the end date field.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get callHistoryTo;

  /// 25 Host Call History: button that applies the chosen dates.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get callHistoryApply;

  /// 25 Host Call History: button that clears the dates.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get callHistoryReset;

  /// 25 Host Call History: screen reader label of the day wheel of the date picker.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get callHistoryDay;

  /// 25 Host Call History: screen reader label of the month wheel of the date picker.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get callHistoryMonth;

  /// 25 Host Call History: screen reader label of the year wheel of the date picker.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get callHistoryYear;

  /// 25 Host Call History: button that confirms the date picker.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get callHistoryPickerDone;

  /// 25 Host Call History: call detail row label for the date and time.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get callHistoryDetailDate;

  /// 25 Host Call History: call detail row label for the call length.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get callHistoryDetailDuration;

  /// 25 Host Call History: call detail row label for voice or video.
  ///
  /// In en, this message translates to:
  /// **'Call type'**
  String get callHistoryDetailType;

  /// 25 Host Call History: call detail row label for a call that was not answered.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get callHistoryDetailStatus;

  /// 25 Host Call History: call type value for a video call.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get callHistoryTypeVideo;

  /// 25 Host Call History: call type value for a voice call.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get callHistoryTypeVoice;

  /// 25 Host Call History: caption under the caller's name in the detail sheet for a video call.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get callHistoryVideoCall;

  /// 25 Host Call History: caption under the caller's name in the detail sheet for a voice call.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get callHistoryVoiceCall;

  /// 25 Host Call History: call detail row label for the diamonds the call earned before commission.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get callHistoryGross;

  /// 25 Host Call History: call detail row label for the platform commission; the percentage comes from the API.
  ///
  /// In en, this message translates to:
  /// **'Commission ({percent}%)'**
  String callHistoryCommission(int percent);

  /// 25 Host Call History: the commission amount shown as a deduction.
  ///
  /// In en, this message translates to:
  /// **'−{amount}'**
  String callHistoryCommissionValue(String amount);

  /// 25 Host Call History: call detail row label for the diamonds the host keeps.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get callHistoryNet;

  /// 25 Host Call History: diamonds earned on a call row.
  ///
  /// In en, this message translates to:
  /// **'+{amount}'**
  String callHistoryEarned(String amount);

  /// 25 Host Call History: screen reader label of a call row, before its result.
  ///
  /// In en, this message translates to:
  /// **'{name}, {when}'**
  String callHistoryRowSemantics(String name, String when);

  /// Host call length under one hour; seconds are two digits.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m {seconds}s'**
  String callHistoryDurationMs(int minutes, String seconds);

  /// Host call length or talk time of one hour or more.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String callHistoryDurationHm(int hours, int minutes);

  /// 19 Video Call: label of the Mute control while the mic is on.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get inCallMute;

  /// 19 Video Call: label of the Mute control while the mic is off.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get inCallUnmute;

  /// 20 Voice Call: label of the Mute control while the mic is off.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get inCallMuted;

  /// 19 and 20: label of the red End Call control.
  ///
  /// In en, this message translates to:
  /// **'End Call'**
  String get inCallEndCall;

  /// 19 and 20: the call's price in Diamonds per minute, after a Diamond glyph.
  ///
  /// In en, this message translates to:
  /// **'-{rate}/min'**
  String inCallRate(int rate);

  /// 19 and 20: shown while the connection is lost and being restored.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get inCallReconnecting;

  /// 19 and 20: screen reader label while the call loads.
  ///
  /// In en, this message translates to:
  /// **'Opening the call'**
  String get inCallLoading;

  /// 19 and 20: title when the call could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the call'**
  String get inCallLoadFailedTitle;

  /// 19 and 20: body when the call could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get inCallLoadFailedBody;

  /// 19 and 20: retry loading the call.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get inCallRetry;

  /// 19 and 20: leave the call screen after a load failure.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get inCallLeave;

  /// 19 Video Call: label of the camera control while the camera is on.
  ///
  /// In en, this message translates to:
  /// **'Stop Video'**
  String get videoCallStopVideo;

  /// 19 Video Call: label of the camera control while the camera is off.
  ///
  /// In en, this message translates to:
  /// **'Start Video'**
  String get videoCallStartVideo;

  /// 19 Video Call: label of the control that opens the chat drawer.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get videoCallChat;

  /// 19 Video Call: label of the control that switches the front and back camera.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get videoCallFlip;

  /// 19 Video Call: screen reader label of the shield button.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get videoCallSafety;

  /// 19 Video Call: screen reader label of the small preview of the user's own camera.
  ///
  /// In en, this message translates to:
  /// **'Your camera'**
  String get videoCallSelfPreview;

  /// 19 Video Call: under the photo when the other person's camera is off.
  ///
  /// In en, this message translates to:
  /// **'{name} turned off the camera'**
  String videoCallRemoteCameraOff(String name);

  /// 19 Video Call Weak-Connection: card title.
  ///
  /// In en, this message translates to:
  /// **'Your connection is weak. Switch to audio only?'**
  String get videoCallWeakTitle;

  /// 19 Video Call Weak-Connection: button that continues the call as a voice call.
  ///
  /// In en, this message translates to:
  /// **'Switch to audio'**
  String get videoCallSwitchAudio;

  /// 19 Video Call Weak-Connection: button that dismisses the card.
  ///
  /// In en, this message translates to:
  /// **'Keep video'**
  String get videoCallKeepVideo;

  /// 19 Video Call Host-Face-Not-Detected: card title.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s face isn\'t visible'**
  String videoCallFaceHiddenTitle(String name);

  /// 19 Video Call Host-Face-Not-Detected: card body.
  ///
  /// In en, this message translates to:
  /// **'The video is blurred until {name} is back in view.'**
  String videoCallFaceHiddenBody(String name);

  /// 19 Video Call Own-Face-Not-Detected: banner under the header.
  ///
  /// In en, this message translates to:
  /// **'We can\'t see your face. {name} sees a blurred video until you\'re back in view.'**
  String videoCallOwnFaceHidden(String name);

  /// 19 Video Call Screen-Recording-Warning: banner under the header.
  ///
  /// In en, this message translates to:
  /// **'Screen recording is on. Please respect {name}’s privacy.'**
  String videoCallScreenRecording(String name);

  /// 19 Video Call Shield-Sheet: sheet title.
  ///
  /// In en, this message translates to:
  /// **'Stay safe'**
  String get videoCallShieldTitle;

  /// 19 Video Call Shield-Sheet: row that opens the report screen.
  ///
  /// In en, this message translates to:
  /// **'Report or block'**
  String get videoCallReportBlock;

  /// 19 Video Call Shield-Sheet: row that opens the safety tips.
  ///
  /// In en, this message translates to:
  /// **'Safety tips'**
  String get videoCallSafetyTips;

  /// 19 Video Call Chat-Drawer: drawer title.
  ///
  /// In en, this message translates to:
  /// **'Chat with {name}'**
  String videoCallChatTitle(String name);

  /// 19 Video Call Chat-Drawer: placeholder of the message field.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get videoCallChatHint;

  /// 19 Video Call Chat-Drawer: screen reader label of the send button.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get videoCallChatSend;

  /// 19 Video Call Chat-Drawer: screen reader label of the close button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get videoCallChatClose;

  /// 19 Video Call Chat-Drawer: shown when the messages could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the chat.'**
  String get videoCallChatError;

  /// 19 Video Call Chat-Drawer: retry loading the messages.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get videoCallChatRetry;

  /// 19 Video Call Chat-Drawer: shown when sending a message failed.
  ///
  /// In en, this message translates to:
  /// **'Message not sent. Try again.'**
  String get videoCallChatSendFailed;

  /// 20 Voice Call Bluetooth-Connected: pill when the audio goes to a Bluetooth device that gave no name.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth headset'**
  String get voiceCallBluetooth;

  /// 20 Voice Call Host-Muted: line under the name while the host's mic is off.
  ///
  /// In en, this message translates to:
  /// **'{name} muted her mic'**
  String voiceCallHostMuted(String name);

  /// Low balance banner during a call (19, 20).
  ///
  /// In en, this message translates to:
  /// **'Running low on diamonds.'**
  String get lowBalanceBannerRunningLow;

  /// Low balance banner: action that opens the recharge drawer.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get lowBalanceBannerAdd;

  /// Zero balance countdown banner during a call (19, 20); time is m:ss.
  ///
  /// In en, this message translates to:
  /// **'Your call will end in {time} unless you add diamonds.'**
  String lowBalanceBannerEndsIn(String time);

  /// 25 Host Call History: second line of an answered call row, the time of day and the call length.
  ///
  /// In en, this message translates to:
  /// **'{time} · {duration}'**
  String callHistoryTimeDuration(String time, String duration);

  /// 25 Host Call History: date and time of a call in the detail sheet.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String callHistoryDateTime(String date, String time);

  /// 25 Host Call History: hint of a date field in the date range sheet while no date is chosen.
  ///
  /// In en, this message translates to:
  /// **'DD / MM / YYYY'**
  String get callHistoryDateHint;

  /// Title shown when a diamond purchase succeeds
  ///
  /// In en, this message translates to:
  /// **'Payment successful'**
  String get paymentSuccessTitle;

  /// Diamonds added banner
  ///
  /// In en, this message translates to:
  /// **'+{amount} added'**
  String paymentAmountAdded(String amount);

  /// Sub-line when bonus diamonds are included
  ///
  /// In en, this message translates to:
  /// **'Includes {bonus} bonus diamonds'**
  String paymentBonusDiamonds(String bonus);

  /// Label for new balance row in KV card
  ///
  /// In en, this message translates to:
  /// **'New balance'**
  String get paymentNewBalanceLabel;

  /// Label for order ID row in KV card
  ///
  /// In en, this message translates to:
  /// **'Order ID'**
  String get paymentOrderIdLabel;

  /// Button to continue after successful payment
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get paymentContinue;

  /// Link to view purchase receipt
  ///
  /// In en, this message translates to:
  /// **'View receipt'**
  String get paymentViewReceipt;

  /// Title shown when payment is still pending
  ///
  /// In en, this message translates to:
  /// **'Payment processing…'**
  String get paymentPendingTitle;

  /// Body copy for pending payment
  ///
  /// In en, this message translates to:
  /// **'We’re waiting for confirmation from your bank.'**
  String get paymentPendingBody;

  /// Button to manually poll payment status
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get paymentCheckStatus;

  /// Link to go back to the app from pending screen
  ///
  /// In en, this message translates to:
  /// **'Back to app'**
  String get paymentBackToApp;

  /// Title shown when payment fails
  ///
  /// In en, this message translates to:
  /// **'That payment didn\'t go through.'**
  String get paymentFailedTitle;

  /// Reason shown when card is declined
  ///
  /// In en, this message translates to:
  /// **'Your card or account declined the payment.'**
  String get paymentReasonDeclined;

  /// Reason shown when there are insufficient funds
  ///
  /// In en, this message translates to:
  /// **'There wasn\'t enough money in the account.'**
  String get paymentReasonFunds;

  /// Reason shown on store error
  ///
  /// In en, this message translates to:
  /// **'The store had a problem. Try again in a moment.'**
  String get paymentReasonStore;

  /// Reason shown when payment times out
  ///
  /// In en, this message translates to:
  /// **'The payment took too long to confirm.'**
  String get paymentReasonTimeout;

  /// Refund guarantee notice on failure
  ///
  /// In en, this message translates to:
  /// **'If any money was taken, it comes back automatically in 5 to 7 business days.'**
  String get paymentFailureNote;

  /// Button to retry failed payment
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get paymentTryAgain;

  /// Link to choose another bundle after payment failure
  ///
  /// In en, this message translates to:
  /// **'Choose another bundle'**
  String get paymentChooseAnotherBundle;

  /// Link to contact support after payment failure
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get paymentContactSupport;

  /// Title for compact failed sheet
  ///
  /// In en, this message translates to:
  /// **'Payment didn\'t go through'**
  String get paymentCompactFailedTitle;

  /// Short declined body for compact sheet
  ///
  /// In en, this message translates to:
  /// **'Your card was declined.'**
  String get paymentCompactDeclinedBody;

  /// Body for compact success sheet
  ///
  /// In en, this message translates to:
  /// **'New balance {balance}. Keep talking!'**
  String paymentCompactSuccessBody(String balance);

  /// Body for compact pending sheet
  ///
  /// In en, this message translates to:
  /// **'We’re waiting for confirmation from your bank.'**
  String get paymentCompactPendingBody;

  /// Button to continue call from compact success sheet
  ///
  /// In en, this message translates to:
  /// **'Continue call'**
  String get paymentCompactContinueCall;

  /// Link/button to return to call from compact sheet
  ///
  /// In en, this message translates to:
  /// **'Back to call'**
  String get paymentCompactBackToCall;

  /// 48: screen reader label while the order loads
  ///
  /// In en, this message translates to:
  /// **'Checking your payment…'**
  String get paymentLoading;

  /// 48: the order could not be loaded
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check this payment.'**
  String get paymentLoadErrorTitle;

  /// 48: body under the load error title
  ///
  /// In en, this message translates to:
  /// **'Your diamonds are safe. Try again in a moment.'**
  String get paymentLoadErrorBody;

  /// Title shown on Call Ended screen
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get endedCallEnded;

  /// Label for call duration card
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get endedDuration;

  /// Label for diamonds spent card
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get endedSpent;

  /// Label for gross diamonds earned by host
  ///
  /// In en, this message translates to:
  /// **'Gross earned'**
  String get endedGrossEarned;

  /// Label for platform commission percentage on host earnings
  ///
  /// In en, this message translates to:
  /// **'Commission ({percent}%)'**
  String endedCommission(int percent);

  /// Label for net diamonds credited to host
  ///
  /// In en, this message translates to:
  /// **'Net credited'**
  String get endedNetCredited;

  /// Prompt asking user to rate the call
  ///
  /// In en, this message translates to:
  /// **'How was your call?'**
  String get endedHowWasCall;

  /// Rating tag for friendly peer
  ///
  /// In en, this message translates to:
  /// **'Friendly'**
  String get endedTagFriendly;

  /// Rating tag for great voice
  ///
  /// In en, this message translates to:
  /// **'Great Voice'**
  String get endedTagGreatVoice;

  /// Rating tag for polite peer
  ///
  /// In en, this message translates to:
  /// **'Polite'**
  String get endedTagPolite;

  /// Placeholder for optional comment input
  ///
  /// In en, this message translates to:
  /// **'Add a comment (optional)'**
  String get endedCommentPlaceholder;

  /// Toggle button to add counterpart as friend
  ///
  /// In en, this message translates to:
  /// **'Add Friend'**
  String get endedAddFriend;

  /// Toggled state when friend is added
  ///
  /// In en, this message translates to:
  /// **'Added Friend'**
  String get endedAddedFriend;

  /// Toggle button to add counterpart to favorites
  ///
  /// In en, this message translates to:
  /// **'Add to Favorites'**
  String get endedAddToFavorites;

  /// Toggled state when in favorites
  ///
  /// In en, this message translates to:
  /// **'In Favorites'**
  String get endedInFavorites;

  /// Prompt for low rating report link
  ///
  /// In en, this message translates to:
  /// **'Want to report something?'**
  String get endedWantToReport;

  /// Report action button text
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get endedReport;

  /// Submit rating button label
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get endedSubmit;

  /// Skip rating button label
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get endedSkip;

  /// Done button label on short call or host summary
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get endedDone;

  /// Banner message when rating submission is queued offline
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get endedOfflineBanner;

  /// Banner message when sending rating failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send your rating. Try again.'**
  String get endedErrorBanner;

  /// Close button tooltip in top bar
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get endedClose;

  /// Button to retry loading call summary
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get endedRetry;

  /// 23: screen reader label while the summary loads
  ///
  /// In en, this message translates to:
  /// **'Loading your call summary…'**
  String get endedLoading;

  /// 23: the call summary failed to load
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this call.'**
  String get endedLoadErrorTitle;

  /// 23: body under the load error title
  ///
  /// In en, this message translates to:
  /// **'Try again, or go back to the app.'**
  String get endedLoadErrorBody;

  /// 23: screen reader label of one rating star
  ///
  /// In en, this message translates to:
  /// **'{stars, plural, =1{1 star} other{{stars} stars}}'**
  String endedStarLabel(int stars);

  /// 30: tab root title
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get storeTabTitle;

  /// 30: title when pushed from another screen
  ///
  /// In en, this message translates to:
  /// **'Recharge'**
  String get storePushedTitle;

  /// 30: label on the balance card
  ///
  /// In en, this message translates to:
  /// **'Your Balance'**
  String get storeBalanceLabel;

  /// 30: chip on the balance card that opens 31
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get storeHistory;

  /// 30: section title above the bundles
  ///
  /// In en, this message translates to:
  /// **'Choose a bundle'**
  String get storeChooseBundle;

  /// 30: subtitle of a bundle without a bonus
  ///
  /// In en, this message translates to:
  /// **'Starter'**
  String get storeStarter;

  /// 30: bonus badge of a bundle
  ///
  /// In en, this message translates to:
  /// **'+{percent}% bonus'**
  String storeBonusPercent(int percent);

  /// 30: ribbon on the VIP bundle
  ///
  /// In en, this message translates to:
  /// **'VIP'**
  String get storeVip;

  /// 30: notice under the bundles
  ///
  /// In en, this message translates to:
  /// **'Payments are processed securely by Razorpay.'**
  String get storeSecurityNotice;

  /// 30: warning banner when the balance is negative
  ///
  /// In en, this message translates to:
  /// **'Your balance is below zero because of a refund. Add diamonds to continue.'**
  String get storeNegativeBalance;

  /// 30: offline banner
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get storeOffline;

  /// 30: prices failed to load
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load prices.'**
  String get storeFailedTitle;

  /// 30: body under the prices error
  ///
  /// In en, this message translates to:
  /// **'Try again.'**
  String get storeFailedBody;

  /// 30: retry loading the prices
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get storeRetry;

  /// 30: toast while a purchase is confirmed
  ///
  /// In en, this message translates to:
  /// **'Processing…'**
  String get storeProcessing;

  /// 30: toast when the store purchase fails
  ///
  /// In en, this message translates to:
  /// **'That purchase didn\'t go through. Try again.'**
  String get storePurchaseFailed;

  /// 30: screen reader label of a bundle card
  ///
  /// In en, this message translates to:
  /// **'{diamonds} diamonds for {price}'**
  String storeBundleLabel(String diamonds, String price);

  /// 30: screen reader label while the store loads
  ///
  /// In en, this message translates to:
  /// **'Loading prices…'**
  String get storeLoading;

  /// 31: page title
  ///
  /// In en, this message translates to:
  /// **'Transaction history'**
  String get txTitle;

  /// 31: screen reader label of the mail button
  ///
  /// In en, this message translates to:
  /// **'Email my receipts'**
  String get txExport;

  /// 31: toast after the export
  ///
  /// In en, this message translates to:
  /// **'Receipts sent to your email'**
  String get txExported;

  /// 31: toast when the export fails
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send your receipts. Try again.'**
  String get txExportFailed;

  /// 31: tab with every transaction
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get txTabAll;

  /// 31: tab with recharges only
  ///
  /// In en, this message translates to:
  /// **'Purchases'**
  String get txTabPurchases;

  /// 31: chip, no type filter
  ///
  /// In en, this message translates to:
  /// **'All types'**
  String get txFilterAllTypes;

  /// 31: chip, recharges only
  ///
  /// In en, this message translates to:
  /// **'Recharges'**
  String get txFilterRecharges;

  /// 31: chip, calls only
  ///
  /// In en, this message translates to:
  /// **'Calls'**
  String get txFilterCalls;

  /// 31: chip, chats only
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get txFilterChat;

  /// 31: Purchases chip, any status
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get txFilterAll;

  /// 31: purchase status
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get txStatusSuccess;

  /// 31: purchase status
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get txStatusPending;

  /// 31: purchase status
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get txStatusFailed;

  /// 31: row title of a recharge
  ///
  /// In en, this message translates to:
  /// **'Recharge'**
  String get txRecharge;

  /// 31: row title of a call
  ///
  /// In en, this message translates to:
  /// **'Call with {name}'**
  String txCallWith(String name);

  /// 31: row title of a chat
  ///
  /// In en, this message translates to:
  /// **'Chat with {name}'**
  String txChatWith(String name);

  /// 31: call length under the row title
  ///
  /// In en, this message translates to:
  /// **'{duration} min'**
  String txMinutes(String duration);

  /// 31: chat size under the row title
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String txMessages(int count);

  /// 31: unit under the amount
  ///
  /// In en, this message translates to:
  /// **'diamonds'**
  String get txDiamonds;

  /// 31: empty state title
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get txEmptyTitle;

  /// 31: empty state body
  ///
  /// In en, this message translates to:
  /// **'Recharges, calls and chats show up here.'**
  String get txEmptyBody;

  /// 31: error state title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your history.'**
  String get txErrorTitle;

  /// 31: error state body
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get txErrorBody;

  /// 31: retry button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get txRetry;

  /// 31: screen reader label while loading
  ///
  /// In en, this message translates to:
  /// **'Loading your transactions…'**
  String get txLoading;

  /// 31: screen reader label of the bottom spinner
  ///
  /// In en, this message translates to:
  /// **'Loading more…'**
  String get txLoadingMore;

  /// 31: close a sheet
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get txClose;

  /// 31: receipt sheet title
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get txReceipt;

  /// 31: pending purchase sheet title
  ///
  /// In en, this message translates to:
  /// **'Payment pending'**
  String get txPaymentPending;

  /// 31: call sheet title
  ///
  /// In en, this message translates to:
  /// **'Call details'**
  String get txCallDetails;

  /// 31: receipt row label
  ///
  /// In en, this message translates to:
  /// **'Bundle'**
  String get txBundle;

  /// 31: bundle with bonus
  ///
  /// In en, this message translates to:
  /// **'{diamonds} + {bonus} bonus'**
  String txBundleBonus(String diamonds, String bonus);

  /// 31: receipt row label
  ///
  /// In en, this message translates to:
  /// **'Amount paid'**
  String get txAmountPaid;

  /// 31: receipt row label
  ///
  /// In en, this message translates to:
  /// **'Payment method'**
  String get txPaymentMethod;

  /// 31: receipt row label
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get txStatus;

  /// 31: receipt row label
  ///
  /// In en, this message translates to:
  /// **'Order ID'**
  String get txOrderId;

  /// 31: receipt row label
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get txInvoice;

  /// 31: receipt button
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get txDownloadPdf;

  /// 31: receipt link to support
  ///
  /// In en, this message translates to:
  /// **'Payment issue?'**
  String get txPaymentIssue;

  /// 31: pending sheet button, opens 48
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get txCheckStatus;

  /// 31: call sheet row label
  ///
  /// In en, this message translates to:
  /// **'Host'**
  String get txHost;

  /// 31: call sheet row label
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get txType;

  /// 31: call type
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get txVideoCall;

  /// 31: call type
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get txVoiceCall;

  /// 31: call sheet row label
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get txDuration;

  /// 31: call sheet row label
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get txRate;

  /// 31: per-minute rate
  ///
  /// In en, this message translates to:
  /// **'{rate} / min'**
  String txRateValue(String rate);

  /// 31: call sheet row label
  ///
  /// In en, this message translates to:
  /// **'Charged'**
  String get txCharged;

  /// 31: note at the bottom of the call sheet
  ///
  /// In en, this message translates to:
  /// **'Report a charge arrives later.'**
  String get txChargeNote;

  /// 31: screen reader label of a row
  ///
  /// In en, this message translates to:
  /// **'{title}, {amount} diamonds, {time}'**
  String txRowLabel(String title, String amount, String time);

  /// 22: banner during a call when the balance runs low
  ///
  /// In en, this message translates to:
  /// **'Running low on diamonds.'**
  String get lowBalanceRunningLow;

  /// 22: banner action that opens the top-up sheet
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get lowBalanceAdd;

  /// 22: banner when the balance is 0
  ///
  /// In en, this message translates to:
  /// **'Balance is 0. Your call ends in {time} unless you add diamonds.'**
  String lowBalanceGrace(String time);

  /// 22: top-up sheet title
  ///
  /// In en, this message translates to:
  /// **'Add diamonds to keep talking'**
  String get lowBalanceTitle;

  /// 22: time left at the current rate
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =0{You have less than a minute left.} =1{You have about 1 minute left.} other{You have about {minutes} minutes left.}}'**
  String lowBalanceMinutesLeft(int minutes);

  /// 22: inline error after a failed top-up
  ///
  /// In en, this message translates to:
  /// **'That payment didn\'t go through. Try again.'**
  String get lowBalanceFailed;

  /// 22: link to 30 Recharge Store
  ///
  /// In en, this message translates to:
  /// **'See all bundles'**
  String get lowBalanceSeeAll;

  /// 22: toast after a top-up
  ///
  /// In en, this message translates to:
  /// **'+{diamonds} diamonds added'**
  String lowBalanceAdded(String diamonds);

  /// 19: screen reader label of the shield button
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get inCallSafety;

  /// 19: control
  ///
  /// In en, this message translates to:
  /// **'Stop Video'**
  String get inCallStopVideo;

  /// 19: control while the camera is off
  ///
  /// In en, this message translates to:
  /// **'Start Video'**
  String get inCallStartVideo;

  /// 19: control
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get inCallChat;

  /// 19: control that switches the camera
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get inCallFlip;

  /// 20: control
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get inCallSpeaker;

  /// 19: the other side turned the camera off
  ///
  /// In en, this message translates to:
  /// **'{name} turned off the camera'**
  String inCallRemoteCameraOff(String name);

  /// 19: weak connection card
  ///
  /// In en, this message translates to:
  /// **'Your connection is weak. Video may freeze for a moment.'**
  String get inCallWeakTitle;

  /// 19: closes the weak connection card (the call stays on video).
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get inCallWeakOk;

  /// 19: screen recording banner
  ///
  /// In en, this message translates to:
  /// **'Screen recording is on. Please respect {name}\'s privacy.'**
  String inCallRecording(String name);

  /// 19: own face not detected
  ///
  /// In en, this message translates to:
  /// **'We can\'t see your face. {name} sees a blurred video until you\'re back in view.'**
  String inCallOwnFaceHidden(String name);

  /// 19: other face not detected
  ///
  /// In en, this message translates to:
  /// **'{name}\'s face isn\'t visible'**
  String inCallFaceHiddenTitle(String name);

  /// 19: other face not detected
  ///
  /// In en, this message translates to:
  /// **'The video is blurred until {name} is back in view.'**
  String inCallFaceHiddenBody(String name);

  /// 19: safety sheet title
  ///
  /// In en, this message translates to:
  /// **'Stay safe'**
  String get inCallStaySafe;

  /// 19: safety sheet row
  ///
  /// In en, this message translates to:
  /// **'Report or block'**
  String get inCallReportBlock;

  /// 19: safety sheet row
  ///
  /// In en, this message translates to:
  /// **'Safety tips'**
  String get inCallSafetyTips;

  /// 19: chat drawer title
  ///
  /// In en, this message translates to:
  /// **'Chat with {name}'**
  String inCallChatWith(String name);

  /// 19: chat drawer input hint
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get inCallTypeMessage;

  /// 19: chat drawer send button
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get inCallSend;

  /// 19: close the chat drawer
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get inCallClose;

  /// 20: the host muted
  ///
  /// In en, this message translates to:
  /// **'{name} muted her mic'**
  String inCallHostMuted(String name);

  /// 20: audio route pill
  ///
  /// In en, this message translates to:
  /// **'Bluetooth headset'**
  String get inCallBluetooth;

  /// 20: brand next to the logo
  ///
  /// In en, this message translates to:
  /// **'Dilki'**
  String get inCallBrand;

  /// 19/20: screen reader label while the call ends
  ///
  /// In en, this message translates to:
  /// **'Ending the call…'**
  String get inCallEnding;

  /// 19/20: banner when the balance is 0, before the 22 sheet opens
  ///
  /// In en, this message translates to:
  /// **'Your call will end in {time} unless you add diamonds.'**
  String inCallGrace(String time);

  /// 26 Host Profile: large title of the tab root.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get hostProfileTitle;

  /// 26 Host Profile: primary button that saves the changes.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get hostProfileSave;

  /// 26 Host Profile: toast after a successful save.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get hostProfileSaved;

  /// 26 Host Profile: banner when the save did not reach the server.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your changes. Try again in a moment.'**
  String get hostProfileSaveError;

  /// 26 Host Profile: section label above the greeting box.
  ///
  /// In en, this message translates to:
  /// **'Greeting'**
  String get hostProfileGreeting;

  /// 26 Host Profile: placeholder in the empty greeting box.
  ///
  /// In en, this message translates to:
  /// **'Say hello to your callers'**
  String get hostProfileGreetingHint;

  /// 26 Host Profile: shown under the greeting at 120 characters.
  ///
  /// In en, this message translates to:
  /// **'That\'s the limit'**
  String get hostProfileLimit;

  /// 26 Host Profile: section label for the languages the host speaks.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get hostProfileLanguages;

  /// 26 Host Profile: link that opens the languages editor.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get hostProfileEdit;

  /// 26 Host Profile: empty cover photo prompt.
  ///
  /// In en, this message translates to:
  /// **'Add cover photo'**
  String get hostProfileAddCover;

  /// 26 Host Profile: chip on the cover photo that picks a new one.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get hostProfileChange;

  /// 26 Host Profile: upload progress for the cover photo or the intro audio.
  ///
  /// In en, this message translates to:
  /// **'Uploading… {percent}%'**
  String hostProfileUploading(int percent);

  /// 26 Host Profile: status pill while a photo or audio is being reviewed.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get hostProfileUnderReview;

  /// 26 Host Profile: cover photo was rejected.
  ///
  /// In en, this message translates to:
  /// **'This photo can\'t be used.'**
  String get hostProfileCoverRejected;

  /// 26 Host Profile: follow-up line under the rejected cover message.
  ///
  /// In en, this message translates to:
  /// **'Try another one.'**
  String get hostProfileCoverRejectedHint;

  /// 26 Host Profile: menu row that opens account settings.
  ///
  /// In en, this message translates to:
  /// **'Account settings'**
  String get hostProfileAccountSettings;

  /// 26 Host Profile: menu row that switches to the user side of the app.
  ///
  /// In en, this message translates to:
  /// **'Switch to User view'**
  String get hostProfileSwitchUser;

  /// 26 Host Profile: dialog title when leaving with unsaved edits.
  ///
  /// In en, this message translates to:
  /// **'Save your changes?'**
  String get hostProfileUnsavedTitle;

  /// 26 Host Profile: dialog body when leaving with unsaved edits.
  ///
  /// In en, this message translates to:
  /// **'You\'ve edited your profile. Save before you leave?'**
  String get hostProfileUnsavedBody;

  /// 26 Host Profile: dialog button that drops the edits and leaves.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get hostProfileDiscard;

  /// 26 Host Profile: shown when the profile could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your profile.'**
  String get hostProfileLoadError;

  /// 26 Host Profile: button that loads the profile again after an error.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get hostProfileRetry;

  /// 41 Blocked Users: top bar title
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get blockedTitle;

  /// 41: line under a blocked person's name with the day they were blocked
  ///
  /// In en, this message translates to:
  /// **'Blocked {date}'**
  String blockedSince(String date);

  /// 41: pill on each row, and the confirm button of the unblock dialog
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get blockedUnblock;

  /// 41: screen reader label of a row's Unblock pill
  ///
  /// In en, this message translates to:
  /// **'Unblock {name}'**
  String blockedUnblockLabel(String name);

  /// 41: note under the list
  ///
  /// In en, this message translates to:
  /// **'Blocked people can\'t call or message you, and you won\'t see them in the app.'**
  String get blockedNote;

  /// 41 Empty: title
  ///
  /// In en, this message translates to:
  /// **'You haven\'t blocked anyone.'**
  String get blockedEmptyTitle;

  /// 41 Empty: line under the title
  ///
  /// In en, this message translates to:
  /// **'People you block show up here.'**
  String get blockedEmptyBody;

  /// 41 Error: title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this list.'**
  String get blockedErrorTitle;

  /// 41 Error: line under the title
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get blockedErrorBody;

  /// 41: title when the list could not load because there is no connection
  ///
  /// In en, this message translates to:
  /// **'You\'re offline.'**
  String get blockedOfflineTitle;

  /// 41: line under the offline title
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to see who you\'ve blocked.'**
  String get blockedOfflineBody;

  /// 41 Error: button that loads the list again
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get blockedRetry;

  /// 41 Loading: screen reader label of the placeholder rows
  ///
  /// In en, this message translates to:
  /// **'Loading blocked users'**
  String get blockedLoading;

  /// 41 Unblock-Dialog: title
  ///
  /// In en, this message translates to:
  /// **'Unblock {name}?'**
  String blockedConfirmTitle(String name);

  /// 41 Unblock-Dialog: body
  ///
  /// In en, this message translates to:
  /// **'They will be able to see your profile, call and message you again.'**
  String get blockedConfirmBody;

  /// 41 Unblock-Dialog: closes the dialog without unblocking
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get blockedCancel;

  /// 41 Unblocked-Toast: toast after an unblock went through
  ///
  /// In en, this message translates to:
  /// **'{name} unblocked'**
  String blockedDone(String name);

  /// 41: toast when an unblock failed
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t unblock {name}. Try again.'**
  String blockedFailed(String name);

  /// 41: toast when an unblock failed for lack of a connection
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Connect to unblock {name}.'**
  String blockedFailedOffline(String name);

  /// 59 Safety Center: top bar title
  ///
  /// In en, this message translates to:
  /// **'Safety Center'**
  String get safetyTitle;

  /// 59: title of the header card
  ///
  /// In en, this message translates to:
  /// **'Your safety comes first'**
  String get safetyHeroTitle;

  /// 59: line under the header card title
  ///
  /// In en, this message translates to:
  /// **'Tips, tools and help if something goes wrong.'**
  String get safetyHeroBody;

  /// 59: section label of the tips
  ///
  /// In en, this message translates to:
  /// **'Safety tips'**
  String get safetyTipsLabel;

  /// 59: tip title
  ///
  /// In en, this message translates to:
  /// **'Keep personal details private'**
  String get safetyTipPrivateTitle;

  /// 59: tip body
  ///
  /// In en, this message translates to:
  /// **'Never share your phone number, address, OTPs or bank details.'**
  String get safetyTipPrivateBody;

  /// 59: tip title
  ///
  /// In en, this message translates to:
  /// **'Never send money'**
  String get safetyTipMoneyTitle;

  /// 59: tip body
  ///
  /// In en, this message translates to:
  /// **'Dilki staff and hosts will never ask you for money or gift cards.'**
  String get safetyTipMoneyBody;

  /// 59: tip title
  ///
  /// In en, this message translates to:
  /// **'Stay on Dilki'**
  String get safetyTipStayTitle;

  /// 59: tip body
  ///
  /// In en, this message translates to:
  /// **'Don\'t move to other apps. We can only protect you here.'**
  String get safetyTipStayBody;

  /// 59: tip title
  ///
  /// In en, this message translates to:
  /// **'Spot scams'**
  String get safetyTipScamsTitle;

  /// 59: tip body
  ///
  /// In en, this message translates to:
  /// **'Be careful with links, urgent requests or offers that sound too good.'**
  String get safetyTipScamsBody;

  /// 59: section label of the protections
  ///
  /// In en, this message translates to:
  /// **'How we protect you'**
  String get safetyProtectLabel;

  /// 59: protection title
  ///
  /// In en, this message translates to:
  /// **'Verified hosts'**
  String get safetyProtectVerifiedTitle;

  /// 59: protection body
  ///
  /// In en, this message translates to:
  /// **'Every host passes a video check before taking calls.'**
  String get safetyProtectVerifiedBody;

  /// 59: protection title
  ///
  /// In en, this message translates to:
  /// **'Contact details hidden'**
  String get safetyProtectContactTitle;

  /// 59: protection body
  ///
  /// In en, this message translates to:
  /// **'Phone numbers and emails in chat are hidden automatically.'**
  String get safetyProtectContactBody;

  /// 59: protection title
  ///
  /// In en, this message translates to:
  /// **'Calls are moderated'**
  String get safetyProtectModeratedTitle;

  /// 59: protection body
  ///
  /// In en, this message translates to:
  /// **'We blur and end calls that break our rules.'**
  String get safetyProtectModeratedBody;

  /// 59: section label of the report and block links
  ///
  /// In en, this message translates to:
  /// **'Report and block'**
  String get safetyReportLabel;

  /// 59: row that opens the reporting guide
  ///
  /// In en, this message translates to:
  /// **'How to report someone'**
  String get safetyHowToReport;

  /// 59: row that opens 41 Blocked Users
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get safetyBlockedUsers;

  /// 59: row that opens the Community Guidelines (68)
  ///
  /// In en, this message translates to:
  /// **'Community Guidelines'**
  String get safetyGuidelines;

  /// 59: section label of the helplines; region is the account's country from the API
  ///
  /// In en, this message translates to:
  /// **'Emergency help ({region})'**
  String safetyEmergencyLabel(String region);

  /// 59: screen reader label of a helpline row (tapping it starts a phone call)
  ///
  /// In en, this message translates to:
  /// **'Call {label}, {number}'**
  String safetyCallHelpline(String label, String number);

  /// 59: note under the helplines (the API may add its own disclaimer after it)
  ///
  /// In en, this message translates to:
  /// **'Dilki is for adults 18+ only.'**
  String get safetyAdultsOnly;

  /// 59: screen reader label of the helpline placeholder
  ///
  /// In en, this message translates to:
  /// **'Loading helplines'**
  String get safetyHelplinesLoading;

  /// 59: message in place of the helplines when they failed to load
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the helplines.'**
  String get safetyHelplinesError;

  /// 59: message in place of the helplines when there is no connection
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Connect to load the helplines.'**
  String get safetyHelplinesOffline;

  /// 59: link that loads the helplines again
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get safetyRetry;

  /// 59: bottom button that opens the emergency dialog
  ///
  /// In en, this message translates to:
  /// **'Report an emergency'**
  String get safetyReportEmergency;

  /// 59 Emergency-Dialog: title
  ///
  /// In en, this message translates to:
  /// **'Are you in danger right now?'**
  String get safetyDangerTitle;

  /// 59 Emergency-Dialog: body; number is the emergency number from the API
  ///
  /// In en, this message translates to:
  /// **'Call {number} first. Then tell us what happened and our safety team will act right away.'**
  String safetyDangerBody(String number);

  /// 59 Emergency-Dialog: body while the helplines are not loaded
  ///
  /// In en, this message translates to:
  /// **'Call your local emergency number first. Then tell us what happened and our safety team will act right away.'**
  String get safetyDangerBodyNoNumber;

  /// 59 Emergency-Dialog: button that calls the emergency number
  ///
  /// In en, this message translates to:
  /// **'Call {number}'**
  String safetyCallNumber(String number);

  /// 59 Emergency-Dialog: button that opens the support page
  ///
  /// In en, this message translates to:
  /// **'Report to Dilki'**
  String get safetyReportToDilki;

  /// 59 Emergency-Dialog: closes the dialog
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get safetyCancel;

  /// 59 Safety Center: the emergency section label while the account country's helplines are loading or failed to load.
  ///
  /// In en, this message translates to:
  /// **'Emergency help'**
  String get safetyEmergencyLabelPlain;

  /// 59 Safety Center: the line under the helplines with the server's disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Dilki is for adults 18+ only. {note}'**
  String safetyAdultsOnlyWithNote(String note);

  /// 60 Notification Preferences: top bar title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifPrefsTitle;

  /// 60 Notification Preferences: banner when the OS notification permission is off.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Dilki on this phone.'**
  String get notifPrefsOsOff;

  /// 60 Notification Preferences: banner action that opens the system settings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get notifPrefsOpenSettings;

  /// 60 Notification Preferences: banner while offline; the switches are disabled.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Changes can\'t be saved right now.'**
  String get notifPrefsOffline;

  /// 60 Notification Preferences: section label of the presence alerts card.
  ///
  /// In en, this message translates to:
  /// **'Favourite hosts'**
  String get notifPrefsGroupFavourites;

  /// 60 Notification Preferences: section label of the host alerts card.
  ///
  /// In en, this message translates to:
  /// **'Host alerts'**
  String get notifPrefsGroupHost;

  /// 60 Notification Preferences: section label of the other alerts card.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get notifPrefsGroupOther;

  /// 60 Notification Preferences: switch row label.
  ///
  /// In en, this message translates to:
  /// **'Presence alerts'**
  String get notifPrefsPresence;

  /// 60 Notification Preferences: line under Presence alerts.
  ///
  /// In en, this message translates to:
  /// **'When a favourite host comes online'**
  String get notifPrefsPresenceSub;

  /// 60 Notification Preferences: switch row label (hosts).
  ///
  /// In en, this message translates to:
  /// **'Incoming calls'**
  String get notifPrefsIncomingCalls;

  /// 60 Notification Preferences: switch row label.
  ///
  /// In en, this message translates to:
  /// **'Chat messages'**
  String get notifPrefsChatMessages;

  /// 60 Notification Preferences: switch row label (hosts).
  ///
  /// In en, this message translates to:
  /// **'Chat requests'**
  String get notifPrefsChatRequests;

  /// 60 Notification Preferences: switch row label (hosts).
  ///
  /// In en, this message translates to:
  /// **'Payouts & KYC'**
  String get notifPrefsPayoutsKyc;

  /// 60 Notification Preferences: switch row label.
  ///
  /// In en, this message translates to:
  /// **'Offers & promotions'**
  String get notifPrefsOffers;

  /// 60 Notification Preferences: switch row label.
  ///
  /// In en, this message translates to:
  /// **'Payments & wallet'**
  String get notifPrefsPayments;

  /// 60 Notification Preferences: switch row label (always on).
  ///
  /// In en, this message translates to:
  /// **'Account & safety'**
  String get notifPrefsAccountSafety;

  /// 60 Notification Preferences: line under a switch locked while the host is online.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be turned off while you\'re online'**
  String get notifPrefsLockOnline;

  /// 60 Notification Preferences: line under a switch that is always on.
  ///
  /// In en, this message translates to:
  /// **'Always on for your security'**
  String get notifPrefsLockSecurity;

  /// 60 Notification Preferences: screen reader label of the lock icon next to a locked switch.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get notifPrefsLocked;

  /// 60 Notification Preferences: screen reader label of the spinner while a change is saved.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get notifPrefsSaving;

  /// 60 Notification Preferences: presence frequency tab.
  ///
  /// In en, this message translates to:
  /// **'All alerts'**
  String get notifPrefsFreqAll;

  /// 60 Notification Preferences: presence frequency tab.
  ///
  /// In en, this message translates to:
  /// **'Max 1 per day'**
  String get notifPrefsFreqDaily;

  /// 60 Notification Preferences: section label above the quiet hours row.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get notifPrefsQuietSection;

  /// 60 Notification Preferences: quiet hours row title.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get notifPrefsQuietRow;

  /// 60 Notification Preferences: quiet hours row line with the times from the API.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to} · presence and promotions'**
  String notifPrefsQuietOn(String from, String to);

  /// 60 Notification Preferences: quiet hours row line when quiet hours are off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get notifPrefsQuietOff;

  /// 60 Notification Preferences: quiet hours sheet title.
  ///
  /// In en, this message translates to:
  /// **'Quiet hours'**
  String get notifPrefsQuietTitle;

  /// 60 Notification Preferences: quiet hours sheet text.
  ///
  /// In en, this message translates to:
  /// **'No presence or promotion alerts during these hours.'**
  String get notifPrefsQuietBody;

  /// 60 Notification Preferences: quiet hours start field label.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get notifPrefsQuietFrom;

  /// 60 Notification Preferences: quiet hours end field label.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get notifPrefsQuietTo;

  /// 60 Notification Preferences: time field hint when no time is set.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get notifPrefsQuietPick;

  /// 60 Notification Preferences: quiet hours sheet button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get notifPrefsQuietSave;

  /// 60 Quiet-Hours sheet: ghost button, shown when quiet hours are on, that turns them off
  ///
  /// In en, this message translates to:
  /// **'Turn off quiet hours'**
  String get notifPrefsQuietTurnOff;

  /// 60 Quiet-Hours sheet: message when From and To are the same time
  ///
  /// In en, this message translates to:
  /// **'Choose a different end time.'**
  String get notifPrefsQuietSameTime;

  /// 60 Notification Preferences: time wheel sheet button.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get notifPrefsQuietDone;

  /// 60 Notification Preferences: screen reader label of the hour wheel.
  ///
  /// In en, this message translates to:
  /// **'Hour'**
  String get notifPrefsQuietHour;

  /// 60 Notification Preferences: screen reader label of the minute wheel.
  ///
  /// In en, this message translates to:
  /// **'Minute'**
  String get notifPrefsQuietMinute;

  /// 60 Notification Preferences: toast and sheet line when a save failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Try again.'**
  String get notifPrefsSaveFailed;

  /// 60 Notification Preferences: screen reader label of the loading skeleton.
  ///
  /// In en, this message translates to:
  /// **'Loading notification settings'**
  String get notifPrefsLoading;

  /// 60 Notification Preferences: error state title.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your settings.'**
  String get notifPrefsErrorTitle;

  /// 60 Notification Preferences: error state text.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get notifPrefsErrorBody;

  /// 60 Notification Preferences: offline state title.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline.'**
  String get notifPrefsOfflineTitle;

  /// 60 Notification Preferences: offline state text.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get notifPrefsOfflineBody;

  /// 60 Notification Preferences: error state button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get notifPrefsRetry;

  /// 63 About & App Info: top bar title.
  ///
  /// In en, this message translates to:
  /// **'About Dilki'**
  String get aboutTitle;

  /// 63 About & App Info: the app name under the logo (the brand, not translated).
  ///
  /// In en, this message translates to:
  /// **'Dilki'**
  String get aboutAppName;

  /// 63 About & App Info: the installed version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// 63 About & App Info: the installed version and build number.
  ///
  /// In en, this message translates to:
  /// **'Version {version} (build {build})'**
  String aboutVersionBuild(String version, String build);

  /// 63 About & App Info: button under the version.
  ///
  /// In en, this message translates to:
  /// **'Check for update'**
  String get aboutCheckUpdate;

  /// 63 About & App Info: screen reader label of the spinner while the update check runs.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates'**
  String get aboutChecking;

  /// 63 About & App Info: pill when a newer version exists; opens the store.
  ///
  /// In en, this message translates to:
  /// **'Update available · {version}'**
  String aboutUpdateAvailable(String version);

  /// 63 About & App Info: pill when no newer version exists.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version'**
  String get aboutLatest;

  /// 63 About & App Info: toast when the update check failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates. Try again.'**
  String get aboutCheckFailed;

  /// 63 About & App Info: section label.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get aboutSectionLegal;

  /// 63 About & App Info: section label.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get aboutSectionMore;

  /// 63 About & App Info: section label.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get aboutSectionCompany;

  /// 63 About & App Info: row opening the open-source licences page.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get aboutLicences;

  /// 63 About & App Info: row opening the store listing.
  ///
  /// In en, this message translates to:
  /// **'Rate Dilki'**
  String get aboutRate;

  /// 63 About & App Info: row copying this install's id for support.
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostic ID'**
  String get aboutCopyDiagnostic;

  /// 63 About & App Info: toast after copying.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic ID copied'**
  String get aboutDiagnosticCopied;

  /// 63 About & App Info: toast when copying failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t copy the diagnostic ID.'**
  String get aboutDiagnosticFailed;

  /// 63 About & App Info: company card row label (value from the API).
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get aboutCompany;

  /// 63 About & App Info: company card row label (email from the API).
  ///
  /// In en, this message translates to:
  /// **'Grievance Officer'**
  String get aboutGrievance;

  /// 63 About & App Info: company card row label (email from the API).
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get aboutSupport;

  /// 63 About & App Info: screen reader label of the loading skeleton.
  ///
  /// In en, this message translates to:
  /// **'Loading app info'**
  String get aboutLoading;

  /// 63 About & App Info: error state title.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this page.'**
  String get aboutErrorTitle;

  /// 63 About & App Info: error state text.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get aboutErrorBody;

  /// 63 About & App Info: offline state title.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline.'**
  String get aboutOfflineTitle;

  /// 63 About & App Info: offline state text.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get aboutOfflineBody;

  /// 63 About & App Info: error state button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get aboutRetry;

  /// 65 Help Center: top bar title.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpTitle;

  /// 65 Help Center: search field hint.
  ///
  /// In en, this message translates to:
  /// **'Search help articles'**
  String get helpSearchHint;

  /// 65 Help Center: section label above the topic cards.
  ///
  /// In en, this message translates to:
  /// **'Browse by topic'**
  String get helpBrowse;

  /// 65 Help Center: section label above the top questions.
  ///
  /// In en, this message translates to:
  /// **'Top questions'**
  String get helpTopQuestions;

  /// 65 Help Center: number of search results for the typed text.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result for \"{query}\"} other{{count} results for \"{query}\"}}'**
  String helpResults(int count, String query);

  /// 65 Help Center: empty search title.
  ///
  /// In en, this message translates to:
  /// **'No articles found.'**
  String get helpNoResultsTitle;

  /// 65 Help Center: empty search text.
  ///
  /// In en, this message translates to:
  /// **'Try other words, or contact support.'**
  String get helpNoResultsBody;

  /// 65 Help Center: question under an open answer.
  ///
  /// In en, this message translates to:
  /// **'Was this helpful?'**
  String get helpWasHelpful;

  /// 65 Help Center: helpful chip.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get helpYes;

  /// 65 Help Center: not helpful chip.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get helpNo;

  /// 65 Help Center: toast after the feedback was sent.
  ///
  /// In en, this message translates to:
  /// **'Thanks for your feedback'**
  String get helpThanks;

  /// 65 Help Center: bottom button opening the support link.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get helpContact;

  /// 65 Help Center: banner over the saved copy.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing saved articles.'**
  String get helpOfflineCached;

  /// 65 Help Center: screen reader label of the loading skeleton.
  ///
  /// In en, this message translates to:
  /// **'Loading help articles'**
  String get helpLoading;

  /// 65 Help Center: error state title.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load help articles.'**
  String get helpErrorTitle;

  /// 65 Help Center: error state text.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get helpErrorBody;

  /// 65 Help Center: offline state title (no saved copy).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline.'**
  String get helpOfflineTitle;

  /// 65 Help Center: offline state text.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get helpOfflineBody;

  /// 65 Help Center: error state button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get helpRetry;

  /// 32: tab root title of the host wallet
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get hostWalletTitle;

  /// 32: label above the diamonds the host can cash out
  ///
  /// In en, this message translates to:
  /// **'Available to withdraw'**
  String get hostWalletAvailable;

  /// 32: money estimate of the available diamonds, amount is formatted money
  ///
  /// In en, this message translates to:
  /// **'≈ {amount} estimated'**
  String hostWalletEstimate(String amount);

  /// 32: screen reader label of the available amount
  ///
  /// In en, this message translates to:
  /// **'Available to withdraw: {amount} diamonds'**
  String hostWalletAvailableLabel(String amount);

  /// 32: status pill on the earnings card when KYC is verified
  ///
  /// In en, this message translates to:
  /// **'KYC verified'**
  String get hostWalletKycVerified;

  /// 32: status pill when KYC is in review
  ///
  /// In en, this message translates to:
  /// **'KYC pending'**
  String get hostWalletKycPending;

  /// 32: status pill when the host must complete or fix KYC
  ///
  /// In en, this message translates to:
  /// **'KYC action needed'**
  String get hostWalletKycActionNeeded;

  /// 32: row label, total diamonds earned
  ///
  /// In en, this message translates to:
  /// **'Lifetime earned'**
  String get hostWalletLifetime;

  /// 32: row label, Dilki's share
  ///
  /// In en, this message translates to:
  /// **'Commission'**
  String get hostWalletCommission;

  /// 32: a percentage value
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String hostWalletPercent(int percent);

  /// 32: screen reader label of the info button next to Commission
  ///
  /// In en, this message translates to:
  /// **'How earnings work'**
  String get hostWalletCommissionInfo;

  /// 32: row label, diamonds in withdrawals not paid yet
  ///
  /// In en, this message translates to:
  /// **'Pending payouts'**
  String get hostWalletPending;

  /// 32: menu row to 35
  ///
  /// In en, this message translates to:
  /// **'Withdrawal history'**
  String get hostWalletHistory;

  /// 32: menu row to 33
  ///
  /// In en, this message translates to:
  /// **'Payout method'**
  String get hostWalletMethod;

  /// 32: value of the payout method row when none is set up
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get hostWalletMethodAdd;

  /// 32: masked payout method, e.g. UPI ••• 1234
  ///
  /// In en, this message translates to:
  /// **'{type} ••• {last4}'**
  String hostWalletMethodMasked(String type, String last4);

  /// 32: short name of a UPI payout method
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get hostWalletTypeUpi;

  /// 32: short name of a bank account payout method
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get hostWalletTypeBank;

  /// 32: short name of a PayPal payout method
  ///
  /// In en, this message translates to:
  /// **'PayPal'**
  String get hostWalletTypePaypal;

  /// 32: short name of a local wallet payout method
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get hostWalletTypeLocalWallet;

  /// 32: menu row to 51
  ///
  /// In en, this message translates to:
  /// **'KYC status'**
  String get hostWalletKycRow;

  /// 32: value of the KYC row
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get hostWalletKycValueVerified;

  /// 32: value of the KYC row while in review
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get hostWalletKycValuePending;

  /// 32: value of the KYC row when the host must act
  ///
  /// In en, this message translates to:
  /// **'Action needed'**
  String get hostWalletKycValueActionNeeded;

  /// 32: primary button to 34
  ///
  /// In en, this message translates to:
  /// **'Request Cash Out'**
  String get hostWalletCashOut;

  /// 32: primary button to 33 when no payout method is set up
  ///
  /// In en, this message translates to:
  /// **'Add payout method'**
  String get hostWalletAddMethod;

  /// 32: note above the disabled Cash Out button
  ///
  /// In en, this message translates to:
  /// **'Complete KYC to withdraw.'**
  String get hostWalletKycNote;

  /// 32: note above the disabled Cash Out button, amount is formatted
  ///
  /// In en, this message translates to:
  /// **'Minimum withdrawal is {amount} diamonds.'**
  String hostWalletMinimumNote(String amount);

  /// 32: offline banner
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get hostWalletOffline;

  /// 32: screen reader label of the loading skeleton
  ///
  /// In en, this message translates to:
  /// **'Loading your earnings'**
  String get hostWalletLoading;

  /// 32: error state title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your earnings.'**
  String get hostWalletFailedTitle;

  /// 32: error state body
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get hostWalletFailedBody;

  /// 32: error state button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get hostWalletRetry;

  /// 32: commission sheet title
  ///
  /// In en, this message translates to:
  /// **'How earnings work'**
  String get hostWalletSheetTitle;

  /// 32: commission sheet body
  ///
  /// In en, this message translates to:
  /// **'You keep {keep}% of what callers spend. Dilki keeps {fee}% to run the app, payments and safety.'**
  String hostWalletSheetBody(int keep, int fee);

  /// 32: commission sheet example row
  ///
  /// In en, this message translates to:
  /// **'Caller spends'**
  String get hostWalletSheetSpends;

  /// 32: commission sheet example row
  ///
  /// In en, this message translates to:
  /// **'Commission ({percent}%)'**
  String hostWalletSheetCommission(int percent);

  /// 32: commission sheet total row
  ///
  /// In en, this message translates to:
  /// **'You earn'**
  String get hostWalletSheetEarn;

  /// 32: a deducted amount, with a minus sign
  ///
  /// In en, this message translates to:
  /// **'−{amount}'**
  String hostWalletSheetMinus(String amount);

  /// 33: top bar title
  ///
  /// In en, this message translates to:
  /// **'Payout method'**
  String get payoutSetupTitle;

  /// 33: title above the payout method choices
  ///
  /// In en, this message translates to:
  /// **'Where should we send your money?'**
  String get payoutSetupQuestion;

  /// 33: option card title, UPI payout
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get payoutSetupUpi;

  /// 33: option card description for UPI
  ///
  /// In en, this message translates to:
  /// **'Instant to any UPI ID'**
  String get payoutSetupUpiDescription;

  /// 33: option card title, bank account payout
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get payoutSetupBank;

  /// 33: option card description for bank transfer
  ///
  /// In en, this message translates to:
  /// **'IFSC + account number'**
  String get payoutSetupBankDescription;

  /// 33: option card title, PayPal payout
  ///
  /// In en, this message translates to:
  /// **'PayPal'**
  String get payoutSetupPaypal;

  /// 33: option card description for PayPal
  ///
  /// In en, this message translates to:
  /// **'For hosts outside India'**
  String get payoutSetupPaypalDescription;

  /// 33: option card title, mobile wallet payout
  ///
  /// In en, this message translates to:
  /// **'Local wallet'**
  String get payoutSetupLocalWallet;

  /// 33: option card description for local wallets
  ///
  /// In en, this message translates to:
  /// **'Paytm, PhonePe and others'**
  String get payoutSetupLocalWalletDescription;

  /// 33: button after choosing a method
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get payoutSetupContinue;

  /// 33: toast when the chosen method has no form yet (PayPal, local wallet)
  ///
  /// In en, this message translates to:
  /// **'This payout method isn\'t available yet.'**
  String get payoutSetupUnavailable;

  /// 33: banner after a recent change, dates like 8 Oct
  ///
  /// In en, this message translates to:
  /// **'You changed your payout details on {changed}. You can withdraw again from {after}.'**
  String payoutSetupCooldown(String changed, String after);

  /// 33: toast when the server refuses a change during the cooldown
  ///
  /// In en, this message translates to:
  /// **'You changed your payout details recently. Try again later.'**
  String get payoutSetupCooldownToast;

  /// 33: title of the UPI form
  ///
  /// In en, this message translates to:
  /// **'UPI details'**
  String get payoutSetupUpiTitle;

  /// 33: title of the bank form
  ///
  /// In en, this message translates to:
  /// **'Bank transfer details'**
  String get payoutSetupBankTitle;

  /// 33: field label and hint, name on the account
  ///
  /// In en, this message translates to:
  /// **'Account holder name'**
  String get payoutSetupNameLabel;

  /// 33: field label, UPI ID
  ///
  /// In en, this message translates to:
  /// **'UPI ID'**
  String get payoutSetupUpiLabel;

  /// 33: hint of the UPI ID field
  ///
  /// In en, this message translates to:
  /// **'name@bank'**
  String get payoutSetupUpiHint;

  /// 33: field label and hint, bank account number
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get payoutSetupAccountLabel;

  /// 33: screen reader value of the masked account number
  ///
  /// In en, this message translates to:
  /// **'Account number ending {last4}'**
  String payoutSetupAccountMasked(String last4);

  /// 33: field label and hint, bank branch code
  ///
  /// In en, this message translates to:
  /// **'IFSC code'**
  String get payoutSetupIfscLabel;

  /// 33: field label and hint, Indian tax ID
  ///
  /// In en, this message translates to:
  /// **'PAN'**
  String get payoutSetupPanLabel;

  /// 33: error under the name field
  ///
  /// In en, this message translates to:
  /// **'Enter the name on your account.'**
  String get payoutSetupNameError;

  /// 33: error under the UPI ID field
  ///
  /// In en, this message translates to:
  /// **'Enter a UPI ID like name@bank.'**
  String get payoutSetupUpiError;

  /// 33: error under the account number field
  ///
  /// In en, this message translates to:
  /// **'Enter a valid account number, 9 to 18 digits.'**
  String get payoutSetupAccountError;

  /// 33: error under the IFSC field
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 11-character IFSC, like HDFC0001234.'**
  String get payoutSetupIfscError;

  /// 33: error under the PAN field
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-character PAN, like ABCDE1234F.'**
  String get payoutSetupPanError;

  /// 33: privacy note under the form
  ///
  /// In en, this message translates to:
  /// **'Your details are encrypted. We check the name matches your PAN.'**
  String get payoutSetupNote;

  /// 33: button that saves the payout method
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get payoutSetupSubmit;

  /// 33: toast when saving fails for a network or server reason
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your payout method. Try again.'**
  String get payoutSetupSaveFailed;

  /// 33: offline banner
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get payoutSetupOffline;

  /// 33: screen reader label while loading
  ///
  /// In en, this message translates to:
  /// **'Loading your payout method'**
  String get payoutSetupLoading;

  /// 33: error state title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your payout method.'**
  String get payoutSetupFailedTitle;

  /// 33: error state body
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get payoutSetupFailedBody;

  /// 33: error state button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get payoutSetupRetry;

  /// 51: top bar title
  ///
  /// In en, this message translates to:
  /// **'KYC status'**
  String get kycTitle;

  /// 51: first step of the stepper, PAN check
  ///
  /// In en, this message translates to:
  /// **'Identity'**
  String get kycStepIdentity;

  /// 51: second step of the stepper, payout account check
  ///
  /// In en, this message translates to:
  /// **'Bank / UPI'**
  String get kycStepPayout;

  /// 51: third step of the stepper
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get kycStepReview;

  /// 51: screen reader label of one step
  ///
  /// In en, this message translates to:
  /// **'{step}, step {number} of 3, {state}'**
  String kycStepState(String step, int number, String state);

  /// 51: screen reader state of a step not reached
  ///
  /// In en, this message translates to:
  /// **'not started'**
  String get kycStepTodo;

  /// 51: screen reader state of the current step
  ///
  /// In en, this message translates to:
  /// **'in progress'**
  String get kycStepCurrent;

  /// 51: screen reader state of a finished step
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get kycStepDone;

  /// 51: screen reader state of a failed step
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get kycStepFailed;

  /// 51: status pill
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get kycPillNotStarted;

  /// 51: status pill, also manual review
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get kycPillInReview;

  /// 51: status pill
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get kycPillVerified;

  /// 51: status pill
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get kycPillRejected;

  /// 51: status card title before KYC
  ///
  /// In en, this message translates to:
  /// **'Verify to get paid'**
  String get kycNotStartedTitle;

  /// 51: status card body before KYC
  ///
  /// In en, this message translates to:
  /// **'Add your PAN and payout details, then upload your identity document for review.'**
  String get kycNotStartedBody;

  /// 51: status card title while checks run
  ///
  /// In en, this message translates to:
  /// **'We’re checking your details'**
  String get kycInReviewTitle;

  /// 51: status card body while checks run
  ///
  /// In en, this message translates to:
  /// **'Your details are with our review team.'**
  String get kycInReviewBody;

  /// 51: status card title once verified
  ///
  /// In en, this message translates to:
  /// **'KYC verified'**
  String get kycVerifiedTitle;

  /// 51: status card body once verified
  ///
  /// In en, this message translates to:
  /// **'Your identity details are approved.'**
  String get kycVerifiedBody;

  /// 51: status card title for manual review
  ///
  /// In en, this message translates to:
  /// **'Our team will review this'**
  String get kycManualTitle;

  /// 51: status card body for manual review
  ///
  /// In en, this message translates to:
  /// **'A person must review the identity document and payout details. No automatic bank or PAN verification is claimed.'**
  String get kycManualBody;

  /// 51: rejection title, NAME_MISMATCH
  ///
  /// In en, this message translates to:
  /// **'The names don\'t match'**
  String get kycRejectedNameTitle;

  /// 51: rejection body, NAME_MISMATCH
  ///
  /// In en, this message translates to:
  /// **'The name on your bank account must match the name on your PAN.'**
  String get kycRejectedNameBody;

  /// 51: rejection title, INVALID_PAN
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t verify your PAN'**
  String get kycRejectedPanTitle;

  /// 51: rejection body, INVALID_PAN
  ///
  /// In en, this message translates to:
  /// **'The PAN is invalid or inactive. Check it and try again.'**
  String get kycRejectedPanBody;

  /// 51: rejection title, PENNY_DROP_FAILED
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check your account'**
  String get kycRejectedBankTitle;

  /// 51: rejection body, PENNY_DROP_FAILED
  ///
  /// In en, this message translates to:
  /// **'A test deposit to your account failed. Check the account number and IFSC.'**
  String get kycRejectedBankBody;

  /// 51: rejection title, DOCUMENT_UNCLEAR
  ///
  /// In en, this message translates to:
  /// **'Update your document'**
  String get kycRejectedDocumentTitle;

  /// 51: rejection body, DOCUMENT_UNCLEAR
  ///
  /// In en, this message translates to:
  /// **'Document photo is unclear. Upload a clear, complete image.'**
  String get kycRejectedDocumentBody;

  /// 51: rejection title, UNDER_18
  ///
  /// In en, this message translates to:
  /// **'You must be 18 or older'**
  String get kycRejectedAgeTitle;

  /// 51: rejection body, UNDER_18
  ///
  /// In en, this message translates to:
  /// **'Hosts must be adults. Contact support if this is a mistake.'**
  String get kycRejectedAgeBody;

  /// 51: section title above the masked details
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get kycDetails;

  /// 51: details row label
  ///
  /// In en, this message translates to:
  /// **'PAN'**
  String get kycDetailPan;

  /// 51: details row label
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get kycDetailName;

  /// 51: details row label
  ///
  /// In en, this message translates to:
  /// **'Payout'**
  String get kycDetailPayout;

  /// 51: section title above the check history
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get kycTimeline;

  /// 51: timeline entry
  ///
  /// In en, this message translates to:
  /// **'Details submitted'**
  String get kycEventSubmitted;

  /// 51: timeline entry
  ///
  /// In en, this message translates to:
  /// **'PAN verified'**
  String get kycEventPanVerified;

  /// 51: timeline entry
  ///
  /// In en, this message translates to:
  /// **'Bank check'**
  String get kycEventBankCheck;

  /// 51: timeline entry
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get kycEventApproved;

  /// 51: timeline entry
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get kycEventInReview;

  /// 51: time of a timeline entry happening now
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get kycEventNow;

  /// 51: button that starts KYC
  ///
  /// In en, this message translates to:
  /// **'Complete KYC'**
  String get kycComplete;

  /// 51: button after a rejection
  ///
  /// In en, this message translates to:
  /// **'Re-upload details'**
  String get kycReupload;

  /// 51: button once verified, opens cash out
  ///
  /// In en, this message translates to:
  /// **'Request Cash Out'**
  String get kycCashOut;

  /// 51: link to support
  ///
  /// In en, this message translates to:
  /// **'Contact support'**
  String get kycContactSupport;

  /// 51: toast when starting or resubmitting fails
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t continue. Try again.'**
  String get kycActionFailed;

  /// 51: toast when the camera does not open for the document photo (no permission or no camera)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t open the camera. Allow camera access in Settings, then try again.'**
  String get kycDocumentUnavailable;

  /// 51: offline banner
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get kycOffline;

  /// 51: screen reader label while loading
  ///
  /// In en, this message translates to:
  /// **'Loading your KYC status'**
  String get kycLoading;

  /// 51: error state title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your KYC status.'**
  String get kycFailedTitle;

  /// 51: error state body
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get kycFailedBody;

  /// 51: error state button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get kycRetry;

  /// 34 Withdrawal Confirm: top bar title.
  ///
  /// In en, this message translates to:
  /// **'Cash out'**
  String get withdrawTitle;

  /// 34: label above the diamond amount field.
  ///
  /// In en, this message translates to:
  /// **'Amount in rupees'**
  String get withdrawAmountLabel;

  /// 34: diamonds the host can withdraw, right of the field label.
  ///
  /// In en, this message translates to:
  /// **'{amount} available'**
  String withdrawAvailable(String amount);

  /// 34: placeholder of the empty amount field.
  ///
  /// In en, this message translates to:
  /// **'0'**
  String get withdrawAmountHint;

  /// 34: screen reader label of the amount field.
  ///
  /// In en, this message translates to:
  /// **'Amount in diamonds'**
  String get withdrawAmountField;

  /// 34: pill in the field that fills in everything available.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get withdrawMax;

  /// 34: screen reader label of the Max pill.
  ///
  /// In en, this message translates to:
  /// **'Withdraw everything available'**
  String get withdrawMaxLabel;

  /// 34: error under the field when the amount is below the minimum.
  ///
  /// In en, this message translates to:
  /// **'Minimum withdrawal is {amount}.'**
  String withdrawBelowMinimum(String amount);

  /// 34: error under the field when the amount is more than the available diamonds.
  ///
  /// In en, this message translates to:
  /// **'Amount exceeds available earnings of {amount}.'**
  String withdrawAboveAvailable(String amount);

  /// 34: exact INR withdrawal amount in the immutable server quote, before deductions.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal amount'**
  String get withdrawPayoutEstimate;

  /// 34: summary row label.
  ///
  /// In en, this message translates to:
  /// **'Platform fee'**
  String get withdrawFee;

  /// 34: the fee shown as a deduction (a minus sign before the money).
  ///
  /// In en, this message translates to:
  /// **'−{amount}'**
  String withdrawFeeValue(String amount);

  /// 34: summary total row label.
  ///
  /// In en, this message translates to:
  /// **'You receive'**
  String get withdrawYouReceive;

  /// 34: summary row label for the payout destination.
  ///
  /// In en, this message translates to:
  /// **'Sent to'**
  String get withdrawSentTo;

  /// 34, 35: a UPI payout destination with the masked account.
  ///
  /// In en, this message translates to:
  /// **'UPI {account}'**
  String withdrawDestUpi(String account);

  /// 34, 35: a bank account payout destination with the masked account.
  ///
  /// In en, this message translates to:
  /// **'Bank {account}'**
  String withdrawDestBank(String account);

  /// 34: note under the summary.
  ///
  /// In en, this message translates to:
  /// **'Payouts usually arrive in 3 to 5 business days.'**
  String get withdrawArrival;

  /// 34: main button, opens the 34.1 step-up.
  ///
  /// In en, this message translates to:
  /// **'Confirm Withdrawal'**
  String get withdrawConfirm;

  /// 34: the fee estimate could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get the estimate.'**
  String get withdrawQuoteFailed;

  /// 34: retry link or button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get withdrawTryAgain;

  /// 34: screen reader label while the estimate loads.
  ///
  /// In en, this message translates to:
  /// **'Getting the estimate'**
  String get withdrawCheckingQuote;

  /// 34 KYC-Blocked: title when KYC is not verified.
  ///
  /// In en, this message translates to:
  /// **'Complete KYC to withdraw'**
  String get withdrawBlockedTitle;

  /// 34 KYC-Blocked: body.
  ///
  /// In en, this message translates to:
  /// **'Withdrawals open once your identity and payout details are verified.'**
  String get withdrawBlockedBody;

  /// 34 KYC-Blocked: button to 51 KYC status.
  ///
  /// In en, this message translates to:
  /// **'Go to KYC status'**
  String get withdrawGoToKyc;

  /// 34, 34.1: link back to 32 host wallet.
  ///
  /// In en, this message translates to:
  /// **'Back to wallet'**
  String get withdrawBackToWallet;

  /// 34.1 Requested: title after the withdrawal was created.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal requested'**
  String get withdrawRequestedTitle;

  /// 34.1 Requested: body.
  ///
  /// In en, this message translates to:
  /// **'We will send {amount} to {destination}. It usually arrives in 3 to 5 business days.'**
  String withdrawRequestedBody(String amount, String destination);

  /// 34.1 Requested: button to 35 withdrawal history.
  ///
  /// In en, this message translates to:
  /// **'View withdrawal'**
  String get withdrawViewWithdrawal;

  /// 34: screen reader label while the screen loads.
  ///
  /// In en, this message translates to:
  /// **'Loading cash out'**
  String get withdrawLoading;

  /// 34: error state title.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load cash out'**
  String get withdrawErrorTitle;

  /// 34: error state body.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get withdrawErrorBody;

  /// 34: banner while the device is offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Connect to request a cash out.'**
  String get withdrawOffline;

  /// 34: the withdrawal request failed after the step-up.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t request the withdrawal. Try again.'**
  String get withdrawSubmitFailed;

  /// 34.1 step-up sheet title (also 42).
  ///
  /// In en, this message translates to:
  /// **'Confirm it’s you'**
  String get reauthTitle;

  /// 34.1: where the step-up code went.
  ///
  /// In en, this message translates to:
  /// **'Enter the {length}-digit code we sent to {destination}.'**
  String reauthSentTo(int length, String destination);

  /// 34.1: screen reader label of the code field.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get reauthCodeField;

  /// 34.1: countdown before a new code can be requested.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String reauthResendIn(String time);

  /// 34.1: link that sends a new code.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get reauthResend;

  /// 34.1: button that checks the code.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get reauthConfirm;

  /// 34.1: screen reader label of the close button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reauthClose;

  /// 34.1 OTP-Wrong: the code did not match.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong. {count, plural, =1{1 try left.} other{{count} tries left.}}'**
  String reauthWrong(int count);

  /// 34.1: the code did not match and the server gave no tries count.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong. Try again.'**
  String get reauthWrongNoCount;

  /// 34.1: the code expired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Request a new one.'**
  String get reauthExpired;

  /// 34.1: too many wrong codes.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Try again later.'**
  String get reauthLocked;

  /// 34.1: no connection while sending or checking a code.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Dilki. Check your connection and try again.'**
  String get reauthNetwork;

  /// 34.1: any other error.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get reauthFailed;

  /// 34.1: while the code is being sent.
  ///
  /// In en, this message translates to:
  /// **'Sending a code…'**
  String get reauthSending;

  /// 34.1: the code could not be sent.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send a code.'**
  String get reauthSendFailed;

  /// 34.1: retry sending the code.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get reauthTryAgain;

  /// 34.1 Biometric: sheet title.
  ///
  /// In en, this message translates to:
  /// **'Confirm with fingerprint'**
  String get reauthBiometricTitle;

  /// 34.1 Biometric: screen reader label of the fingerprint icon.
  ///
  /// In en, this message translates to:
  /// **'Touch the fingerprint sensor'**
  String get reauthBiometricLabel;

  /// 34.1 Biometric: switch to the SMS code.
  ///
  /// In en, this message translates to:
  /// **'Use code instead'**
  String get reauthUseCode;

  /// 35 Withdrawal History: top bar title.
  ///
  /// In en, this message translates to:
  /// **'Withdrawals'**
  String get wdHistoryTitle;

  /// 35: row title, the withdrawn diamonds.
  ///
  /// In en, this message translates to:
  /// **'{amount}'**
  String wdHistoryAmount(String amount);

  /// 35: status pill.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get wdHistoryPending;

  /// 35: status pill.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get wdHistoryProcessing;

  /// 35: status pill.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get wdHistoryCompleted;

  /// 35: status pill.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get wdHistoryFailed;

  /// 35: screen reader label of a row.
  ///
  /// In en, this message translates to:
  /// **'{amount}, {date}, {status}'**
  String wdHistoryRowLabel(String amount, String date, String status);

  /// 35 Empty: title.
  ///
  /// In en, this message translates to:
  /// **'No withdrawals yet.'**
  String get wdHistoryEmptyTitle;

  /// 35 Empty: body.
  ///
  /// In en, this message translates to:
  /// **'Cash outs you request show up here.'**
  String get wdHistoryEmptyBody;

  /// 35: error state title.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load withdrawals'**
  String get wdHistoryErrorTitle;

  /// 35: error state body.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get wdHistoryErrorBody;

  /// 35: offline state title.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get wdHistoryOfflineTitle;

  /// 35: offline state body.
  ///
  /// In en, this message translates to:
  /// **'Connect to see your withdrawals.'**
  String get wdHistoryOfflineBody;

  /// 35: banner over a loaded list while offline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. This list may be out of date.'**
  String get wdHistoryOffline;

  /// 35: retry button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get wdHistoryRetry;

  /// 35: screen reader label while loading.
  ///
  /// In en, this message translates to:
  /// **'Loading withdrawals'**
  String get wdHistoryLoading;

  /// 35: screen reader label while the next page loads.
  ///
  /// In en, this message translates to:
  /// **'Loading more withdrawals'**
  String get wdHistoryLoadingMore;

  /// 35: detail sheet title.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal details'**
  String get wdHistoryDetailsTitle;

  /// 35 sheet: row label, diamonds.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get wdHistoryAmountLabel;

  /// 35 sheet: money row label of a completed withdrawal.
  ///
  /// In en, this message translates to:
  /// **'You received'**
  String get wdHistoryReceived;

  /// 35 sheet: money row label of a withdrawal that is not completed.
  ///
  /// In en, this message translates to:
  /// **'Payout'**
  String get wdHistoryPayout;

  /// 35 sheet: destination row label.
  ///
  /// In en, this message translates to:
  /// **'Sent to'**
  String get wdHistorySentTo;

  /// 35 sheet: reference row label.
  ///
  /// In en, this message translates to:
  /// **'Reference ID'**
  String get wdHistoryReference;

  /// 35 sheet: a failed withdrawal, the server's reason then the refund.
  ///
  /// In en, this message translates to:
  /// **'{reason} Your {amount} diamonds are back in your wallet.'**
  String wdHistoryRefunded(String reason, String amount);

  /// 35 sheet: link to the receipt of a completed withdrawal.
  ///
  /// In en, this message translates to:
  /// **'Download receipt'**
  String get wdHistoryDownloadReceipt;

  /// 35 sheet: screen reader label to close the sheet.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get wdHistoryClose;

  /// 28 header: the other person is online now
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get chatConvOnline;

  /// 28 header: screen reader label of the phone button
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get chatConvVoiceCall;

  /// 28 header: screen reader label of the video button
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get chatConvVideoCall;

  /// 28 header: screen reader label of the overflow button
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get chatConvMore;

  /// 28 header: screen reader label of the avatar and name
  ///
  /// In en, this message translates to:
  /// **'Open {name}\'s profile'**
  String chatConvOpenProfile(String name);

  /// 28 quota banner: free messages left with this host today
  ///
  /// In en, this message translates to:
  /// **'{left} of {limit} free messages left today'**
  String chatConvQuotaLeft(int left, int limit);

  /// 28 banner when the free messages are used up
  ///
  /// In en, this message translates to:
  /// **'{price, plural, =1{Free messages used for today. Each message now costs 1 diamond.} other{Free messages used for today. Each message now costs {price} diamonds.}}'**
  String chatConvQuotaUsed(int price);

  /// 28 banner: the host has Chat Mode off
  ///
  /// In en, this message translates to:
  /// **'This host isn\'t accepting messages'**
  String get chatConvHostNotAccepting;

  /// 28 banner while the device is offline
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Messages will send when you reconnect.'**
  String get chatConvOffline;

  /// 28 day separator for today's messages
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatConvToday;

  /// 28 day separator for yesterday's messages
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatConvYesterday;

  /// 28 screen reader label of the typing indicator
  ///
  /// In en, this message translates to:
  /// **'{name} is typing'**
  String chatConvTyping(String name);

  /// 28 status under a sent message that is on its way
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get chatConvStatusSending;

  /// 28 status under a sent message stored by the server
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get chatConvStatusSent;

  /// 28 status under a message that reached the other phone
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get chatConvStatusDelivered;

  /// 28 status under a message the other person read
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get chatConvStatusRead;

  /// 28 status under a message that could not be sent
  ///
  /// In en, this message translates to:
  /// **'Failed · Tap to retry'**
  String get chatConvStatusFailed;

  /// 28 screen reader label of a failed message
  ///
  /// In en, this message translates to:
  /// **'Message not sent: {text}. Double tap to retry'**
  String chatConvRetryLabel(String text);

  /// 28 composer hint
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get chatConvHint;

  /// 28 composer: screen reader label of the input
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatConvMessageField;

  /// 28 composer: screen reader label of the send button
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatConvSend;

  /// 28 empty thread title
  ///
  /// In en, this message translates to:
  /// **'Say hi to {name}'**
  String chatConvEmptyTitle(String name);

  /// 28 empty thread body
  ///
  /// In en, this message translates to:
  /// **'Start with something friendly.'**
  String get chatConvEmptyBody;

  /// 28 under the first message while the request is pending
  ///
  /// In en, this message translates to:
  /// **'Message sent. Waiting for {name}.'**
  String chatConvPendingNote(String name);

  /// 28 composer area while the request is pending
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name} to accept'**
  String chatConvPendingComposer(String name);

  /// 28 composer area after blocking
  ///
  /// In en, this message translates to:
  /// **'You blocked this person.'**
  String get chatConvBlockedNote;

  /// 28 link to unblock the person
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get chatConvUnblock;

  /// 28 card when the balance cannot pay for a message
  ///
  /// In en, this message translates to:
  /// **'Add diamonds to keep chatting'**
  String get chatConvLowBalance;

  /// 28 low balance card: opens the Recharge Store
  ///
  /// In en, this message translates to:
  /// **'Recharge'**
  String get chatConvRecharge;

  /// 28 overflow sheet row
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get chatConvViewProfile;

  /// 28 overflow sheet row: opens the mute sheet
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get chatConvMute;

  /// 28 overflow row while the thread is muted: turns its notifications back on.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get chatConvUnmute;

  /// 28 overflow sheet row: opens Report
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get chatConvReport;

  /// 28 overflow sheet row and block dialog button
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get chatConvBlock;

  /// 28 overflow sheet row and clear dialog button
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get chatConvClear;

  /// 28 mute sheet title
  ///
  /// In en, this message translates to:
  /// **'Mute notifications'**
  String get chatConvMuteTitle;

  /// 28 mute sheet option
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get chatConvMuteHour;

  /// 28 mute sheet option
  ///
  /// In en, this message translates to:
  /// **'8 hours'**
  String get chatConvMuteEightHours;

  /// 28 mute sheet option
  ///
  /// In en, this message translates to:
  /// **'1 week'**
  String get chatConvMuteWeek;

  /// 28 mute sheet option
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get chatConvMuteAlways;

  /// 28 toast after muting
  ///
  /// In en, this message translates to:
  /// **'Notifications muted'**
  String get chatConvMuted;

  /// 28 block dialog title
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String chatConvBlockTitle(String name);

  /// 28 block dialog body (the user blocks a host; hosts are women)
  ///
  /// In en, this message translates to:
  /// **'She won\'t be able to message or call you.'**
  String get chatConvBlockBody;

  /// 28 block dialog body when a host blocks a user
  ///
  /// In en, this message translates to:
  /// **'He won\'t be able to message or call you.'**
  String get chatConvBlockBodyHost;

  /// 28 dialog cancel button
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatConvCancel;

  /// 28 clear chat dialog title
  ///
  /// In en, this message translates to:
  /// **'Clear this chat?'**
  String get chatConvClearTitle;

  /// 28 clear chat dialog body
  ///
  /// In en, this message translates to:
  /// **'Messages are removed from this phone only.'**
  String get chatConvClearBody;

  /// 28 toast when mute, clear, block or unblock fails
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Try again.'**
  String get chatConvActionFailed;

  /// 28 load error title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this chat'**
  String get chatConvErrorTitle;

  /// 28 load error body
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get chatConvErrorBody;

  /// 28 load error button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get chatConvRetry;

  /// 28 screen reader label while the thread loads
  ///
  /// In en, this message translates to:
  /// **'Loading messages'**
  String get chatConvLoading;

  /// 40 tab root title (user Profile tab)
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get settingsTitle;

  /// 40 title when a host opens it from 26 (pushed page)
  ///
  /// In en, this message translates to:
  /// **'Account settings'**
  String get settingsHostTitle;

  /// 40 screen reader label of the account card skeleton
  ///
  /// In en, this message translates to:
  /// **'Loading your profile'**
  String get settingsLoading;

  /// 40 account card when GET /users/me failed
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your profile.'**
  String get settingsLoadError;

  /// 40 retry link on the account card error
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get settingsRetry;

  /// 40 account card: the public user ID
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String settingsUserId(String id);

  /// 40 screen reader label of the copy-ID button
  ///
  /// In en, this message translates to:
  /// **'Copy ID'**
  String get settingsCopyId;

  /// 40 toast after the ID was copied
  ///
  /// In en, this message translates to:
  /// **'ID copied'**
  String get settingsIdCopied;

  /// 40 account card link to 40.1 Edit Profile
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get settingsEdit;

  /// 40 section label
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsSectionAccount;

  /// 40 section label
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get settingsSectionActivity;

  /// 40 section label
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsSectionHelp;

  /// 40 section label
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsSectionAbout;

  /// 40 menu row to 40.1
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get settingsEditProfile;

  /// 40 menu row to 60
  ///
  /// In en, this message translates to:
  /// **'Notification preferences'**
  String get settingsNotifications;

  /// 40 menu row opening the language sheet 01.1
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// 40 menu row and sheet title for the theme choice
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// 40 theme choice: follow the phone
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// 40 theme choice
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// 40 theme choice
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// 40 menu row to 31 Transaction History
  ///
  /// In en, this message translates to:
  /// **'Purchase history'**
  String get settingsPurchaseHistory;

  /// 40 menu row to 41
  ///
  /// In en, this message translates to:
  /// **'Blocked users'**
  String get settingsBlocked;

  /// 40 menu row to 65
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get settingsHelp;

  /// 40 menu row to 59
  ///
  /// In en, this message translates to:
  /// **'Safety Center'**
  String get settingsSafety;

  /// 40 menu row to 63
  ///
  /// In en, this message translates to:
  /// **'About Dilki'**
  String get settingsAbout;

  /// 40 menu row to 68 (terms)
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get settingsTerms;

  /// 40 menu row to 68 (privacy)
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacy;

  /// 40 menu row and dialog button that signs out
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get settingsLogOut;

  /// 40 menu row to 42 Account Deletion
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDelete;

  /// 40 footer: the app version
  ///
  /// In en, this message translates to:
  /// **'Dilki v{version}'**
  String settingsVersion(String version);

  /// 40 log-out dialog title
  ///
  /// In en, this message translates to:
  /// **'Log out of Dilki?'**
  String get settingsLogOutTitle;

  /// 40 log-out dialog body
  ///
  /// In en, this message translates to:
  /// **'You can log back in with your phone number.'**
  String get settingsLogOutBody;

  /// 40 log-out dialog cancel button
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// 40.1 top bar title
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get editProfileTitle;

  /// 40.1 link under the avatar that opens the photo sheet
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get editProfileChangePhoto;

  /// 40.1 nickname too short, too long or with other characters
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 20 letters, numbers or underscores.'**
  String get editProfileNicknameInvalid;

  /// 40.1 the locked date of birth
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String editProfileDobValue(DateTime date);

  /// 40.1 label of the locked gender row
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get editProfileGender;

  /// 40.1 note under the locked rows
  ///
  /// In en, this message translates to:
  /// **'Date of birth and gender can\'t be changed.'**
  String get editProfileLockedNote;

  /// 40.1 toast when the locked date of birth is tapped
  ///
  /// In en, this message translates to:
  /// **'Date of birth can\'t be changed'**
  String get editProfileDobLocked;

  /// 40.1 toast when the locked gender is tapped
  ///
  /// In en, this message translates to:
  /// **'Gender can\'t be changed'**
  String get editProfileGenderLocked;

  /// 40.1 save button
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get editProfileSave;

  /// 40.1 toast after a save
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get editProfileSaved;

  /// 40.1 toast when the save failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t save your changes. Try again.'**
  String get editProfileSaveFailed;

  /// 40.1 toast when the photo upload failed
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t upload that photo. Try again.'**
  String get editProfilePhotoFailed;

  /// 40.1 error state title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your profile.'**
  String get editProfileLoadError;

  /// 40.1 error state retry button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get editProfileRetry;

  /// 40.1 error state way out
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get editProfileGoBack;

  /// 40.1 dialog when leaving with unsaved edits
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get editProfileUnsavedTitle;

  /// 40.1 unsaved dialog body
  ///
  /// In en, this message translates to:
  /// **'You\'ve edited your profile. Save before you leave?'**
  String get editProfileUnsavedBody;

  /// 40.1 unsaved dialog: leave without saving
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get editProfileDiscard;

  /// 40.1 unsaved dialog: stay on the form
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get editProfileKeepEditing;

  /// 42 top bar title
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deletionTitle;

  /// 42 page heading
  ///
  /// In en, this message translates to:
  /// **'Delete your account'**
  String get deletionHeading;

  /// 42 text under the heading (14-day grace period, PRD section 8)
  ///
  /// In en, this message translates to:
  /// **'Your account is hidden right away. You have 14 days to change your mind by logging in again.'**
  String get deletionIntro;

  /// No description provided for @deletionEarningsUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid host earnings remain payable after deletion. Financial records are kept for settlement.'**
  String get deletionEarningsUnpaid;

  /// No description provided for @deletionFinancialReference.
  ///
  /// In en, this message translates to:
  /// **'Save this account reference for settlement: {reference}'**
  String deletionFinancialReference(String reference);

  /// No description provided for @deletionRestoreLimitWarning.
  ///
  /// In en, this message translates to:
  /// **'You have used all three restores allowed in twelve months. You cannot restore this account after requesting deletion.'**
  String get deletionRestoreLimitWarning;

  /// No description provided for @deletionNoRestoreAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'I understand that I cannot restore this account after requesting deletion.'**
  String get deletionNoRestoreAcknowledge;

  /// No description provided for @restoreErasurePending.
  ///
  /// In en, this message translates to:
  /// **'Permanent deletion is pending'**
  String get restoreErasurePending;

  /// No description provided for @leaderboardUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard is not available yet'**
  String get leaderboardUnavailableTitle;

  /// No description provided for @leaderboardUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Rankings will appear when earnings leaderboards are enabled for your account.'**
  String get leaderboardUnavailableBody;

  /// No description provided for @chatPaidPendingProgress.
  ///
  /// In en, this message translates to:
  /// **'Paid blocks pending: {blocks} · Delivered: {delivered}/{messages}'**
  String chatPaidPendingProgress(int delivered, int messages, int blocks);

  /// 42 warning banner; amount is the pending withdrawal as the server formats it
  ///
  /// In en, this message translates to:
  /// **'You have a pending withdrawal of {amount}. Wait for it to finish before deleting.'**
  String deletionPayoutPending(String amount);

  /// 42 warning banner when the server refused the deletion for a payout it did not list
  ///
  /// In en, this message translates to:
  /// **'You have a pending withdrawal. Wait for it to finish before deleting.'**
  String get deletionPayoutPendingNoAmount;

  /// 42 info card title
  ///
  /// In en, this message translates to:
  /// **'Diamonds are lost'**
  String get deletionDiamondsTitle;

  /// 42 info card body with the diamond balance
  ///
  /// In en, this message translates to:
  /// **'Your balance of {count} diamonds will be forfeited. This cannot be refunded.'**
  String deletionDiamondsBody(int count);

  /// 42 info card title
  ///
  /// In en, this message translates to:
  /// **'Chats and history'**
  String get deletionChatsTitle;

  /// 42 info card body
  ///
  /// In en, this message translates to:
  /// **'Your chats, favourites and call history are deleted after 14 days.'**
  String get deletionChatsBody;

  /// 42 info card title
  ///
  /// In en, this message translates to:
  /// **'Some records are kept'**
  String get deletionRecordsTitle;

  /// 42 info card body
  ///
  /// In en, this message translates to:
  /// **'Payment and legal records are kept as the law requires, without your personal details.'**
  String get deletionRecordsBody;

  /// 42 confirmation checkbox text
  ///
  /// In en, this message translates to:
  /// **'I understand my diamonds will be lost and this cannot be undone after 14 days.'**
  String get deletionUnderstand;

  /// 42 destructive button, opens the OTP sheet
  ///
  /// In en, this message translates to:
  /// **'Permanently Delete Account'**
  String get deletionDelete;

  /// 42 ghost button, goes back
  ///
  /// In en, this message translates to:
  /// **'Keep my account'**
  String get deletionKeep;

  /// 42 OTP sheet title
  ///
  /// In en, this message translates to:
  /// **'Confirm deletion'**
  String get deletionOtpTitle;

  /// 42 OTP sheet text
  ///
  /// In en, this message translates to:
  /// **'Enter the {length}-digit code we sent to {phone}.'**
  String deletionOtpBody(int length, String phone);

  /// 42 OTP sheet destructive button
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deletionOtpButton;

  /// 42 OTP sheet message when the request failed (network, server)
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t check the code. Try again.'**
  String get deletionOtpFailed;

  /// 42 toast when the step-up code could not be sent
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send a code. Try again.'**
  String get deletionSendFailed;

  /// 42 Deleted state title. The no-break space keeps "scheduled for" together, as the frame breaks it
  ///
  /// In en, this message translates to:
  /// **'Your account is scheduled for deletion'**
  String get deletionDoneTitle;

  /// 42 Deleted state text with the deletion date
  ///
  /// In en, this message translates to:
  /// **'It will be deleted on {date}. Log in before then to restore it.'**
  String deletionDoneBody(DateTime date);

  /// 42 Deleted state button: signs out
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get deletionOk;

  /// 42 error state title
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your account details.'**
  String get deletionLoadError;

  /// 42 error state retry button
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get deletionRetry;

  /// 42 error state way out
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get deletionGoBack;

  /// 42 OTP sheet close button label
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get deletionClose;

  /// 27 Chat List: tab root title.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatListTitle;

  /// 27 Chat List: hint and screen-reader label of the search field.
  ///
  /// In en, this message translates to:
  /// **'Search messages'**
  String get chatListSearchHint;

  /// 27 Chat List: tab with the conversations.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatListTabChats;

  /// 27 Chat List (host): tab with message requests from people the host has not talked to.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get chatListTabRequests;

  /// 27 Chat List: tab with account, wallet and safety notices.
  ///
  /// In en, this message translates to:
  /// **'System Notices'**
  String get chatListTabNotices;

  /// 27 Offline: banner above the saved list.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get chatListOffline;

  /// 27 Host-Chat-Off: banner when the host's Chat channel is off.
  ///
  /// In en, this message translates to:
  /// **'Chat is off. Turn it on from your dashboard to get messages.'**
  String get chatListChatOff;

  /// 27 Host-Chat-Off: banner action that turns the Chat channel on.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get chatListTurnOn;

  /// 27 Host-Chat-Off: toast when turning chat on failed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t turn chat on. Try again.'**
  String get chatListTurnOnFailed;

  /// 27 Chat List: preview while the other person is typing.
  ///
  /// In en, this message translates to:
  /// **'Typing…'**
  String get chatListTyping;

  /// 27 Chat List: time of a message sent yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatListYesterday;

  /// 27 Chat List: screen-reader part of a row with unread messages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread message} other{{count} unread messages}}'**
  String chatListUnread(int count);

  /// 27 Chats-Swipe-Actions: turns notifications of a conversation off.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get chatListMute;

  /// 27 Chats-Swipe-Actions: turns notifications of a muted conversation back on.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get chatListUnmute;

  /// 27 Chats-Swipe-Actions: removes a conversation from the list.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get chatListDelete;

  /// 27 Chat List: title of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat?'**
  String get chatListDeleteTitle;

  /// 27 Chat List: body of the delete confirmation dialog.
  ///
  /// In en, this message translates to:
  /// **'The conversation will be removed from your list. You can undo for 5 seconds.'**
  String get chatListDeleteBody;

  /// No description provided for @chatListRemoved.
  ///
  /// In en, this message translates to:
  /// **'Conversation removed'**
  String get chatListRemoved;

  /// No description provided for @chatListUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get chatListUndo;

  /// 27 Chat List: cancels the delete dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatListCancel;

  /// 27 Chat List: toast when mute, delete, accept or decline failed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Try again.'**
  String get chatListActionFailed;

  /// 27 Loading: screen-reader label of the skeleton rows.
  ///
  /// In en, this message translates to:
  /// **'Loading conversations'**
  String get chatListLoading;

  /// 27 Chat List: screen-reader label of the paging spinner.
  ///
  /// In en, this message translates to:
  /// **'Loading more'**
  String get chatListLoadingMore;

  /// 27 Chats-Empty: title.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet.'**
  String get chatListEmptyTitle;

  /// 27 Chats-Empty (user): body.
  ///
  /// In en, this message translates to:
  /// **'Find someone to talk to.'**
  String get chatListEmptyBody;

  /// 27 Chats-Empty (host): body.
  ///
  /// In en, this message translates to:
  /// **'Messages from people you talk to show up here.'**
  String get chatListHostEmptyBody;

  /// 27 Chats-Empty: button to 13 Home.
  ///
  /// In en, this message translates to:
  /// **'Explore hosts'**
  String get chatListExplore;

  /// 27 Search-No-Results: title.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get chatListNoResultsTitle;

  /// 27 Search-No-Results: body.
  ///
  /// In en, this message translates to:
  /// **'Try a different name or word.'**
  String get chatListNoResultsBody;

  /// 27 Notices-Empty: title.
  ///
  /// In en, this message translates to:
  /// **'Nothing new.'**
  String get chatListNoticesEmptyTitle;

  /// 27 Notices-Empty: body.
  ///
  /// In en, this message translates to:
  /// **'Updates about your account and wallet show up here.'**
  String get chatListNoticesEmptyBody;

  /// 27 Requests-Empty: title.
  ///
  /// In en, this message translates to:
  /// **'No new requests.'**
  String get chatListRequestsEmptyTitle;

  /// 27 Requests-Empty: body.
  ///
  /// In en, this message translates to:
  /// **'New messages from people you haven’t talked to show up here.'**
  String get chatListRequestsEmptyBody;

  /// 27 Chat List: error state title.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your messages'**
  String get chatListErrorTitle;

  /// 27 Chat List: error state body.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get chatListErrorBody;

  /// 27 Chat List: error state button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get chatListRetry;

  /// 27 Host-Requests: pill with the sender's recharge tier in diamonds (already formatted).
  ///
  /// In en, this message translates to:
  /// **'Recharged {amount}+'**
  String chatListRecharged(String amount);

  /// 27 Host-Requests: pill of a sender who joined recently.
  ///
  /// In en, this message translates to:
  /// **'New user'**
  String get chatListNewUser;

  /// 27 Host-Requests: accepts a message request.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get chatListAccept;

  /// 27 Host-Requests: declines a message request (the sender is not told).
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get chatListDecline;

  /// 27 Host-Requests: screen-reader label of Accept.
  ///
  /// In en, this message translates to:
  /// **'Accept request from {name}'**
  String chatListAcceptLabel(String name);

  /// 27 Host-Requests: screen-reader label of Decline.
  ///
  /// In en, this message translates to:
  /// **'Decline request from {name}'**
  String chatListDeclineLabel(String name);

  /// 27 Host-Requests: note under the requests.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Requests expire after 1 day} other{Requests expire after {days} days}}'**
  String chatListRequestsExpire(int days);

  /// 39 Report Sheet title with the reported person's name.
  ///
  /// In en, this message translates to:
  /// **'Report {name}'**
  String reportTitle(String name);

  /// 39 screen reader label of the close button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reportClose;

  /// 39 screen reader label while the reported person's name loads.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get reportLoading;

  /// 39 line under the title.
  ///
  /// In en, this message translates to:
  /// **'Your report is private. They won\'t know it was you.'**
  String get reportPrivacy;

  /// 39 report reason.
  ///
  /// In en, this message translates to:
  /// **'Nudity or inappropriate content'**
  String get reportReasonNudity;

  /// 39 report reason.
  ///
  /// In en, this message translates to:
  /// **'Harassment or abuse'**
  String get reportReasonHarassment;

  /// 39 report reason: the person seems to be under 18.
  ///
  /// In en, this message translates to:
  /// **'Underage suspect'**
  String get reportReasonUnderage;

  /// 39 report reason.
  ///
  /// In en, this message translates to:
  /// **'Fraud or scam'**
  String get reportReasonFraud;

  /// 39 report reason: pretending to be someone else.
  ///
  /// In en, this message translates to:
  /// **'Impersonation'**
  String get reportReasonImpersonation;

  /// 39 label above the screenshot tile.
  ///
  /// In en, this message translates to:
  /// **'Screenshot (optional)'**
  String get reportScreenshot;

  /// 39 screen reader label of the empty screenshot tile.
  ///
  /// In en, this message translates to:
  /// **'Add a screenshot'**
  String get reportAddScreenshot;

  /// 39 screen reader label of the remove button on the added screenshot.
  ///
  /// In en, this message translates to:
  /// **'Remove screenshot'**
  String get reportRemoveScreenshot;

  /// 39 screen reader label of the screenshot tile while it uploads.
  ///
  /// In en, this message translates to:
  /// **'Uploading screenshot'**
  String get reportScreenshotUploading;

  /// 39 inline error after a failed screenshot upload.
  ///
  /// In en, this message translates to:
  /// **'The screenshot didn\'t upload. Try again or remove it.'**
  String get reportScreenshotFailed;

  /// 39 inline error when moderation refused the screenshot.
  ///
  /// In en, this message translates to:
  /// **'This picture can\'t be attached. Try another one.'**
  String get reportScreenshotRejected;

  /// 39 placeholder of the comment box.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened (optional)'**
  String get reportCommentHint;

  /// 39 note above the submit button.
  ///
  /// In en, this message translates to:
  /// **'Reporting also blocks this person.'**
  String get reportAlsoBlocks;

  /// 39 submit button.
  ///
  /// In en, this message translates to:
  /// **'Submit Report & Block'**
  String get reportSubmit;

  /// 39 error banner after a failed submit.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send your report. Try again.'**
  String get reportSendFailed;

  /// 39 offline banner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Check your connection and try again.'**
  String get reportOffline;

  /// 39 error banner when the reported person could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this report.'**
  String get reportTargetFailed;

  /// 39 action of the load error banner.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get reportRetry;

  /// 39 success title.
  ///
  /// In en, this message translates to:
  /// **'Thanks for letting us know'**
  String get reportDoneTitle;

  /// 39 success body with the reported person's name.
  ///
  /// In en, this message translates to:
  /// **'{name} has been blocked. Our safety team will review your report.'**
  String reportDoneBody(String name);

  /// 39 success body when the name is unknown.
  ///
  /// In en, this message translates to:
  /// **'This person has been blocked. Our safety team will review your report.'**
  String get reportDoneBodyNoName;

  /// 39 success: the case number of the report.
  ///
  /// In en, this message translates to:
  /// **'Case ID: {id}'**
  String reportCaseId(String id);

  /// 39 success button.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get reportDone;

  /// 39 opened without a person, call or chat (a broken link).
  ///
  /// In en, this message translates to:
  /// **'Nothing to report'**
  String get reportMissingTitle;

  /// 39 body of the broken-link state.
  ///
  /// In en, this message translates to:
  /// **'This link doesn\'t say who to report. Open the report from their profile, the call or the chat.'**
  String get reportMissingBody;

  /// 39 button of the broken-link state.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get reportGoBack;

  /// 39 Block-Dialog (from 16 Block): title
  ///
  /// In en, this message translates to:
  /// **'Block {name}?'**
  String blockConfirmTitle(String name);

  /// 39 Block-Dialog: body. Blocking needs no reason or report.
  ///
  /// In en, this message translates to:
  /// **'They won\'t be able to find, call or message you. You can unblock them later in Blocked users.'**
  String get blockConfirmBody;

  /// 39 Block-Dialog: destructive confirm button
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get blockConfirm;

  /// 39 Block-Dialog: closes without blocking and goes back
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get blockCancel;

  /// 39 Block-Dialog: message when the block failed
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t block {name}. Try again.'**
  String blockFailed(String name);

  /// 39 Block-Dialog: message when the block failed for lack of a connection
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Connect to block {name}.'**
  String blockFailedOffline(String name);

  /// Toast after a block went through
  ///
  /// In en, this message translates to:
  /// **'{name} blocked'**
  String blockDone(String name);

  /// 39: note under the disabled screenshot tile while evidence uploads are not available
  ///
  /// In en, this message translates to:
  /// **'Screenshots can\'t be attached yet. Describe what happened below.'**
  String get reportScreenshotUnavailable;

  /// 28 opened without a thread or a host (a stale or malformed link).
  ///
  /// In en, this message translates to:
  /// **'Chat not available'**
  String get chatConvMissingTitle;

  /// 28 body of the not-available state.
  ///
  /// In en, this message translates to:
  /// **'This link doesn\'t open a chat. Open it from Messages or the person\'s profile.'**
  String get chatConvMissingBody;

  /// 28 button of the not-available state.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get chatConvGoBack;

  /// 27 toast when 18's Message names a person the host has no conversation with.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have a chat with this person yet.'**
  String get chatListNoConversation;

  /// 34 destination of a payout method other than UPI or bank: the type as 32 names it, then the masked account.
  ///
  /// In en, this message translates to:
  /// **'{type} {account}'**
  String withdrawDestOther(String type, String account);

  /// 28 toast after Unmute (the opposite of chatConvMuted).
  ///
  /// In en, this message translates to:
  /// **'Notifications on'**
  String get chatConvUnmuted;

  /// 51: toast when the scan refused the document photo, or had not finished checking it
  ///
  /// In en, this message translates to:
  /// **'That photo didn\'t go through. Retake it in good light, with the whole card in view.'**
  String get kycDocumentRetake;

  /// 20 Voice Call: the caller asks the host to switch the call to video (opens 20.1).
  ///
  /// In en, this message translates to:
  /// **'Request Video'**
  String get videoRequest;

  /// 20: Request Video while it waits after a decline or a timeout (60 s).
  ///
  /// In en, this message translates to:
  /// **'Video in {seconds} s'**
  String videoRequestWait(int seconds);

  /// 20.1: the request waits for the host.
  ///
  /// In en, this message translates to:
  /// **'Asking {name} to switch to video…'**
  String videoAskTitle(String name);

  /// 20.1 and 18.1: the price of video in Diamonds per minute, after a Diamond glyph.
  ///
  /// In en, this message translates to:
  /// **'Video: {rate}/min'**
  String videoRate(int rate);

  /// 20.1: billing stays voice until the host accepts.
  ///
  /// In en, this message translates to:
  /// **'You pay the voice rate until {name} accepts.'**
  String videoAskBilling(String name);

  /// 20.1: withdraws the request.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get videoAskCancel;

  /// 18.1: the caller of the voice call asks the host for video.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to switch to video'**
  String videoOfferTitle(String name);

  /// 18.1: the host's estimated net earnings per minute of video, in Diamonds.
  ///
  /// In en, this message translates to:
  /// **'You earn about {net}/min'**
  String videoOfferEarn(int net);

  /// 18.1: switches the call to video.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get videoOfferAccept;

  /// 18.1: the call stays voice.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get videoOfferDecline;

  /// 18.1: Accept found the camera not allowed.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera in Settings to switch to video.'**
  String get videoOfferCameraBody;

  /// 18.1: opens this app's page in the system settings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get videoOfferOpenSettings;

  /// 20.1 and 18.1: the countdown ring, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s left'**
  String videoSecondsLeft(int seconds);

  /// 20: toast after the host declined the video request.
  ///
  /// In en, this message translates to:
  /// **'Host prefers voice only'**
  String get videoDeclinedToast;

  /// 20: toast after the host's 15 s ran out.
  ///
  /// In en, this message translates to:
  /// **'{name} didn\'t answer. You can ask again in a minute.'**
  String videoTimedOutToast(String name);

  /// 19: toast after the host accepted the video request.
  ///
  /// In en, this message translates to:
  /// **'You\'re on video now'**
  String get videoStartedToast;

  /// 20: toast when Request Video is too soon after a decline.
  ///
  /// In en, this message translates to:
  /// **'Wait a minute before asking again.'**
  String get videoCooldownToast;

  /// 20: toast when all requests of the call are used.
  ///
  /// In en, this message translates to:
  /// **'You can ask for video 3 times per call.'**
  String get videoLimitToast;

  /// 18.1 closes: the caller withdrew the request.
  ///
  /// In en, this message translates to:
  /// **'{name} cancelled the video request'**
  String videoWithdrawnToast(String name);

  /// 20 and 18.1: a video request or answer could not be sent.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send that. Try again.'**
  String get videoFailedToast;

  /// 13: host card screen reader label (no state)
  ///
  /// In en, this message translates to:
  /// **'{name}, {status}, {languages}, rated {rating}'**
  String homeCardSemantics(String name, String status, String languages, String rating);

  /// 13: host card screen reader label; state is the Indian state the host is from
  ///
  /// In en, this message translates to:
  /// **'{name}, {status}, from {state}, {languages}, rated {rating}'**
  String homeCardSemanticsWithState(String name, String status, String state, String languages, String rating);

  /// 13: host card voice call button, opens 17
  ///
  /// In en, this message translates to:
  /// **'Voice call {name}'**
  String homeCardVoiceCall(String name);

  /// 13: host card video call button, opens 17
  ///
  /// In en, this message translates to:
  /// **'Video call {name}'**
  String homeCardVideoCall(String name);

  /// 13: host card message button, opens 28
  ///
  /// In en, this message translates to:
  /// **'Message {name}'**
  String homeCardMessage(String name);

  /// 13: host card call button, the rate in diamonds per minute
  ///
  /// In en, this message translates to:
  /// **'{rate}/min'**
  String homeCardRate(int rate);

  /// 13: host card voice call button when the host has no voice rate
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get homeCardVoice;

  /// 13: host card video call button when the host has no video rate
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get homeCardVideo;

  /// 13 offer popup: first line of the headline, for users with no recharge yet
  ///
  /// In en, this message translates to:
  /// **'First recharge'**
  String get offerEyebrowFirst;

  /// 13 offer popup: headline, first-recharge offer
  ///
  /// In en, this message translates to:
  /// **'Welcome offer'**
  String get offerHeadlineFirst;

  /// 13 offer popup: screen reader name of the popup, first-recharge offer
  ///
  /// In en, this message translates to:
  /// **'First recharge welcome offer'**
  String get offerTitleFirst;

  /// 13 offer popup: first line of the headline, running promotion
  ///
  /// In en, this message translates to:
  /// **'Limited time'**
  String get offerEyebrowPromo;

  /// 13 offer popup: headline, running promotion
  ///
  /// In en, this message translates to:
  /// **'Discount offer'**
  String get offerHeadlinePromo;

  /// 13 offer popup: screen reader name of the popup, running promotion
  ///
  /// In en, this message translates to:
  /// **'Limited time discount offer'**
  String get offerTitlePromo;

  /// 13 offer popup: label above the countdown
  ///
  /// In en, this message translates to:
  /// **'Expiring in'**
  String get offerExpiresIn;

  /// 13 offer popup: screen reader label of the countdown
  ///
  /// In en, this message translates to:
  /// **'Expiring in {time}'**
  String offerExpiresSemantics(String time);

  /// 13 offer popup: screen reader label of the diamond amount
  ///
  /// In en, this message translates to:
  /// **'{diamonds} diamonds'**
  String offerDiamondsSemantics(String diamonds);

  /// 13 offer popup: bonus line under the amount
  ///
  /// In en, this message translates to:
  /// **'+{diamonds} bonus diamonds'**
  String offerBonus(String diamonds);

  /// 13 offer popup: screen reader label of the price
  ///
  /// In en, this message translates to:
  /// **'Price {price}'**
  String offerPriceSemantics(String price);

  /// 13 offer popup: screen reader label of the discounted price
  ///
  /// In en, this message translates to:
  /// **'Now {price}, was {was}'**
  String offerDiscountSemantics(String price, String was);

  /// 13 offer popup: discount tag on the card corner
  ///
  /// In en, this message translates to:
  /// **'-{percent}%'**
  String offerDiscountTag(int percent);

  /// 13 offer popup: button that buys the offer
  ///
  /// In en, this message translates to:
  /// **'Buy Now'**
  String get offerBuyNow;

  /// 13 offer popup: note under Buy now
  ///
  /// In en, this message translates to:
  /// **'One-time offer. Paid through Google Play or the App Store.'**
  String get offerFootnote;

  /// 13 offer popup: close button
  ///
  /// In en, this message translates to:
  /// **'Close offer'**
  String get offerClose;

  /// 13 offer popup: screen reader label of the balance pill
  ///
  /// In en, this message translates to:
  /// **'Diamond balance {balance}'**
  String offerBalanceSemantics(String balance);

  /// Spin wheel popup: line above the headline
  ///
  /// In en, this message translates to:
  /// **'Spin & win'**
  String get spinEyebrow;

  /// Spin wheel popup: headline and screen reader name
  ///
  /// In en, this message translates to:
  /// **'A discount on recharge'**
  String get spinTitle;

  /// Spin wheel: a segment label and the prize won
  ///
  /// In en, this message translates to:
  /// **'{percent}% OFF'**
  String spinSegment(int percent);

  /// Spin wheel: screen reader label of the wheel
  ///
  /// In en, this message translates to:
  /// **'Prize wheel: {prizes}. Spin'**
  String spinWheelSemantics(String prizes);

  /// Spin wheel popup: button that spins
  ///
  /// In en, this message translates to:
  /// **'Spin'**
  String get spinButton;

  /// Spin wheel popup: button while the wheel turns
  ///
  /// In en, this message translates to:
  /// **'Spinning…'**
  String get spinSpinning;

  /// Spin wheel popup: spins left
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spin left today} other{{count} spins left today}}'**
  String spinLeft(int count);

  /// Spin wheel popup: no spins left
  ///
  /// In en, this message translates to:
  /// **'No spins left today. Come back tomorrow.'**
  String get spinNoneLeft;

  /// Spin wheel popup: the spin request failed
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t spin. Check your connection and try again.'**
  String get spinFailed;

  /// Spin wheel popup: the wheel failed to load
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the wheel.'**
  String get spinLoadError;

  /// Spin wheel popup: retry loading
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get spinRetry;

  /// Spin wheel popup: close button
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get spinClose;

  /// Spin result popup: headline
  ///
  /// In en, this message translates to:
  /// **'Congratulations!'**
  String get spinCongratsTitle;

  /// Spin result popup: line under the headline
  ///
  /// In en, this message translates to:
  /// **'You won a discount on your next recharge'**
  String get spinCongratsBody;

  /// Spin result popup: when the discount ends
  ///
  /// In en, this message translates to:
  /// **'Use it by {date}'**
  String spinCongratsUntil(String date);

  /// Spin result popup: the discount has no end date
  ///
  /// In en, this message translates to:
  /// **'Applied to your next recharge'**
  String get spinCongratsNext;

  /// Spin result popup: opens 30
  ///
  /// In en, this message translates to:
  /// **'Recharge now'**
  String get spinCongratsRecharge;

  /// Spin result popup: closes it
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get spinCongratsLater;

  /// 69 Host Leaderboard: tab root title.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboardTitle;

  /// 69 Host Leaderboard: line under the title.
  ///
  /// In en, this message translates to:
  /// **'Ranked by settled service earnings.'**
  String get leaderboardSubtitle;

  /// 69 Host Leaderboard: the first place of the podium, in the screen reader label.
  ///
  /// In en, this message translates to:
  /// **'1st place'**
  String get leaderboardPlace1;

  /// 69 Host Leaderboard: the second place of the podium, in the screen reader label.
  ///
  /// In en, this message translates to:
  /// **'2nd place'**
  String get leaderboardPlace2;

  /// 69 Host Leaderboard: the third place of the podium, in the screen reader label.
  ///
  /// In en, this message translates to:
  /// **'3rd place'**
  String get leaderboardPlace3;

  /// 69 Host Leaderboard: screen reader label of a podium place.
  ///
  /// In en, this message translates to:
  /// **'{place}, {name}, {diamonds} diamonds'**
  String leaderboardPodiumSemantics(String place, String name, String diamonds);

  /// 69 Host Leaderboard: screen reader label of a row for ranks 4 to 10.
  ///
  /// In en, this message translates to:
  /// **'Rank {rank}, {name}, {diamonds} diamonds'**
  String leaderboardRowSemantics(int rank, String name, String diamonds);

  /// 69 Host Leaderboard: the host's own rank in the You row.
  ///
  /// In en, this message translates to:
  /// **'#{rank}'**
  String leaderboardRank(int rank);

  /// 69 Host Leaderboard: name of the pinned row of the signed-in host.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get leaderboardYou;

  /// 69 Host Leaderboard: You row, when the host is outside the top 10.
  ///
  /// In en, this message translates to:
  /// **'Earn {diamonds} more to reach #{rank}'**
  String leaderboardNudge(String diamonds, int rank);

  /// 69 Host Leaderboard: You row, before the host earns anything today.
  ///
  /// In en, this message translates to:
  /// **'Earn diamonds today to join the board.'**
  String get leaderboardUnranked;

  /// 69 Host Leaderboard: screen reader label of the You row.
  ///
  /// In en, this message translates to:
  /// **'You, rank {rank}, {diamonds} diamonds today'**
  String leaderboardYouSemantics(int rank, String diamonds);

  /// 69 Host Leaderboard: screen reader label of the You row without a rank.
  ///
  /// In en, this message translates to:
  /// **'You, not ranked yet, {diamonds} diamonds today'**
  String leaderboardYouUnrankedSemantics(String diamonds);

  /// 69 Host Leaderboard: screen reader label of the skeleton.
  ///
  /// In en, this message translates to:
  /// **'Loading the leaderboard'**
  String get leaderboardLoading;

  /// 69 Host Leaderboard: empty state title (nobody has earned today).
  ///
  /// In en, this message translates to:
  /// **'No settled earnings yet'**
  String get leaderboardEmptyTitle;

  /// 69 Host Leaderboard: empty state body.
  ///
  /// In en, this message translates to:
  /// **'Settled service earnings will appear here.'**
  String get leaderboardEmptyBody;

  /// 69 Host Leaderboard: load error title.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the leaderboard'**
  String get leaderboardErrorTitle;

  /// 69 Host Leaderboard: load error body.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get leaderboardErrorBody;

  /// 69 Host Leaderboard: load error button.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get leaderboardRetry;

  /// No description provided for @verifyPositionCorrect.
  ///
  /// In en, this message translates to:
  /// **'Example: Correct position'**
  String get verifyPositionCorrect;

  /// No description provided for @verifyPositionIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Example: Keep your face inside the guide'**
  String get verifyPositionIncorrect;

  /// No description provided for @verifyPositionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get verifyPositionSkip;

  /// No description provided for @verifyPositionReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay guide'**
  String get verifyPositionReplay;

  /// No description provided for @verifyScriptPending.
  ///
  /// In en, this message translates to:
  /// **'Your script will appear here once setup is complete.'**
  String get verifyScriptPending;

  /// No description provided for @verifyVideoReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your\nverification video'**
  String get verifyVideoReviewTitle;

  /// No description provided for @verifyVideoSendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Submitting your\nverification video'**
  String get verifyVideoSendingTitle;

  /// No description provided for @verifyVideoReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Check your video before submitting.'**
  String get verifyVideoReviewHint;

  /// No description provided for @verifyVideoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause video'**
  String get verifyVideoPause;

  /// No description provided for @verifyVideoPlaybackError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play this video.'**
  String get verifyVideoPlaybackError;

  /// No description provided for @verifyVideoPreparingPlayback.
  ///
  /// In en, this message translates to:
  /// **'Preparing playback…'**
  String get verifyVideoPreparingPlayback;

  /// No description provided for @verifyCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your camera couldn\'t start. Check that it is available, then try again.'**
  String get verifyCameraUnavailable;

  /// No description provided for @verifyCameraRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry camera'**
  String get verifyCameraRetry;

  /// No description provided for @verifyVideoPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing video…'**
  String get verifyVideoPreparing;

  /// Video bytes uploaded; waiting for server validation and submission to finish.
  ///
  /// In en, this message translates to:
  /// **'Finishing… 100%'**
  String get verifyVideoFinalizing;

  /// No description provided for @verifyVideoPreparationFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t prepare this video. Please record it again.'**
  String get verifyVideoPreparationFailed;

  /// No description provided for @verifyVideoSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t submit your video. Try again.'**
  String get verifyVideoSubmitFailed;

  /// 11 Verification rejection: resultPermanentTitle
  ///
  /// In en, this message translates to:
  /// **'This application wasn’t approved'**
  String get resultPermanentTitle;

  /// 11 Verification rejection: resultReasonLabel
  ///
  /// In en, this message translates to:
  /// **'Reason for rejection'**
  String get resultReasonLabel;

  /// 11 Verification rejection: resultReasonPoorLightingTitle
  ///
  /// In en, this message translates to:
  /// **'Poor lighting'**
  String get resultReasonPoorLightingTitle;

  /// 11 Verification rejection: resultReasonScriptMismatchTitle
  ///
  /// In en, this message translates to:
  /// **'Script does not match'**
  String get resultReasonScriptMismatchTitle;

  /// 11 Verification rejection: resultReasonLivenessFailedTitle
  ///
  /// In en, this message translates to:
  /// **'Liveness check failed'**
  String get resultReasonLivenessFailedTitle;

  /// 11 Verification rejection: resultReasonFaceNotVisibleTitle
  ///
  /// In en, this message translates to:
  /// **'Face is not clearly visible'**
  String get resultReasonFaceNotVisibleTitle;

  /// 11 Verification rejection: resultReasonSuspectedMinorTitle
  ///
  /// In en, this message translates to:
  /// **'Applicant may be under 18'**
  String get resultReasonSuspectedMinorTitle;

  /// 11 Verification rejection: resultReasonDuplicateAccountTitle
  ///
  /// In en, this message translates to:
  /// **'Duplicate account'**
  String get resultReasonDuplicateAccountTitle;

  /// 11 Verification rejection: resultRetryUnavailable
  ///
  /// In en, this message translates to:
  /// **'Recording is unavailable right now. Please check again later.'**
  String get resultRetryUnavailable;

  /// 11 Verification rejection: resultRetryAfter
  ///
  /// In en, this message translates to:
  /// **'You can record again after {time}.'**
  String resultRetryAfter(String time);

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Going online…'**
  String get dashConnectingTitle;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Going offline…'**
  String get dashDisconnectingTitle;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Online elsewhere'**
  String get dashElsewhereTitle;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'You’re online on another device. Go offline there or wait for its connection to expire.'**
  String get dashElsewhereBody;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Checking connection'**
  String get dashReconnectingTitle;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Availability cannot be confirmed. Reconnecting…'**
  String get dashReconnectingBody;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Activity will appear here when calling is available.'**
  String get dashActivityUnavailable;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Earnings are not available yet. No earnings balance has been calculated.'**
  String get dashEarningsUnavailable;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Activity could not be loaded. Try again.'**
  String get dashStatsError;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'No activity yet.'**
  String get dashNoActivity;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get dashProfilePreview;

  /// Host dashboard availability, preview, or unavailable activity state.
  ///
  /// In en, this message translates to:
  /// **'Your channel preferences are saved. Calls and chat are not available yet.'**
  String get dashChannelsPreviewHint;

  /// Opens the dashboard readiness checklist.
  ///
  /// In en, this message translates to:
  /// **'Review requirements'**
  String get dashReviewRequirements;

  /// No description provided for @dashWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back 👋'**
  String get dashWelcomeBack;

  /// No description provided for @dashHostAvailability.
  ///
  /// In en, this message translates to:
  /// **'HOST AVAILABILITY'**
  String get dashHostAvailability;

  /// No description provided for @dashGoOnline.
  ///
  /// In en, this message translates to:
  /// **'Go Online'**
  String get dashGoOnline;

  /// No description provided for @dashGoOffline.
  ///
  /// In en, this message translates to:
  /// **'Go Offline'**
  String get dashGoOffline;

  /// No description provided for @dashCallPreferences.
  ///
  /// In en, this message translates to:
  /// **'Call Preferences'**
  String get dashCallPreferences;

  /// No description provided for @dashCallPreferencesBody.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to take calls.'**
  String get dashCallPreferencesBody;

  /// No description provided for @dashVoiceCalls.
  ///
  /// In en, this message translates to:
  /// **'Voice Calls'**
  String get dashVoiceCalls;

  /// No description provided for @dashVoiceCallsBody.
  ///
  /// In en, this message translates to:
  /// **'Receive voice calls from users'**
  String get dashVoiceCallsBody;

  /// No description provided for @dashVideoCalls.
  ///
  /// In en, this message translates to:
  /// **'Video Calls'**
  String get dashVideoCalls;

  /// No description provided for @dashVideoCallsBody.
  ///
  /// In en, this message translates to:
  /// **'Receive video calls from users'**
  String get dashVideoCallsBody;

  /// No description provided for @dashMetricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get dashMetricUnavailable;

  /// No description provided for @dashMetricsUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Activity and earnings aren’t available yet.'**
  String get dashMetricsUnavailableBody;

  /// Complete user and host Profile tabs: profilePersonalDetails
  ///
  /// In en, this message translates to:
  /// **'Personal details'**
  String get profilePersonalDetails;

  /// Complete user and host Profile tabs: profilePhoneLabel
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get profilePhoneLabel;

  /// Complete user and host Profile tabs: profileWalletTitle
  ///
  /// In en, this message translates to:
  /// **'Your wallet'**
  String get profileWalletTitle;

  /// Complete user and host Profile tabs: profileDiamondBalance
  ///
  /// In en, this message translates to:
  /// **'Diamond balance'**
  String get profileDiamondBalance;

  /// Complete user and host Profile tabs: profileUserAccount
  ///
  /// In en, this message translates to:
  /// **'PERSONAL PROFILE'**
  String get profileUserAccount;

  /// Complete user and host Profile tabs: profileHostAccount
  ///
  /// In en, this message translates to:
  /// **'HOST PROFILE'**
  String get profileHostAccount;

  /// Complete user and host Profile tabs: profileId
  ///
  /// In en, this message translates to:
  /// **'ID: {id}'**
  String profileId(String id);

  /// Complete user and host Profile tabs: profileValueUnavailable
  ///
  /// In en, this message translates to:
  /// **'Not available yet'**
  String get profileValueUnavailable;

  /// Complete user and host Profile tabs: profileCoverTitle
  ///
  /// In en, this message translates to:
  /// **'Cover photo'**
  String get profileCoverTitle;

  /// Complete user and host Profile tabs: profileIntroAudioTitle
  ///
  /// In en, this message translates to:
  /// **'Intro audio'**
  String get profileIntroAudioTitle;

  /// Complete user and host Profile tabs: profileIntroRecord
  ///
  /// In en, this message translates to:
  /// **'Record introduction'**
  String get profileIntroRecord;

  /// Complete user and host Profile tabs: profileDuration
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get profileDuration;

  /// Complete user and host Profile tabs: profileCallRatesTitle
  ///
  /// In en, this message translates to:
  /// **'Call rates'**
  String get profileCallRatesTitle;

  /// Complete user and host Profile tabs: profileRateUnit
  ///
  /// In en, this message translates to:
  /// **'diamonds / min'**
  String get profileRateUnit;

  /// Complete user and host Profile tabs: profileRateLimits
  ///
  /// In en, this message translates to:
  /// **'Allowed range'**
  String get profileRateLimits;

  /// Complete user and host Profile tabs: profileEditingUnavailable
  ///
  /// In en, this message translates to:
  /// **'Profile editing is not available yet.'**
  String get profileEditingUnavailable;

  /// Complete user and host Profile tabs: profileAudioLimit
  ///
  /// In en, this message translates to:
  /// **'Maximum length'**
  String get profileAudioLimit;

  /// Complete host profile: profileMediaReview
  ///
  /// In en, this message translates to:
  /// **'Review status'**
  String get profileMediaReview;

  /// Complete host profile: profileAudioUpload
  ///
  /// In en, this message translates to:
  /// **'Upload audio'**
  String get profileAudioUpload;

  /// Foreground local voice call: callNonBillable
  ///
  /// In en, this message translates to:
  /// **'Test call · no charge'**
  String get callNonBillable;

  /// Foreground local voice call: callConnectingAudio
  ///
  /// In en, this message translates to:
  /// **'Connecting audio…'**
  String get callConnectingAudio;

  /// Foreground local voice call: callAudioResult
  ///
  /// In en, this message translates to:
  /// **'Audio call'**
  String get callAudioResult;

  /// Foreground local voice call: callEndReasonTitle
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get callEndReasonTitle;

  /// Foreground local voice call: callEndHungUp
  ///
  /// In en, this message translates to:
  /// **'Call completed'**
  String get callEndHungUp;

  /// Foreground local voice call: callEndCancelled
  ///
  /// In en, this message translates to:
  /// **'Caller cancelled'**
  String get callEndCancelled;

  /// Foreground local voice call: callEndDeclined
  ///
  /// In en, this message translates to:
  /// **'Host declined'**
  String get callEndDeclined;

  /// Foreground local voice call: callEndNoAnswer
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get callEndNoAnswer;

  /// Foreground local voice call: callEndUnavailable
  ///
  /// In en, this message translates to:
  /// **'Host unavailable'**
  String get callEndUnavailable;

  /// Foreground local voice call: callEndDropped
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get callEndDropped;

  /// Foreground local voice call: callEndOther
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEndOther;

  /// Calling screen: callControlAudio
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get callControlAudio;

  /// Calling screen: callControlEnd
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get callControlEnd;

  /// Calling screen: callControlAnswer
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get callControlAnswer;

  /// Calling screen: callAgain
  ///
  /// In en, this message translates to:
  /// **'Call again'**
  String get callAgain;

  /// Calling screen: callKeepVoice
  ///
  /// In en, this message translates to:
  /// **'Keep voice'**
  String get callKeepVoice;

  /// Calling screen: callAcceptVideo
  ///
  /// In en, this message translates to:
  /// **'Accept video'**
  String get callAcceptVideo;

  /// Calling screen: callVoiceContinues
  ///
  /// In en, this message translates to:
  /// **'Voice stays connected'**
  String get callVoiceContinues;

  /// Calling screen: callVideoUnavailableTitle
  ///
  /// In en, this message translates to:
  /// **'Video calling is coming soon'**
  String get callVideoUnavailableTitle;

  /// Calling screen: callVideoUnavailableBody
  ///
  /// In en, this message translates to:
  /// **'You can continue this voice call.'**
  String get callVideoUnavailableBody;

  /// Calling UI: callControlEmojis
  ///
  /// In en, this message translates to:
  /// **'Emojis'**
  String get callControlEmojis;

  /// Calling UI: callMinimize
  ///
  /// In en, this message translates to:
  /// **'Minimize call'**
  String get callMinimize;

  /// Calling UI: callFloatingSoon
  ///
  /// In en, this message translates to:
  /// **'Floating calls are coming soon. Keep Dilki open to continue this call.'**
  String get callFloatingSoon;

  /// Calling UI: callChatSoon
  ///
  /// In en, this message translates to:
  /// **'Chat is coming soon. Your call stays connected.'**
  String get callChatSoon;

  /// Calling UI: callReactionsSoon
  ///
  /// In en, this message translates to:
  /// **'Reactions are coming soon. Your call stays connected.'**
  String get callReactionsSoon;

  /// Calling UI: callPreviewOnly
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get callPreviewOnly;

  /// Calling UI: callShowControls
  ///
  /// In en, this message translates to:
  /// **'Show call controls'**
  String get callShowControls;

  /// Calling UI: callHideControls
  ///
  /// In en, this message translates to:
  /// **'Hide call controls'**
  String get callHideControls;

  /// Calling UI: callSwapVideo
  ///
  /// In en, this message translates to:
  /// **'Swap video previews'**
  String get callSwapVideo;

  /// Reaction symbol; preserve the same emoji in all languages.
  ///
  /// In en, this message translates to:
  /// **'❤️'**
  String get callReactionLove;

  /// Accessible name of this reaction.
  ///
  /// In en, this message translates to:
  /// **'Love'**
  String get callReactionLoveLabel;

  /// Reaction symbol; preserve the same emoji in all languages.
  ///
  /// In en, this message translates to:
  /// **'😊'**
  String get callReactionSmile;

  /// Accessible name of this reaction.
  ///
  /// In en, this message translates to:
  /// **'Smile'**
  String get callReactionSmileLabel;

  /// Reaction symbol; preserve the same emoji in all languages.
  ///
  /// In en, this message translates to:
  /// **'😂'**
  String get callReactionLaugh;

  /// Accessible name of this reaction.
  ///
  /// In en, this message translates to:
  /// **'Laugh'**
  String get callReactionLaughLabel;

  /// Reaction symbol; preserve the same emoji in all languages.
  ///
  /// In en, this message translates to:
  /// **'👏'**
  String get callReactionClap;

  /// Accessible name of this reaction.
  ///
  /// In en, this message translates to:
  /// **'Clap'**
  String get callReactionClapLabel;

  /// Reaction symbol; preserve the same emoji in all languages.
  ///
  /// In en, this message translates to:
  /// **'👋'**
  String get callReactionWave;

  /// Accessible name of this reaction.
  ///
  /// In en, this message translates to:
  /// **'Wave'**
  String get callReactionWaveLabel;

  /// Reaction symbol; preserve the same emoji in all languages.
  ///
  /// In en, this message translates to:
  /// **'🎉'**
  String get callReactionCelebrate;

  /// Accessible name of this reaction.
  ///
  /// In en, this message translates to:
  /// **'Celebrate'**
  String get callReactionCelebrateLabel;

  /// Server-owned availability deadline in India time.
  ///
  /// In en, this message translates to:
  /// **'Available until {time} (IST).'**
  String dashAvailableUntil(String time);

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Background calls need notifications and a registered device. Keep Dilki open until registration succeeds.'**
  String get dashBackgroundUnavailable;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Your availability expired. Tap Go Online to start another 30-minute session.'**
  String get dashAvailabilityExpired;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get callHistoryCompleted;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Unanswered'**
  String get callHistoryUnanswered;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get callHistoryDeclined;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get callHistoryCancelled;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get callHistoryFailed;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Interrupted'**
  String get callHistoryInterrupted;

  /// Host availability or persisted call outcome.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get callHistoryUnavailable;

  /// No description provided for @callEndBlocked.
  ///
  /// In en, this message translates to:
  /// **'This call ended because one of you blocked the other.'**
  String get callEndBlocked;

  /// No description provided for @callInteractionBlocked.
  ///
  /// In en, this message translates to:
  /// **'You cannot contact this account.'**
  String get callInteractionBlocked;

  /// 16: server rate-limit cooldown before another profile request. time is a localized minutes:seconds countdown.
  ///
  /// In en, this message translates to:
  /// **'Please wait {time}, then try loading this profile again.'**
  String hostsProfileRetryAfter(String time);

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet, then try again.'**
  String get failureOfflineBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t reach Dilki. Please try again.'**
  String get failureConnectionBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'The request took too long. Please try again.'**
  String get failureTimeoutBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Dilki couldn’t complete this request. Please try again shortly.'**
  String get failureServerBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'This content is no longer available. You can go back and choose something else.'**
  String get failureUnavailableBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Your account doesn’t have access to this content or action.'**
  String get failureForbiddenBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please sign in again.'**
  String get failureSessionBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Please wait {time}, then try again.'**
  String failureRateLimitBody(String time);

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Please wait a moment before trying again.'**
  String get failureRateLimitUnknownBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load this correctly. Please try again.'**
  String get failureUnexpectedBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t establish a secure connection. Please try again later.'**
  String get failureSecureBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Some details couldn’t be accepted. Review them before trying again.'**
  String get failureValidationBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Try again in {time}'**
  String failureRetryIn(String time);

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Hosts couldn’t load'**
  String get homeLoadFailedTitle;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Hosts couldn’t refresh'**
  String get homeRefreshFailedTitle;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Profile couldn’t load'**
  String get hostsProfileLoadFailedTitle;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Profile couldn’t refresh'**
  String get hostsProfileRefreshFailedTitle;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Filters couldn’t load'**
  String get hostsFiltersLoadFailedTitle;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Verification status unavailable'**
  String get verificationStatusUnavailableTitle;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'This photo couldn’t be accepted. Choose a different photo.'**
  String get editProfilePhotoRejected;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'This photo is too large. Choose a smaller photo.'**
  String get editProfilePhotoTooLarge;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Photo access is off. Allow access in Settings, then try again.'**
  String get editProfilePhotoPermission;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t open this photo. Choose another photo or take a new one.'**
  String get editProfilePhotoReadFailed;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Video not submitted'**
  String get verificationUploadFailedTitle;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'This photo is still being checked. Try again shortly.'**
  String get editProfilePhotoProcessing;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t access saved app data. Please try again.'**
  String get failureStorageBody;

  /// User-facing error recovery message.
  ///
  /// In en, this message translates to:
  /// **'Dilki can’t connect with its current settings. Please contact support.'**
  String get failureConfigurationBody;

  /// Task-specific heading for recoverable profile errors.
  ///
  /// In en, this message translates to:
  /// **'Changes not saved'**
  String get editProfileSaveFailedTitle;

  /// Task-specific heading for recoverable profile errors.
  ///
  /// In en, this message translates to:
  /// **'Photo not updated'**
  String get editProfilePhotoFailedTitle;

  /// Task-specific heading for a failed request.
  ///
  /// In en, this message translates to:
  /// **'Account details couldn’t load'**
  String get restoreLoadFailedTitle;

  /// Task-specific heading for a failed request.
  ///
  /// In en, this message translates to:
  /// **'Account not restored'**
  String get restoreActionFailedTitle;

  /// Task-specific heading for a failed request.
  ///
  /// In en, this message translates to:
  /// **'Notices couldn’t load'**
  String get chatNoticesLoadFailedTitle;

  /// Task-specific heading for a failed request.
  ///
  /// In en, this message translates to:
  /// **'Message requests couldn’t load'**
  String get chatRequestsLoadFailedTitle;

  /// No description provided for @qmSetupFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Match couldn’t load'**
  String get qmSetupFailedTitle;

  /// No description provided for @qmLanguagePreferenceBody.
  ///
  /// In en, this message translates to:
  /// **'Try my selected languages first. If nobody is available, find another available host.'**
  String get qmLanguagePreferenceBody;

  /// No description provided for @qmAlreadyInCall.
  ///
  /// In en, this message translates to:
  /// **'You already have a call in progress.'**
  String get qmAlreadyInCall;

  /// No description provided for @qmUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Quick Match isn’t available for this account yet.'**
  String get qmUnavailable;

  /// No description provided for @qmMicrophoneRequired.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to start a call.'**
  String get qmMicrophoneRequired;

  /// No description provided for @qmCameraRequired.
  ///
  /// In en, this message translates to:
  /// **'Allow camera and microphone access to start a video call.'**
  String get qmCameraRequired;

  /// No description provided for @qmLanguageFallback.
  ///
  /// In en, this message translates to:
  /// **'Connecting with another available host'**
  String get qmLanguageFallback;

  /// No description provided for @qmAnyLanguageBody.
  ///
  /// In en, this message translates to:
  /// **'Find any available host, regardless of language.'**
  String get qmAnyLanguageBody;

  /// No description provided for @chatFreeTest.
  ///
  /// In en, this message translates to:
  /// **'Free test chat. No diamonds are charged.'**
  String get chatFreeTest;

  /// No description provided for @chatAcceptRequests.
  ///
  /// In en, this message translates to:
  /// **'Accept new message requests'**
  String get chatAcceptRequests;

  /// No description provided for @chatAcceptRequestsBody.
  ///
  /// In en, this message translates to:
  /// **'Existing conversations stay open when requests are off.'**
  String get chatAcceptRequestsBody;

  /// No description provided for @chatOfflineDelivery.
  ///
  /// In en, this message translates to:
  /// **'Messages are saved. This host can read them when they return.'**
  String get chatOfflineDelivery;

  /// No description provided for @chatPushMessage.
  ///
  /// In en, this message translates to:
  /// **'You have a new message'**
  String get chatPushMessage;

  /// No description provided for @chatPushRequest.
  ///
  /// In en, this message translates to:
  /// **'You have a new message request'**
  String get chatPushRequest;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Congratulations!'**
  String get paymentCongratulations;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Your diamonds are ready to use.'**
  String get paymentCelebrationBody;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Let’s go'**
  String get paymentCelebrationAction;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Payment initiated'**
  String get paymentInitiatedTitle;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Your payment request was received.'**
  String get paymentInitiatedBody;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Bank confirmation'**
  String get paymentBankTitle;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Waiting for bank confirmation.'**
  String get paymentBankBody;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Diamonds credited'**
  String get paymentCreditTitle;

  /// Wallet payment confirmation and verified-credit celebration.
  ///
  /// In en, this message translates to:
  /// **'Your diamonds will appear in your wallet.'**
  String get paymentCreditBody;

  /// Recharge wallet presentation label
  ///
  /// In en, this message translates to:
  /// **'Add Diamonds'**
  String get storeAddDiamonds;

  /// Recharge wallet presentation label
  ///
  /// In en, this message translates to:
  /// **'Diamonds'**
  String get storeDiamonds;

  /// Recharge wallet presentation label
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get storeRecommended;

  /// Exchange value derived from consistent catalog packages; hidden when package rates differ
  ///
  /// In en, this message translates to:
  /// **'1 Diamond = {price}'**
  String storeDiamondValue(String price);

  /// Curated highlighted wallet bundle badge from the approved design
  ///
  /// In en, this message translates to:
  /// **'Popular'**
  String get storePopular;

  /// Additional active packages below the reference nine-card wallet section
  ///
  /// In en, this message translates to:
  /// **'More bundles'**
  String get storeMoreBundles;

  /// No description provided for @storeLearnMoreDiamonds.
  ///
  /// In en, this message translates to:
  /// **'Learn more about Diamonds'**
  String get storeLearnMoreDiamonds;

  /// No description provided for @storeDiamondInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'About Diamonds'**
  String get storeDiamondInfoTitle;

  /// No description provided for @storeDiamondInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Use diamonds for voice calls, video calls and paid messages. Your wallet balance updates after a successful payment.'**
  String get storeDiamondInfoBody;

  /// No description provided for @storeInfoClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get storeInfoClose;

  /// Display-only rounding disclosure shared by the diamond guide and development Terms publication
  ///
  /// In en, this message translates to:
  /// **'Wallet balances and bundle totals are rounded to the nearest whole diamond for display. Fractions of 0.5 or more round up; for example, 20.67 diamonds appear as 21. Your exact fractional balance is retained and used for credits and usage charges. Display rounding does not add or remove diamonds.'**
  String get storeDiamondRounding;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get hostEarningsLast7;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get hostEarningsLast30;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Last 90 days'**
  String get hostEarningsLast90;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Last year'**
  String get hostEarningsLastYear;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Filter earnings'**
  String get hostEarningsFilterTitle;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Credited in this period'**
  String get hostEarningsPeriodTotal;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Voice calls'**
  String get hostEarningsVoice;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Video calls'**
  String get hostEarningsVideo;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get hostEarningsMessages;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 paid message} other{{count} paid messages}}'**
  String hostEarningsMessageCount(int count);

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Earning activity'**
  String get hostEarningsActivity;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Dates use India time. Call durations cover paid time credited in this period.'**
  String get hostEarningsTimeNote;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'No earnings in this period'**
  String get hostEarningsEmptyTitle;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Your call and message credits will appear here. You can also choose another date range.'**
  String get hostEarningsEmptyBody;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh earnings. Showing the last loaded records.'**
  String get hostEarningsRefreshFailed;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Load more earnings'**
  String get hostEarningsLoadMore;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get hostEarningVoiceCall;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get hostEarningVideoCall;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Voice + video call'**
  String get hostEarningMixedCall;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Paid message'**
  String get hostEarningMessage;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Wallet adjustment'**
  String get hostEarningsAdjustment;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String hostEarningsFrom(String name);

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'a member'**
  String get hostEarningsUnknownMember;

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Credited {date} IST'**
  String hostEarningsCreditedAt(String date);

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Paid call duration: {duration}'**
  String hostEarningsDuration(String duration);

  /// Host earnings statement and date filtering
  ///
  /// In en, this message translates to:
  /// **'Voice {voice} · Video {video}'**
  String hostEarningsModeSplit(String voice, String video);

  /// Label below the duration of a paid host call.
  ///
  /// In en, this message translates to:
  /// **'Paid call duration'**
  String get hostEarningsDurationLabel;

  /// Explains lifetime credits in the host earnings details sheet.
  ///
  /// In en, this message translates to:
  /// **'Total call and message credits earned since you joined, including credits outside the selected period. This is not your available balance.'**
  String get hostEarningsLifetimeInfo;

  /// Wallet checkout error explaining the specific failure and recovery action.
  ///
  /// In en, this message translates to:
  /// **'You already have several payments in progress. Check transaction history before trying again.'**
  String get storeCheckoutBusy;

  /// Wallet checkout error explaining the specific failure and recovery action.
  ///
  /// In en, this message translates to:
  /// **'You’ve reached the recharge limit for now. Try again later.'**
  String get storeRechargeLimit;

  /// Wallet checkout error explaining the specific failure and recovery action.
  ///
  /// In en, this message translates to:
  /// **'This plan changed. We’ve refreshed the prices; please select it again.'**
  String get storePlanChanged;

  /// Wallet checkout error explaining the specific failure and recovery action.
  ///
  /// In en, this message translates to:
  /// **'Payments are temporarily unavailable. Please try again later.'**
  String get storePaymentUnavailable;

  /// Wallet checkout error explaining the specific failure and recovery action.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t connect to payments. Check your connection and try again.'**
  String get storePurchaseOffline;

  /// Failed result for a closed or expired unpaid checkout, preserving possible late confirmation.
  ///
  /// In en, this message translates to:
  /// **'Checkout was closed or expired before payment completed. You can try again. If money was deducted, we’ll check for confirmation and credit your wallet.'**
  String get paymentCheckoutIncompleteBody;

  /// Short failure message after an unpaid checkout closes or expires.
  ///
  /// In en, this message translates to:
  /// **'Payment wasn’t completed. You can try again.'**
  String get paymentCompactCheckoutIncompleteBody;

  /// Payment failure reference layout: paymentNotCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment not\ncompleted'**
  String get paymentNotCompletedTitle;

  /// Payment failure reference layout: paymentRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment recovery'**
  String get paymentRecoveryTitle;

  /// Payment failure reference layout: paymentRecoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Confirmed payments are credited to your wallet automatically.'**
  String get paymentRecoveryBody;

  /// Payment failure reference layout: paymentWalletSafeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your wallet is safe'**
  String get paymentWalletSafeTitle;

  /// Payment failure reference layout: paymentWalletSafeBody.
  ///
  /// In en, this message translates to:
  /// **'Only confirmed payments add diamonds.'**
  String get paymentWalletSafeBody;

  /// Provider Checkout rate limit; one-minute client retry cooldown and existing purchase recovery.
  ///
  /// In en, this message translates to:
  /// **'Checkout is busy. Please wait a minute and try again. If money was deducted, check your purchase history first.'**
  String get storeCheckoutRateLimited;

  /// Wallet promotion: promoReminderEyebrow.
  ///
  /// In en, this message translates to:
  /// **'Your wallet'**
  String get promoReminderEyebrow;

  /// Wallet promotion: promoReminderHeadline.
  ///
  /// In en, this message translates to:
  /// **'Keep the conversation going'**
  String get promoReminderHeadline;

  /// Wallet promotion: promoReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Diamonds'**
  String get promoReminderTitle;

  /// Wallet promotion: promoTerms.
  ///
  /// In en, this message translates to:
  /// **'Up to {maximum} off · Minimum recharge {minimum}'**
  String promoTerms(String maximum, String minimum);

  /// Wallet promotion: promoSpinOdds.
  ///
  /// In en, this message translates to:
  /// **'One free spin daily. Each segment is equally likely.'**
  String get promoSpinOdds;

  /// Wallet promotion: promoQuoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your recharge'**
  String get promoQuoteTitle;

  /// Wallet promotion: promoQuoteSavings.
  ///
  /// In en, this message translates to:
  /// **'You save {amount}'**
  String promoQuoteSavings(String amount);

  /// Wallet promotion: promoPay.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String promoPay(String amount);

  /// Wallet promotion: promoResume.
  ///
  /// In en, this message translates to:
  /// **'Resume discounted recharge'**
  String get promoResume;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Email purchase receipts'**
  String get receiptExportTitle;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get receiptEmailLabel;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get receiptCodeLabel;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get receiptSendCode;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Verify and queue export'**
  String get receiptVerifyAndQueue;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get receiptCheckStatus;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Receipt export queued. Check its status here.'**
  String get receiptQueued;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'The email provider accepted your export. Inbox delivery may take time.'**
  String get receiptAccepted;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Export captured in this local test. No email was sent.'**
  String get receiptCaptured;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'No successful purchases were found in this period.'**
  String get receiptEmpty;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'This export was not sent. Check its status before trying again.'**
  String get receiptFailed;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Delivery could not be confirmed. Contact support before another export.'**
  String get receiptReview;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'A verification code was sent. It expires in 10 minutes.'**
  String get receiptCodeSent;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get receiptRetry;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get receiptClose;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'India'**
  String get safetyIndiaRegion;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Police, fire and medical emergency'**
  String get safetyBundledEmergency;

  /// Receipt export or reviewed offline safety content.
  ///
  /// In en, this message translates to:
  /// **'Reviewed emergency resource for India. Use the dialer to contact emergency services.'**
  String get safetyBundledNote;

  /// Start a separate receipt export after a completed request.
  ///
  /// In en, this message translates to:
  /// **'New export'**
  String get receiptNewExport;

  /// Recover an uncertain export using its original idempotency key.
  ///
  /// In en, this message translates to:
  /// **'The export result is unknown. Retry to recover the same request.'**
  String get receiptRecoverPending;

  /// Test-only host payout status.
  ///
  /// In en, this message translates to:
  /// **'TEST MODE: No real money is paid. Use synthetic identity and bank details only.'**
  String get payoutTestNotice;

  /// Test-only host payout status.
  ///
  /// In en, this message translates to:
  /// **'Minimum ₹100. One withdrawal every 24 hours after acceptance. Verified KYC and OTP required.'**
  String get payoutWithdrawalRule;

  /// No description provided for @payoutNextWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Next withdrawal: {time}'**
  String payoutNextWithdrawal(String time);

  /// Test-only host payout status.
  ///
  /// In en, this message translates to:
  /// **'Funds remain reserved while the provider outcome is checked.'**
  String get payoutFundsHeld;

  /// Test-only host payout status.
  ///
  /// In en, this message translates to:
  /// **'Funds were released or returned to your earnings.'**
  String get payoutFundsReturned;

  /// Test-only host payout status.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get payoutStatusReview;

  /// Test-only host payout status.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get payoutStatusCancelled;

  /// Test-only host payout status.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get payoutStatusReversed;

  /// Indian rupee symbol.
  ///
  /// In en, this message translates to:
  /// **'₹'**
  String get payoutCurrencySymbol;

  /// Manual test-only payout eligibility.
  ///
  /// In en, this message translates to:
  /// **'Maximum {amount} per test withdrawal.'**
  String payoutMaximum(String amount);

  /// Manual test-only payout eligibility.
  ///
  /// In en, this message translates to:
  /// **'Update your details'**
  String get payoutKycRejectedTitle;

  /// Manual test-only payout eligibility.
  ///
  /// In en, this message translates to:
  /// **'Your details need changes. Check and correct your details, then submit again.'**
  String get payoutKycRejectedBody;

  /// Withdrawal confirmation breakdown: income tax deducted at source; zero under the current policy.
  ///
  /// In en, this message translates to:
  /// **'TDS'**
  String get withdrawTds;

  /// Withdrawal confirmation breakdown: GST charged to the host; zero under the current policy. Provider GST is separate.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get withdrawGst;

  /// Withdrawal confirmation: deductions are disabled pending tax review, not legally exempt.
  ///
  /// In en, this message translates to:
  /// **'TDS and GST deductions are disabled while the tax policy is under review.'**
  String get withdrawTaxReviewPending;

  /// Host Earnings dashboard: Available.
  ///
  /// In en, this message translates to:
  /// **'Available to withdraw'**
  String get hostEarningsAvailable;

  /// Host Earnings dashboard: Today.
  ///
  /// In en, this message translates to:
  /// **'Earnings today'**
  String get hostEarningsToday;

  /// Host Earnings dashboard: VerifyToWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity to withdraw'**
  String get hostEarningsVerifyToWithdraw;

  /// Host Earnings dashboard: Identity.
  ///
  /// In en, this message translates to:
  /// **'Identity verification'**
  String get hostEarningsIdentity;

  /// Host Earnings dashboard: Required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get hostEarningsRequired;

  /// Host Earnings dashboard: Account.
  ///
  /// In en, this message translates to:
  /// **'Payout account'**
  String get hostEarningsAccount;

  /// Host Earnings dashboard: AddAccount.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get hostEarningsAddAccount;

  /// Host Earnings dashboard: Withdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get hostEarningsWithdraw;

  /// Host Earnings dashboard: WithdrawalRule.
  ///
  /// In en, this message translates to:
  /// **'Minimum {amount} · Once every 24 hours'**
  String hostEarningsWithdrawalRule(String amount);

  /// Host Earnings dashboard: EmptyToday.
  ///
  /// In en, this message translates to:
  /// **'No earnings today'**
  String get hostEarningsEmptyToday;

  /// Host Earnings dashboard: EmptyShort.
  ///
  /// In en, this message translates to:
  /// **'Your call and message earnings will appear here.'**
  String get hostEarningsEmptyShort;

  /// Host Earnings dashboard: ViewKyc.
  ///
  /// In en, this message translates to:
  /// **'View KYC status'**
  String get hostEarningsViewKyc;

  /// Host Earnings dashboard: WithdrawUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Withdrawals are currently unavailable.'**
  String get hostEarningsWithdrawUnavailable;

  /// Compact paid-message count in the Earnings metric card.
  ///
  /// In en, this message translates to:
  /// **'{count} paid'**
  String hostEarningsPaidCount(int count);

  /// Financial KYC status card and next action.
  ///
  /// In en, this message translates to:
  /// **'Back to earnings'**
  String get kycBackToEarnings;

  /// Financial KYC status card and next action.
  ///
  /// In en, this message translates to:
  /// **'Re-upload document'**
  String get kycReuploadDocument;

  /// Financial KYC status card and next action.
  ///
  /// In en, this message translates to:
  /// **'Action required'**
  String get kycActionRequired;

  /// Financial KYC status card and next action.
  ///
  /// In en, this message translates to:
  /// **'Reviewer’s note'**
  String get kycReviewerNote;

  /// Financial KYC status card and next action.
  ///
  /// In en, this message translates to:
  /// **'Review in progress'**
  String get kycReviewInProgress;

  /// Financial KYC status card and next action.
  ///
  /// In en, this message translates to:
  /// **'Verification complete'**
  String get kycVerificationComplete;

  /// Financial KYC status card and next action.
  ///
  /// In en, this message translates to:
  /// **'Changes requested'**
  String get kycChangesRequested;

  /// Paid call balance reminder shown at five, three and one minute remaining.
  ///
  /// In en, this message translates to:
  /// **'Call time running out'**
  String get callBalanceWarningTitle;

  /// Paid call balance reminder shown at five, three and one minute remaining.
  ///
  /// In en, this message translates to:
  /// **'Your call ends in {minutes} min {seconds} sec. Add diamonds now to keep talking.'**
  String callBalanceWarningMinutes(int minutes, int seconds);

  /// Paid call balance reminder shown at five, three and one minute remaining.
  ///
  /// In en, this message translates to:
  /// **'Your call ends in {seconds} sec. Add diamonds now to keep talking.'**
  String callBalanceWarningSeconds(int seconds);

  /// Paid call balance reminder shown at five, three and one minute remaining.
  ///
  /// In en, this message translates to:
  /// **'Add diamonds now'**
  String get callBalanceAddNow;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'hi', 'kn', 'ta', 'te'].contains(locale.languageCode);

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
    case 'kn':
      return AppLocalizationsKn();
    case 'ta':
      return AppLocalizationsTa();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
