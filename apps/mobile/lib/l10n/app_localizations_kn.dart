// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kannada (`kn`).
class AppLocalizationsKn extends AppLocalizations {
  AppLocalizationsKn([String locale = 'kn']) : super(locale);

  @override
  String get leaderboardHeroTitle => 'ಅಗ್ರ ಆದಾಯ ಗಳಿಸುವವರು';

  @override
  String get leaderboardDaily => 'ದೈನಿಕ';

  @override
  String get leaderboardWeekly => 'ವಾರದ';

  @override
  String get leaderboardMonthly => 'ಮಾಸಿಕ';

  @override
  String get leaderboardVisibility => 'ಲೀಡರ್‌ಬೋರ್ಡ್‌ನಲ್ಲಿ ನನ್ನನ್ನು ತೋರಿಸಿ';

  @override
  String leaderboardUpdated(String time) {
    return 'ನವೀಕರಣ $time IST · ಪ್ರತಿ 5 ನಿಮಿಷಕ್ಕೆ';
  }

  @override
  String get leaderboardActionFailed => 'ನವೀಕರಿಸಲಾಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get leaderboardShowMore => 'ಇನ್ನಷ್ಟು ಹೋಸ್ಟ್‌ಗಳು';

  @override
  String get leaderboardHidden => 'ಲೀಡರ್‌ಬೋರ್ಡ್‌ನಲ್ಲಿ ಮರೆಮಾಡಲಾಗಿದೆ';

  @override
  String leaderboardNext(String amount) {
    return 'ಮುಂದೆ ಹೋಗಲು $amount';
  }

  @override
  String leaderboardPodiumEarnings(String place, String name, String amount) {
    return '$place, $name, ಗಳಿಕೆ $amount';
  }

  @override
  String leaderboardRowEarnings(int rank, String name, String amount) {
    return 'ರ್ಯಾಂಕ್ $rank, $name, ಗಳಿಕೆ $amount';
  }

  @override
  String leaderboardOwnEarnings(int rank, String amount) {
    return 'ನೀವು, ರ್ಯಾಂಕ್ $rank, ಗಳಿಕೆ $amount';
  }

  @override
  String leaderboardOwnUnranked(String amount) {
    return 'ನೀವು, ಇನ್ನೂ ರ್ಯಾಂಕ್ ಇಲ್ಲ, ಗಳಿಕೆ $amount';
  }

  @override
  String get offerPlayfulLineOne => 'ಇನ್ನೂ ಸ್ವಲ್ಪ.';

  @override
  String get offerPlayfulLineTwo => 'ಇನ್ನಷ್ಟು ಮೋಜು.';

  @override
  String get offerPlayfulSubtitle => 'ನಿಮಗಾಗಿ ವಿಶೇಷ ಡೈಮಂಡ್ ಆಫರ್ ಇಲ್ಲಿದೆ!';

  @override
  String get offerPlayfulReminderSubtitle => 'ನಿಮ್ಮ ಮುಂದಿನ ಮಾತುಕತೆ ಇಲ್ಲಿಂದ ಆರಂಭ!';

  @override
  String offerTreasureSavings(String amount, String percent) {
    return '$amount ಉಳಿಸಿ · $percent% ರಿಯಾಯಿತಿ';
  }

  @override
  String get offerTreasureSecure => 'Razorpay ಮೂಲಕ ಸುರಕ್ಷಿತ ಪಾವತಿ';

  @override
  String get offerClaim => 'ಈ ಆಫರ್ ಪಡೆಯಿರಿ';

  @override
  String get offerLimitedRibbon => 'ಸೀಮಿತ ಸಮಯದ ಆಫರ್';

  @override
  String get offerStandardRibbon => 'ಡೈಮಂಡ್ ಆಫರ್';

  @override
  String get offerSpecialRibbon => 'ವಿಶೇಷ\nಆಫರ್';

  @override
  String get offerPackageRibbon => 'ಡೈಮಂಡ್\nಪ್ಯಾಕ್';

  @override
  String offerTopUpTitle(String wallet) {
    return 'ನಿಮ್ಮ $wallet ಟಾಪ್ ಅಪ್ ಮಾಡಿ';
  }

  @override
  String get purchaseBadge => 'ಡೈಮಂಡ್ ಪ್ಯಾಕೇಜ್';

  @override
  String purchaseTitle(String name) {
    return '$name ಪ್ಯಾಕೇಜ್';
  }

  @override
  String get purchaseDefaultTitle => 'ಡೈಮಂಡ್ ಪ್ಯಾಕೇಜ್';

  @override
  String get purchaseSubtitle => 'ಹೆಚ್ಚು ಡೈಮಂಡ್‌ಗಳು, ಹೆಚ್ಚು ಆನಂದ!';

  @override
  String get purchaseOneTime => 'ಒಮ್ಮೆ ಮಾತ್ರ ಖರೀದಿ';

  @override
  String get purchaseBenefitsTitle => 'ನಿಮಗೆ ಏನು ಸಿಗುತ್ತದೆ';

  @override
  String get purchaseBenefitsEquivalentUsage => 'ಸಮಾನ ಬಳಕೆಯ ಆಯ್ಕೆಗಳು';

  @override
  String get purchaseVoice => 'ವಾಯ್ಸ್ ಕರೆಗಳು';

  @override
  String get purchaseVideo => 'ವೀಡಿಯೊ ಕರೆಗಳು';

  @override
  String get purchaseChat => 'ಚಾಟ್ ಸಂದೇಶಗಳು';

  @override
  String purchaseMinutes(int minutes) {
    return '$minutes ನಿಮಿಷ';
  }

  @override
  String purchaseMinutesSeconds(int minutes, int seconds) {
    return '$minutes ನಿಮಿಷ $seconds ಸೆಕೆಂಡ್';
  }

  @override
  String purchaseSeconds(int seconds) {
    return '$seconds ಸೆಕೆಂಡ್';
  }

  @override
  String purchaseMinuteRate(String diamonds) {
    return '$diamonds ಡೈಮಂಡ್/ನಿಮಿಷ';
  }

  @override
  String purchaseChatRate(String diamonds, int messages) {
    return '$diamonds ಡೈಮಂಡ್ / $messages ಸಂದೇಶಗಳು';
  }

  @override
  String get purchaseUsageDisclaimer => 'ತೋರಿಸಿದ ಬಳಕೆ ಅಂದಾಜು ಮಾತ್ರ. ನಿಮ್ಮ ಡೈಮಂಡ್‌ಗಳನ್ನು ಮೂರೂ ಸೇವೆಗಳಲ್ಲಿ ಬಳಸಬಹುದು.';

  @override
  String purchaseContinue(String price) {
    return '$price ಪಾವತಿಸಿ';
  }

  @override
  String get purchaseSecurePrefix => 'ಸುರಕ್ಷಿತ ಪಾವತಿ ಸೇವೆ';

  @override
  String get purchasePaymentBrand => 'Razorpay';

  @override
  String get purchaseUnavailable => 'ಬಳಕೆಯ ಅಂದಾಜುಗಳು ಈಗ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String storeLegacyBalance(String amount) {
    return 'ಹಳೆಯ ಬಾಕಿ: $amount ಡೈಮಂಡ್';
  }

  @override
  String storeNewBalance(String amount) {
    return 'ಹೊಸ ಬಾಕಿ: $amount ಡೈಮಂಡ್';
  }

  @override
  String get storeWholeDiamondPolicy =>
      'ಹೊಸ ಪ್ಯಾಕೇಜುಗಳು ಮತ್ತು ಶುಲ್ಕಗಳು ಪೂರ್ಣ ಡೈಮಂಡ್‌ಗಳನ್ನು ಬಳಸುತ್ತವೆ. ಹಳೆಯ ಬಾಕಿಗೆ ಅದರ ಮೂಲ ಸೇವಾ ದರಗಳು ಮತ್ತು ನಿಖರ ಭಿನ್ನರಾಶಿಗಳು ಉಳಿಯುತ್ತವೆ.';

  @override
  String chatPaidBlockPrice(int diamonds, int messages) {
    return 'ಉಚಿತ ಮಿತಿಯ ನಂತರ: ತಲುಪಿದ ಪ್ರತಿ $messages ಸಂದೇಶಗಳಿಗೆ $diamonds ಡೈಮಂಡ್';
  }

  @override
  String chatPaidBlockProgress(int delivered, int messages) {
    return 'ಈ ಪಾವತಿಸಿದ ಗುಂಪಿನಲ್ಲಿ ತಲುಪಿದವು: $delivered/$messages';
  }

  @override
  String get hostEarningsApproved => 'ಅನುಮೋದಿತ ಗಳಿಕೆ';

  @override
  String get hostEarningsPending => 'ಬಾಕಿ ಇರುವ ಗಳಿಕೆ';

  @override
  String chatPaidMessagePrice(String price) {
    return 'ಉಚಿತ ಮಿತಿಯ ನಂತರ ಪ್ರತಿ ಸಂದೇಶಕ್ಕೆ $price';
  }

  @override
  String get incomingIsCalling => 'ನಿಮಗೆ ಕರೆ ಮಾಡುತ್ತಿದ್ದಾರೆ';

  @override
  String get incomingTapToAnswer => 'ಉತ್ತರಿಸಲು ಟ್ಯಾಪ್ ಮಾಡಿ';

  @override
  String get incomingOneTap => 'ಸಂಪರ್ಕಿಸಲು ಒಂದು ಟ್ಯಾಪ್';

  @override
  String get callFloatingUnavailable =>
      'ತೇಲುವ ನೋಟ ಲಭ್ಯವಿಲ್ಲ. Dilki ತೆರೆದಿಡಿ ಅಥವಾ ಚಾಲ್ತಿಯಲ್ಲಿರುವ ಕರೆಯ ಅಧಿಸೂಚನೆಯಿಂದ ಆಡಿಯೊ ಮುಂದುವರಿಸಿ.';

  @override
  String get inCallBackgroundUnavailable => 'ಈ ಕರೆ ಮುಂದುವರಿಸಲು Dilki ತೆರೆದಿಡಿ. ಹಿನ್ನೆಲೆ ಕರೆ ಸೌಲಭ್ಯ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get languageNativeName => 'ಕನ್ನಡ';

  @override
  String get languageEnglishName => 'Kannada';

  @override
  String get brandName => 'Dilki';

  @override
  String get splashHeadline => 'ನಿಮ್ಮನ್ನು ಅರ್ಥಮಾಡಿಕೊಳ್ಳುವವರ ಜೊತೆ ಮಾತನಾಡಿ.';

  @override
  String get splashDescription => 'ನಿಮಗೆ ಸ್ನೇಹಿತರು ಬೇಕಾದಾಗಲೆಲ್ಲಾ ನಿಜವಾದ ಜನರೊಂದಿಗೆ ನಿಜವಾದ ಮಾತುಕತೆ.';

  @override
  String get getStarted => 'ಪ್ರಾರಂಭಿಸಿ';

  @override
  String get changeLanguage => 'ಭಾಷೆ ಬದಲಿಸಿ';

  @override
  String legalAgreement(String terms, String privacy) {
    return 'ಮುಂದುವರಿಯುವ ಮೂಲಕ, ನೀವು ನಮ್ಮ $terms ಮತ್ತು $privacy ಗೆ ಒಪ್ಪುತ್ತೀರಿ';
  }

  @override
  String get termsLink => 'ನಿಯಮಗಳು';

  @override
  String get privacyLink => 'ಗೌಪ್ಯತಾ ನೀತಿ';

  @override
  String get languageSheetTitle => 'ನಿಮ್ಮ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get back => 'ಹಿಂದೆ';

  @override
  String stepOf(int step, int total) {
    return 'ಹಂತ $step / $total';
  }

  @override
  String get offlineBanner => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get genericError => 'ಈಗ ಸಂಪರ್ಕಿಸಲು ಆಗಲಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get phoneTitle => 'ನಾವು ನಿಮ್ಮನ್ನು ಹೇಗೆ ಸಂಪರ್ಕಿಸಬೇಕು?';

  @override
  String get phoneDescription => 'ಇದು ನೀವೇ ಎಂದು ದೃಢೀಕರಿಸಲು ನಾವು ಒಂದು ಕೋಡ್ ಕಳುಹಿಸುತ್ತೇವೆ.';

  @override
  String get phoneHint => '98765 43210';

  @override
  String get phoneEntryHint => 'ಫೋನ್ ಸಂಖ್ಯೆ ನಮೂದಿಸಿ';

  @override
  String get phoneGetOtp => 'OTP ಪಡೆಯಿರಿ';

  @override
  String phoneCountryCode(String dialCode) {
    return 'ದೇಶದ ಕೋಡ್ $dialCode';
  }

  @override
  String get phoneFieldLabel => 'ಫೋನ್ ಸಂಖ್ಯೆ';

  @override
  String get phonePrivacy => 'ನಿಮ್ಮ ಸಂಖ್ಯೆಯನ್ನು ಸೈನ್ ಇನ್ ಮಾಡಲು ಮಾತ್ರ ಬಳಸುತ್ತೇವೆ.';

  @override
  String get sendCode => 'ಪರಿಶೀಲನಾ ಕೋಡ್ ಕಳುಹಿಸಿ';

  @override
  String get phoneInvalid => 'ಈ ಸಂಖ್ಯೆ ಸರಿಯಾಗಿ ಕಾಣುತ್ತಿಲ್ಲ. ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String phoneRateLimited(String time) {
    return 'ತುಂಬಾ ಪ್ರಯತ್ನಗಳು. $time ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';
  }

  @override
  String get phoneSendFailed => 'ಈಗ ಕೋಡ್ ಕಳುಹಿಸಲು ಆಗಲಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get phoneBlocked => 'ಈ ಸಂಖ್ಯೆಯನ್ನು ಬಳಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ದಯವಿಟ್ಟು ಸಪೋರ್ಟ್ ಅನ್ನು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get otpTitle => 'OTP ನಮೂದಿಸಿ';

  @override
  String otpSentTo(String phone) {
    return 'ಕೋಡ್ ಅನ್ನು $phone ಗೆ ಕಳುಹಿಸಲಾಗಿದೆ';
  }

  @override
  String get changeNumber => 'ಸಂಖ್ಯೆ ಬದಲಿಸಿ';

  @override
  String get otpFieldLabel => 'ಪರಿಶೀಲನಾ ಕೋಡ್';

  @override
  String otpResendIn(String time) {
    return '$time ನಂತರ ಕೋಡ್ ಮರುಕಳುಹಿಸಿ';
  }

  @override
  String get otpResend => 'ಕೋಡ್ ಮರುಕಳುಹಿಸಿ';

  @override
  String get otpResending => 'ಹೊಸ ಕೋಡ್ ಕಳುಹಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get otpCodeSent => 'ಕೋಡ್ ಮತ್ತೆ ಕಳುಹಿಸಲಾಗಿದೆ';

  @override
  String get verify => 'ಪರಿಶೀಲಿಸಿ';

  @override
  String get otpWrong => 'ಈ ಕೋಡ್ ಸರಿಯಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String otpLocked(String time) {
    return 'ತುಂಬಾ ಪ್ರಯತ್ನಗಳು. $time ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';
  }

  @override
  String get otpExpired => 'ಈ ಕೋಡ್‌ನ ಅವಧಿ ಮುಗಿದಿದೆ. ಹೊಸ ಕೋಡ್ ಕೇಳಿ.';

  @override
  String get genderTitle => 'ನಿಮ್ಮ ಲಿಂಗವನ್ನು ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get genderDescription => 'ಇದನ್ನು ನಂತರ ಬದಲಿಸಲು ಆಗುವುದಿಲ್ಲ, ಎಚ್ಚರಿಕೆಯಿಂದ ಆಯ್ಕೆಮಾಡಿ.';

  @override
  String get genderFemale => 'ಮಹಿಳೆ';

  @override
  String get genderFemaleDescription => 'ನಾನು ಮಹಿಳೆ';

  @override
  String get genderMale => 'ಪುರುಷ';

  @override
  String get genderMaleDescription => 'ನಾನು ಪುರುಷ';

  @override
  String get genderPermanence => 'ದೃಢೀಕರಿಸಿದ ನಂತರ ಲಿಂಗವನ್ನು ಬದಲಿಸಲು ಆಗುವುದಿಲ್ಲ. ಎಚ್ಚರಿಕೆಯಿಂದ ಆಯ್ಕೆಮಾಡಿ.';

  @override
  String get genderLocked => 'ನಿಮ್ಮ ಲಿಂಗ ಲಾಕ್ ಆಗಿದೆ.';

  @override
  String get genderContinue => 'ಮುಂದುವರಿಸಿ';

  @override
  String get genderConfirmFemale => 'ಮಹಿಳೆ ಎಂದು ದೃಢೀಕರಿಸುವಿರಾ?';

  @override
  String get genderConfirmMale => 'ಪುರುಷ ಎಂದು ದೃಢೀಕರಿಸುವಿರಾ?';

  @override
  String get genderConfirmBody => 'ಇದು ಶಾಶ್ವತ.';

  @override
  String get genderConfirm => 'ದೃಢೀಕರಿಸಿ';

  @override
  String get genderGoBack => 'ಹಿಂದೆ ಹೋಗಿ';

  @override
  String get roleTitle => 'ನೀವು Dilki ಅನ್ನು ಹೇಗೆ ಬಳಸಲು ಬಯಸುತ್ತೀರಿ?';

  @override
  String get roleDescription => 'ಇದನ್ನು ನಂತರ ಬದಲಿಸಬಹುದು.';

  @override
  String get roleUser => 'ಬಳಕೆದಾರರಾಗಿ ನೋಡಿ';

  @override
  String get roleUserDescription => 'ಹೋಸ್ಟ್‌ಗಳೊಂದಿಗೆ ಮಾತನಾಡಿ ಮತ್ತು ಮಾತುಕತೆಯನ್ನು ಆನಂದಿಸಿ.';

  @override
  String get roleHost => 'ಹೋಸ್ಟ್ ಆಗಿ ಗಳಿಸಿ';

  @override
  String get roleHostDescription => 'ಪರಿಶೀಲನೆ ಪಡೆದು ನಿಮ್ಮ ಮಾತುಕತೆಯಿಂದ ಗಳಿಸಿ.';

  @override
  String get roleContinue => 'ಮುಂದುವರಿಸಿ';

  @override
  String get permissionsTitle => 'ನಿಮ್ಮನ್ನು ಸಿದ್ಧಗೊಳಿಸೋಣ';

  @override
  String get permissionsDescription => 'ಕರೆಗಳು ಮತ್ತು ಅಪ್‌ಡೇಟ್‌ಗಳು ಕೆಲಸ ಮಾಡಲು ನಾವು ಮೂರು ಅನುಮತಿಗಳನ್ನು ಕೇಳುತ್ತೇವೆ.';

  @override
  String get permissionsCamera => 'ಕ್ಯಾಮೆರಾ';

  @override
  String get permissionsCameraDescription => 'ವೀಡಿಯೊ ಕರೆಗಳಲ್ಲಿ ನೀವು ಮತ್ತು ಹೋಸ್ಟ್ ಪರಸ್ಪರ ನೋಡಲು.';

  @override
  String get permissionsMicrophone => 'ಮೈಕ್ರೊಫೋನ್';

  @override
  String get permissionsMicrophoneDescription => 'ವಾಯ್ಸ್ ಮತ್ತು ವೀಡಿಯೊ ಕರೆಗಳಲ್ಲಿ ಮಾತನಾಡಲು.';

  @override
  String get permissionsNotifications => 'ಅಧಿಸೂಚನೆಗಳು';

  @override
  String get permissionsNotificationsDescription => 'ಬರುವ ಕರೆಗಳು ಮತ್ತು ಸಂದೇಶಗಳು ತಪ್ಪಿಹೋಗದಂತೆ.';

  @override
  String get permissionsGrant => 'ಅನುಮತಿ ನೀಡಿ';

  @override
  String get permissionsNotNow => 'ಈಗ ಬೇಡ';

  @override
  String get permissionsCameraOffTitle => 'ಕ್ಯಾಮೆರಾ ಅನುಮತಿ ಆಫ್ ಆಗಿದೆ';

  @override
  String get permissionsCameraOffBody => 'ವೀಡಿಯೊ ಬಳಸಲು ಸೆಟ್ಟಿಂಗ್ಸ್‌ನಲ್ಲಿ ಇದನ್ನು ಆನ್ ಮಾಡಿ.';

  @override
  String get permissionsMicrophoneOffTitle => 'ಮೈಕ್ರೊಫೋನ್ ಅನುಮತಿ ಆಫ್ ಆಗಿದೆ';

  @override
  String get permissionsMicrophoneOffBody => 'ಕರೆಗಳಲ್ಲಿ ಮಾತನಾಡಲು ಸೆಟ್ಟಿಂಗ್ಸ್‌ನಲ್ಲಿ ಇದನ್ನು ಆನ್ ಮಾಡಿ.';

  @override
  String get permissionsNotificationsOffTitle => 'ಅಧಿಸೂಚನೆಗಳು ಆಫ್ ಆಗಿವೆ';

  @override
  String get permissionsNotificationsOffBody => 'ಕರೆಗಳು ತಪ್ಪದಂತೆ ಸೆಟ್ಟಿಂಗ್ಸ್‌ನಲ್ಲಿ ಇವುಗಳನ್ನು ಆನ್ ಮಾಡಿ.';

  @override
  String get permissionsOpenSettings => 'ಸೆಟ್ಟಿಂಗ್ಸ್ ತೆರೆಯಿರಿ';

  @override
  String get restoreTitle => 'ನಿಮ್ಮ ಖಾತೆ ಅಳಿಸುವಿಕೆಗೆ ನಿಗದಿಯಾಗಿದೆ';

  @override
  String restoreDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ದಿನಗಳು ಉಳಿದಿವೆ', one: 'ಕೊನೆಯ ದಿನ');
    return '$_temp0';
  }

  @override
  String restoreDeletionDate(String date) {
    return 'ನಿಮ್ಮ ಖಾತೆಯನ್ನು $date ರಂದು ಶಾಶ್ವತವಾಗಿ ಅಳಿಸಲಾಗುತ್ತದೆ.';
  }

  @override
  String get restoreDiamondBalance => 'ಡೈಮಂಡ್ ಬ್ಯಾಲೆನ್ಸ್';

  @override
  String get restoreHostStatus => 'ಹೋಸ್ಟ್ ಸ್ಥಿತಿ';

  @override
  String get restoreApprovedHost => 'ಅನುಮೋದಿತ ಹೋಸ್ಟ್';

  @override
  String get restoreNotHost => 'ಹೋಸ್ಟ್ ಅಲ್ಲ';

  @override
  String get restorePendingWithdrawals => 'ಬಾಕಿ ಹಿಂಪಡೆಯುವಿಕೆಗಳು';

  @override
  String get restoreNoPendingWithdrawals => 'ಯಾವುದೂ ಇಲ್ಲ';

  @override
  String get restoreWarning =>
      'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಮತ್ತು ಆ್ಯಪ್ ಪ್ರವೇಶವನ್ನು ತೆಗೆದುಹಾಕಲಾಗುತ್ತದೆ. ಹಣಕಾಸು ದಾಖಲೆಗಳು ಮತ್ತು ಬಾಕಿ ಗಳಿಕೆಗಳು ಉಳಿಸಿದ ಖಾತೆ ಉಲ್ಲೇಖಕ್ಕೆ ಸಂಪರ್ಕಗೊಂಡಿರುತ್ತವೆ.';

  @override
  String get restoreButton => 'ನನ್ನ ಖಾತೆಯನ್ನು ಮರುಸ್ಥಾಪಿಸಿ';

  @override
  String get restoreContinueDeletion => 'ಅಳಿಸುವಿಕೆ ಮುಂದುವರಿಸಿ';

  @override
  String get restoreContactSupport => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get restoreAdminOnly => 'ಈ ಅಳಿಸುವಿಕೆಯನ್ನು ನಿರ್ವಾಹಕರು ಮಾತ್ರ ರದ್ದು ಮಾಡಬಹುದು. ಸಹಾಯಕ್ಕಾಗಿ ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get restoreLimitReached => 'ನೀವು ಮರುಸ್ಥಾಪನೆಯ ಮಿತಿ ತಲುಪಿದ್ದೀರಿ. ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get cameraLookTitle => 'ಕ್ಯಾಮೆರಾ ನೋಡಿ';

  @override
  String get cameraFaceCircleBody => 'ನಿಮ್ಮ ಮುಖವನ್ನು ವೃತ್ತದ ಒಳಗೆ ಇಡಿ.';

  @override
  String get cameraShutter => 'ಫೋಟೋ ತೆಗೆಯಿರಿ';

  @override
  String get cameraOffTitle => 'ಕ್ಯಾಮೆರಾ ಅನುಮತಿ ಆಫ್ ಆಗಿದೆ';

  @override
  String get cameraOffBody => 'ಕ್ಯಾಮೆರಾ ಬಳಸಲು ಸೆಟ್ಟಿಂಗ್ಸ್‌ನಲ್ಲಿ ಇದನ್ನು ಆನ್ ಮಾಡಿ.';

  @override
  String get cameraOpenSettings => 'ಸೆಟ್ಟಿಂಗ್ಸ್ ತೆರೆಯಿರಿ';

  @override
  String get cameraNotNow => 'ಈಗ ಬೇಡ';

  @override
  String get underageTitle => 'ಈ ಆ್ಯಪ್ ಬಳಸಲು ನಿಮಗೆ 18 ಅಥವಾ ಅದಕ್ಕಿಂತ ಹೆಚ್ಚು ವಯಸ್ಸಾಗಿರಬೇಕು';

  @override
  String get underageBody =>
      'Dilki ವಯಸ್ಕರಿಗೆ ಮಾತ್ರ. ಇದು ತಪ್ಪು ಎಂದು ನಿಮಗೆ ಅನಿಸಿದರೆ, ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ, ನಾವು ಪರಿಶೀಲಿಸುತ್ತೇವೆ.';

  @override
  String get underageReadPolicy => 'ನಮ್ಮ ನೀತಿ ಓದಿ';

  @override
  String get underageContactSupport => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get underageLogOut => 'ಲಾಗ್ ಔಟ್';

  @override
  String restrictedSuspendedTitle(String date) {
    return '$date ರವರೆಗೆ ಖಾತೆ ಅಮಾನತುಗೊಂಡಿದೆ';
  }

  @override
  String get restrictedBannedTitle => 'ಖಾತೆಗೆ ಶಾಶ್ವತ ನಿಷೇಧ';

  @override
  String restrictedTimeLeftDays(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days ದಿನ', one: '1 ದಿನ');
    String _temp1 = intl.Intl.pluralLogic(hours, locale: localeName, other: ' $hours ಗಂಟೆ', one: ' 1 ಗಂಟೆ', zero: '');
    return '$_temp0$_temp1 ಉಳಿದಿದೆ';
  }

  @override
  String restrictedTimeLeftHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours ಗಂಟೆ ಉಳಿದಿದೆ',
      one: '1 ಗಂಟೆ ಉಳಿದಿದೆ',
    );
    return '$_temp0';
  }

  @override
  String restrictedTimeLeftMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes ನಿಮಿಷ ಉಳಿದಿದೆ',
      one: '1 ನಿಮಿಷ ಉಳಿದಿದೆ',
    );
    return '$_temp0';
  }

  @override
  String get restrictedReasonLabel => 'ಕಾರಣ';

  @override
  String get restrictedReferenceLabel => 'ರೆಫರೆನ್ಸ್ ID';

  @override
  String get restrictedDateLabel => 'ದಿನಾಂಕ';

  @override
  String get restrictedReasonInappropriateContent => 'ಅನುಚಿತ ವಿಷಯ';

  @override
  String get restrictedReasonHarassment => 'ಕಿರುಕುಳ ಅಥವಾ ನಿಂದನೆ';

  @override
  String get restrictedReasonFraud => 'ವಂಚನೆ ಅಥವಾ ಮೋಸ';

  @override
  String get restrictedReasonImpersonation => 'ಬೇರೆಯವರಂತೆ ನಟಿಸುವುದು';

  @override
  String get restrictedSuspendedInfo =>
      'ಅಲ್ಲಿಯವರೆಗೆ ನೀವು ಕರೆ ಮಾಡಲು, ಕರೆ ಸ್ವೀಕರಿಸಲು ಅಥವಾ ಸಂದೇಶ ಕಳುಹಿಸಲು ಆಗುವುದಿಲ್ಲ. ನಿಮ್ಮ ಡೈಮಂಡ್‌ಗಳು ವಾಲೆಟ್‌ನಲ್ಲೇ ಇರುತ್ತವೆ.';

  @override
  String get restrictedSuspendedHostInfo =>
      'ಅಲ್ಲಿಯವರೆಗೆ ನೀವು ಆನ್‌ಲೈನ್ ಹೋಗಲು ಆಗುವುದಿಲ್ಲ. ಪರಿಶೀಲನೆ ಮುಗಿಯುವವರೆಗೆ ನಿಮ್ಮ ಬಾಕಿ ಗಳಿಕೆ ತಡೆಹಿಡಿಯಲಾಗಿದೆ.';

  @override
  String get restrictedBannedInfo => 'ನೀವು ಇನ್ನು Dilki ಬಳಸಲು ಆಗುವುದಿಲ್ಲ. ಇದು ತಪ್ಪು ಎಂದು ಅನಿಸಿದರೆ ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get restrictedContactSupport => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get restrictedGuidelines => 'ಸಮುದಾಯ ಮಾರ್ಗಸೂಚಿಗಳು';

  @override
  String get restrictedLogOut => 'ಲಾಗ್ ಔಟ್';

  @override
  String get restrictedRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get strikeTagWarning => 'ಎಚ್ಚರಿಕೆ';

  @override
  String strikeTagStrike(int number, int limit) {
    return 'ಸ್ಟ್ರೈಕ್ $number / $limit';
  }

  @override
  String get strikeTagFinal => 'ಅಂತಿಮ ಎಚ್ಚರಿಕೆ';

  @override
  String get strikeTitle => 'ಇತ್ತೀಚಿನ ಒಂದು ಕರೆಯಲ್ಲಿ ಸಮಸ್ಯೆ ಕಂಡುಬಂದಿದೆ';

  @override
  String get strikeViolationLabel => 'ಉಲ್ಲಂಘನೆ';

  @override
  String get strikeCallLabel => 'ಕರೆಯ ಸಮಯ';

  @override
  String get strikeExpiresLabel => 'ಅವಧಿ ಮುಕ್ತಾಯ';

  @override
  String get strikeViolationInappropriateContent => 'ಅನುಚಿತ ವಿಷಯ';

  @override
  String get strikeViolationHarassment => 'ಕಿರುಕುಳ ಅಥವಾ ನಿಂದನೆ';

  @override
  String get strikeViolationFraud => 'ವಂಚನೆ ಅಥವಾ ಮೋಸ';

  @override
  String get strikeViolationImpersonation => 'ಬೇರೆಯವರಂತೆ ನಟಿಸುವುದು';

  @override
  String get strikeConsequenceNone => 'ಇದು ಒಂದು ಎಚ್ಚರಿಕೆ. ನಿಮ್ಮ ಖಾತೆಯ ಮೇಲೆ ಯಾವುದೇ ಕ್ರಮ ತೆಗೆದುಕೊಂಡಿಲ್ಲ.';

  @override
  String strikeConsequenceSearch(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ದಿನ ಹುಡುಕಾಟದಲ್ಲಿ ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಕಡಿಮೆ ಕಾಣಿಸುತ್ತದೆ.',
      one: '1 ದಿನ ಹುಡುಕಾಟದಲ್ಲಿ ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಕಡಿಮೆ ಕಾಣಿಸುತ್ತದೆ.',
    );
    return '$_temp0';
  }

  @override
  String strikeConsequenceVisibility(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ದಿನ ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಕಡಿಮೆ ಕಾಣಿಸುತ್ತದೆ.',
      one: '1 ದಿನ ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಕಡಿಮೆ ಕಾಣಿಸುತ್ತದೆ.',
    );
    return '$_temp0';
  }

  @override
  String get strikeConsequenceSuspension => 'ಇನ್ನೊಂದು ಸ್ಟ್ರೈಕ್ ಬಂದರೆ ನಿಮ್ಮ ಖಾತೆ ಅಮಾನತಾಗುತ್ತದೆ.';

  @override
  String get strikeAcknowledge => 'ನನಗೆ ಅರ್ಥವಾಯಿತು';

  @override
  String get strikeGuidelines => 'ಸಮುದಾಯ ಮಾರ್ಗಸೂಚಿಗಳು';

  @override
  String get strikeAppeal => 'ಒಪ್ಪುವುದಿಲ್ಲವೇ? ಮೇಲ್ಮನವಿ ಸಲ್ಲಿಸಿ';

  @override
  String get strikeRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get strikeLoading => 'ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get strikeThumbnailLabel => 'ಫ್ಲ್ಯಾಗ್ ಮಾಡಿದ ವಿಷಯದ ಮಸುಕಾದ ಪ್ರಿವ್ಯೂ';

  @override
  String get underageHeading => 'ಈ ಆ್ಯಪ್ ಬಳಸಲು ನಿಮಗೆ 18 ಅಥವಾ ಅದಕ್ಕಿಂತ ಹೆಚ್ಚು ವಯಸ್ಸಾಗಿರಬೇಕು';

  @override
  String get underageMessage =>
      'Dilki ವಯಸ್ಕರಿಗೆ ಮಾತ್ರ. ಇದು ತಪ್ಪು ಎಂದು ನಿಮಗೆ ಅನಿಸಿದರೆ, ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ, ನಾವು ಪರಿಶೀಲಿಸುತ್ತೇವೆ.';

  @override
  String get systemNoInternetTitle => 'ಇಂಟರ್ನೆಟ್ ಸಂಪರ್ಕವಿಲ್ಲ';

  @override
  String get systemNoInternetBody => 'ನಿಮ್ಮ ವೈ-ಫೈ ಅಥವಾ ಮೊಬೈಲ್ ಡೇಟಾ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get systemRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get systemOpenSettings => 'ಸೆಟ್ಟಿಂಗ್ಸ್ ತೆರೆಯಿರಿ';

  @override
  String get systemServerErrorTitle => 'ಏನೋ ತಪ್ಪಾಗಿದೆ';

  @override
  String get systemServerErrorBody => 'ದಯವಿಟ್ಟು ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String systemErrorCode(String code) {
    return 'ದೋಷ ಕೋಡ್: $code';
  }

  @override
  String get systemCopyErrorCode => 'ದೋಷ ಕೋಡ್ ನಕಲಿಸಿ';

  @override
  String systemMaintenanceBackBy(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat('h:mm a', localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString ರೊಳಗೆ ಮರಳುತ್ತೇವೆ.';
  }

  @override
  String get systemMaintenanceAutoRetry => 'ನಾವು ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸುತ್ತೇವೆ.';

  @override
  String systemMaintenanceRetryEvery(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'ಪ್ರತಿ $seconds ಸೆಕೆಂಡಿಗೆ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲಾಗುತ್ತಿದೆ',
      one: 'ಪ್ರತಿ ಸೆಕೆಂಡಿಗೆ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲಾಗುತ್ತಿದೆ',
    );
    return '$_temp0';
  }

  @override
  String get systemForceUpdateTitle => 'ಅಪ್‌ಡೇಟ್ ಅಗತ್ಯವಿದೆ';

  @override
  String get systemForceUpdateBody => 'Dilki ನ ಈ ಆವೃತ್ತಿಗೆ ಇನ್ನು ಬೆಂಬಲವಿಲ್ಲ. ಆ್ಯಪ್ ಬಳಸುತ್ತಿರಲು ಅಪ್‌ಡೇಟ್ ಮಾಡಿ.';

  @override
  String get systemUpdateNow => 'ಈಗ ಅಪ್‌ಡೇಟ್ ಮಾಡಿ';

  @override
  String get systemRegionTitle => 'Dilki ನಿಮ್ಮ ದೇಶದಲ್ಲಿ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get systemRegionBody => 'ಶೀಘ್ರದಲ್ಲೇ ಅಲ್ಲಿಗೂ ಬರುತ್ತೇವೆ ಎಂದು ಆಶಿಸುತ್ತೇವೆ.';

  @override
  String get systemContactSupport => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get systemSoftUpdateTitle => 'ಹೊಸ ಆವೃತ್ತಿ ಸಿದ್ಧವಾಗಿದೆ';

  @override
  String get systemSoftUpdateBody => 'ಹೊಸ ಸುಧಾರಣೆಗಳು ಮತ್ತು ಫೀಚರ್‌ಗಳಿಗಾಗಿ ಅಪ್‌ಡೇಟ್ ಮಾಡಿ.';

  @override
  String get systemSoftUpdateUpdate => 'ಅಪ್‌ಡೇಟ್';

  @override
  String get systemSoftUpdateNotNow => 'ಈಗ ಬೇಡ';

  @override
  String get legalTitleTerms => 'ಸೇವಾ ನಿಯಮಗಳು';

  @override
  String get legalTitlePrivacy => 'ಗೌಪ್ಯತಾ ನೀತಿ';

  @override
  String get legalTitleCommunityGuidelines => 'ಸಮುದಾಯ ಮಾರ್ಗಸೂಚಿಗಳು';

  @override
  String get legalUpdatedTitle => 'ಅಪ್‌ಡೇಟ್ ಆದ ನಿಯಮಗಳು';

  @override
  String get legalAgreeUpdated => 'ಅಪ್‌ಡೇಟ್ ಆದ ಸೇವಾ ನಿಯಮಗಳನ್ನು ಓದಿದ್ದೇನೆ ಮತ್ತು ಒಪ್ಪುತ್ತೇನೆ.';

  @override
  String get legalAcceptContinue => 'ಒಪ್ಪಿ ಮುಂದುವರಿಸಿ';

  @override
  String legalVersionLine(String version, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM y', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'ಆವೃತ್ತಿ $version · $dateString ರಿಂದ ಜಾರಿ';
  }

  @override
  String get legalOpenInBrowser => 'ಬ್ರೌಸರ್‌ನಲ್ಲಿ ತೆರೆಯಿರಿ';

  @override
  String get legalOfflineCached => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಉಳಿಸಿದ ಪ್ರತಿಯನ್ನು ತೋರಿಸಲಾಗುತ್ತಿದೆ.';

  @override
  String get legalLoadFailed => 'ಇದನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get legalTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get legalTextSizeSymbol => 'A';

  @override
  String get legalTextSmaller => 'ಚಿಕ್ಕ ಪಠ್ಯ';

  @override
  String get legalTextLarger => 'ದೊಡ್ಡ ಪಠ್ಯ';

  @override
  String get profileTitle => 'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಸಿದ್ಧಪಡಿಸಿ';

  @override
  String get profileSubtitle => 'ಜನರು ನಿಮ್ಮನ್ನು ಹೀಗೆ ನೋಡುತ್ತಾರೆ.';

  @override
  String get profileSubtitleHost => 'ಕರೆ ಮಾಡುವವರು ನಿಮ್ಮನ್ನು ಹೀಗೆ ನೋಡುತ್ತಾರೆ.';

  @override
  String get profileAddPhoto => 'ಫೋಟೋ ಸೇರಿಸಿ';

  @override
  String get profileChangePhoto => 'ಫೋಟೋ ಬದಲಿಸಿ';

  @override
  String get profilePhotoUploading => 'ನಿಮ್ಮ ಫೋಟೋ ಅಪ್‌ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get profilePhotoRejected => 'ಈ ಫೋಟೋ ಬಳಸಲು ಆಗುವುದಿಲ್ಲ. ಇನ್ನೊಂದು ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get profileNicknameLabel => 'ಅಡ್ಡಹೆಸರು';

  @override
  String profileNicknameCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String get profileNicknameHint => 'ನಿಮ್ಮ ಅಡ್ಡಹೆಸರು';

  @override
  String get profileNicknameHelper => 'ಅಕ್ಷರಗಳು, ಅಂಕಿಗಳು, ಸ್ಪೇಸ್ ಮತ್ತು ಅಂಡರ್‌ಸ್ಕೋರ್.';

  @override
  String get profileNicknameRejected => 'ದಯವಿಟ್ಟು ಅಡ್ಡಹೆಸರಿನಲ್ಲಿ ಫೋನ್ ಸಂಖ್ಯೆ ಮತ್ತು ಕೆಟ್ಟ ಪದಗಳನ್ನು ಬಳಸಬೇಡಿ.';

  @override
  String get profileDobLabel => 'ಹುಟ್ಟಿದ ದಿನಾಂಕ';

  @override
  String get profileDobHint => 'DD / MM / YYYY';

  @override
  String profileDobValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('dd / MM / yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String profileAge(int age) {
    return 'ವಯಸ್ಸು $age';
  }

  @override
  String profileDobHelper(int age) {
    return 'ನಿಮಗೆ $age ಅಥವಾ ಹೆಚ್ಚು ವಯಸ್ಸಾಗಿರಬೇಕು. ಇದನ್ನು ನಂತರ ಬದಲಿಸಲು ಆಗುವುದಿಲ್ಲ.';
  }

  @override
  String get profileStateLabel => 'ರಾಜ್ಯ';

  @override
  String get profileStateHint => 'ನಿಮ್ಮ ರಾಜ್ಯ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get profileStateHelper => 'ಇದನ್ನು ನಂತರ ಬದಲಿಸಬಹುದು.';

  @override
  String get profileLanguagesLabel => 'ನೀವು ಮಾತನಾಡುವ ಭಾಷೆಗಳು';

  @override
  String profileLanguagesCount(int count, int max) {
    return '$count / $max';
  }

  @override
  String profileLanguagesHelper(int min, int max) {
    return '$min ರಿಂದ $max ಆಯ್ಕೆಮಾಡಿ';
  }

  @override
  String profileLanguagesLimit(int max) {
    return 'ನೀವು ಗರಿಷ್ಠ $max ಆಯ್ಕೆಮಾಡಬಹುದು';
  }

  @override
  String get profileReferralToggle => 'ರೆಫರಲ್ ಕೋಡ್ ಇದೆಯೇ?';

  @override
  String get profileReferralHint => 'ಕೋಡ್ ನಮೂದಿಸಿ';

  @override
  String get profileReferralInvalid => 'ಈ ಕೋಡ್ ಸರಿಯಾಗಿ ಕಾಣುತ್ತಿಲ್ಲ. ಆದರೂ ನೀವು ಮುಂದುವರಿಯಬಹುದು.';

  @override
  String get profileCompleteSetup => 'ಸೆಟಪ್ ಪೂರ್ಣಗೊಳಿಸಿ';

  @override
  String get profileContinue => 'ಮುಂದುವರಿಸಿ';

  @override
  String get profilePhotoSheetTitle => 'ಪ್ರೊಫೈಲ್ ಫೋಟೋ';

  @override
  String get profileTakePhoto => 'ಫೋಟೋ ತೆಗೆಯಿರಿ';

  @override
  String get profileChoosePhoto => 'ಫೋಟೋ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get profileChooseFromGallery => 'ಗ್ಯಾಲರಿಯಿಂದ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get profileRemovePhoto => 'ಫೋಟೋ ತೆಗೆದುಹಾಕಿ';

  @override
  String get profileChooseAvatar => 'ಅವತಾರವನ್ನು ಆರಿಸಿ';

  @override
  String get profileDatePickerDone => 'ಆಯಿತು';

  @override
  String get profileDatePickerDay => 'ದಿನ';

  @override
  String get profileDatePickerMonth => 'ತಿಂಗಳು';

  @override
  String get profileDatePickerYear => 'ವರ್ಷ';

  @override
  String get profileStateSheetTitle => 'ನಿಮ್ಮ ರಾಜ್ಯ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get profileStateSearchHint => 'ರಾಜ್ಯಗಳನ್ನು ಹುಡುಕಿ';

  @override
  String get profileClose => 'ಮುಚ್ಚಿ';

  @override
  String get profileCropHint => 'ಹೊಂದಿಸಲು ಪಿಂಚ್ ಮಾಡಿ ಎಳೆಯಿರಿ';

  @override
  String get profileCropArea => 'ಕ್ರಾಪ್ ಮಾಡಬೇಕಾದ ಫೋಟೋ';

  @override
  String get profileUsePhoto => 'ಫೋಟೋ ಬಳಸಿ';

  @override
  String get profileChooseAnother => 'ಇನ್ನೊಂದು ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get navExplore => 'ಅನ್ವೇಷಿಸಿ';

  @override
  String get navMessages => 'ಸಂದೇಶಗಳು';

  @override
  String get navWallet => 'ವಾಲೆಟ್';

  @override
  String get navProfile => 'ಪ್ರೊಫೈಲ್';

  @override
  String get navDashboard => 'ಡ್ಯಾಶ್‌ಬೋರ್ಡ್';

  @override
  String get navLeaderboard => 'ಲೀಡರ್‌ಬೋರ್ಡ್';

  @override
  String get navEarnings => 'ಗಳಿಕೆ';

  @override
  String get navBadgeOverflow => '99+';

  @override
  String navUnreadSemantics(String label, int count) {
    return '$label, $count ಓದದವು';
  }

  @override
  String drawerUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get drawerCopyId => 'ID ನಕಲಿಸಿ';

  @override
  String get drawerIdCopied => 'ID ನಕಲಿಸಲಾಗಿದೆ';

  @override
  String get drawerEditProfile => 'ಪ್ರೊಫೈಲ್ ತಿದ್ದಿ';

  @override
  String drawerAvailable(String amount) {
    return 'ಲಭ್ಯ $amount';
  }

  @override
  String get drawerProfileSettings => 'ಪ್ರೊಫೈಲ್ ಮತ್ತು ಸೆಟ್ಟಿಂಗ್ಸ್';

  @override
  String get drawerRecharge => 'ಡೈಮಂಡ್ ರೀಚಾರ್ಜ್ ಮಾಡಿ';

  @override
  String get drawerTransactions => 'ವಹಿವಾಟು ಇತಿಹಾಸ';

  @override
  String get drawerBlocked => 'ನಿರ್ಬಂಧಿತ ಬಳಕೆದಾರರು';

  @override
  String get drawerNotifications => 'ಅಧಿಸೂಚನೆಗಳು';

  @override
  String get drawerLanguage => 'ಭಾಷೆ';

  @override
  String get drawerSafety => 'ಸುರಕ್ಷತಾ ಕೇಂದ್ರ';

  @override
  String get drawerHelp => 'ಸಹಾಯ ಕೇಂದ್ರ';

  @override
  String get drawerAbout => 'Dilki ಬಗ್ಗೆ';

  @override
  String get drawerSwitchToHost => 'ಹೋಸ್ಟ್ ಮೋಡ್‌ಗೆ ಬದಲಿಸಿ';

  @override
  String get drawerSwitchToUser => 'ಬಳಕೆದಾರ ವೀಕ್ಷಣೆಗೆ ಬದಲಿಸಿ';

  @override
  String get drawerEarnings => 'ಗಳಿಕೆ';

  @override
  String get drawerCallHistory => 'ಕರೆ ಇತಿಹಾಸ';

  @override
  String get drawerLogOut => 'ಲಾಗ್ ಔಟ್';

  @override
  String drawerVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get drawerLogOutTitle => 'Dilki ನಿಂದ ಲಾಗ್ ಔಟ್ ಆಗುವಿರಾ?';

  @override
  String get drawerLogOutBody => 'ನಿಮ್ಮ ಫೋನ್ ಸಂಖ್ಯೆಯಿಂದ ಮತ್ತೆ ಲಾಗ್ ಇನ್ ಆಗಬಹುದು.';

  @override
  String get drawerCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String get drawerCloseMenu => 'ಮೆನು ಮುಚ್ಚಿ';

  @override
  String get drawerLoadError => 'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಲೋಡ್ ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲು ಟ್ಯಾಪ್ ಮಾಡಿ.';

  @override
  String get hostsClose => 'ಮುಚ್ಚಿ';

  @override
  String get hostsCallMode => 'ಕರೆ ಮೋಡ್';

  @override
  String get hostsModeAll => 'ಎಲ್ಲಾ';

  @override
  String get hostsModeVideo => 'ವೀಡಿಯೊ ಮಾತ್ರ';

  @override
  String get hostsModeVoice => 'ವಾಯ್ಸ್ ಮಾತ್ರ';

  @override
  String get hostsLanguage => 'ಭಾಷೆ';

  @override
  String get hostsShowAll => 'ಎಲ್ಲಾ ತೋರಿಸಿ';

  @override
  String get hostsAgeGroup => 'ವಯೋಮಾನ';

  @override
  String get hostsAgeGroupBadge => 'Q2';

  @override
  String get hostsApplyFilters => 'ಫಿಲ್ಟರ್ ಅನ್ವಯಿಸಿ';

  @override
  String get hostsResetFilters => 'ಫಿಲ್ಟರ್ ಮರುಹೊಂದಿಸಿ';

  @override
  String get hostsFiltersError => 'ಫಿಲ್ಟರ್‌ಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get hostsTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get hostsStatusOnline => 'ಆನ್‌ಲೈನ್';

  @override
  String get hostsStatusBusy => 'ಬ್ಯುಸಿ';

  @override
  String get hostsStatusOffline => 'ಆಫ್‌ಲೈನ್';

  @override
  String get hostsPlayIntro => 'ಪರಿಚಯ ಪ್ಲೇ ಮಾಡಿ';

  @override
  String hostsHostId(String id) {
    return 'ಹೋಸ್ಟ್ ID: $id';
  }

  @override
  String hostsLanguagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ಭಾಷೆಗಳು', one: '1 ಭಾಷೆ');
    return '$_temp0';
  }

  @override
  String hostsReviewsInBrackets(int count) {
    return '($count ವಿಮರ್ಶೆಗಳು)';
  }

  @override
  String hostsTalkHours(int hours) {
    return '$hours ಗಂ';
  }

  @override
  String get hostsTalkTime => 'ಮಾತನಾಡಿದ ಸಮಯ';

  @override
  String get hostsFollowersLabel => 'ಫಾಲೋವರ್ಸ್';

  @override
  String get hostsReadMore => 'ಇನ್ನಷ್ಟು ಓದಿ';

  @override
  String get hostsVoice => 'ವಾಯ್ಸ್';

  @override
  String get hostsVideo => 'ವೀಡಿಯೊ';

  @override
  String get hostsModeNotAvailable => 'ಈಗ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String hostsRatePerMin(int rate) {
    return '$rate/ನಿಮಿಷ';
  }

  @override
  String get hostsReviews => 'ವಿಮರ್ಶೆಗಳು';

  @override
  String hostsReviewsTotal(int count) {
    return '$count ವಿಮರ್ಶೆಗಳು';
  }

  @override
  String get hostsNoReviewsTitle => 'ಇನ್ನೂ ವಿಮರ್ಶೆಗಳಿಲ್ಲ';

  @override
  String hostsNoReviewsBody(String name) {
    return '$name ಜೊತೆ ಮಾತನಾಡುವ ಮೊದಲಿಗರಾಗಿ.';
  }

  @override
  String get hostsShowMore => 'ಇನ್ನಷ್ಟು ತೋರಿಸಿ';

  @override
  String hostsDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ದಿನಗಳ ಹಿಂದೆ', one: '1 ದಿನದ ಹಿಂದೆ');
    return '$_temp0';
  }

  @override
  String hostsWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ವಾರಗಳ ಹಿಂದೆ', one: '1 ವಾರದ ಹಿಂದೆ');
    return '$_temp0';
  }

  @override
  String get hostsToday => 'ಇಂದು';

  @override
  String get hostsOfflineNow => 'ಹೋಸ್ಟ್ ಈಗ ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದಾರೆ';

  @override
  String hostsBusyNow(String name) {
    return '$name ಇನ್ನೊಂದು ಕರೆಯಲ್ಲಿದ್ದಾರೆ';
  }

  @override
  String get hostsChatOff => 'ಈ ಹೋಸ್ಟ್ ಸಂದೇಶಗಳನ್ನು ಸ್ವೀಕರಿಸುತ್ತಿಲ್ಲ';

  @override
  String get hostsRechargeToCall => 'ಕರೆ ಮಾಡಲು ರೀಚಾರ್ಜ್ ಮಾಡಿ';

  @override
  String get hostsReport => 'ವರದಿ ಮಾಡಿ';

  @override
  String get hostsBlock => 'ನಿರ್ಬಂಧಿಸಿ';

  @override
  String get hostsProfileError => 'ಈ ಪ್ರೊಫೈಲ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get hostsBack => 'ಹಿಂದೆ';

  @override
  String get hostsFavorite => 'ಮೆಚ್ಚಿನದು';

  @override
  String get hostsMore => 'ಇನ್ನಷ್ಟು ಆಯ್ಕೆಗಳು';

  @override
  String get hostsMessage => 'ಸಂದೇಶ';

  @override
  String get verifyMethodTitle => 'ಹೋಸ್ಟಿಂಗ್ ಪ್ರಾರಂಭಿಸಲು ನಿಮ್ಮ ಗುರುತನ್ನು ಪರಿಶೀಲಿಸಿ';

  @override
  String get verifyMethodDescription => 'ಪ್ರತಿ ಹೋಸ್ಟ್ ನಿಜವಾದವರು ಎಂದು ಖಚಿತಪಡಿಸಲು ಒಂದು ಚಿಕ್ಕ ವೀಡಿಯೊ ಸಹಾಯ ಮಾಡುತ್ತದೆ.';

  @override
  String get verifyMethodVideoTitle => 'ವೀಡಿಯೊ (ಫಾಸ್ಟ್ ಟ್ರ್ಯಾಕ್)';

  @override
  String get verifyMethodVideoDescription =>
      'ಒಂದು ಚಿಕ್ಕ ಸ್ಕ್ರಿಪ್ಟ್ ಜೋರಾಗಿ ಓದುವ ನಿಮ್ಮ 15 ಸೆಕೆಂಡ್ ವೀಡಿಯೊ. 1 ರಿಂದ 2 ಗಂಟೆಯಲ್ಲಿ ಪರಿಶೀಲನೆ.';

  @override
  String get verifyMethodPrivacyTitle => 'ನಿಮ್ಮ ಗೌಪ್ಯತೆ ಮುಖ್ಯ';

  @override
  String get verifyMethodPrivacyBody =>
      'ನಿಮ್ಮ ವೀಡಿಯೊವನ್ನು ನಮ್ಮ ಪರಿಶೀಲನಾ ತಂಡ ಮಾತ್ರ ನೋಡುತ್ತದೆ. ಅದನ್ನು ಎಂದಿಗೂ ಸಾರ್ವಜನಿಕವಾಗಿ ತೋರಿಸುವುದಿಲ್ಲ ಮತ್ತು ನಿಮ್ಮ ಪರಿಶೀಲನೆ ಪೂರ್ಣಗೊಂಡ 7 ದಿನಗಳ ನಂತರ ಅದನ್ನು ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಅಳಿಸಲಾಗುತ್ತದೆ.';

  @override
  String get verifyMethodProceed => 'ಆಯ್ಕೆಮಾಡಿದ ವಿಧಾನದೊಂದಿಗೆ ಮುಂದುವರಿಸಿ';

  @override
  String get verifyVideoTitle => 'ನಿಮ್ಮ ಪರಿಶೀಲನೆ\nವೀಡಿಯೊ ರೆಕಾರ್ಡ್ ಮಾಡಿ';

  @override
  String get verifyVideoSubtitle => 'ಮುಖವನ್ನು ವೃತ್ತದಲ್ಲಿ ಇಟ್ಟು ಸ್ಪಷ್ಟವಾಗಿ ಓದಿ.';

  @override
  String get verifyScriptLanguageTitle => 'ಸ್ಕ್ರಿಪ್ಟ್ ಭಾಷೆ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get verifyScriptLanguageBody => 'ನೀವು ಕ್ಯಾಮೆರಾ ಮುಂದೆ ಒಂದು ಚಿಕ್ಕ ಸ್ಕ್ರಿಪ್ಟ್ ಜೋರಾಗಿ ಓದುತ್ತೀರಿ.';

  @override
  String get verifyScriptLanguageContinue => 'ಮುಂದುವರಿಸಿ';

  @override
  String verifyScriptLanguageChange(String language) {
    return 'ಸ್ಕ್ರಿಪ್ಟ್ ಭಾಷೆ ಬದಲಿಸಿ, ಈಗ $language';
  }

  @override
  String get verifyScriptStepLight => 'ಒಳ್ಳೆಯ ಬೆಳಕು';

  @override
  String get verifyScriptStepLightHint => 'ಬೆಳಕಿನ ಕಡೆ ಮುಖಮಾಡಿ ಕುಳಿತು ಮುಖವನ್ನು ವೃತ್ತದಲ್ಲಿ ಇಡಿ.';

  @override
  String get verifyScriptStepRead => 'ಜೋರಾಗಿ ಓದಿ';

  @override
  String get verifyScriptStepReadHint => 'ಸ್ಕ್ರಿಪ್ಟ್‌ನ ಪ್ರತಿ ಸಾಲನ್ನು ಜೋರಾಗಿ, ಸ್ಪಷ್ಟವಾಗಿ ಓದಿ.';

  @override
  String verifyScriptStepTime(int seconds) {
    return '$seconds ಸೆಕೆಂಡ್';
  }

  @override
  String get verifyScriptStepTimeHint => 'ರೆಕಾರ್ಡಿಂಗ್ ತಾನಾಗಿಯೇ ನಿಲ್ಲುತ್ತದೆ.';

  @override
  String get verifyScriptCardTitle => 'ನಿಮ್ಮ ಸ್ಕ್ರಿಪ್ಟ್';

  @override
  String get verifyScriptNow => 'ಈ ಸಾಲನ್ನು ಈಗ ಓದಿ';

  @override
  String verifyScriptCountdown(int seconds) {
    return '$seconds ಸೆಕೆಂಡ್‌ನಲ್ಲಿ ರೆಕಾರ್ಡಿಂಗ್ ಪ್ರಾರಂಭವಾಗುತ್ತದೆ';
  }

  @override
  String get verifyMicOffTitle => 'ಮೈಕ್ರೊಫೋನ್ ಆಫ್ ಆಗಿದೆ';

  @override
  String get verifyMicOffBody => 'ನೀವು ಸ್ಕ್ರಿಪ್ಟ್ ಓದುವುದನ್ನು ನಮ್ಮ ತಂಡ ಕೇಳಲು ಸೆಟ್ಟಿಂಗ್ಸ್‌ನಲ್ಲಿ ಮೈಕ್ರೊಫೋನ್ ಆನ್ ಮಾಡಿ.';

  @override
  String get verifyVideoPromptDone => 'ಮುಗಿಯಿತು. ನಿಮ್ಮ ವೀಡಿಯೊ ಪರಿಶೀಲಿಸಿ.';

  @override
  String get verifyVideoPromptSending => 'ನಿಮ್ಮ ವೀಡಿಯೊ ಕಳುಹಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get verifyVideoCheckFace => 'ಮುಖ ಮಧ್ಯದಲ್ಲಿದೆ';

  @override
  String get verifyVideoCheckLight => 'ಒಳ್ಳೆಯ ಬೆಳಕು';

  @override
  String get verifyVideoCheckMic => 'ಮೈಕ್ ಆನ್';

  @override
  String get verifyVideoLowLight => 'ನಮಗೆ ಇನ್ನಷ್ಟು ಬೆಳಕು ಬೇಕು.';

  @override
  String get verifyVideoOffCentre => 'ಮುಖವನ್ನು ವೃತ್ತದ ಮಧ್ಯದಲ್ಲಿ ಇಡಿ.';

  @override
  String get verifyVideoFaceLost => 'ನಿಮ್ಮ ಮುಖ ಕಾಣಿಸಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಾರಂಭಿಸೋಣ.';

  @override
  String get verifyVideoDailyLimit => 'ಇಂದಿನ ಎಲ್ಲಾ ಪ್ರಯತ್ನಗಳು ಮುಗಿದಿವೆ. ನಾಳೆ ಬನ್ನಿ.';

  @override
  String get verifyVideoUploadPaused => 'ಅಪ್‌ಲೋಡ್ ನಿಂತಿದೆ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ.';

  @override
  String get verifyVideoStart => 'ಪ್ರಾರಂಭಿಸಿ';

  @override
  String get verifyVideoCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String get verifyVideoSubmit => 'ಸಲ್ಲಿಸಿ';

  @override
  String get verifyVideoRetake => 'ಮತ್ತೆ ತೆಗೆಯಿರಿ';

  @override
  String get verifyVideoTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String verifyVideoUploading(int percent) {
    return 'ಅಪ್‌ಲೋಡ್ ಆಗುತ್ತಿದೆ… $percent%';
  }

  @override
  String get verifyVideoPlay => 'ನಿಮ್ಮ ವೀಡಿಯೊ ಪ್ಲೇ ಮಾಡಿ';

  @override
  String get verifyCameraOffTitle => 'ಕ್ಯಾಮೆರಾ ಆಫ್ ಆಗಿದೆ';

  @override
  String get verifyCameraOffBody => 'ನಿಮ್ಮ ವೀಡಿಯೊ ರೆಕಾರ್ಡ್ ಮಾಡಲು ಸೆಟ್ಟಿಂಗ್‌ಗಳಲ್ಲಿ ಕ್ಯಾಮೆರಾ ಆನ್ ಮಾಡಿ.';

  @override
  String get verifyOpenSettings => 'ಸೆಟ್ಟಿಂಗ್‌ಗಳನ್ನು ತೆರೆಯಿರಿ';

  @override
  String get verifyNotNow => 'ಈಗ ಬೇಡ';

  @override
  String get verifyLanguagesTitle => 'ನೀವು ಯಾವ ಭಾಷೆಗಳನ್ನು ಮಾತನಾಡುತ್ತೀರಿ?';

  @override
  String verifyLanguagesDescription(int max) {
    return 'ಗರಿಷ್ಠ $max ಆಯ್ಕೆಮಾಡಿ. ಕರೆ ಮಾಡುವವರು ಇದರಿಂದ ನಿಮ್ಮನ್ನು ಹುಡುಕುತ್ತಾರೆ.';
  }

  @override
  String get verifyLanguagesSearch => 'ಭಾಷೆಗಳನ್ನು ಹುಡುಕಿ';

  @override
  String verifyLanguagesCount(int count, int max) {
    return '$max ರಲ್ಲಿ $count ಆಯ್ಕೆಯಾಗಿದೆ';
  }

  @override
  String verifyLanguagesCountLimit(int count, int max) {
    return '$max ರಲ್ಲಿ $count ಆಯ್ಕೆಯಾಗಿದೆ · ಇದೇ ಗರಿಷ್ಠ';
  }

  @override
  String get verifyLanguagesLoadFailed => 'ಭಾಷೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get verifyLanguagesRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get verifyLanguagesNoResultTitle => 'ಆ ಭಾಷೆ ಸಿಗಲಿಲ್ಲ';

  @override
  String get verifyLanguagesNoResultBody => 'ಕಾಗುಣಿತ ಪರಿಶೀಲಿಸಿ ಅಥವಾ ಬೇರೆ ಹೆಸರು ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get verifyLanguagesContinue => 'ಮುಂದುವರಿಸಿ';

  @override
  String get verifyLanguagesSave => 'ಉಳಿಸಿ';

  @override
  String hostCardLanguagesMore(String languages, int count) {
    return '$languages +$count';
  }

  @override
  String hostCardSemantics(String name, String status, String languages, int rate) {
    return '$name, $status, $languages, ನಿಮಿಷಕ್ಕೆ $rate ಡೈಮಂಡ್';
  }

  @override
  String diamondPillSemantics(String balance) {
    return 'ಡೈಮಂಡ್ ಬ್ಯಾಲೆನ್ಸ್ $balance. ರೀಚಾರ್ಜ್ ಮಾಡಿ';
  }

  @override
  String get homeMenu => 'ಮೆನು ತೆರೆಯಿರಿ';

  @override
  String get homeFilters => 'ಫಿಲ್ಟರ್‌ಗಳು';

  @override
  String homeFiltersActive(int count) {
    return 'ಫಿಲ್ಟರ್‌ಗಳು, $count ಸಕ್ರಿಯ';
  }

  @override
  String get homeCategoryPopular => 'ಜನಪ್ರಿಯ';

  @override
  String get homeCategoryNew => 'ಹೊಸ';

  @override
  String get homeCategoryVideo => 'ವೀಡಿಯೊ ಹೋಸ್ಟ್‌ಗಳು';

  @override
  String get homeCategoryAudio => 'ಆಡಿಯೊ ಹೋಸ್ಟ್‌ಗಳು';

  @override
  String get homeCategoryNearby => 'ಹತ್ತಿರದಲ್ಲಿ';

  @override
  String get homeAllHosts => 'ಎಲ್ಲಾ ಹೋಸ್ಟ್‌ಗಳು';

  @override
  String get homeQuickMatch => 'ಕ್ವಿಕ್ ಮ್ಯಾಚ್';

  @override
  String get homeNewHosts => 'ಹೊಸ ಹೋಸ್ಟ್‌ಗಳು ↑';

  @override
  String get homeNewHostsSemantics => 'ಹೊಸ ಹೋಸ್ಟ್‌ಗಳು ಆನ್‌ಲೈನ್‌ನಲ್ಲಿವೆ, ಮೇಲಕ್ಕೆ ಸ್ಕ್ರೋಲ್ ಮಾಡಿ';

  @override
  String get homeEmptyTitle => 'ಈಗ ಯಾವುದೇ ಹೋಸ್ಟ್ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get homeEmptyBody => 'ಕ್ವಿಕ್ ಮ್ಯಾಚ್ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get homeOfflineCached => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಉಳಿಸಿದ ಹೋಸ್ಟ್‌ಗಳನ್ನು ತೋರಿಸಲಾಗುತ್ತಿದೆ.';

  @override
  String get homeGuestPending => 'ಹೋಸ್ಟ್ ಪರಿಶೀಲನೆ ನಡೆಯುತ್ತಿದೆ';

  @override
  String get homeLoadError => 'ಹೋಸ್ಟ್‌ಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲು ಕೆಳಗೆ ಎಳೆಯಿರಿ.';

  @override
  String get qmTitle => 'ನೀವು ಹೇಗೆ ಮಾತನಾಡಲು ಬಯಸುತ್ತೀರಿ?';

  @override
  String get qmVoice => 'ವಾಯ್ಸ್';

  @override
  String get qmVideo => 'ವೀಡಿಯೊ';

  @override
  String qmFrom(int price) {
    return '$price ರಿಂದ';
  }

  @override
  String get qmPerMinute => '/ನಿಮಿಷ';

  @override
  String get qmFewHosts => 'ಕಡಿಮೆ ಹೋಸ್ಟ್‌ಗಳು\nಆನ್‌ಲೈನ್';

  @override
  String qmBalanceCovers(int minutes) {
    return 'ನಿಮ್ಮ ಬ್ಯಾಲೆನ್ಸ್ ಸುಮಾರು $minutes ನಿಮಿಷ ಸಾಕಾಗುತ್ತದೆ.';
  }

  @override
  String get qmBalanceLow => 'ನಿಮಗೆ ಕನಿಷ್ಠ 1 ನಿಮಿಷದ ಬ್ಯಾಲೆನ್ಸ್ ಬೇಕು.';

  @override
  String get qmMatchLanguages => 'ಮೊದಲು ನನ್ನ ಭಾಷೆಗಳಿಗೆ ಹೊಂದಿಸಿ';

  @override
  String get qmStart => 'ಮ್ಯಾಚಿಂಗ್ ಪ್ರಾರಂಭಿಸಿ';

  @override
  String get qmRecharge => 'ಮುಂದುವರಿಸಲು ರೀಚಾರ್ಜ್ ಮಾಡಿ';

  @override
  String get radarVideoMatch => 'ವೀಡಿಯೊ ಮ್ಯಾಚ್';

  @override
  String get radarVoiceMatch => 'ವಾಯ್ಸ್ ಮ್ಯಾಚ್';

  @override
  String get radarSearching => 'ಲಭ್ಯವಿರುವ ಹೋಸ್ಟ್ ಜೊತೆ ಮ್ಯಾಚ್ ಮಾಡಲಾಗುತ್ತಿದೆ…';

  @override
  String get radarStillLooking => 'ಇನ್ನೂ ಹುಡುಕುತ್ತಿದ್ದೇವೆ…';

  @override
  String get radarCancelling => 'ರದ್ದುಗೊಳಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get radarWaiting => 'ಸಂಪರ್ಕಕ್ಕಾಗಿ ಕಾಯಲಾಗುತ್ತಿದೆ…';

  @override
  String get radarUsually => 'ಇದಕ್ಕೆ ಸಾಮಾನ್ಯವಾಗಿ ಕೆಲವು ಸೆಕೆಂಡುಗಳು ಬೇಕು.';

  @override
  String get radarStillBody => 'ಸ್ವಲ್ಪ ಕಾಯಿರಿ, ಇನ್ನಷ್ಟು ಹೋಸ್ಟ್‌ಗಳನ್ನು ಪರಿಶೀಲಿಸುತ್ತಿದ್ದೇವೆ.';

  @override
  String get radarCancel => 'ಮ್ಯಾಚ್ ರದ್ದುಮಾಡಿ';

  @override
  String get radarNoHostsTitle => 'ಈಗ ಯಾವುದೇ ಹೋಸ್ಟ್ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get radarNoHostsBody => 'ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get radarTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get radarBackHome => 'ಹೋಮ್‌ಗೆ ಹಿಂತಿರುಗಿ';

  @override
  String get pendingTitle => 'ಅರ್ಜಿ ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ';

  @override
  String get pendingUsually => 'ವೀಡಿಯೊ ಪರಿಶೀಲನೆಗೆ ಸಾಮಾನ್ಯವಾಗಿ 1 ರಿಂದ 2 ಗಂಟೆ ಬೇಕಾಗುತ್ತದೆ.';

  @override
  String get pendingTakingLonger =>
      'ಇದಕ್ಕೆ ಸಾಮಾನ್ಯಕ್ಕಿಂತ ಸ್ವಲ್ಪ ಹೆಚ್ಚು ಸಮಯ ಬೇಕಾಗುತ್ತಿದೆ. ನಾವು ಇದನ್ನು ನೋಡಿಕೊಳ್ಳುತ್ತಿದ್ದೇವೆ.';

  @override
  String get pendingNotify => 'ನಿರ್ಧಾರ ಸಿದ್ಧವಾದಾಗ ನಿಮ್ಮ ಅರ್ಜಿಯ ಸ್ಥಿತಿ ಇಲ್ಲಿ ಬದಲಾಗುತ್ತದೆ.';

  @override
  String get pendingExploreGuest => 'ಅತಿಥಿ ಬಳಕೆದಾರರಾಗಿ ಆ್ಯಪ್ ನೋಡಿ';

  @override
  String get pendingBanner => 'ಹೋಸ್ಟ್ ಪರಿಶೀಲನೆ ನಡೆಯುತ್ತಿದೆ';

  @override
  String get resultHostMode => 'ಹೋಸ್ಟ್ ಮೋಡ್';

  @override
  String get resultVerified => 'ಪರಿಶೀಲನೆ ಯಶಸ್ವಿಯಾಗಿದೆ';

  @override
  String get resultWelcome => 'ನಿಮ್ಮ ವೀಡಿಯೊ ಅನುಮೋದಿಸಲಾಗಿದೆ. ಹೋಸ್ಟಿಂಗ್ ಪ್ರಾರಂಭಿಸಲು ಕೊನೆಯ ಸೆಟಪ್ ಪೂರ್ಣಗೊಳಿಸಿ.';

  @override
  String get resultLaunchDashboard => 'ಹೋಸ್ಟ್ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್ ತೆರೆಯಿರಿ';

  @override
  String get resultContinueSetup => 'ಸೆಟಪ್ ಮುಂದುವರಿಸಿ';

  @override
  String get resultRejectedTitle => 'ನಿಮ್ಮ ವೀಡಿಯೊವನ್ನು ಪರಿಶೀಲಿಸಲು ಆಗಲಿಲ್ಲ';

  @override
  String get resultReapply => 'ಮತ್ತೆ ದಾಖಲಿಸಿ';

  @override
  String get resultPermanentBody =>
      'ಇನ್ನು ಹೊಸ ವೀಡಿಯೊ ಸಲ್ಲಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ಇದು ತಪ್ಪು ಎಂದು ಅನಿಸಿದರೆ ಸಹಾಯ ತಂಡವನ್ನು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get resultContactSupport => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get resultReasonPoorLighting => 'ಬೆಳಕು ತುಂಬಾ ಕಡಿಮೆ ಇತ್ತು. ಹೆಚ್ಚು ಬೆಳಕಿರುವ ಜಾಗದಲ್ಲಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get resultReasonScriptMismatch => 'ನೀವು ಹೇಳಿದ್ದು ಸ್ಕ್ರಿಪ್ಟ್‌ಗೆ ಹೊಂದಿಕೆಯಾಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get resultReasonLivenessFailed =>
      'ನೇರ ರೆಕಾರ್ಡಿಂಗ್ ಎಂದು ದೃಢಪಡಿಸಲಾಗಲಿಲ್ಲ. ನಿಗದಿತ ಪಠ್ಯವನ್ನು ಅನುಸರಿಸಿ ನೀವೇ ಹೊಸ ವೀಡಿಯೊ ದಾಖಲಿಸಿ.';

  @override
  String get resultReasonFaceNotVisible => 'ರೆಕಾರ್ಡಿಂಗ್ ಉದ್ದಕ್ಕೂ ನಿಮ್ಮ ಸಂಪೂರ್ಣ ಮುಖ ಸ್ಪಷ್ಟವಾಗಿ ಕಾಣುವಂತೆ ನೋಡಿಕೊಳ್ಳಿ.';

  @override
  String get resultReasonSuspectedMinor => 'ನೀವು ನಮ್ಮ ವಯಸ್ಸಿನ ಷರತ್ತನ್ನು ಪೂರೈಸುತ್ತೀರಿ ಎಂದು ದೃಢೀಕರಿಸಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get resultReasonDuplicateAccount => 'ಇದು ಈಗಾಗಲೇ ಇರುವ ಖಾತೆಯಂತೆ ಕಾಣುತ್ತದೆ.';

  @override
  String get tutorialTitle => 'ಹೋಸ್ಟ್ ಮಾರ್ಗಸೂಚಿಗಳು';

  @override
  String get tutorialHeading => 'ಪ್ರಾರಂಭಿಸುವ ಮೊದಲು';

  @override
  String get tutorialTermsUpdated => 'ನಮ್ಮ ಹೋಸ್ಟ್ ನಿಯಮಗಳನ್ನು ನವೀಕರಿಸಲಾಗಿದೆ';

  @override
  String tutorialAccept(String terms) {
    return 'ನಾನು $terms ಒಪ್ಪುತ್ತೇನೆ';
  }

  @override
  String get tutorialTermsLink => 'ಹೋಸ್ಟ್ ನಿಯಮಗಳು ಮತ್ತು ಷರತ್ತುಗಳು';

  @override
  String get tutorialLockedHint => 'ಮುಂದುವರಿಸಲು ಮಾರ್ಗಸೂಚಿಗಳನ್ನು ಪೂರ್ಣಗೊಳಿಸಿ';

  @override
  String tutorialVideoHint(int percent) {
    return 'ಮುಂದುವರಿಸಲು ಕನಿಷ್ಠ $percent% ನೋಡಿ';
  }

  @override
  String tutorialVideoDone(int percent) {
    return '$percent% ನೋಡಿದ್ದೀರಿ. ಈಗ ಮುಂದುವರಿಸಬಹುದು.';
  }

  @override
  String get tutorialPlayVideo => 'ಟ್ಯುಟೋರಿಯಲ್ ವೀಡಿಯೊ ಪ್ಲೇ ಮಾಡಿ';

  @override
  String get tutorialProceed => 'ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ಗೆ ಮುಂದುವರಿಯಿರಿ';

  @override
  String get tutorialTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get ringVideoCall => 'ವೀಡಿಯೊ ಕರೆ';

  @override
  String get ringVoiceCall => 'ವಾಯ್ಸ್ ಕರೆ';

  @override
  String ringCalling(String name) {
    return '$name ಅವರಿಗೆ ಕರೆ ಮಾಡಲಾಗುತ್ತಿದೆ…';
  }

  @override
  String get ringCallingNoName => 'ಕರೆ ಮಾಡಲಾಗುತ್ತಿದೆ…';

  @override
  String get ringConnecting => 'ಸಂಪರ್ಕಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String ringBusyTitle(String name) {
    return '$name ಬೇರೆ ಕರೆಯಲ್ಲಿದ್ದಾರೆ';
  }

  @override
  String get ringBusyBody => 'ಕೆಲವು ನಿಮಿಷಗಳ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String ringRate(int rate) {
    return '$rate/ನಿಮಿಷ, ಕರೆ ಸ್ವೀಕರಿಸಿದಾಗಿನಿಂದ ಶುಲ್ಕ.';
  }

  @override
  String get ringUnavailableTitle => 'ಹೋಸ್ಟ್ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get ringNotCharged => 'ನಿಮಗೆ ಶುಲ್ಕ ವಿಧಿಸಿಲ್ಲ.';

  @override
  String get ringDroppedTitle => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಕಡಿತಗೊಂಡಿತು';

  @override
  String get ringDroppedBody => 'ನಿಮಗೆ ಶುಲ್ಕ ವಿಧಿಸಿಲ್ಲ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get ringOfflineTitle => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ';

  @override
  String ringOfflineBody(String name) {
    return '$name ಅವರಿಗೆ ಕರೆ ಮಾಡಲು ಇಂಟರ್ನೆಟ್‌ಗೆ ಸಂಪರ್ಕಿಸಿ.';
  }

  @override
  String get ringOfflineBodyNoName => 'ಈ ಕರೆ ಮಾಡಲು ಇಂಟರ್ನೆಟ್‌ಗೆ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get ringBackToProfile => 'ಪ್ರೊಫೈಲ್‌ಗೆ ಹಿಂತಿರುಗಿ';

  @override
  String get callMute => 'ಮ್ಯೂಟ್';

  @override
  String get callCancel => 'ಕರೆ ರದ್ದುಮಾಡಿ';

  @override
  String get callSpeaker => 'ಸ್ಪೀಕರ್';

  @override
  String get callVerified => 'ಪರಿಶೀಲಿಸಲಾಗಿದೆ';

  @override
  String callRatingLabel(String rating, int count) {
    return '$count ವಿಮರ್ಶೆಗಳಿಂದ $rating ರೇಟಿಂಗ್';
  }

  @override
  String callPhotoOf(String name) {
    return '$name ಅವರ ಫೋಟೋ';
  }

  @override
  String get incomingVideoCall => 'ಒಳಬರುವ ವೀಡಿಯೊ ಕರೆ…';

  @override
  String get incomingVoiceCall => 'ಒಳಬರುವ ವಾಯ್ಸ್ ಕರೆ…';

  @override
  String incomingRecharged(int amount) {
    final intl.NumberFormat amountNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String amountString = amountNumberFormat.format(amount);

    return '$amountString+ ರೀಚಾರ್ಜ್ ಮಾಡಿದ್ದಾರೆ';
  }

  @override
  String incomingSecondsLeft(int seconds) {
    return 'ಉತ್ತರಿಸಲು $seconds ಸೆ ಬಾಕಿ';
  }

  @override
  String get incomingAutoDeclined => 'ಸ್ವಯಂಚಾಲಿತವಾಗಿ ತಿರಸ್ಕರಿಸಲಾಗಿದೆ';

  @override
  String get incomingMissedBody => 'ನೀವು ಈ ಕರೆ ತಪ್ಪಿಸಿಕೊಂಡಿದ್ದೀರಿ. ಅವರು ಮತ್ತೆ ಕರೆ ಮಾಡಿದರೆ ನಿಮಗೆ ತಿಳಿಸುತ್ತೇವೆ.';

  @override
  String get incomingBackToDashboard => 'ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ಗೆ ಹಿಂತಿರುಗಿ';

  @override
  String get incomingAccepting => 'ಸ್ವೀಕರಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get incomingActionFailed => 'ಏನೋ ತಪ್ಪಾಗಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get callMessage => 'ಸಂದೇಶ';

  @override
  String get callDecline => 'ತಿರಸ್ಕರಿಸಿ';

  @override
  String get callAccept => 'ಸ್ವೀಕರಿಸಿ';

  @override
  String get moderationTitle => 'ನೀತಿ ಉಲ್ಲಂಘನೆಯ ಸಾಧ್ಯತೆ ಪತ್ತೆಯಾಗಿದೆ';

  @override
  String get moderationWarningBody =>
      'ದಯವಿಟ್ಟು ಕರೆಗಳಲ್ಲಿ ಗೌರವದಿಂದ ವರ್ತಿಸಿ. ಇದು ಮುಂದುವರಿದರೆ, ಕರೆ ಕೊನೆಗೊಳ್ಳುತ್ತದೆ ಮತ್ತು ನಿಮ್ಮ ಖಾತೆಯನ್ನು ನಿರ್ಬಂಧಿಸಬಹುದು.';

  @override
  String get moderationOwnCameraBody =>
      'ನಿಮ್ಮ ಕ್ಯಾಮೆರಾವನ್ನು ಫ್ಲ್ಯಾಗ್ ಮಾಡಲಾಗಿದೆ. ದಯವಿಟ್ಟು ಏನು ಕಾಣುತ್ತಿದೆ ಎಂದು ಪರಿಶೀಲಿಸಿ.';

  @override
  String get moderationUnderstand => 'ನನಗೆ ಅರ್ಥವಾಯಿತು';

  @override
  String get moderationTerminatedTitle => 'ನೀತಿ ಉಲ್ಲಂಘನೆಯಿಂದಾಗಿ ಈ ಕರೆಯನ್ನು ಕೊನೆಗೊಳಿಸಲಾಗಿದೆ.';

  @override
  String get moderationTerminatedBody => 'ಇದು ತಪ್ಪು ಎಂದು ನಿಮಗೆ ಅನಿಸಿದರೆ, ಸಹಾಯವನ್ನು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get moderationOk => 'ಸರಿ';

  @override
  String dashGreeting(String name) {
    return 'ನಮಸ್ಕಾರ, $name';
  }

  @override
  String get dashMenu => 'ಮೆನು ತೆರೆಯಿರಿ';

  @override
  String get dashOfflineTitle => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ';

  @override
  String get dashOnlineTitle => 'ನೀವು ಆನ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ';

  @override
  String get dashOnCallTitle => 'ಕರೆಯಲ್ಲಿದ್ದೀರಿ';

  @override
  String get dashOfflineCaption => 'ನೀವು ಲಭ್ಯವಿರುವುದನ್ನು ತೋರಿಸಲು ಆನ್‌ಲೈನ್ ಆಗಿ.';

  @override
  String get dashOnlineCaption => 'ನೀವು ಲಭ್ಯವಿರುವುದು ಇತರ ಬಳಕೆದಾರರಿಗೆ ಕಾಣಿಸುತ್ತದೆ.';

  @override
  String get dashOnCallCaption => 'ನೀವು ಈಗ ಕರೆಯಲ್ಲಿದ್ದೀರಿ.';

  @override
  String get dashMasterSwitch => 'ಆನ್‌ಲೈನ್';

  @override
  String get dashVoiceMode => 'ವಾಯ್ಸ್ ಮೋಡ್';

  @override
  String get dashVideoMode => 'ವೀಡಿಯೊ ಮೋಡ್';

  @override
  String get dashChatMode => 'ಚಾಟ್ ಮೋಡ್';

  @override
  String get dashChannelsHint => 'ಆನ್‌ಲೈನ್ ಆಗಲು ಕನಿಷ್ಠ ವಾಯ್ಸ್ ಅಥವಾ ವೀಡಿಯೊ ಆನ್ ಮಾಡಿ.';

  @override
  String get dashToday => 'ಇಂದು';

  @override
  String get dashDiamondsEarned => 'ಗಳಿಸಿದ ಡೈಮಂಡ್‌ಗಳು';

  @override
  String get dashCallsCompleted => 'ಪೂರ್ಣಗೊಂಡ ಕರೆಗಳು';

  @override
  String get dashTalkTime => 'ಮಾತನಾಡಿದ ಸಮಯ';

  @override
  String get dashMissedCalls => 'ತಪ್ಪಿದ ಕರೆಗಳು';

  @override
  String get dashHealthTitle => 'ಸಂಪರ್ಕದ ಸ್ಥಿತಿ';

  @override
  String get dashHealthSubtitle => 'ನಿಮ್ಮ ಸಾಧನಗಳು ಸಿದ್ಧವಾಗಿವೆ';

  @override
  String get dashHealthSubtitleIssue => 'ಕರೆಗಳನ್ನು ಸ್ವೀಕರಿಸಲು ಕೆಳಗಿನವುಗಳನ್ನು ಸರಿಪಡಿಸಿ';

  @override
  String get dashHealthAllReady => 'ಎಲ್ಲವೂ ಸಿದ್ಧವಾಗಿದೆ';

  @override
  String get dashHealthAttention => 'ಗಮನ ಬೇಕು';

  @override
  String get dashNetwork => 'ನೆಟ್‌ವರ್ಕ್';

  @override
  String get dashMicrophone => 'ಮೈಕ್ರೊಫೋನ್';

  @override
  String get dashCamera => 'ಕ್ಯಾಮೆರಾ';

  @override
  String get dashHealthGood => 'ಉತ್ತಮ';

  @override
  String get dashHealthReady => 'ಸಿದ್ಧ';

  @override
  String get dashHealthNoConnection => 'ಸಂಪರ್ಕವಿಲ್ಲ';

  @override
  String get dashHealthOff => 'ಆಫ್';

  @override
  String get dashLinkCallHistory => 'ಕರೆ ಇತಿಹಾಸ';

  @override
  String get dashLinkEarnings => 'ಗಳಿಕೆ';

  @override
  String get dashLinkProfile => 'ಪ್ರೊಫೈಲ್';

  @override
  String dashAutoOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ಕರೆಗಳು ತಪ್ಪಿದ ನಂತರ ನಿಮ್ಮನ್ನು ಆಫ್‌ಲೈನ್ ಮಾಡಲಾಯಿತು.',
      one: '$count ಕರೆ ತಪ್ಪಿದ ನಂತರ ನಿಮ್ಮನ್ನು ಆಫ್‌ಲೈನ್ ಮಾಡಲಾಯಿತು.',
    );
    return '$_temp0';
  }

  @override
  String get dashLoadError => 'ನಿಮ್ಮ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get dashErrorTitle => 'ಏನೋ ಲೋಡ್ ಆಗಲಿಲ್ಲ';

  @override
  String get dashErrorBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get dashRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get dashSaveError => 'ಆ ಬದಲಾವಣೆಯನ್ನು ಉಳಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get dashBeforeTitle => 'ಆನ್‌ಲೈನ್ ಆಗುವ ಮೊದಲು';

  @override
  String get dashBeforeBody => 'ಕರೆಗಳನ್ನು ಪಡೆಯಲು ಇವುಗಳನ್ನು ಸರಿಪಡಿಸಿ.';

  @override
  String get dashPermissionsLabel => 'ಅನುಮತಿಗಳು';

  @override
  String get dashPermissionsDetail => 'ಕ್ಯಾಮೆರಾ, ಮೈಕ್ರೊಫೋನ್, ಅಧಿಸೂಚನೆಗಳು';

  @override
  String get dashLanguagesLabel => 'ಭಾಷೆಗಳು';

  @override
  String get dashLanguagesDetailEmpty => 'ನೀವು ಮಾತನಾಡುವ ಭಾಷೆಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get dashTermsLabel => 'ನಿಯಮಗಳನ್ನು ಒಪ್ಪಲಾಗಿದೆ';

  @override
  String get dashTermsDetail => 'ಇತ್ತೀಚಿನ ಹೋಸ್ಟ್ ನಿಯಮಗಳನ್ನು ಒಪ್ಪಿ';

  @override
  String get dashDone => 'ಆಯಿತು';

  @override
  String get dashFix => 'ಸರಿಪಡಿಸಿ';

  @override
  String dashFixSemantics(String item) {
    return '$item ಸರಿಪಡಿಸಿ';
  }

  @override
  String get dashClose => 'ಮುಚ್ಚಿ';

  @override
  String get callHistoryTitle => 'ಕರೆ ಇತಿಹಾಸ';

  @override
  String get callHistoryDates => 'ದಿನಾಂಕಗಳನ್ನು ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get callHistoryFilterAll => 'ಎಲ್ಲಾ';

  @override
  String get callHistoryFilterAnswered => 'ಉತ್ತರಿಸಿದ';

  @override
  String get callHistoryFilterMissed => 'ತಪ್ಪಿದ';

  @override
  String get callHistoryFilterRejected => 'ತಿರಸ್ಕರಿಸಿದ';

  @override
  String get callHistoryToday => 'ಇಂದು';

  @override
  String get callHistoryYesterday => 'ನಿನ್ನೆ';

  @override
  String get callHistoryLoadingMore => 'ಇನ್ನಷ್ಟು ಕರೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ…';

  @override
  String get callHistoryOfflineCached => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಕೊನೆಯದಾಗಿ ಉಳಿಸಿದ ಕರೆಗಳನ್ನು ತೋರಿಸಲಾಗುತ್ತಿದೆ.';

  @override
  String get callHistoryEmptyTitle => 'ಇನ್ನೂ ಯಾವುದೇ ಕರೆಗಳಿಲ್ಲ.';

  @override
  String get callHistoryEmptyBody => 'ಕರೆಗಳನ್ನು ಪಡೆಯಲು ಆನ್‌ಲೈನ್ ಆಗಿ.';

  @override
  String get callHistoryEmptyLink => 'ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ಗೆ ಹೋಗಿ';

  @override
  String get callHistoryEmptyFilteredTitle => 'ಈ ಫಿಲ್ಟರ್‌ಗಳಿಗೆ ಯಾವುದೇ ಕರೆ ಹೊಂದಿಕೆಯಾಗುವುದಿಲ್ಲ.';

  @override
  String get callHistoryResetFilters => 'ಫಿಲ್ಟರ್‌ಗಳನ್ನು ಮರುಹೊಂದಿಸಿ';

  @override
  String get callHistoryErrorTitle => 'ನಿಮ್ಮ ಕರೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ';

  @override
  String get callHistoryErrorBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get callHistoryRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get callHistoryQuick7 => '7 ದಿನ';

  @override
  String get callHistoryQuick30 => '30 ದಿನ';

  @override
  String get callHistoryFrom => 'ಇಂದ';

  @override
  String get callHistoryTo => 'ವರೆಗೆ';

  @override
  String get callHistoryApply => 'ಅನ್ವಯಿಸಿ';

  @override
  String get callHistoryReset => 'ಮರುಹೊಂದಿಸಿ';

  @override
  String get callHistoryDay => 'ದಿನ';

  @override
  String get callHistoryMonth => 'ತಿಂಗಳು';

  @override
  String get callHistoryYear => 'ವರ್ಷ';

  @override
  String get callHistoryPickerDone => 'ಆಯಿತು';

  @override
  String get callHistoryDetailDate => 'ದಿನಾಂಕ';

  @override
  String get callHistoryDetailDuration => 'ಅವಧಿ';

  @override
  String get callHistoryDetailType => 'ಕರೆಯ ಪ್ರಕಾರ';

  @override
  String get callHistoryDetailStatus => 'ಸ್ಥಿತಿ';

  @override
  String get callHistoryTypeVideo => 'ವೀಡಿಯೊ';

  @override
  String get callHistoryTypeVoice => 'ವಾಯ್ಸ್';

  @override
  String get callHistoryVideoCall => 'ವೀಡಿಯೊ ಕರೆ';

  @override
  String get callHistoryVoiceCall => 'ವಾಯ್ಸ್ ಕರೆ';

  @override
  String get callHistoryGross => 'ಒಟ್ಟು';

  @override
  String callHistoryCommission(int percent) {
    return 'ಕಮಿಷನ್ ($percent%)';
  }

  @override
  String callHistoryCommissionValue(String amount) {
    return '−$amount';
  }

  @override
  String get callHistoryNet => 'ನಿವ್ವಳ';

  @override
  String callHistoryEarned(String amount) {
    return '+$amount';
  }

  @override
  String callHistoryRowSemantics(String name, String when) {
    return '$name, $when';
  }

  @override
  String callHistoryDurationMs(int minutes, String seconds) {
    return '$minutes ನಿ $seconds ಸೆ';
  }

  @override
  String callHistoryDurationHm(int hours, int minutes) {
    return '$hours ಗಂ $minutes ನಿ';
  }

  @override
  String get inCallMute => 'ಮ್ಯೂಟ್';

  @override
  String get inCallUnmute => 'ಅನ್‌ಮ್ಯೂಟ್';

  @override
  String get inCallMuted => 'ಮ್ಯೂಟ್ ಆಗಿದೆ';

  @override
  String get inCallEndCall => 'ಕರೆ ಕೊನೆಗೊಳಿಸಿ';

  @override
  String inCallRate(int rate) {
    return '-$rate/ನಿಮಿಷ';
  }

  @override
  String get inCallReconnecting => 'ಮರುಸಂಪರ್ಕಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get inCallLoading => 'ಕರೆ ತೆರೆಯಲಾಗುತ್ತಿದೆ';

  @override
  String get inCallLoadFailedTitle => 'ಕರೆ ತೆರೆಯಲು ಆಗಲಿಲ್ಲ';

  @override
  String get inCallLoadFailedBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get inCallRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get inCallLeave => 'ಹೊರಹೋಗಿ';

  @override
  String get videoCallStopVideo => 'ವೀಡಿಯೊ ನಿಲ್ಲಿಸಿ';

  @override
  String get videoCallStartVideo => 'ವೀಡಿಯೊ ಪ್ರಾರಂಭಿಸಿ';

  @override
  String get videoCallChat => 'ಚಾಟ್';

  @override
  String get videoCallFlip => 'ತಿರುಗಿಸಿ';

  @override
  String get videoCallSafety => 'ಸುರಕ್ಷತೆ';

  @override
  String get videoCallSelfPreview => 'ನಿಮ್ಮ ಕ್ಯಾಮೆರಾ';

  @override
  String videoCallRemoteCameraOff(String name) {
    return '$name ಕ್ಯಾಮೆರಾ ಆಫ್ ಮಾಡಿದ್ದಾರೆ';
  }

  @override
  String get videoCallWeakTitle => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ದುರ್ಬಲವಾಗಿದೆ. ಆಡಿಯೊ ಮಾತ್ರಕ್ಕೆ ಬದಲಿಸುವುದೇ?';

  @override
  String get videoCallSwitchAudio => 'ವಾಯ್ಸ್‌ಗೆ ಬದಲಿಸಿ';

  @override
  String get videoCallKeepVideo => 'ವೀಡಿಯೊ ಇರಲಿ';

  @override
  String videoCallFaceHiddenTitle(String name) {
    return '$name ಅವರ ಮುಖ ಕಾಣುತ್ತಿಲ್ಲ';
  }

  @override
  String videoCallFaceHiddenBody(String name) {
    return '$name ಮತ್ತೆ ಕಾಣುವವರೆಗೆ ವೀಡಿಯೊ ಮಸುಕಾಗಿರುತ್ತದೆ.';
  }

  @override
  String videoCallOwnFaceHidden(String name) {
    return 'ನಿಮ್ಮ ಮುಖ ಕಾಣುತ್ತಿಲ್ಲ. ನೀವು ಮತ್ತೆ ಕಾಣುವವರೆಗೆ $name ಅವರಿಗೆ ಮಸುಕಾದ ವೀಡಿಯೊ ಕಾಣುತ್ತದೆ.';
  }

  @override
  String videoCallScreenRecording(String name) {
    return 'ಸ್ಕ್ರೀನ್ ರೆಕಾರ್ಡಿಂಗ್ ಆನ್ ಆಗಿದೆ. ದಯವಿಟ್ಟು $name ಅವರ ಗೌಪ್ಯತೆಯನ್ನು ಗೌರವಿಸಿ.';
  }

  @override
  String get videoCallShieldTitle => 'ಸುರಕ್ಷಿತವಾಗಿರಿ';

  @override
  String get videoCallReportBlock => 'ವರದಿ ಮಾಡಿ ಅಥವಾ ನಿರ್ಬಂಧಿಸಿ';

  @override
  String get videoCallSafetyTips => 'ಸುರಕ್ಷತಾ ಸಲಹೆಗಳು';

  @override
  String videoCallChatTitle(String name) {
    return '$name ಅವರೊಂದಿಗೆ ಚಾಟ್';
  }

  @override
  String get videoCallChatHint => 'ಸಂದೇಶ ಟೈಪ್ ಮಾಡಿ';

  @override
  String get videoCallChatSend => 'ಕಳುಹಿಸಿ';

  @override
  String get videoCallChatClose => 'ಮುಚ್ಚಿ';

  @override
  String get videoCallChatError => 'ಚಾಟ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get videoCallChatRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get videoCallChatSendFailed => 'ಸಂದೇಶ ಕಳುಹಿಸಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get voiceCallBluetooth => 'ಬ್ಲೂಟೂತ್ ಹೆಡ್‌ಸೆಟ್';

  @override
  String voiceCallHostMuted(String name) {
    return '$name ತಮ್ಮ ಮೈಕ್ ಮ್ಯೂಟ್ ಮಾಡಿದ್ದಾರೆ';
  }

  @override
  String get lowBalanceBannerRunningLow => 'ಡೈಮಂಡ್‌ಗಳು ಕಡಿಮೆಯಾಗುತ್ತಿವೆ.';

  @override
  String get lowBalanceBannerAdd => 'ಸೇರಿಸಿ';

  @override
  String lowBalanceBannerEndsIn(String time) {
    return 'ನೀವು ಡೈಮಂಡ್ ಸೇರಿಸದಿದ್ದರೆ ನಿಮ್ಮ ಕರೆ $time ರಲ್ಲಿ ಕೊನೆಗೊಳ್ಳುತ್ತದೆ.';
  }

  @override
  String callHistoryTimeDuration(String time, String duration) {
    return '$time · $duration';
  }

  @override
  String callHistoryDateTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String get callHistoryDateHint => 'DD / MM / YYYY';

  @override
  String get paymentSuccessTitle => 'ಪಾವತಿ ಯಶಸ್ವಿಯಾಗಿದೆ';

  @override
  String paymentAmountAdded(String amount) {
    return '+$amount ಸೇರಿಸಲಾಗಿದೆ';
  }

  @override
  String paymentBonusDiamonds(String bonus) {
    return '$bonus ಬೋನಸ್ ಡೈಮಂಡ್‌ಗಳು ಸೇರಿವೆ';
  }

  @override
  String get paymentNewBalanceLabel => 'ಹೊಸ ಬ್ಯಾಲೆನ್ಸ್';

  @override
  String get paymentOrderIdLabel => 'ಆರ್ಡರ್ ID';

  @override
  String get paymentContinue => 'ಮುಂದುವರಿಸಿ';

  @override
  String get paymentViewReceipt => 'ರಸೀದಿ ನೋಡಿ';

  @override
  String get paymentPendingTitle => 'ಪಾವತಿ ಪ್ರಕ್ರಿಯೆಯಲ್ಲಿದೆ…';

  @override
  String get paymentPendingBody => 'ನಿಮ್ಮ ಬ್ಯಾಂಕ್‌ನ ದೃಢೀಕರಣಕ್ಕಾಗಿ ಕಾಯುತ್ತಿದ್ದೇವೆ.';

  @override
  String get paymentCheckStatus => 'ಸ್ಥಿತಿ ಪರಿಶೀಲಿಸಿ';

  @override
  String get paymentBackToApp => 'ಆ್ಯಪ್‌ಗೆ ಹಿಂತಿರುಗಿ';

  @override
  String get paymentFailedTitle => 'ಆ ಪಾವತಿ ಯಶಸ್ವಿಯಾಗಲಿಲ್ಲ.';

  @override
  String get paymentReasonDeclined => 'ನಿಮ್ಮ ಕಾರ್ಡ್ ಅಥವಾ ಖಾತೆ ಪಾವತಿಯನ್ನು ತಿರಸ್ಕರಿಸಿದೆ.';

  @override
  String get paymentReasonFunds => 'ಖಾತೆಯಲ್ಲಿ ಸಾಕಷ್ಟು ಹಣ ಇರಲಿಲ್ಲ.';

  @override
  String get paymentReasonStore => 'ಸ್ಟೋರ್‌ನಲ್ಲಿ ಸಮಸ್ಯೆಯಾಗಿದೆ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get paymentReasonTimeout => 'ಪಾವತಿ ದೃಢೀಕರಣಕ್ಕೆ ತುಂಬಾ ಸಮಯ ಹಿಡಿಯಿತು.';

  @override
  String get paymentFailureNote => 'ಯಾವುದೇ ಹಣ ಕಡಿತವಾಗಿದ್ದರೆ, ಅದು 5 ರಿಂದ 7 ಕೆಲಸದ ದಿನಗಳಲ್ಲಿ ತಾನಾಗಿಯೇ ಹಿಂತಿರುಗುತ್ತದೆ.';

  @override
  String get paymentTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get paymentChooseAnotherBundle => 'ಬೇರೆ ಬಂಡಲ್ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get paymentContactSupport => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get paymentCompactFailedTitle => 'ಪಾವತಿ ಆಗಲಿಲ್ಲ';

  @override
  String get paymentCompactDeclinedBody => 'ನಿಮ್ಮ ಕಾರ್ಡ್ ಅನ್ನು ತಿರಸ್ಕರಿಸಲಾಗಿದೆ.';

  @override
  String paymentCompactSuccessBody(String balance) {
    return 'ಹೊಸ ಬ್ಯಾಲೆನ್ಸ್ $balance. ಮಾತನಾಡುತ್ತಿರಿ!';
  }

  @override
  String get paymentCompactPendingBody => 'ನಿಮ್ಮ ಬ್ಯಾಂಕ್‌ನ ದೃಢೀಕರಣಕ್ಕಾಗಿ ಕಾಯುತ್ತಿದ್ದೇವೆ.';

  @override
  String get paymentCompactContinueCall => 'ಕರೆ ಮುಂದುವರಿಸಿ';

  @override
  String get paymentCompactBackToCall => 'ಕರೆಗೆ ಹಿಂತಿರುಗಿ';

  @override
  String get paymentLoading => 'ನಿಮ್ಮ ಪಾವತಿಯನ್ನು ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get paymentLoadErrorTitle => 'ಈ ಪಾವತಿಯನ್ನು ಪರಿಶೀಲಿಸಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get paymentLoadErrorBody => 'ನಿಮ್ಮ ಡೈಮಂಡ್‌ಗಳು ಸುರಕ್ಷಿತವಾಗಿವೆ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get endedCallEnded => 'ಕರೆ ಕೊನೆಗೊಂಡಿತು';

  @override
  String get endedDuration => 'ಅವಧಿ';

  @override
  String get endedSpent => 'ಖರ್ಚು';

  @override
  String get endedGrossEarned => 'ಒಟ್ಟು ಗಳಿಕೆ';

  @override
  String endedCommission(int percent) {
    return 'ಕಮಿಷನ್ ($percent%)';
  }

  @override
  String get endedNetCredited => 'ನಿವ್ವಳ ಜಮೆ';

  @override
  String get endedHowWasCall => 'ನಿಮ್ಮ ಕರೆ ಹೇಗಿತ್ತು?';

  @override
  String get endedTagFriendly => 'ಸ್ನೇಹಪರ';

  @override
  String get endedTagGreatVoice => 'ಅದ್ಭುತ ಧ್ವನಿ';

  @override
  String get endedTagPolite => 'ವಿನಯಶೀಲ';

  @override
  String get endedCommentPlaceholder => 'ಕಾಮೆಂಟ್ ಸೇರಿಸಿ (ಐಚ್ಛಿಕ)';

  @override
  String get endedAddFriend => 'ಸ್ನೇಹಿತರಾಗಿ ಸೇರಿಸಿ';

  @override
  String get endedAddedFriend => 'ಸ್ನೇಹಿತರಾಗಿ ಸೇರಿಸಲಾಗಿದೆ';

  @override
  String get endedAddToFavorites => 'ಮೆಚ್ಚಿನವುಗಳಿಗೆ ಸೇರಿಸಿ';

  @override
  String get endedInFavorites => 'ಮೆಚ್ಚಿನವುಗಳಲ್ಲಿದೆ';

  @override
  String get endedWantToReport => 'ಏನಾದರೂ ವರದಿ ಮಾಡಬೇಕೇ?';

  @override
  String get endedReport => 'ವರದಿ ಮಾಡಿ';

  @override
  String get endedSubmit => 'ಸಲ್ಲಿಸಿ';

  @override
  String get endedSkip => 'ಬಿಟ್ಟುಬಿಡಿ';

  @override
  String get endedDone => 'ಆಯಿತು';

  @override
  String get endedOfflineBanner => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get endedErrorBanner => 'ನಿಮ್ಮ ರೇಟಿಂಗ್ ಕಳುಹಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get endedClose => 'ಮುಚ್ಚಿ';

  @override
  String get endedRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get endedLoading => 'ನಿಮ್ಮ ಕರೆಯ ಸಾರಾಂಶ ಲೋಡ್ ಆಗುತ್ತಿದೆ…';

  @override
  String get endedLoadErrorTitle => 'ಈ ಕರೆಯನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get endedLoadErrorBody => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ ಅಥವಾ ಆ್ಯಪ್‌ಗೆ ಹಿಂತಿರುಗಿ.';

  @override
  String endedStarLabel(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '$stars ಸ್ಟಾರ್‌ಗಳು', one: '1 ಸ್ಟಾರ್');
    return '$_temp0';
  }

  @override
  String get storeTabTitle => 'ವಾಲೆಟ್';

  @override
  String get storePushedTitle => 'ರೀಚಾರ್ಜ್';

  @override
  String get storeBalanceLabel => 'ನಿಮ್ಮ ಬ್ಯಾಲೆನ್ಸ್';

  @override
  String get storeHistory => 'ಇತಿಹಾಸ';

  @override
  String get storeChooseBundle => 'ಬಂಡಲ್ ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get storeStarter => 'ಸ್ಟಾರ್ಟರ್';

  @override
  String storeBonusPercent(int percent) {
    return '+$percent% ಬೋನಸ್';
  }

  @override
  String get storeVip => 'VIP';

  @override
  String get storeSecurityNotice => 'ಪಾವತಿಗಳನ್ನು Razorpay ಮೂಲಕ ಸುರಕ್ಷಿತವಾಗಿ ಪ್ರಕ್ರಿಯೆಗೊಳಿಸಲಾಗುತ್ತದೆ.';

  @override
  String get storeNegativeBalance =>
      'ರೀಫಂಡ್‌ನಿಂದಾಗಿ ನಿಮ್ಮ ಬ್ಯಾಲೆನ್ಸ್ ಶೂನ್ಯಕ್ಕಿಂತ ಕಡಿಮೆ ಇದೆ. ಮುಂದುವರಿಸಲು ಡೈಮಂಡ್ ಸೇರಿಸಿ.';

  @override
  String get storeOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get storeFailedTitle => 'ಬೆಲೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get storeFailedBody => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get storeRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get storeProcessing => 'ಪ್ರಕ್ರಿಯೆಯಲ್ಲಿದೆ…';

  @override
  String get storePurchaseFailed => 'ಆ ಖರೀದಿ ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String storeBundleLabel(String diamonds, String price) {
    return '$price ಗೆ $diamonds ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String get storeLoading => 'ಬೆಲೆಗಳು ಲೋಡ್ ಆಗುತ್ತಿವೆ…';

  @override
  String get txTitle => 'ವಹಿವಾಟು ಇತಿಹಾಸ';

  @override
  String get txExport => 'ನನ್ನ ರಸೀದಿಗಳನ್ನು ಇಮೇಲ್ ಮಾಡಿ';

  @override
  String get txExported => 'ರಸೀದಿಗಳನ್ನು ನಿಮ್ಮ ಇಮೇಲ್‌ಗೆ ಕಳುಹಿಸಲಾಗಿದೆ';

  @override
  String get txExportFailed => 'ನಿಮ್ಮ ರಸೀದಿಗಳನ್ನು ಕಳುಹಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get txTabAll => 'ಎಲ್ಲಾ';

  @override
  String get txTabPurchases => 'ಖರೀದಿಗಳು';

  @override
  String get txFilterAllTypes => 'ಎಲ್ಲಾ ಪ್ರಕಾರಗಳು';

  @override
  String get txFilterRecharges => 'ರೀಚಾರ್ಜ್‌ಗಳು';

  @override
  String get txFilterCalls => 'ಕರೆಗಳು';

  @override
  String get txFilterChat => 'ಚಾಟ್';

  @override
  String get txFilterAll => 'ಎಲ್ಲಾ';

  @override
  String get txStatusSuccess => 'ಯಶಸ್ವಿ';

  @override
  String get txStatusPending => 'ಬಾಕಿ';

  @override
  String get txStatusFailed => 'ವಿಫಲ';

  @override
  String get txRecharge => 'ರೀಚಾರ್ಜ್';

  @override
  String txCallWith(String name) {
    return '$name ಅವರೊಂದಿಗೆ ಕರೆ';
  }

  @override
  String txChatWith(String name) {
    return '$name ಅವರೊಂದಿಗೆ ಚಾಟ್';
  }

  @override
  String txMinutes(String duration) {
    return '$duration ನಿಮಿಷ';
  }

  @override
  String txMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ಸಂದೇಶಗಳು', one: '1 ಸಂದೇಶ');
    return '$_temp0';
  }

  @override
  String get txDiamonds => 'ಡೈಮಂಡ್‌ಗಳು';

  @override
  String get txEmptyTitle => 'ಇನ್ನೂ ಯಾವುದೇ ವಹಿವಾಟುಗಳಿಲ್ಲ.';

  @override
  String get txEmptyBody => 'ರೀಚಾರ್ಜ್‌ಗಳು, ಕರೆಗಳು ಮತ್ತು ಚಾಟ್‌ಗಳು ಇಲ್ಲಿ ಕಾಣುತ್ತವೆ.';

  @override
  String get txErrorTitle => 'ನಿಮ್ಮ ಇತಿಹಾಸವನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get txErrorBody => 'ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get txRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get txLoading => 'ನಿಮ್ಮ ವಹಿವಾಟುಗಳು ಲೋಡ್ ಆಗುತ್ತಿವೆ…';

  @override
  String get txLoadingMore => 'ಇನ್ನಷ್ಟು ಲೋಡ್ ಆಗುತ್ತಿದೆ…';

  @override
  String get txClose => 'ಮುಚ್ಚಿ';

  @override
  String get txReceipt => 'ರಸೀದಿ';

  @override
  String get txPaymentPending => 'ಪಾವತಿ ಬಾಕಿ ಇದೆ';

  @override
  String get txCallDetails => 'ಕರೆಯ ವಿವರಗಳು';

  @override
  String get txBundle => 'ಬಂಡಲ್';

  @override
  String txBundleBonus(String diamonds, String bonus) {
    return '$diamonds + $bonus ಬೋನಸ್';
  }

  @override
  String get txAmountPaid => 'ಪಾವತಿಸಿದ ಮೊತ್ತ';

  @override
  String get txPaymentMethod => 'ಪಾವತಿ ವಿಧಾನ';

  @override
  String get txStatus => 'ಸ್ಥಿತಿ';

  @override
  String get txOrderId => 'ಆರ್ಡರ್ ID';

  @override
  String get txInvoice => 'ಇನ್‌ವಾಯ್ಸ್';

  @override
  String get txDownloadPdf => 'PDF ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ';

  @override
  String get txPaymentIssue => 'ಪಾವತಿ ಸಮಸ್ಯೆಯೇ?';

  @override
  String get txCheckStatus => 'ಸ್ಥಿತಿ ಪರಿಶೀಲಿಸಿ';

  @override
  String get txHost => 'ಹೋಸ್ಟ್';

  @override
  String get txType => 'ಪ್ರಕಾರ';

  @override
  String get txVideoCall => 'ವೀಡಿಯೊ ಕರೆ';

  @override
  String get txVoiceCall => 'ವಾಯ್ಸ್ ಕರೆ';

  @override
  String get txDuration => 'ಅವಧಿ';

  @override
  String get txRate => 'ದರ';

  @override
  String txRateValue(String rate) {
    return '$rate / ನಿಮಿಷ';
  }

  @override
  String get txCharged => 'ಶುಲ್ಕ';

  @override
  String get txChargeNote => 'ಶುಲ್ಕದ ವರದಿ ನಂತರ ಬರುತ್ತದೆ.';

  @override
  String txRowLabel(String title, String amount, String time) {
    return '$title, $amount ಡೈಮಂಡ್‌ಗಳು, $time';
  }

  @override
  String get lowBalanceRunningLow => 'ಡೈಮಂಡ್‌ಗಳು ಕಡಿಮೆಯಾಗುತ್ತಿವೆ.';

  @override
  String get lowBalanceAdd => 'ಸೇರಿಸಿ';

  @override
  String lowBalanceGrace(String time) {
    return 'ಬ್ಯಾಲೆನ್ಸ್ 0 ಆಗಿದೆ. ನೀವು ಡೈಮಂಡ್ ಸೇರಿಸದಿದ್ದರೆ ನಿಮ್ಮ ಕರೆ $time ರಲ್ಲಿ ಕೊನೆಗೊಳ್ಳುತ್ತದೆ.';
  }

  @override
  String get lowBalanceTitle => 'ಮಾತನಾಡುತ್ತಿರಲು ಡೈಮಂಡ್ ಸೇರಿಸಿ';

  @override
  String lowBalanceMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'ನಿಮಗೆ ಸುಮಾರು $minutes ನಿಮಿಷಗಳು ಉಳಿದಿವೆ.',
      one: 'ನಿಮಗೆ ಸುಮಾರು 1 ನಿಮಿಷ ಉಳಿದಿದೆ.',
      zero: 'ನಿಮಗೆ ಒಂದು ನಿಮಿಷಕ್ಕಿಂತ ಕಡಿಮೆ ಉಳಿದಿದೆ.',
    );
    return '$_temp0';
  }

  @override
  String get lowBalanceFailed => 'ಆ ಪಾವತಿ ಯಶಸ್ವಿಯಾಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get lowBalanceSeeAll => 'ಎಲ್ಲಾ ಬಂಡಲ್‌ಗಳನ್ನು ನೋಡಿ';

  @override
  String lowBalanceAdded(String diamonds) {
    return '+$diamonds ಡೈಮಂಡ್‌ಗಳನ್ನು ಸೇರಿಸಲಾಗಿದೆ';
  }

  @override
  String get inCallSafety => 'ಸುರಕ್ಷತೆ';

  @override
  String get inCallStopVideo => 'ವೀಡಿಯೊ ನಿಲ್ಲಿಸಿ';

  @override
  String get inCallStartVideo => 'ವೀಡಿಯೊ ಪ್ರಾರಂಭಿಸಿ';

  @override
  String get inCallChat => 'ಚಾಟ್';

  @override
  String get inCallFlip => 'ತಿರುಗಿಸಿ';

  @override
  String get inCallSpeaker => 'ಸ್ಪೀಕರ್';

  @override
  String inCallRemoteCameraOff(String name) {
    return '$name ಕ್ಯಾಮೆರಾ ಆಫ್ ಮಾಡಿದ್ದಾರೆ';
  }

  @override
  String get inCallWeakTitle => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ದುರ್ಬಲವಾಗಿದೆ. ವೀಡಿಯೊ ಸ್ವಲ್ಪ ಹೊತ್ತು ನಿಲ್ಲಬಹುದು.';

  @override
  String get inCallWeakOk => 'ಸರಿ';

  @override
  String inCallRecording(String name) {
    return 'ಸ್ಕ್ರೀನ್ ರೆಕಾರ್ಡಿಂಗ್ ಆನ್ ಆಗಿದೆ. ದಯವಿಟ್ಟು $name ಅವರ ಗೌಪ್ಯತೆಯನ್ನು ಗೌರವಿಸಿ.';
  }

  @override
  String inCallOwnFaceHidden(String name) {
    return 'ನಿಮ್ಮ ಮುಖ ಕಾಣುತ್ತಿಲ್ಲ. ನೀವು ಮತ್ತೆ ಕಾಣುವವರೆಗೆ $name ಅವರಿಗೆ ಮಸುಕಾದ ವೀಡಿಯೊ ಕಾಣುತ್ತದೆ.';
  }

  @override
  String inCallFaceHiddenTitle(String name) {
    return '$name ಅವರ ಮುಖ ಕಾಣುತ್ತಿಲ್ಲ';
  }

  @override
  String inCallFaceHiddenBody(String name) {
    return '$name ಮತ್ತೆ ಕಾಣುವವರೆಗೆ ವೀಡಿಯೊ ಮಸುಕಾಗಿರುತ್ತದೆ.';
  }

  @override
  String get inCallStaySafe => 'ಸುರಕ್ಷಿತವಾಗಿರಿ';

  @override
  String get inCallReportBlock => 'ವರದಿ ಮಾಡಿ ಅಥವಾ ನಿರ್ಬಂಧಿಸಿ';

  @override
  String get inCallSafetyTips => 'ಸುರಕ್ಷತಾ ಸಲಹೆಗಳು';

  @override
  String inCallChatWith(String name) {
    return '$name ಅವರೊಂದಿಗೆ ಚಾಟ್';
  }

  @override
  String get inCallTypeMessage => 'ಸಂದೇಶ ಟೈಪ್ ಮಾಡಿ';

  @override
  String get inCallSend => 'ಕಳುಹಿಸಿ';

  @override
  String get inCallClose => 'ಮುಚ್ಚಿ';

  @override
  String inCallHostMuted(String name) {
    return '$name ತಮ್ಮ ಮೈಕ್ ಮ್ಯೂಟ್ ಮಾಡಿದ್ದಾರೆ';
  }

  @override
  String get inCallBluetooth => 'ಬ್ಲೂಟೂತ್ ಹೆಡ್‌ಸೆಟ್';

  @override
  String get inCallBrand => 'Dilki';

  @override
  String get inCallEnding => 'ಕರೆ ಕೊನೆಗೊಳಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String inCallGrace(String time) {
    return 'ನೀವು ಡೈಮಂಡ್ ಸೇರಿಸದಿದ್ದರೆ ನಿಮ್ಮ ಕರೆ $time ರಲ್ಲಿ ಕೊನೆಗೊಳ್ಳುತ್ತದೆ.';
  }

  @override
  String get hostProfileTitle => 'ನನ್ನ ಪ್ರೊಫೈಲ್';

  @override
  String get hostProfileSave => 'ಉಳಿಸಿ';

  @override
  String get hostProfileSaved => 'ಉಳಿಸಲಾಗಿದೆ';

  @override
  String get hostProfileSaveError => 'ನಿಮ್ಮ ಬದಲಾವಣೆಗಳನ್ನು ಉಳಿಸಲು ಆಗಲಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get hostProfileGreeting => 'ಶುಭಾಶಯ';

  @override
  String get hostProfileGreetingHint => 'ಕರೆ ಮಾಡುವವರಿಗೆ ನಮಸ್ಕಾರ ಹೇಳಿ';

  @override
  String get hostProfileLimit => 'ಇದೇ ಮಿತಿ';

  @override
  String get hostProfileLanguages => 'ಭಾಷೆಗಳು';

  @override
  String get hostProfileEdit => 'ಬದಲಿಸಿ';

  @override
  String get hostProfileAddCover => 'ಕವರ್ ಫೋಟೋ ಸೇರಿಸಿ';

  @override
  String get hostProfileChange => 'ಬದಲಿಸಿ';

  @override
  String hostProfileUploading(int percent) {
    return 'ಅಪ್‌ಲೋಡ್ ಆಗುತ್ತಿದೆ… $percent%';
  }

  @override
  String get hostProfileUnderReview => 'ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ';

  @override
  String get hostProfileCoverRejected => 'ಈ ಫೋಟೋವನ್ನು ಬಳಸಲು ಸಾಧ್ಯವಿಲ್ಲ.';

  @override
  String get hostProfileCoverRejectedHint => 'ಬೇರೊಂದನ್ನು ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get hostProfileAccountSettings => 'ಖಾತೆ ಸೆಟ್ಟಿಂಗ್‌ಗಳು';

  @override
  String get hostProfileSwitchUser => 'ಬಳಕೆದಾರ ವೀಕ್ಷಣೆಗೆ ಬದಲಿಸಿ';

  @override
  String get hostProfileUnsavedTitle => 'ನಿಮ್ಮ ಬದಲಾವಣೆಗಳನ್ನು ಉಳಿಸುವುದೇ?';

  @override
  String get hostProfileUnsavedBody => 'ನೀವು ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಬದಲಿಸಿದ್ದೀರಿ. ಹೊರಡುವ ಮೊದಲು ಉಳಿಸುವುದೇ?';

  @override
  String get hostProfileDiscard => 'ತ್ಯಜಿಸಿ';

  @override
  String get hostProfileLoadError => 'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get hostProfileRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get blockedTitle => 'ನಿರ್ಬಂಧಿಸಿದ ಬಳಕೆದಾರರು';

  @override
  String blockedSince(String date) {
    return '$date ರಂದು ನಿರ್ಬಂಧಿಸಲಾಗಿದೆ';
  }

  @override
  String get blockedUnblock => 'ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡಿ';

  @override
  String blockedUnblockLabel(String name) {
    return '$name ಅವರನ್ನು ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡಿ';
  }

  @override
  String get blockedNote =>
      'ನಿರ್ಬಂಧಿಸಿದವರು ನಿಮಗೆ ಕರೆ ಅಥವಾ ಸಂದೇಶ ಮಾಡಲು ಸಾಧ್ಯವಿಲ್ಲ, ಮತ್ತು ಆ್ಯಪ್‌ನಲ್ಲಿ ನಿಮಗೆ ಅವರು ಕಾಣುವುದಿಲ್ಲ.';

  @override
  String get blockedEmptyTitle => 'ನೀವು ಯಾರನ್ನೂ ನಿರ್ಬಂಧಿಸಿಲ್ಲ.';

  @override
  String get blockedEmptyBody => 'ನೀವು ನಿರ್ಬಂಧಿಸುವವರು ಇಲ್ಲಿ ಕಾಣುತ್ತಾರೆ.';

  @override
  String get blockedErrorTitle => 'ಈ ಪಟ್ಟಿಯನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get blockedErrorBody => 'ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get blockedOfflineTitle => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ.';

  @override
  String get blockedOfflineBody => 'ನೀವು ಯಾರನ್ನು ನಿರ್ಬಂಧಿಸಿದ್ದೀರಿ ಎಂದು ನೋಡಲು ಇಂಟರ್ನೆಟ್‌ಗೆ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get blockedRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get blockedLoading => 'ನಿರ್ಬಂಧಿಸಿದ ಬಳಕೆದಾರರನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ';

  @override
  String blockedConfirmTitle(String name) {
    return '$name ಅವರನ್ನು ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡುವುದೇ?';
  }

  @override
  String get blockedConfirmBody => 'ಅವರು ಮತ್ತೆ ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ನೋಡಬಹುದು, ನಿಮಗೆ ಕರೆ ಮತ್ತು ಸಂದೇಶ ಮಾಡಬಹುದು.';

  @override
  String get blockedCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String blockedDone(String name) {
    return '$name ಅವರನ್ನು ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡಲಾಗಿದೆ';
  }

  @override
  String blockedFailed(String name) {
    return '$name ಅವರನ್ನು ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';
  }

  @override
  String blockedFailedOffline(String name) {
    return 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. $name ಅವರನ್ನು ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡಲು ಸಂಪರ್ಕಿಸಿ.';
  }

  @override
  String get safetyTitle => 'ಸುರಕ್ಷತಾ ಕೇಂದ್ರ';

  @override
  String get safetyHeroTitle => 'ನಿಮ್ಮ ಸುರಕ್ಷತೆಯೇ ಮೊದಲು';

  @override
  String get safetyHeroBody => 'ಸಲಹೆಗಳು, ಉಪಕರಣಗಳು ಮತ್ತು ಏನಾದರೂ ತಪ್ಪಾದರೆ ಸಹಾಯ.';

  @override
  String get safetyTipsLabel => 'ಸುರಕ್ಷತಾ ಸಲಹೆಗಳು';

  @override
  String get safetyTipPrivateTitle => 'ವೈಯಕ್ತಿಕ ವಿವರಗಳನ್ನು ಗೌಪ್ಯವಾಗಿಡಿ';

  @override
  String get safetyTipPrivateBody => 'ನಿಮ್ಮ ಫೋನ್ ಸಂಖ್ಯೆ, ವಿಳಾಸ, OTP ಅಥವಾ ಬ್ಯಾಂಕ್ ವಿವರಗಳನ್ನು ಎಂದಿಗೂ ಹಂಚಿಕೊಳ್ಳಬೇಡಿ.';

  @override
  String get safetyTipMoneyTitle => 'ಎಂದಿಗೂ ಹಣ ಕಳುಹಿಸಬೇಡಿ';

  @override
  String get safetyTipMoneyBody => 'Dilki ಸಿಬ್ಬಂದಿ ಮತ್ತು ಹೋಸ್ಟ್‌ಗಳು ನಿಮ್ಮಿಂದ ಎಂದಿಗೂ ಹಣ ಅಥವಾ ಗಿಫ್ಟ್ ಕಾರ್ಡ್ ಕೇಳುವುದಿಲ್ಲ.';

  @override
  String get safetyTipStayTitle => 'Dilki ನಲ್ಲೇ ಇರಿ';

  @override
  String get safetyTipStayBody => 'ಬೇರೆ ಆ್ಯಪ್‌ಗಳಿಗೆ ಹೋಗಬೇಡಿ. ನಾವು ನಿಮ್ಮನ್ನು ಇಲ್ಲಿ ಮಾತ್ರ ರಕ್ಷಿಸಬಹುದು.';

  @override
  String get safetyTipScamsTitle => 'ವಂಚನೆಗಳನ್ನು ಗುರುತಿಸಿ';

  @override
  String get safetyTipScamsBody => 'ಲಿಂಕ್‌ಗಳು, ತುರ್ತು ವಿನಂತಿಗಳು ಅಥವಾ ತುಂಬಾ ಒಳ್ಳೆಯದೆನಿಸುವ ಆಫರ್‌ಗಳ ಬಗ್ಗೆ ಎಚ್ಚರವಿರಲಿ.';

  @override
  String get safetyProtectLabel => 'ನಾವು ನಿಮ್ಮನ್ನು ಹೇಗೆ ರಕ್ಷಿಸುತ್ತೇವೆ';

  @override
  String get safetyProtectVerifiedTitle => 'ಪರಿಶೀಲಿತ ಹೋಸ್ಟ್‌ಗಳು';

  @override
  String get safetyProtectVerifiedBody =>
      'ಪ್ರತಿ ಹೋಸ್ಟ್ ಕರೆಗಳನ್ನು ಸ್ವೀಕರಿಸುವ ಮೊದಲು ವೀಡಿಯೊ ಪರಿಶೀಲನೆಯಲ್ಲಿ ಉತ್ತೀರ್ಣರಾಗುತ್ತಾರೆ.';

  @override
  String get safetyProtectContactTitle => 'ಸಂಪರ್ಕ ವಿವರಗಳು ಮರೆಯಾಗಿರುತ್ತವೆ';

  @override
  String get safetyProtectContactBody => 'ಚಾಟ್‌ನಲ್ಲಿನ ಫೋನ್ ಸಂಖ್ಯೆ ಮತ್ತು ಇಮೇಲ್‌ಗಳು ತಾನಾಗಿಯೇ ಮರೆಯಾಗುತ್ತವೆ.';

  @override
  String get safetyProtectModeratedTitle => 'ಕರೆಗಳನ್ನು ಮೇಲ್ವಿಚಾರಣೆ ಮಾಡಲಾಗುತ್ತದೆ';

  @override
  String get safetyProtectModeratedBody => 'ನಮ್ಮ ನಿಯಮಗಳನ್ನು ಮುರಿಯುವ ಕರೆಗಳನ್ನು ನಾವು ಮಸುಕುಗೊಳಿಸಿ ಕೊನೆಗೊಳಿಸುತ್ತೇವೆ.';

  @override
  String get safetyReportLabel => 'ವರದಿ ಮತ್ತು ನಿರ್ಬಂಧ';

  @override
  String get safetyHowToReport => 'ಯಾರನ್ನಾದರೂ ವರದಿ ಮಾಡುವುದು ಹೇಗೆ';

  @override
  String get safetyBlockedUsers => 'ನಿರ್ಬಂಧಿಸಿದ ಬಳಕೆದಾರರು';

  @override
  String get safetyGuidelines => 'ಸಮುದಾಯ ಮಾರ್ಗಸೂಚಿಗಳು';

  @override
  String safetyEmergencyLabel(String region) {
    return 'ತುರ್ತು ಸಹಾಯ ($region)';
  }

  @override
  String safetyCallHelpline(String label, String number) {
    return '$label ಗೆ ಕರೆ ಮಾಡಿ, $number';
  }

  @override
  String get safetyAdultsOnly => 'Dilki 18+ ವಯಸ್ಕರಿಗೆ ಮಾತ್ರ.';

  @override
  String get safetyHelplinesLoading => 'ಸಹಾಯವಾಣಿಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ';

  @override
  String get safetyHelplinesError => 'ಸಹಾಯವಾಣಿಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get safetyHelplinesOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಸಹಾಯವಾಣಿಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get safetyRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get safetyReportEmergency => 'ತುರ್ತು ಪರಿಸ್ಥಿತಿಯನ್ನು ವರದಿ ಮಾಡಿ';

  @override
  String get safetyDangerTitle => 'ನೀವು ಈಗ ಅಪಾಯದಲ್ಲಿದ್ದೀರಾ?';

  @override
  String safetyDangerBody(String number) {
    return 'ಮೊದಲು $number ಗೆ ಕರೆ ಮಾಡಿ. ನಂತರ ಏನಾಯಿತು ಎಂದು ನಮಗೆ ತಿಳಿಸಿ, ನಮ್ಮ ಸುರಕ್ಷತಾ ತಂಡ ತಕ್ಷಣ ಕ್ರಮ ಕೈಗೊಳ್ಳುತ್ತದೆ.';
  }

  @override
  String get safetyDangerBodyNoNumber =>
      'ಮೊದಲು ನಿಮ್ಮ ಸ್ಥಳೀಯ ತುರ್ತು ಸಂಖ್ಯೆಗೆ ಕರೆ ಮಾಡಿ. ನಂತರ ಏನಾಯಿತು ಎಂದು ನಮಗೆ ತಿಳಿಸಿ, ನಮ್ಮ ಸುರಕ್ಷತಾ ತಂಡ ತಕ್ಷಣ ಕ್ರಮ ಕೈಗೊಳ್ಳುತ್ತದೆ.';

  @override
  String safetyCallNumber(String number) {
    return '$number ಗೆ ಕರೆ ಮಾಡಿ';
  }

  @override
  String get safetyReportToDilki => 'Dilki ಗೆ ವರದಿ ಮಾಡಿ';

  @override
  String get safetyCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String get safetyEmergencyLabelPlain => 'ತುರ್ತು ಸಹಾಯ';

  @override
  String safetyAdultsOnlyWithNote(String note) {
    return 'Dilki 18+ ವಯಸ್ಕರಿಗೆ ಮಾತ್ರ. $note';
  }

  @override
  String get notifPrefsTitle => 'ಅಧಿಸೂಚನೆಗಳು';

  @override
  String get notifPrefsOsOff => 'ಈ ಫೋನ್‌ನಲ್ಲಿ Dilki ಅಧಿಸೂಚನೆಗಳು ಆಫ್ ಆಗಿವೆ.';

  @override
  String get notifPrefsOpenSettings => 'ಸೆಟ್ಟಿಂಗ್‌ಗಳನ್ನು ತೆರೆಯಿರಿ';

  @override
  String get notifPrefsOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಈಗ ಬದಲಾವಣೆಗಳನ್ನು ಉಳಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ.';

  @override
  String get notifPrefsGroupFavourites => 'ಮೆಚ್ಚಿನ ಹೋಸ್ಟ್‌ಗಳು';

  @override
  String get notifPrefsGroupHost => 'ಹೋಸ್ಟ್ ಎಚ್ಚರಿಕೆಗಳು';

  @override
  String get notifPrefsGroupOther => 'ಇತರೆ';

  @override
  String get notifPrefsPresence => 'ಆನ್‌ಲೈನ್ ಎಚ್ಚರಿಕೆಗಳು';

  @override
  String get notifPrefsPresenceSub => 'ಮೆಚ್ಚಿನ ಹೋಸ್ಟ್ ಆನ್‌ಲೈನ್ ಬಂದಾಗ';

  @override
  String get notifPrefsIncomingCalls => 'ಒಳಬರುವ ಕರೆಗಳು';

  @override
  String get notifPrefsChatMessages => 'ಚಾಟ್ ಸಂದೇಶಗಳು';

  @override
  String get notifPrefsChatRequests => 'ಚಾಟ್ ವಿನಂತಿಗಳು';

  @override
  String get notifPrefsPayoutsKyc => 'ಪಾವತಿಗಳು & KYC';

  @override
  String get notifPrefsOffers => 'ಆಫರ್‌ಗಳು & ಪ್ರಚಾರಗಳು';

  @override
  String get notifPrefsPayments => 'ಪಾವತಿಗಳು & ವಾಲೆಟ್';

  @override
  String get notifPrefsAccountSafety => 'ಖಾತೆ & ಸುರಕ್ಷತೆ';

  @override
  String get notifPrefsLockOnline => 'ನೀವು ಆನ್‌ಲೈನ್‌ನಲ್ಲಿರುವಾಗ ಆಫ್ ಮಾಡಲು ಸಾಧ್ಯವಿಲ್ಲ';

  @override
  String get notifPrefsLockSecurity => 'ನಿಮ್ಮ ಸುರಕ್ಷತೆಗಾಗಿ ಯಾವಾಗಲೂ ಆನ್';

  @override
  String get notifPrefsLocked => 'ಲಾಕ್ ಆಗಿದೆ';

  @override
  String get notifPrefsSaving => 'ಉಳಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get notifPrefsFreqAll => 'ಎಲ್ಲಾ ಎಚ್ಚರಿಕೆಗಳು';

  @override
  String get notifPrefsFreqDaily => 'ದಿನಕ್ಕೆ ಗರಿಷ್ಠ 1';

  @override
  String get notifPrefsQuietSection => 'ಶಾಂತ ಸಮಯ';

  @override
  String get notifPrefsQuietRow => 'ಶಾಂತ ಸಮಯ';

  @override
  String notifPrefsQuietOn(String from, String to) {
    return '$from – $to · ಆನ್‌ಲೈನ್ ಎಚ್ಚರಿಕೆಗಳು ಮತ್ತು ಪ್ರಚಾರಗಳು';
  }

  @override
  String get notifPrefsQuietOff => 'ಆಫ್';

  @override
  String get notifPrefsQuietTitle => 'ಶಾಂತ ಸಮಯ';

  @override
  String get notifPrefsQuietBody => 'ಈ ಸಮಯದಲ್ಲಿ ಆನ್‌ಲೈನ್ ಅಥವಾ ಪ್ರಚಾರದ ಎಚ್ಚರಿಕೆಗಳು ಬರುವುದಿಲ್ಲ.';

  @override
  String get notifPrefsQuietFrom => 'ಇಂದ';

  @override
  String get notifPrefsQuietTo => 'ವರೆಗೆ';

  @override
  String get notifPrefsQuietPick => 'ಆಯ್ಕೆಮಾಡಿ';

  @override
  String get notifPrefsQuietSave => 'ಉಳಿಸಿ';

  @override
  String get notifPrefsQuietTurnOff => 'ಶಾಂತ ಸಮಯ ಆಫ್ ಮಾಡಿ';

  @override
  String get notifPrefsQuietSameTime => 'ಬೇರೆ ಮುಕ್ತಾಯ ಸಮಯ ಆಯ್ಕೆಮಾಡಿ.';

  @override
  String get notifPrefsQuietDone => 'ಆಯಿತು';

  @override
  String get notifPrefsQuietHour => 'ಗಂಟೆ';

  @override
  String get notifPrefsQuietMinute => 'ನಿಮಿಷ';

  @override
  String get notifPrefsSaveFailed => 'ಉಳಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get notifPrefsLoading => 'ಅಧಿಸೂಚನೆ ಸೆಟ್ಟಿಂಗ್‌ಗಳು ಲೋಡ್ ಆಗುತ್ತಿವೆ';

  @override
  String get notifPrefsErrorTitle => 'ನಿಮ್ಮ ಸೆಟ್ಟಿಂಗ್ಸ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get notifPrefsErrorBody => 'ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get notifPrefsOfflineTitle => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ.';

  @override
  String get notifPrefsOfflineBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get notifPrefsRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get aboutTitle => 'Dilki ಬಗ್ಗೆ';

  @override
  String get aboutAppName => 'Dilki';

  @override
  String aboutVersion(String version) {
    return 'ಆವೃತ್ತಿ $version';
  }

  @override
  String aboutVersionBuild(String version, String build) {
    return 'ಆವೃತ್ತಿ $version (ಬಿಲ್ಡ್ $build)';
  }

  @override
  String get aboutCheckUpdate => 'ಅಪ್‌ಡೇಟ್ ಪರಿಶೀಲಿಸಿ';

  @override
  String get aboutChecking => 'ಅಪ್‌ಡೇಟ್‌ಗಳನ್ನು ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String aboutUpdateAvailable(String version) {
    return 'ಅಪ್‌ಡೇಟ್ ಲಭ್ಯವಿದೆ · $version';
  }

  @override
  String get aboutLatest => 'ನೀವು ಇತ್ತೀಚಿನ ಆವೃತ್ತಿಯಲ್ಲಿದ್ದೀರಿ';

  @override
  String get aboutCheckFailed => 'ಅಪ್‌ಡೇಟ್ ಪರಿಶೀಲಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get aboutSectionLegal => 'ಕಾನೂನು';

  @override
  String get aboutSectionMore => 'ಇನ್ನಷ್ಟು';

  @override
  String get aboutSectionCompany => 'ಕಂಪನಿ';

  @override
  String get aboutLicences => 'ಓಪನ್-ಸೋರ್ಸ್ ಪರವಾನಗಿಗಳು';

  @override
  String get aboutRate => 'Dilki ಗೆ ರೇಟಿಂಗ್ ನೀಡಿ';

  @override
  String get aboutCopyDiagnostic => 'ಡಯಾಗ್ನಾಸ್ಟಿಕ್ ID ನಕಲಿಸಿ';

  @override
  String get aboutDiagnosticCopied => 'ಡಯಾಗ್ನಾಸ್ಟಿಕ್ ID ನಕಲಿಸಲಾಗಿದೆ';

  @override
  String get aboutDiagnosticFailed => 'ಡಯಾಗ್ನಾಸ್ಟಿಕ್ ID ನಕಲಿಸಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get aboutCompany => 'ಕಂಪನಿ';

  @override
  String get aboutGrievance => 'ಕುಂದುಕೊರತೆ ಅಧಿಕಾರಿ';

  @override
  String get aboutSupport => 'ಸಹಾಯ';

  @override
  String get aboutLoading => 'ಆ್ಯಪ್ ಮಾಹಿತಿ ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get aboutErrorTitle => 'ಈ ಪುಟವನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get aboutErrorBody => 'ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get aboutOfflineTitle => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ.';

  @override
  String get aboutOfflineBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get aboutRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get helpTitle => 'ಸಹಾಯ & ಬೆಂಬಲ';

  @override
  String get helpSearchHint => 'ಸಹಾಯ ಲೇಖನಗಳನ್ನು ಹುಡುಕಿ';

  @override
  String get helpBrowse => 'ವಿಷಯದ ಪ್ರಕಾರ ನೋಡಿ';

  @override
  String get helpTopQuestions => 'ಪ್ರಮುಖ ಪ್ರಶ್ನೆಗಳು';

  @override
  String helpResults(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '\"$query\" ಗೆ $count ಫಲಿತಾಂಶಗಳು',
      one: '\"$query\" ಗೆ 1 ಫಲಿತಾಂಶ',
    );
    return '$_temp0';
  }

  @override
  String get helpNoResultsTitle => 'ಯಾವುದೇ ಲೇಖನ ಸಿಗಲಿಲ್ಲ.';

  @override
  String get helpNoResultsBody => 'ಬೇರೆ ಪದಗಳನ್ನು ಪ್ರಯತ್ನಿಸಿ, ಅಥವಾ ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get helpWasHelpful => 'ಇದು ಸಹಾಯಕವಾಗಿತ್ತೇ?';

  @override
  String get helpYes => 'ಹೌದು';

  @override
  String get helpNo => 'ಇಲ್ಲ';

  @override
  String get helpThanks => 'ನಿಮ್ಮ ಪ್ರತಿಕ್ರಿಯೆಗೆ ಧನ್ಯವಾದಗಳು';

  @override
  String get helpContact => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get helpOfflineCached => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಉಳಿಸಿದ ಲೇಖನಗಳನ್ನು ತೋರಿಸಲಾಗುತ್ತಿದೆ.';

  @override
  String get helpLoading => 'ಸಹಾಯ ಲೇಖನಗಳು ಲೋಡ್ ಆಗುತ್ತಿವೆ';

  @override
  String get helpErrorTitle => 'ಸಹಾಯ ಲೇಖನಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get helpErrorBody => 'ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get helpOfflineTitle => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ.';

  @override
  String get helpOfflineBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get helpRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get hostWalletTitle => 'ಗಳಿಕೆ';

  @override
  String get hostWalletAvailable => 'ಹಿಂಪಡೆಯಲು ಲಭ್ಯವಿದೆ';

  @override
  String hostWalletEstimate(String amount) {
    return '≈ $amount ಅಂದಾಜು';
  }

  @override
  String hostWalletAvailableLabel(String amount) {
    return 'ಹಿಂಪಡೆಯಲು ಲಭ್ಯವಿದೆ: $amount ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String get hostWalletKycVerified => 'KYC ಪರಿಶೀಲಿಸಲಾಗಿದೆ';

  @override
  String get hostWalletKycPending => 'KYC ಬಾಕಿ';

  @override
  String get hostWalletKycActionNeeded => 'KYC ಕ್ರಮ ಅಗತ್ಯ';

  @override
  String get hostWalletLifetime => 'ಒಟ್ಟು ಗಳಿಕೆ';

  @override
  String get hostWalletCommission => 'ಕಮಿಷನ್';

  @override
  String hostWalletPercent(int percent) {
    return '$percent%';
  }

  @override
  String get hostWalletCommissionInfo => 'ಗಳಿಕೆ ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ';

  @override
  String get hostWalletPending => 'ಬಾಕಿ ಪಾವತಿಗಳು';

  @override
  String get hostWalletHistory => 'ಹಿಂಪಡೆಯುವಿಕೆ ಇತಿಹಾಸ';

  @override
  String get hostWalletMethod => 'ಪಾವತಿ ವಿಧಾನ';

  @override
  String get hostWalletMethodAdd => 'ಸೇರಿಸಿ';

  @override
  String hostWalletMethodMasked(String type, String last4) {
    return '$type ••• $last4';
  }

  @override
  String get hostWalletTypeUpi => 'UPI';

  @override
  String get hostWalletTypeBank => 'ಬ್ಯಾಂಕ್';

  @override
  String get hostWalletTypePaypal => 'PayPal';

  @override
  String get hostWalletTypeLocalWallet => 'ವಾಲೆಟ್';

  @override
  String get hostWalletKycRow => 'KYC ಸ್ಥಿತಿ';

  @override
  String get hostWalletKycValueVerified => 'ಪರಿಶೀಲಿಸಲಾಗಿದೆ';

  @override
  String get hostWalletKycValuePending => 'ಬಾಕಿ';

  @override
  String get hostWalletKycValueActionNeeded => 'ಕ್ರಮ ಅಗತ್ಯ';

  @override
  String get hostWalletCashOut => 'ಕ್ಯಾಶ್ ಔಟ್ ವಿನಂತಿಸಿ';

  @override
  String get hostWalletAddMethod => 'ಪಾವತಿ ವಿಧಾನ ಸೇರಿಸಿ';

  @override
  String get hostWalletKycNote => 'ಹಿಂಪಡೆಯಲು KYC ಪೂರ್ಣಗೊಳಿಸಿ.';

  @override
  String hostWalletMinimumNote(String amount) {
    return 'ಕನಿಷ್ಠ ಹಿಂಪಡೆಯುವಿಕೆ $amount ಡೈಮಂಡ್‌ಗಳು.';
  }

  @override
  String get hostWalletOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get hostWalletLoading => 'ನಿಮ್ಮ ಗಳಿಕೆ ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get hostWalletFailedTitle => 'ನಿಮ್ಮ ಗಳಿಕೆಯನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get hostWalletFailedBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get hostWalletRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get hostWalletSheetTitle => 'ಗಳಿಕೆ ಹೇಗೆ ಕೆಲಸ ಮಾಡುತ್ತದೆ';

  @override
  String hostWalletSheetBody(int keep, int fee) {
    return 'ಕರೆ ಮಾಡುವವರು ಖರ್ಚು ಮಾಡುವುದರಲ್ಲಿ $keep% ನಿಮಗೆ ಸಿಗುತ್ತದೆ. ಆ್ಯಪ್, ಪಾವತಿಗಳು ಮತ್ತು ಸುರಕ್ಷತೆ ನಡೆಸಲು Dilki $fee% ಇಟ್ಟುಕೊಳ್ಳುತ್ತದೆ.';
  }

  @override
  String get hostWalletSheetSpends => 'ಕರೆ ಮಾಡುವವರ ಖರ್ಚು';

  @override
  String hostWalletSheetCommission(int percent) {
    return 'ಕಮಿಷನ್ ($percent%)';
  }

  @override
  String get hostWalletSheetEarn => 'ನಿಮ್ಮ ಗಳಿಕೆ';

  @override
  String hostWalletSheetMinus(String amount) {
    return '−$amount';
  }

  @override
  String get payoutSetupTitle => 'ಪಾವತಿ ವಿಧಾನ';

  @override
  String get payoutSetupQuestion => 'ನಿಮ್ಮ ಹಣವನ್ನು ಎಲ್ಲಿಗೆ ಕಳುಹಿಸಬೇಕು?';

  @override
  String get payoutSetupUpi => 'UPI';

  @override
  String get payoutSetupUpiDescription => 'ಯಾವುದೇ UPI ID ಗೆ ತಕ್ಷಣ';

  @override
  String get payoutSetupBank => 'ಬ್ಯಾಂಕ್ ವರ್ಗಾವಣೆ';

  @override
  String get payoutSetupBankDescription => 'IFSC + ಖಾತೆ ಸಂಖ್ಯೆ';

  @override
  String get payoutSetupPaypal => 'PayPal';

  @override
  String get payoutSetupPaypalDescription => 'ಭಾರತದ ಹೊರಗಿನ ಹೋಸ್ಟ್‌ಗಳಿಗೆ';

  @override
  String get payoutSetupLocalWallet => 'ಸ್ಥಳೀಯ ವಾಲೆಟ್';

  @override
  String get payoutSetupLocalWalletDescription => 'Paytm, PhonePe ಮತ್ತು ಇತರೆ';

  @override
  String get payoutSetupContinue => 'ಮುಂದುವರಿಸಿ';

  @override
  String get payoutSetupUnavailable => 'ಈ ಪಾವತಿ ವಿಧಾನ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String payoutSetupCooldown(String changed, String after) {
    return 'ನೀವು $changed ರಂದು ನಿಮ್ಮ ಪಾವತಿ ವಿವರಗಳನ್ನು ಬದಲಿಸಿದ್ದೀರಿ. $after ರಿಂದ ಮತ್ತೆ ಹಿಂಪಡೆಯಬಹುದು.';
  }

  @override
  String get payoutSetupCooldownToast =>
      'ನೀವು ಇತ್ತೀಚೆಗೆ ನಿಮ್ಮ ಪಾವತಿ ವಿವರಗಳನ್ನು ಬದಲಿಸಿದ್ದೀರಿ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get payoutSetupUpiTitle => 'UPI ವಿವರಗಳು';

  @override
  String get payoutSetupBankTitle => 'ಬ್ಯಾಂಕ್ ವರ್ಗಾವಣೆ ವಿವರಗಳು';

  @override
  String get payoutSetupNameLabel => 'ಖಾತೆದಾರರ ಹೆಸರು';

  @override
  String get payoutSetupUpiLabel => 'UPI ID';

  @override
  String get payoutSetupUpiHint => 'name@bank';

  @override
  String get payoutSetupAccountLabel => 'ಖಾತೆ ಸಂಖ್ಯೆ';

  @override
  String payoutSetupAccountMasked(String last4) {
    return '$last4 ರಲ್ಲಿ ಕೊನೆಗೊಳ್ಳುವ ಖಾತೆ ಸಂಖ್ಯೆ';
  }

  @override
  String get payoutSetupIfscLabel => 'IFSC ಕೋಡ್';

  @override
  String get payoutSetupPanLabel => 'PAN';

  @override
  String get payoutSetupNameError => 'ನಿಮ್ಮ ಖಾತೆಯಲ್ಲಿರುವ ಹೆಸರನ್ನು ನಮೂದಿಸಿ.';

  @override
  String get payoutSetupUpiError => 'name@bank ರೀತಿಯ UPI ID ನಮೂದಿಸಿ.';

  @override
  String get payoutSetupAccountError => '9 ರಿಂದ 18 ಅಂಕಿಗಳ ಸರಿಯಾದ ಖಾತೆ ಸಂಖ್ಯೆ ನಮೂದಿಸಿ.';

  @override
  String get payoutSetupIfscError => 'HDFC0001234 ರೀತಿಯ 11 ಅಕ್ಷರಗಳ ಸರಿಯಾದ IFSC ನಮೂದಿಸಿ.';

  @override
  String get payoutSetupPanError => 'ABCDE1234F ರೀತಿಯ 10 ಅಕ್ಷರಗಳ ಸರಿಯಾದ PAN ನಮೂದಿಸಿ.';

  @override
  String get payoutSetupNote =>
      'ನಿಮ್ಮ ವಿವರಗಳು ಎನ್‌ಕ್ರಿಪ್ಟ್ ಆಗಿವೆ. ಹೆಸರು ನಿಮ್ಮ PAN ಗೆ ಹೊಂದುತ್ತದೆಯೇ ಎಂದು ನಾವು ಪರಿಶೀಲಿಸುತ್ತೇವೆ.';

  @override
  String get payoutSetupSubmit => 'ಸಲ್ಲಿಸಿ';

  @override
  String get payoutSetupSaveFailed => 'ನಿಮ್ಮ ಪಾವತಿ ವಿಧಾನವನ್ನು ಉಳಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get payoutSetupOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get payoutSetupLoading => 'ನಿಮ್ಮ ಪಾವತಿ ವಿಧಾನ ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get payoutSetupFailedTitle => 'ನಿಮ್ಮ ಪಾವತಿ ವಿಧಾನವನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get payoutSetupFailedBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get payoutSetupRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get kycTitle => 'KYC ಸ್ಥಿತಿ';

  @override
  String get kycStepIdentity => 'ಗುರುತು';

  @override
  String get kycStepPayout => 'ಬ್ಯಾಂಕ್ / UPI';

  @override
  String get kycStepReview => 'ಪರಿಶೀಲನೆ';

  @override
  String kycStepState(String step, int number, String state) {
    return '$step, 3 ರಲ್ಲಿ ಹಂತ $number, $state';
  }

  @override
  String get kycStepTodo => 'ಪ್ರಾರಂಭವಾಗಿಲ್ಲ';

  @override
  String get kycStepCurrent => 'ಪ್ರಗತಿಯಲ್ಲಿದೆ';

  @override
  String get kycStepDone => 'ಪೂರ್ಣಗೊಂಡಿದೆ';

  @override
  String get kycStepFailed => 'ವಿಫಲವಾಗಿದೆ';

  @override
  String get kycPillNotStarted => 'ಪ್ರಾರಂಭವಾಗಿಲ್ಲ';

  @override
  String get kycPillInReview => 'ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ';

  @override
  String get kycPillVerified => 'ಪರಿಶೀಲಿಸಲಾಗಿದೆ';

  @override
  String get kycPillRejected => 'ತಿರಸ್ಕರಿಸಲಾಗಿದೆ';

  @override
  String get kycNotStartedTitle => 'ಹಣ ಪಡೆಯಲು ಪರಿಶೀಲಿಸಿ';

  @override
  String get kycNotStartedBody =>
      'ನಿಮ್ಮ ಪ್ಯಾನ್ ಮತ್ತು ಪಾವತಿ ವಿವರಗಳನ್ನು ಸೇರಿಸಿ, ನಂತರ ಪರಿಶೀಲನೆಗಾಗಿ ಗುರುತಿನ ದಾಖಲೆಯನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.';

  @override
  String get kycInReviewTitle => 'ನಿಮ್ಮ ವಿವರಗಳನ್ನು ಪರಿಶೀಲಿಸುತ್ತಿದ್ದೇವೆ';

  @override
  String get kycInReviewBody => 'ನಮ್ಮ ಪರಿಶೀಲನಾ ತಂಡ ನಿಮ್ಮ ವಿವರಗಳನ್ನು ಪರಿಶೀಲಿಸುತ್ತಿದೆ.';

  @override
  String get kycVerifiedTitle => 'ಕೆವೈಸಿ ಪರಿಶೀಲಿಸಲಾಗಿದೆ';

  @override
  String get kycVerifiedBody => 'ನಿಮ್ಮ ಗುರುತಿನ ವಿವರಗಳನ್ನು ಅನುಮೋದಿಸಲಾಗಿದೆ.';

  @override
  String get kycManualTitle => 'ನಮ್ಮ ತಂಡ ಇದನ್ನು ಪರಿಶೀಲಿಸುತ್ತದೆ';

  @override
  String get kycManualBody =>
      'ವ್ಯಕ್ತಿ ಗುರುತಿನ ದಾಖಲೆ ಮತ್ತು ಪಾವತಿ ವಿವರಗಳನ್ನು ಪರಿಶೀಲಿಸಬೇಕು. ಸ್ವಯಂಚಾಲಿತ ಬ್ಯಾಂಕ್ ಅಥವಾ PAN ಪರಿಶೀಲನೆಯ ಭರವಸೆ ಇಲ್ಲ.';

  @override
  String get kycRejectedNameTitle => 'ಹೆಸರುಗಳು ಹೊಂದುತ್ತಿಲ್ಲ';

  @override
  String get kycRejectedNameBody => 'ನಿಮ್ಮ ಬ್ಯಾಂಕ್ ಖಾತೆಯಲ್ಲಿರುವ ಹೆಸರು ನಿಮ್ಮ PAN ನಲ್ಲಿರುವ ಹೆಸರಿಗೆ ಹೊಂದಿಕೆಯಾಗಬೇಕು.';

  @override
  String get kycRejectedPanTitle => 'ನಿಮ್ಮ PAN ಪರಿಶೀಲಿಸಲು ಆಗಲಿಲ್ಲ';

  @override
  String get kycRejectedPanBody => 'PAN ಅಮಾನ್ಯವಾಗಿದೆ ಅಥವಾ ನಿಷ್ಕ್ರಿಯವಾಗಿದೆ. ಅದನ್ನು ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get kycRejectedBankTitle => 'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ಪರಿಶೀಲಿಸಲು ಆಗಲಿಲ್ಲ';

  @override
  String get kycRejectedBankBody => 'ನಿಮ್ಮ ಖಾತೆಗೆ ಪರೀಕ್ಷಾ ಜಮೆ ವಿಫಲವಾಯಿತು. ಖಾತೆ ಸಂಖ್ಯೆ ಮತ್ತು IFSC ಪರಿಶೀಲಿಸಿ.';

  @override
  String get kycRejectedDocumentTitle => 'ನಿಮ್ಮ ದಾಖಲೆಯನ್ನು ನವೀಕರಿಸಿ';

  @override
  String get kycRejectedDocumentBody => 'ದಾಖಲೆಯ ಫೋಟೋ ಸ್ಪಷ್ಟವಾಗಿಲ್ಲ. ಸ್ಪಷ್ಟವಾದ, ಸಂಪೂರ್ಣ ಚಿತ್ರವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.';

  @override
  String get kycRejectedAgeTitle => 'ನಿಮಗೆ 18 ಅಥವಾ ಹೆಚ್ಚು ವಯಸ್ಸಾಗಿರಬೇಕು';

  @override
  String get kycRejectedAgeBody => 'ಹೋಸ್ಟ್‌ಗಳು ವಯಸ್ಕರಾಗಿರಬೇಕು. ಇದು ತಪ್ಪಾಗಿದ್ದರೆ ಸಪೋರ್ಟ್ ಅನ್ನು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get kycDetails => 'ನಿಮ್ಮ ವಿವರಗಳು';

  @override
  String get kycDetailPan => 'PAN';

  @override
  String get kycDetailName => 'ಹೆಸರು';

  @override
  String get kycDetailPayout => 'ಪಾವತಿ';

  @override
  String get kycTimeline => 'ಟೈಮ್‌ಲೈನ್';

  @override
  String get kycEventSubmitted => 'ವಿವರಗಳನ್ನು ಸಲ್ಲಿಸಲಾಗಿದೆ';

  @override
  String get kycEventPanVerified => 'PAN ಪರಿಶೀಲಿಸಲಾಗಿದೆ';

  @override
  String get kycEventBankCheck => 'ಬ್ಯಾಂಕ್ ಪರಿಶೀಲನೆ';

  @override
  String get kycEventApproved => 'ಅನುಮೋದಿಸಲಾಗಿದೆ';

  @override
  String get kycEventInReview => 'ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ';

  @override
  String get kycEventNow => 'ಈಗ';

  @override
  String get kycComplete => 'KYC ಪೂರ್ಣಗೊಳಿಸಿ';

  @override
  String get kycReupload => 'ವಿವರಗಳನ್ನು ಮತ್ತೆ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ';

  @override
  String get kycCashOut => 'ಕ್ಯಾಶ್ ಔಟ್ ವಿನಂತಿಸಿ';

  @override
  String get kycContactSupport => 'ಸಪೋರ್ಟ್ ಸಂಪರ್ಕಿಸಿ';

  @override
  String get kycActionFailed => 'ಮುಂದುವರಿಯಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get kycDocumentUnavailable =>
      'ಕ್ಯಾಮೆರಾ ತೆರೆಯಲು ಆಗಲಿಲ್ಲ. ಸೆಟ್ಟಿಂಗ್ಸ್‌ನಲ್ಲಿ ಕ್ಯಾಮೆರಾ ಅನುಮತಿ ನೀಡಿ, ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get kycOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get kycLoading => 'ನಿಮ್ಮ KYC ಸ್ಥಿತಿ ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get kycFailedTitle => 'ನಿಮ್ಮ KYC ಸ್ಥಿತಿಯನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get kycFailedBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get kycRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get withdrawTitle => 'ಕ್ಯಾಶ್ ಔಟ್';

  @override
  String get withdrawAmountLabel => 'ರೂಪಾಯಿಗಳಲ್ಲಿ ಮೊತ್ತ';

  @override
  String withdrawAvailable(String amount) {
    return '$amount ಲಭ್ಯ';
  }

  @override
  String get withdrawAmountHint => '0';

  @override
  String get withdrawAmountField => 'ಡೈಮಂಡ್‌ಗಳಲ್ಲಿ ಮೊತ್ತ';

  @override
  String get withdrawMax => 'ಗರಿಷ್ಠ';

  @override
  String get withdrawMaxLabel => 'ಲಭ್ಯವಿರುವ ಎಲ್ಲವನ್ನೂ ಹಿಂಪಡೆಯಿರಿ';

  @override
  String withdrawBelowMinimum(String amount) {
    return 'ಕನಿಷ್ಠ ಹಿಂಪಡೆಯುವಿಕೆ $amount.';
  }

  @override
  String withdrawAboveAvailable(String amount) {
    return 'ಮೊತ್ತ ಲಭ್ಯ ಗಳಿಕೆ $amount ಮೀರಿದೆ.';
  }

  @override
  String get withdrawPayoutEstimate => 'ಹಿಂಪಡೆಯುವ ಮೊತ್ತ';

  @override
  String get withdrawFee => 'ಪ್ಲಾಟ್‌ಫಾರ್ಮ್ ಶುಲ್ಕ';

  @override
  String withdrawFeeValue(String amount) {
    return '−$amount';
  }

  @override
  String get withdrawYouReceive => 'ನಿಮಗೆ ಸಿಗುವುದು';

  @override
  String get withdrawSentTo => 'ಇಲ್ಲಿಗೆ ಕಳುಹಿಸಲಾಗುತ್ತದೆ';

  @override
  String withdrawDestUpi(String account) {
    return 'UPI $account';
  }

  @override
  String withdrawDestBank(String account) {
    return 'ಬ್ಯಾಂಕ್ $account';
  }

  @override
  String get withdrawArrival => 'ಪಾವತಿಗಳು ಸಾಮಾನ್ಯವಾಗಿ 3 ರಿಂದ 5 ಕೆಲಸದ ದಿನಗಳಲ್ಲಿ ಬರುತ್ತವೆ.';

  @override
  String get withdrawConfirm => 'ಹಿಂಪಡೆಯುವಿಕೆ ದೃಢೀಕರಿಸಿ';

  @override
  String get withdrawQuoteFailed => 'ಅಂದಾಜು ಪಡೆಯಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get withdrawTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get withdrawCheckingQuote => 'ಅಂದಾಜು ಪಡೆಯಲಾಗುತ್ತಿದೆ';

  @override
  String get withdrawBlockedTitle => 'ಹಿಂಪಡೆಯಲು KYC ಪೂರ್ಣಗೊಳಿಸಿ';

  @override
  String get withdrawBlockedBody => 'ನಿಮ್ಮ ಗುರುತು ಮತ್ತು ಪಾವತಿ ವಿವರಗಳು ಪರಿಶೀಲನೆಯಾದ ನಂತರ ಹಿಂಪಡೆಯುವಿಕೆ ಲಭ್ಯವಾಗುತ್ತದೆ.';

  @override
  String get withdrawGoToKyc => 'KYC ಸ್ಥಿತಿಗೆ ಹೋಗಿ';

  @override
  String get withdrawBackToWallet => 'ವಾಲೆಟ್‌ಗೆ ಹಿಂತಿರುಗಿ';

  @override
  String get withdrawRequestedTitle => 'ಹಿಂಪಡೆಯುವಿಕೆ ವಿನಂತಿಸಲಾಗಿದೆ';

  @override
  String withdrawRequestedBody(String amount, String destination) {
    return 'ನಾವು $amount ಅನ್ನು $destination ಗೆ ಕಳುಹಿಸುತ್ತೇವೆ. ಸಾಮಾನ್ಯವಾಗಿ 3 ರಿಂದ 5 ಕೆಲಸದ ದಿನಗಳಲ್ಲಿ ಬರುತ್ತದೆ.';
  }

  @override
  String get withdrawViewWithdrawal => 'ಹಿಂಪಡೆಯುವಿಕೆ ನೋಡಿ';

  @override
  String get withdrawLoading => 'ಕ್ಯಾಶ್ ಔಟ್ ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get withdrawErrorTitle => 'ಕ್ಯಾಶ್ ಔಟ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ';

  @override
  String get withdrawErrorBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get withdrawOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಕ್ಯಾಶ್ ಔಟ್ ವಿನಂತಿಸಲು ಇಂಟರ್ನೆಟ್‌ಗೆ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get withdrawSubmitFailed => 'ಹಿಂಪಡೆಯುವಿಕೆಯನ್ನು ವಿನಂತಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reauthTitle => 'ಇದು ನೀವೇ ಎಂದು ದೃಢೀಕರಿಸಿ';

  @override
  String reauthSentTo(int length, String destination) {
    return '$destination ಗೆ ನಾವು ಕಳುಹಿಸಿದ $length-ಅಂಕಿಯ ಕೋಡ್ ನಮೂದಿಸಿ.';
  }

  @override
  String get reauthCodeField => 'ಪರಿಶೀಲನಾ ಕೋಡ್';

  @override
  String reauthResendIn(String time) {
    return '$time ನಂತರ ಕೋಡ್ ಮರುಕಳುಹಿಸಿ';
  }

  @override
  String get reauthResend => 'ಕೋಡ್ ಮರುಕಳುಹಿಸಿ';

  @override
  String get reauthConfirm => 'ದೃಢೀಕರಿಸಿ';

  @override
  String get reauthClose => 'ಮುಚ್ಚಿ';

  @override
  String reauthWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ಇನ್ನು $count ಪ್ರಯತ್ನಗಳು ಉಳಿದಿವೆ.',
      one: 'ಇನ್ನು 1 ಪ್ರಯತ್ನ ಉಳಿದಿದೆ.',
    );
    return 'ಈ ಕೋಡ್ ಸರಿಯಿಲ್ಲ. $_temp0';
  }

  @override
  String get reauthWrongNoCount => 'ಈ ಕೋಡ್ ಸರಿಯಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reauthExpired => 'ಈ ಕೋಡ್‌ನ ಅವಧಿ ಮುಗಿದಿದೆ. ಹೊಸ ಕೋಡ್ ಕೇಳಿ.';

  @override
  String get reauthLocked => 'ಹಲವು ಬಾರಿ ಪ್ರಯತ್ನಿಸಿದ್ದೀರಿ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reauthNetwork => 'Dilki ಸಂಪರ್ಕಿಸಲು ಆಗಲಿಲ್ಲ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reauthFailed => 'ಏನೋ ತಪ್ಪಾಗಿದೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reauthSending => 'ಕೋಡ್ ಕಳುಹಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get reauthSendFailed => 'ಕೋಡ್ ಕಳುಹಿಸಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get reauthTryAgain => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get reauthBiometricTitle => 'ಫಿಂಗರ್‌ಪ್ರಿಂಟ್ ಮೂಲಕ ದೃಢೀಕರಿಸಿ';

  @override
  String get reauthBiometricLabel => 'ಫಿಂಗರ್‌ಪ್ರಿಂಟ್ ಸೆನ್ಸರ್ ಸ್ಪರ್ಶಿಸಿ';

  @override
  String get reauthUseCode => 'ಬದಲಿಗೆ ಕೋಡ್ ಬಳಸಿ';

  @override
  String get wdHistoryTitle => 'ಹಿಂಪಡೆಯುವಿಕೆಗಳು';

  @override
  String wdHistoryAmount(String amount) {
    return '$amount';
  }

  @override
  String get wdHistoryPending => 'ಬಾಕಿ';

  @override
  String get wdHistoryProcessing => 'ಪ್ರಕ್ರಿಯೆಯಲ್ಲಿದೆ';

  @override
  String get wdHistoryCompleted => 'ಪೂರ್ಣಗೊಂಡಿದೆ';

  @override
  String get wdHistoryFailed => 'ವಿಫಲವಾಗಿದೆ';

  @override
  String wdHistoryRowLabel(String amount, String date, String status) {
    return '$amount, $date, $status';
  }

  @override
  String get wdHistoryEmptyTitle => 'ಇನ್ನೂ ಯಾವುದೇ ಹಿಂಪಡೆಯುವಿಕೆಗಳಿಲ್ಲ.';

  @override
  String get wdHistoryEmptyBody => 'ನೀವು ವಿನಂತಿಸುವ ಕ್ಯಾಶ್ ಔಟ್‌ಗಳು ಇಲ್ಲಿ ಕಾಣುತ್ತವೆ.';

  @override
  String get wdHistoryErrorTitle => 'ಹಿಂಪಡೆಯುವಿಕೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ';

  @override
  String get wdHistoryErrorBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get wdHistoryOfflineTitle => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ';

  @override
  String get wdHistoryOfflineBody => 'ನಿಮ್ಮ ಹಿಂಪಡೆಯುವಿಕೆಗಳನ್ನು ನೋಡಲು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get wdHistoryOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಈ ಪಟ್ಟಿ ಹಳೆಯದಾಗಿರಬಹುದು.';

  @override
  String get wdHistoryRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get wdHistoryLoading => 'ಹಿಂಪಡೆಯುವಿಕೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ';

  @override
  String get wdHistoryLoadingMore => 'ಇನ್ನಷ್ಟು ಹಿಂಪಡೆಯುವಿಕೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ';

  @override
  String get wdHistoryDetailsTitle => 'ಹಿಂಪಡೆಯುವಿಕೆಯ ವಿವರಗಳು';

  @override
  String get wdHistoryAmountLabel => 'ಮೊತ್ತ';

  @override
  String get wdHistoryReceived => 'ನೀವು ಪಡೆದದ್ದು';

  @override
  String get wdHistoryPayout => 'ಪಾವತಿ';

  @override
  String get wdHistorySentTo => 'ಇಲ್ಲಿಗೆ ಕಳುಹಿಸಲಾಗಿದೆ';

  @override
  String get wdHistoryReference => 'ರೆಫರೆನ್ಸ್ ID';

  @override
  String wdHistoryRefunded(String reason, String amount) {
    return '$reason ನಿಮ್ಮ $amount ಡೈಮಂಡ್‌ಗಳು ನಿಮ್ಮ ವಾಲೆಟ್‌ಗೆ ಮರಳಿ ಬಂದಿವೆ.';
  }

  @override
  String get wdHistoryDownloadReceipt => 'ರಸೀದಿ ಡೌನ್‌ಲೋಡ್ ಮಾಡಿ';

  @override
  String get wdHistoryClose => 'ಮುಚ್ಚಿ';

  @override
  String get chatConvOnline => 'ಆನ್‌ಲೈನ್';

  @override
  String get chatConvVoiceCall => 'ವಾಯ್ಸ್ ಕರೆ';

  @override
  String get chatConvVideoCall => 'ವೀಡಿಯೊ ಕರೆ';

  @override
  String get chatConvMore => 'ಇನ್ನಷ್ಟು ಆಯ್ಕೆಗಳು';

  @override
  String chatConvOpenProfile(String name) {
    return '$name ಅವರ ಪ್ರೊಫೈಲ್ ತೆರೆಯಿರಿ';
  }

  @override
  String chatConvQuotaLeft(int left, int limit) {
    return 'ಇಂದು $limit ರಲ್ಲಿ $left ಉಚಿತ ಸಂದೇಶಗಳು ಉಳಿದಿವೆ';
  }

  @override
  String chatConvQuotaUsed(int price) {
    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'ಇಂದಿನ ಉಚಿತ ಸಂದೇಶಗಳು ಮುಗಿದಿವೆ. ಈಗ ಪ್ರತಿ ಸಂದೇಶಕ್ಕೆ $price ಡೈಮಂಡ್‌ಗಳು ಆಗುತ್ತವೆ.',
      one: 'ಇಂದಿನ ಉಚಿತ ಸಂದೇಶಗಳು ಮುಗಿದಿವೆ. ಈಗ ಪ್ರತಿ ಸಂದೇಶಕ್ಕೆ 1 ಡೈಮಂಡ್ ಆಗುತ್ತದೆ.',
    );
    return '$_temp0';
  }

  @override
  String get chatConvHostNotAccepting => 'ಈ ಹೋಸ್ಟ್ ಸಂದೇಶಗಳನ್ನು ಸ್ವೀಕರಿಸುತ್ತಿಲ್ಲ';

  @override
  String get chatConvOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ಮತ್ತೆ ಸಂಪರ್ಕಗೊಂಡಾಗ ಸಂದೇಶಗಳನ್ನು ಕಳುಹಿಸಲಾಗುತ್ತದೆ.';

  @override
  String get chatConvToday => 'ಇಂದು';

  @override
  String get chatConvYesterday => 'ನಿನ್ನೆ';

  @override
  String chatConvTyping(String name) {
    return '$name ಟೈಪ್ ಮಾಡುತ್ತಿದ್ದಾರೆ';
  }

  @override
  String get chatConvStatusSending => 'ಕಳುಹಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get chatConvStatusSent => 'ಕಳುಹಿಸಲಾಗಿದೆ';

  @override
  String get chatConvStatusDelivered => 'ತಲುಪಿದೆ';

  @override
  String get chatConvStatusRead => 'ಓದಿದ್ದಾರೆ';

  @override
  String get chatConvStatusFailed => 'ವಿಫಲವಾಗಿದೆ · ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲು ಟ್ಯಾಪ್ ಮಾಡಿ';

  @override
  String chatConvRetryLabel(String text) {
    return 'ಸಂದೇಶ ಕಳುಹಿಸಲಾಗಿಲ್ಲ: $text. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಲು ಡಬಲ್ ಟ್ಯಾಪ್ ಮಾಡಿ';
  }

  @override
  String get chatConvHint => 'ಸಂದೇಶ ಟೈಪ್ ಮಾಡಿ';

  @override
  String get chatConvMessageField => 'ಸಂದೇಶ';

  @override
  String get chatConvSend => 'ಕಳುಹಿಸಿ';

  @override
  String chatConvEmptyTitle(String name) {
    return '$name ಅವರಿಗೆ ಹಾಯ್ ಹೇಳಿ';
  }

  @override
  String get chatConvEmptyBody => 'ಸ್ನೇಹಪೂರ್ವಕವಾಗಿ ಮಾತು ಶುರು ಮಾಡಿ.';

  @override
  String chatConvPendingNote(String name) {
    return 'ಸಂದೇಶ ಕಳುಹಿಸಲಾಗಿದೆ. $name ಅವರಿಗಾಗಿ ಕಾಯಲಾಗುತ್ತಿದೆ.';
  }

  @override
  String chatConvPendingComposer(String name) {
    return '$name ಅವರು ಸ್ವೀಕರಿಸುವುದಕ್ಕಾಗಿ ಕಾಯಲಾಗುತ್ತಿದೆ';
  }

  @override
  String get chatConvBlockedNote => 'ನೀವು ಈ ವ್ಯಕ್ತಿಯನ್ನು ನಿರ್ಬಂಧಿಸಿದ್ದೀರಿ.';

  @override
  String get chatConvUnblock => 'ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡಿ';

  @override
  String get chatConvLowBalance => 'ಚಾಟ್ ಮುಂದುವರಿಸಲು ಡೈಮಂಡ್‌ಗಳನ್ನು ಸೇರಿಸಿ';

  @override
  String get chatConvRecharge => 'ರೀಚಾರ್ಜ್';

  @override
  String get chatConvViewProfile => 'ಪ್ರೊಫೈಲ್ ನೋಡಿ';

  @override
  String get chatConvMute => 'ಮ್ಯೂಟ್';

  @override
  String get chatConvUnmute => 'ಅನ್‌ಮ್ಯೂಟ್';

  @override
  String get chatConvReport => 'ವರದಿ ಮಾಡಿ';

  @override
  String get chatConvBlock => 'ನಿರ್ಬಂಧಿಸಿ';

  @override
  String get chatConvClear => 'ಚಾಟ್ ಅಳಿಸಿ';

  @override
  String get chatConvMuteTitle => 'ಅಧಿಸೂಚನೆಗಳನ್ನು ಮ್ಯೂಟ್ ಮಾಡಿ';

  @override
  String get chatConvMuteHour => '1 ಗಂಟೆ';

  @override
  String get chatConvMuteEightHours => '8 ಗಂಟೆ';

  @override
  String get chatConvMuteWeek => '1 ವಾರ';

  @override
  String get chatConvMuteAlways => 'ಯಾವಾಗಲೂ';

  @override
  String get chatConvMuted => 'ಅಧಿಸೂಚನೆಗಳನ್ನು ಮ್ಯೂಟ್ ಮಾಡಲಾಗಿದೆ';

  @override
  String chatConvBlockTitle(String name) {
    return '$name ಅವರನ್ನು ನಿರ್ಬಂಧಿಸುವುದೇ?';
  }

  @override
  String get chatConvBlockBody => 'ಅವರು ನಿಮಗೆ ಸಂದೇಶ ಅಥವಾ ಕರೆ ಮಾಡಲು ಸಾಧ್ಯವಾಗುವುದಿಲ್ಲ.';

  @override
  String get chatConvBlockBodyHost => 'ಅವರು ನಿಮಗೆ ಸಂದೇಶ ಅಥವಾ ಕರೆ ಮಾಡಲು ಸಾಧ್ಯವಾಗುವುದಿಲ್ಲ.';

  @override
  String get chatConvCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String get chatConvClearTitle => 'ಈ ಚಾಟ್ ತೆರವುಗೊಳಿಸುವುದೇ?';

  @override
  String get chatConvClearBody => 'ಸಂದೇಶಗಳನ್ನು ಈ ಫೋನ್‌ನಿಂದ ಮಾತ್ರ ಅಳಿಸಲಾಗುತ್ತದೆ.';

  @override
  String get chatConvActionFailed => 'ಅದು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get chatConvErrorTitle => 'ಈ ಚಾಟ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ';

  @override
  String get chatConvErrorBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get chatConvRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get chatConvLoading => 'ಸಂದೇಶಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ';

  @override
  String get settingsTitle => 'ಪ್ರೊಫೈಲ್';

  @override
  String get settingsHostTitle => 'ಖಾತೆ ಸೆಟ್ಟಿಂಗ್‌ಗಳು';

  @override
  String get settingsLoading => 'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಲೋಡ್ ಮಾಡಲಾಗುತ್ತಿದೆ';

  @override
  String get settingsLoadError => 'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get settingsRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String settingsUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get settingsCopyId => 'ID ನಕಲಿಸಿ';

  @override
  String get settingsIdCopied => 'ID ನಕಲಿಸಲಾಗಿದೆ';

  @override
  String get settingsEdit => 'ತಿದ್ದಿ';

  @override
  String get settingsSectionAccount => 'ಖಾತೆ';

  @override
  String get settingsSectionActivity => 'ಚಟುವಟಿಕೆ';

  @override
  String get settingsSectionHelp => 'ಸಹಾಯ';

  @override
  String get settingsSectionAbout => 'ಮಾಹಿತಿ';

  @override
  String get settingsEditProfile => 'ಪ್ರೊಫೈಲ್ ತಿದ್ದಿ';

  @override
  String get settingsNotifications => 'ಅಧಿಸೂಚನೆ ಆದ್ಯತೆಗಳು';

  @override
  String get settingsLanguage => 'ಭಾಷೆ';

  @override
  String get settingsTheme => 'ಥೀಮ್';

  @override
  String get settingsThemeSystem => 'ಸಿಸ್ಟಮ್';

  @override
  String get settingsThemeLight => 'ಲೈಟ್';

  @override
  String get settingsThemeDark => 'ಡಾರ್ಕ್';

  @override
  String get settingsPurchaseHistory => 'ಖರೀದಿ ಇತಿಹಾಸ';

  @override
  String get settingsBlocked => 'ನಿರ್ಬಂಧಿಸಿದ ಬಳಕೆದಾರರು';

  @override
  String get settingsHelp => 'ಸಹಾಯ & ಬೆಂಬಲ';

  @override
  String get settingsSafety => 'ಸುರಕ್ಷತಾ ಕೇಂದ್ರ';

  @override
  String get settingsAbout => 'Dilki ಬಗ್ಗೆ';

  @override
  String get settingsTerms => 'ಸೇವಾ ನಿಯಮಗಳು';

  @override
  String get settingsPrivacy => 'ಗೌಪ್ಯತಾ ನೀತಿ';

  @override
  String get settingsLogOut => 'ಲಾಗ್ ಔಟ್';

  @override
  String get settingsDelete => 'ಖಾತೆ ಅಳಿಸಿ';

  @override
  String settingsVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get settingsLogOutTitle => 'Dilki ನಿಂದ ಲಾಗ್ ಔಟ್ ಆಗುವಿರಾ?';

  @override
  String get settingsLogOutBody => 'ನಿಮ್ಮ ಫೋನ್ ಸಂಖ್ಯೆಯಿಂದ ಮತ್ತೆ ಲಾಗ್ ಇನ್ ಆಗಬಹುದು.';

  @override
  String get settingsCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String get editProfileTitle => 'ಪ್ರೊಫೈಲ್ ತಿದ್ದಿ';

  @override
  String get editProfileChangePhoto => 'ಫೋಟೋ ಬದಲಿಸಿ';

  @override
  String get editProfileNicknameInvalid => '3 ರಿಂದ 20 ಅಕ್ಷರಗಳು, ಸಂಖ್ಯೆಗಳು ಅಥವಾ ಅಂಡರ್‌ಸ್ಕೋರ್‌ಗಳನ್ನು ಬಳಸಿ.';

  @override
  String editProfileDobValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('dd / MM / yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get editProfileGender => 'ಲಿಂಗ';

  @override
  String get editProfileLockedNote => 'ಜನ್ಮ ದಿನಾಂಕ ಮತ್ತು ಲಿಂಗವನ್ನು ಬದಲಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ.';

  @override
  String get editProfileDobLocked => 'ಜನ್ಮ ದಿನಾಂಕವನ್ನು ಬದಲಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ';

  @override
  String get editProfileGenderLocked => 'ಲಿಂಗವನ್ನು ಬದಲಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ';

  @override
  String get editProfileSave => 'ಉಳಿಸಿ';

  @override
  String get editProfileSaved => 'ಪ್ರೊಫೈಲ್ ಅಪ್‌ಡೇಟ್ ಆಗಿದೆ';

  @override
  String get editProfileSaveFailed => 'ನಿಮ್ಮ ಬದಲಾವಣೆಗಳನ್ನು ಉಳಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get editProfilePhotoFailed => 'ಆ ಫೋಟೋವನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get editProfileLoadError => 'ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get editProfileRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get editProfileGoBack => 'ಹಿಂದೆ ಹೋಗಿ';

  @override
  String get editProfileUnsavedTitle => 'ನಿಮ್ಮ ಬದಲಾವಣೆಗಳನ್ನು ತ್ಯಜಿಸುವುದೇ?';

  @override
  String get editProfileUnsavedBody => 'ನೀವು ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಬದಲಿಸಿದ್ದೀರಿ. ಹೊರಡುವ ಮೊದಲು ಉಳಿಸುವುದೇ?';

  @override
  String get editProfileDiscard => 'ತ್ಯಜಿಸಿ';

  @override
  String get editProfileKeepEditing => 'ಬದಲಿಸುವುದನ್ನು ಮುಂದುವರಿಸಿ';

  @override
  String get deletionTitle => 'ಖಾತೆ ಅಳಿಸಿ';

  @override
  String get deletionHeading => 'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ಅಳಿಸಿ';

  @override
  String get deletionIntro =>
      'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ತಕ್ಷಣ ಮರೆಮಾಡಲಾಗುತ್ತದೆ. ಮತ್ತೆ ಲಾಗಿನ್ ಮಾಡುವ ಮೂಲಕ ಮನಸ್ಸು ಬದಲಿಸಲು ನಿಮಗೆ 14 ದಿನಗಳಿವೆ.';

  @override
  String get deletionEarningsUnpaid =>
      'ಖಾತೆ ಅಳಿಸಿದ ನಂತರವೂ ಬಾಕಿ ಹೋಸ್ಟ್ ಗಳಿಕೆ ಪಾವತಿಗೆ ಅರ್ಹವಾಗಿರುತ್ತದೆ. ಪಾವತಿಗಾಗಿ ಹಣಕಾಸಿನ ದಾಖಲೆಗಳನ್ನು ಉಳಿಸಲಾಗುತ್ತದೆ.';

  @override
  String deletionFinancialReference(String reference) {
    return 'ಪಾವತಿಗಾಗಿ ಈ ಖಾತೆ ಉಲ್ಲೇಖವನ್ನು ಉಳಿಸಿ: $reference';
  }

  @override
  String get deletionRestoreLimitWarning =>
      'ಹನ್ನೆರಡು ತಿಂಗಳಲ್ಲಿ ಅನುಮತಿಸಲಾದ ಮೂರು ಮರುಸ್ಥಾಪನೆಗಳನ್ನು ಬಳಸಿದ್ದೀರಿ. ಅಳಿಸಲು ವಿನಂತಿಸಿದ ನಂತರ ಈ ಖಾತೆಯನ್ನು ಮರುಸ್ಥಾಪಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ.';

  @override
  String get deletionNoRestoreAcknowledge =>
      'ಅಳಿಸಲು ವಿನಂತಿಸಿದ ನಂತರ ಈ ಖಾತೆಯನ್ನು ಮರುಸ್ಥಾಪಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ ಎಂದು ನಾನು ಅರ್ಥಮಾಡಿಕೊಂಡಿದ್ದೇನೆ.';

  @override
  String get restoreErasurePending => 'ಶಾಶ್ವತ ಅಳಿಸುವಿಕೆ ಬಾಕಿ ಇದೆ';

  @override
  String get leaderboardUnavailableTitle => 'ಲೀಡರ್‌ಬೋರ್ಡ್ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get leaderboardUnavailableBody => 'ನಿಮ್ಮ ಖಾತೆಗೆ ಗಳಿಕೆಯ ಲೀಡರ್‌ಬೋರ್ಡ್ ಸಕ್ರಿಯಗೊಂಡಾಗ ಶ್ರೇಯಾಂಕಗಳು ಕಾಣಿಸುತ್ತವೆ.';

  @override
  String chatPaidPendingProgress(int delivered, int messages, int blocks) {
    return 'ಬಾಕಿ ಪಾವತಿ ಗುಂಪುಗಳು: $blocks · ತಲುಪಿದ ಸಂದೇಶಗಳು: $delivered/$messages';
  }

  @override
  String deletionPayoutPending(String amount) {
    return 'ನಿಮ್ಮ $amount ಹಿಂಪಡೆಯುವಿಕೆ ಬಾಕಿ ಇದೆ. ಅಳಿಸುವ ಮೊದಲು ಅದು ಪೂರ್ಣಗೊಳ್ಳುವವರೆಗೆ ಕಾಯಿರಿ.';
  }

  @override
  String get deletionPayoutPendingNoAmount => 'ನಿಮ್ಮ ಹಿಂಪಡೆಯುವಿಕೆ ಬಾಕಿ ಇದೆ. ಅಳಿಸುವ ಮೊದಲು ಅದು ಪೂರ್ಣಗೊಳ್ಳುವವರೆಗೆ ಕಾಯಿರಿ.';

  @override
  String get deletionDiamondsTitle => 'ಡೈಮಂಡ್‌ಗಳು ಕಳೆದುಹೋಗುತ್ತವೆ';

  @override
  String deletionDiamondsBody(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'ನಿಮ್ಮ $countString ಡೈಮಂಡ್‌ಗಳ ಬ್ಯಾಲೆನ್ಸ್ ಕಳೆದುಹೋಗುತ್ತದೆ. ಇದನ್ನು ಮರುಪಾವತಿ ಮಾಡಲು ಸಾಧ್ಯವಿಲ್ಲ.';
  }

  @override
  String get deletionChatsTitle => 'ಚಾಟ್‌ಗಳು ಮತ್ತು ಇತಿಹಾಸ';

  @override
  String get deletionChatsBody => 'ನಿಮ್ಮ ಚಾಟ್‌ಗಳು, ಮೆಚ್ಚಿನವುಗಳು ಮತ್ತು ಕರೆ ಇತಿಹಾಸವನ್ನು 14 ದಿನಗಳ ನಂತರ ಅಳಿಸಲಾಗುತ್ತದೆ.';

  @override
  String get deletionRecordsTitle => 'ಕೆಲವು ದಾಖಲೆಗಳನ್ನು ಉಳಿಸಿಕೊಳ್ಳಲಾಗುತ್ತದೆ';

  @override
  String get deletionRecordsBody =>
      'ಕಾನೂನಿನ ಪ್ರಕಾರ ಪಾವತಿ ಮತ್ತು ಕಾನೂನು ದಾಖಲೆಗಳನ್ನು ನಿಮ್ಮ ವೈಯಕ್ತಿಕ ವಿವರಗಳಿಲ್ಲದೆ ಇರಿಸಲಾಗುತ್ತದೆ.';

  @override
  String get deletionUnderstand =>
      'ನನ್ನ ಡೈಮಂಡ್‌ಗಳು ಕಳೆದುಹೋಗುತ್ತವೆ ಮತ್ತು 14 ದಿನಗಳ ನಂತರ ಇದನ್ನು ರದ್ದುಮಾಡಲು ಸಾಧ್ಯವಿಲ್ಲ ಎಂದು ನನಗೆ ಅರ್ಥವಾಗಿದೆ.';

  @override
  String get deletionDelete => 'ಖಾತೆಯನ್ನು ಶಾಶ್ವತವಾಗಿ ಅಳಿಸಿ';

  @override
  String get deletionKeep => 'ನನ್ನ ಖಾತೆ ಇರಲಿ';

  @override
  String get deletionOtpTitle => 'ಅಳಿಸುವುದನ್ನು ಖಚಿತಪಡಿಸಿ';

  @override
  String deletionOtpBody(int length, String phone) {
    return 'ನಾವು $phone ಗೆ ಕಳುಹಿಸಿದ $length-ಅಂಕಿಯ ಕೋಡ್ ನಮೂದಿಸಿ.';
  }

  @override
  String get deletionOtpButton => 'ಖಾತೆ ಅಳಿಸಿ';

  @override
  String get deletionOtpFailed => 'ಕೋಡ್ ಪರಿಶೀಲಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get deletionSendFailed => 'ಕೋಡ್ ಕಳುಹಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get deletionDoneTitle => 'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ಅಳಿಸಲು ನಿಗದಿಪಡಿಸಲಾಗಿದೆ';

  @override
  String deletionDoneBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'ಇದನ್ನು $dateString ರಂದು ಅಳಿಸಲಾಗುತ್ತದೆ. ಅದನ್ನು ಮರಳಿ ಪಡೆಯಲು ಅದಕ್ಕೂ ಮೊದಲು ಲಾಗಿನ್ ಮಾಡಿ.';
  }

  @override
  String get deletionOk => 'ಸರಿ';

  @override
  String get deletionLoadError => 'ನಿಮ್ಮ ಖಾತೆಯ ವಿವರಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get deletionRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get deletionGoBack => 'ಹಿಂದೆ ಹೋಗಿ';

  @override
  String get deletionClose => 'ಮುಚ್ಚಿ';

  @override
  String get chatListTitle => 'ಸಂದೇಶಗಳು';

  @override
  String get chatListSearchHint => 'ಸಂದೇಶಗಳನ್ನು ಹುಡುಕಿ';

  @override
  String get chatListTabChats => 'ಚಾಟ್‌ಗಳು';

  @override
  String get chatListTabRequests => 'ವಿನಂತಿಗಳು';

  @override
  String get chatListTabNotices => 'ಸಿಸ್ಟಮ್ ಸೂಚನೆಗಳು';

  @override
  String get chatListOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get chatListChatOff => 'ಚಾಟ್ ಆಫ್ ಆಗಿದೆ. ಸಂದೇಶಗಳನ್ನು ಪಡೆಯಲು ನಿಮ್ಮ ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ನಿಂದ ಅದನ್ನು ಆನ್ ಮಾಡಿ.';

  @override
  String get chatListTurnOn => 'ಆನ್ ಮಾಡಿ';

  @override
  String get chatListTurnOnFailed => 'ಚಾಟ್ ಆನ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get chatListTyping => 'ಟೈಪ್ ಮಾಡುತ್ತಿದ್ದಾರೆ…';

  @override
  String get chatListYesterday => 'ನಿನ್ನೆ';

  @override
  String chatListUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count ಓದದ ಸಂದೇಶಗಳು', one: '1 ಓದದ ಸಂದೇಶ');
    return '$_temp0';
  }

  @override
  String get chatListMute => 'ಮ್ಯೂಟ್';

  @override
  String get chatListUnmute => 'ಅನ್‌ಮ್ಯೂಟ್';

  @override
  String get chatListDelete => 'ಅಳಿಸಿ';

  @override
  String get chatListDeleteTitle => 'ಈ ಚಾಟ್ ಅಳಿಸುವುದೇ?';

  @override
  String get chatListDeleteBody => 'ಈ ಸಂಭಾಷಣೆಯನ್ನು ನಿಮ್ಮ ಪಟ್ಟಿಯಿಂದ ತೆಗೆದುಹಾಕಲಾಗುತ್ತದೆ. 5 ಸೆಕೆಂಡುಗಳೊಳಗೆ ರದ್ದುಮಾಡಬಹುದು.';

  @override
  String get chatListRemoved => 'ಸಂಭಾಷಣೆ ತೆಗೆದುಹಾಕಲಾಗಿದೆ';

  @override
  String get chatListUndo => 'ರದ್ದುಮಾಡಿ';

  @override
  String get chatListCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String get chatListActionFailed => 'ಅದು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get chatListLoading => 'ಸಂಭಾಷಣೆಗಳು ಲೋಡ್ ಆಗುತ್ತಿವೆ';

  @override
  String get chatListLoadingMore => 'ಇನ್ನಷ್ಟು ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get chatListEmptyTitle => 'ಇನ್ನೂ ಯಾವುದೇ ಸಂಭಾಷಣೆಗಳಿಲ್ಲ.';

  @override
  String get chatListEmptyBody => 'ಮಾತನಾಡಲು ಯಾರನ್ನಾದರೂ ಹುಡುಕಿ.';

  @override
  String get chatListHostEmptyBody => 'ನೀವು ಮಾತನಾಡುವವರ ಸಂದೇಶಗಳು ಇಲ್ಲಿ ಕಾಣುತ್ತವೆ.';

  @override
  String get chatListExplore => 'ಹೋಸ್ಟ್‌ಗಳನ್ನು ಅನ್ವೇಷಿಸಿ';

  @override
  String get chatListNoResultsTitle => 'ಯಾವುದೇ ಫಲಿತಾಂಶಗಳಿಲ್ಲ';

  @override
  String get chatListNoResultsBody => 'ಬೇರೆ ಹೆಸರು ಅಥವಾ ಪದವನ್ನು ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get chatListNoticesEmptyTitle => 'ಹೊಸದೇನೂ ಇಲ್ಲ.';

  @override
  String get chatListNoticesEmptyBody => 'ನಿಮ್ಮ ಖಾತೆ ಮತ್ತು ವಾಲೆಟ್ ಕುರಿತ ಅಪ್‌ಡೇಟ್‌ಗಳು ಇಲ್ಲಿ ಕಾಣುತ್ತವೆ.';

  @override
  String get chatListRequestsEmptyTitle => 'ಹೊಸ ವಿನಂತಿಗಳಿಲ್ಲ.';

  @override
  String get chatListRequestsEmptyBody => 'ನೀವು ಇನ್ನೂ ಮಾತನಾಡದವರ ಹೊಸ ಸಂದೇಶಗಳು ಇಲ್ಲಿ ಕಾಣುತ್ತವೆ.';

  @override
  String get chatListErrorTitle => 'ನಿಮ್ಮ ಸಂದೇಶಗಳನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ';

  @override
  String get chatListErrorBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get chatListRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String chatListRecharged(String amount) {
    return '$amount+ ರೀಚಾರ್ಜ್';
  }

  @override
  String get chatListNewUser => 'ಹೊಸ ಬಳಕೆದಾರ';

  @override
  String get chatListAccept => 'ಸ್ವೀಕರಿಸಿ';

  @override
  String get chatListDecline => 'ತಿರಸ್ಕರಿಸಿ';

  @override
  String chatListAcceptLabel(String name) {
    return '$name ಅವರ ವಿನಂತಿಯನ್ನು ಸ್ವೀಕರಿಸಿ';
  }

  @override
  String chatListDeclineLabel(String name) {
    return '$name ಅವರ ವಿನಂತಿಯನ್ನು ತಿರಸ್ಕರಿಸಿ';
  }

  @override
  String chatListRequestsExpire(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'ವಿನಂತಿಗಳ ಅವಧಿ $days ದಿನಗಳ ನಂತರ ಮುಗಿಯುತ್ತದೆ',
      one: 'ವಿನಂತಿಗಳ ಅವಧಿ 1 ದಿನದ ನಂತರ ಮುಗಿಯುತ್ತದೆ',
    );
    return '$_temp0';
  }

  @override
  String reportTitle(String name) {
    return '$name ಅವರನ್ನು ವರದಿ ಮಾಡಿ';
  }

  @override
  String get reportClose => 'ಮುಚ್ಚಿ';

  @override
  String get reportLoading => 'ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get reportPrivacy => 'ನಿಮ್ಮ ವರದಿ ಗೌಪ್ಯವಾಗಿರುತ್ತದೆ. ಅದು ನೀವೇ ಎಂದು ಅವರಿಗೆ ತಿಳಿಯುವುದಿಲ್ಲ.';

  @override
  String get reportReasonNudity => 'ನಗ್ನತೆ ಅಥವಾ ಅನುಚಿತ ವಿಷಯ';

  @override
  String get reportReasonHarassment => 'ಕಿರುಕುಳ ಅಥವಾ ನಿಂದನೆ';

  @override
  String get reportReasonUnderage => 'ಅಪ್ರಾಪ್ತ ವಯಸ್ಕರೆಂಬ ಶಂಕೆ';

  @override
  String get reportReasonFraud => 'ವಂಚನೆ ಅಥವಾ ಮೋಸ';

  @override
  String get reportReasonImpersonation => 'ಬೇರೆಯವರಂತೆ ನಟಿಸುವುದು';

  @override
  String get reportScreenshot => 'ಸ್ಕ್ರೀನ್‌ಶಾಟ್ (ಐಚ್ಛಿಕ)';

  @override
  String get reportAddScreenshot => 'ಸ್ಕ್ರೀನ್‌ಶಾಟ್ ಸೇರಿಸಿ';

  @override
  String get reportRemoveScreenshot => 'ಸ್ಕ್ರೀನ್‌ಶಾಟ್ ತೆಗೆದುಹಾಕಿ';

  @override
  String get reportScreenshotUploading => 'ಸ್ಕ್ರೀನ್‌ಶಾಟ್ ಅಪ್‌ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get reportScreenshotFailed => 'ಸ್ಕ್ರೀನ್‌ಶಾಟ್ ಅಪ್‌ಲೋಡ್ ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ ಅಥವಾ ಅದನ್ನು ತೆಗೆದುಹಾಕಿ.';

  @override
  String get reportScreenshotRejected => 'ಈ ಚಿತ್ರವನ್ನು ಲಗತ್ತಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ಬೇರೊಂದನ್ನು ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reportCommentHint => 'ಏನಾಯಿತು ಎಂದು ತಿಳಿಸಿ (ಐಚ್ಛಿಕ)';

  @override
  String get reportAlsoBlocks => 'ವರದಿ ಮಾಡಿದರೆ ಈ ವ್ಯಕ್ತಿಯನ್ನು ನಿರ್ಬಂಧಿಸಲಾಗುತ್ತದೆ.';

  @override
  String get reportSubmit => 'ವರದಿ ಮಾಡಿ ಮತ್ತು ನಿರ್ಬಂಧಿಸಿ';

  @override
  String get reportSendFailed => 'ನಿಮ್ಮ ವರದಿ ಕಳುಹಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reportOffline => 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get reportTargetFailed => 'ಈ ವರದಿಯನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get reportRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get reportDoneTitle => 'ನಮಗೆ ತಿಳಿಸಿದ್ದಕ್ಕೆ ಧನ್ಯವಾದಗಳು';

  @override
  String reportDoneBody(String name) {
    return '$name ಅವರನ್ನು ನಿರ್ಬಂಧಿಸಲಾಗಿದೆ. ನಮ್ಮ ಸುರಕ್ಷತಾ ತಂಡ ನಿಮ್ಮ ವರದಿಯನ್ನು ಪರಿಶೀಲಿಸುತ್ತದೆ.';
  }

  @override
  String get reportDoneBodyNoName =>
      'ಈ ವ್ಯಕ್ತಿಯನ್ನು ನಿರ್ಬಂಧಿಸಲಾಗಿದೆ. ನಮ್ಮ ಸುರಕ್ಷತಾ ತಂಡ ನಿಮ್ಮ ವರದಿಯನ್ನು ಪರಿಶೀಲಿಸುತ್ತದೆ.';

  @override
  String reportCaseId(String id) {
    return 'ಪ್ರಕರಣ ID: $id';
  }

  @override
  String get reportDone => 'ಆಯಿತು';

  @override
  String get reportMissingTitle => 'ವರದಿ ಮಾಡಲು ಏನೂ ಇಲ್ಲ';

  @override
  String get reportMissingBody =>
      'ಯಾರನ್ನು ವರದಿ ಮಾಡಬೇಕು ಎಂದು ಈ ಲಿಂಕ್‌ನಲ್ಲಿ ಇಲ್ಲ. ಅವರ ಪ್ರೊಫೈಲ್, ಕರೆ ಅಥವಾ ಚಾಟ್‌ನಿಂದ ವರದಿಯನ್ನು ತೆರೆಯಿರಿ.';

  @override
  String get reportGoBack => 'ಹಿಂದೆ ಹೋಗಿ';

  @override
  String blockConfirmTitle(String name) {
    return '$name ಅವರನ್ನು ನಿರ್ಬಂಧಿಸುವುದೇ?';
  }

  @override
  String get blockConfirmBody =>
      'ಅವರು ನಿಮ್ಮನ್ನು ಹುಡುಕಲು, ಕರೆ ಮಾಡಲು ಅಥವಾ ಸಂದೇಶ ಕಳುಹಿಸಲು ಆಗುವುದಿಲ್ಲ. ನಂತರ ನಿರ್ಬಂಧಿತ ಬಳಕೆದಾರರಲ್ಲಿ ಅನ್‌ಬ್ಲಾಕ್ ಮಾಡಬಹುದು.';

  @override
  String get blockConfirm => 'ನಿರ್ಬಂಧಿಸಿ';

  @override
  String get blockCancel => 'ರದ್ದುಮಾಡಿ';

  @override
  String blockFailed(String name) {
    return '$name ಅವರನ್ನು ನಿರ್ಬಂಧಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';
  }

  @override
  String blockFailedOffline(String name) {
    return 'ನೀವು ಆಫ್‌ಲೈನ್‌ನಲ್ಲಿದ್ದೀರಿ. $name ಅವರನ್ನು ನಿರ್ಬಂಧಿಸಲು ಸಂಪರ್ಕಿಸಿ.';
  }

  @override
  String blockDone(String name) {
    return '$name ಅವರನ್ನು ನಿರ್ಬಂಧಿಸಲಾಗಿದೆ';
  }

  @override
  String get reportScreenshotUnavailable => 'ಸ್ಕ್ರೀನ್‌ಶಾಟ್ ಇನ್ನೂ ಸೇರಿಸಲು ಆಗುವುದಿಲ್ಲ. ಏನಾಯಿತು ಎಂದು ಕೆಳಗೆ ತಿಳಿಸಿ.';

  @override
  String get chatConvMissingTitle => 'ಚಾಟ್ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get chatConvMissingBody => 'ಈ ಲಿಂಕ್ ಚಾಟ್ ತೆರೆಯುವುದಿಲ್ಲ. ಸಂದೇಶಗಳು ಅಥವಾ ಆ ವ್ಯಕ್ತಿಯ ಪ್ರೊಫೈಲ್‌ನಿಂದ ತೆರೆಯಿರಿ.';

  @override
  String get chatConvGoBack => 'ಹಿಂದೆ ಹೋಗಿ';

  @override
  String get chatListNoConversation => 'ಈ ವ್ಯಕ್ತಿಯೊಂದಿಗೆ ನಿಮಗೆ ಇನ್ನೂ ಚಾಟ್ ಇಲ್ಲ.';

  @override
  String withdrawDestOther(String type, String account) {
    return '$type $account';
  }

  @override
  String get chatConvUnmuted => 'ಅಧಿಸೂಚನೆಗಳು ಆನ್ ಆಗಿವೆ';

  @override
  String get kycDocumentRetake => 'ಆ ಫೋಟೋ ಸ್ವೀಕಾರವಾಗಲಿಲ್ಲ. ಒಳ್ಳೆಯ ಬೆಳಕಿನಲ್ಲಿ, ಇಡೀ ಕಾರ್ಡ್ ಕಾಣುವಂತೆ ಮತ್ತೆ ತೆಗೆಯಿರಿ.';

  @override
  String get videoRequest => 'ವೀಡಿಯೊ ಕೇಳಿ';

  @override
  String videoRequestWait(int seconds) {
    return '$seconds ಸೆ. ನಂತರ ವೀಡಿಯೊ';
  }

  @override
  String videoAskTitle(String name) {
    return 'ವೀಡಿಯೊಗೆ ಬದಲಿಸಲು $name ಅವರನ್ನು ಕೇಳಲಾಗುತ್ತಿದೆ…';
  }

  @override
  String videoRate(int rate) {
    return 'ವೀಡಿಯೊ: $rate/ನಿಮಿಷ';
  }

  @override
  String videoAskBilling(String name) {
    return '$name ಒಪ್ಪುವವರೆಗೆ ನೀವು ವಾಯ್ಸ್ ದರವನ್ನೇ ಪಾವತಿಸುತ್ತೀರಿ.';
  }

  @override
  String get videoAskCancel => 'ವಿನಂತಿ ರದ್ದುಮಾಡಿ';

  @override
  String videoOfferTitle(String name) {
    return '$name ವೀಡಿಯೊಗೆ ಬದಲಿಸಲು ಬಯಸುತ್ತಾರೆ';
  }

  @override
  String videoOfferEarn(int net) {
    return 'ನೀವು ಸುಮಾರು $net/ನಿಮಿಷ ಗಳಿಸುತ್ತೀರಿ';
  }

  @override
  String get videoOfferAccept => 'ಒಪ್ಪಿಕೊಳ್ಳಿ';

  @override
  String get videoOfferDecline => 'ತಿರಸ್ಕರಿಸಿ';

  @override
  String get videoOfferCameraBody => 'ವೀಡಿಯೊಗೆ ಬದಲಿಸಲು ಸೆಟ್ಟಿಂಗ್‌ಗಳಲ್ಲಿ ಕ್ಯಾಮೆರಾಗೆ ಅನುಮತಿ ನೀಡಿ.';

  @override
  String get videoOfferOpenSettings => 'ಸೆಟ್ಟಿಂಗ್‌ಗಳನ್ನು ತೆರೆಯಿರಿ';

  @override
  String videoSecondsLeft(int seconds) {
    return '$seconds ಸೆಕೆಂಡ್ ಉಳಿದಿದೆ';
  }

  @override
  String get videoDeclinedToast => 'ಹೋಸ್ಟ್ ವಾಯ್ಸ್ ಮಾತ್ರ ಬಯಸುತ್ತಾರೆ';

  @override
  String videoTimedOutToast(String name) {
    return '$name ಉತ್ತರಿಸಲಿಲ್ಲ. ಒಂದು ನಿಮಿಷದ ನಂತರ ಮತ್ತೆ ಕೇಳಬಹುದು.';
  }

  @override
  String get videoStartedToast => 'ನೀವು ಈಗ ವೀಡಿಯೊದಲ್ಲಿದ್ದೀರಿ';

  @override
  String get videoCooldownToast => 'ಮತ್ತೆ ಕೇಳುವ ಮೊದಲು ಒಂದು ನಿಮಿಷ ಕಾಯಿರಿ.';

  @override
  String get videoLimitToast => 'ಪ್ರತಿ ಕರೆಯಲ್ಲಿ ನೀವು 3 ಬಾರಿ ವೀಡಿಯೊ ಕೇಳಬಹುದು.';

  @override
  String videoWithdrawnToast(String name) {
    return '$name ವೀಡಿಯೊ ವಿನಂತಿಯನ್ನು ರದ್ದುಮಾಡಿದ್ದಾರೆ';
  }

  @override
  String get videoFailedToast => 'ಅದನ್ನು ಕಳುಹಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String homeCardSemantics(String name, String status, String languages, String rating) {
    return '$name, $status, $languages, ರೇಟಿಂಗ್ $rating';
  }

  @override
  String homeCardSemanticsWithState(String name, String status, String state, String languages, String rating) {
    return '$name, $status, $state ನಿಂದ, $languages, ರೇಟಿಂಗ್ $rating';
  }

  @override
  String homeCardVoiceCall(String name) {
    return '$name ಅವರಿಗೆ ವಾಯ್ಸ್ ಕರೆ ಮಾಡಿ';
  }

  @override
  String homeCardVideoCall(String name) {
    return '$name ಅವರಿಗೆ ವೀಡಿಯೊ ಕರೆ ಮಾಡಿ';
  }

  @override
  String homeCardMessage(String name) {
    return '$name ಅವರಿಗೆ ಸಂದೇಶ ಕಳುಹಿಸಿ';
  }

  @override
  String homeCardRate(int rate) {
    return '$rate/ನಿಮಿಷ';
  }

  @override
  String get homeCardVoice => 'ವಾಯ್ಸ್';

  @override
  String get homeCardVideo => 'ವೀಡಿಯೊ';

  @override
  String get offerEyebrowFirst => 'ಮೊದಲ ರೀಚಾರ್ಜ್';

  @override
  String get offerHeadlineFirst => 'ಸ್ವಾಗತ ಆಫರ್';

  @override
  String get offerTitleFirst => 'ಮೊದಲ ರೀಚಾರ್ಜ್ ಸ್ವಾಗತ ಆಫರ್';

  @override
  String get offerEyebrowPromo => 'ಸೀಮಿತ ಅವಧಿ';

  @override
  String get offerHeadlinePromo => 'ರಿಯಾಯಿತಿ ಆಫರ್';

  @override
  String get offerTitlePromo => 'ಸೀಮಿತ ಅವಧಿಯ ರಿಯಾಯಿತಿ ಆಫರ್';

  @override
  String get offerExpiresIn => 'ಮುಗಿಯಲು ಉಳಿದ ಸಮಯ';

  @override
  String offerExpiresSemantics(String time) {
    return '$time ಒಳಗೆ ಮುಗಿಯುತ್ತದೆ';
  }

  @override
  String offerDiamondsSemantics(String diamonds) {
    return '$diamonds ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String offerBonus(String diamonds) {
    return '+$diamonds ಬೋನಸ್ ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String offerPriceSemantics(String price) {
    return 'ಬೆಲೆ $price';
  }

  @override
  String offerDiscountSemantics(String price, String was) {
    return 'ಈಗ $price, ಮೊದಲು $was';
  }

  @override
  String offerDiscountTag(int percent) {
    return '-$percent%';
  }

  @override
  String get offerBuyNow => 'ಈಗ ಖರೀದಿಸಿ';

  @override
  String get offerFootnote => 'ಒಂದು ಬಾರಿಯ ಆಫರ್. Google Play ಅಥವಾ App Store ಮೂಲಕ ಪಾವತಿ.';

  @override
  String get offerClose => 'ಆಫರ್ ಮುಚ್ಚಿ';

  @override
  String offerBalanceSemantics(String balance) {
    return 'ಡೈಮಂಡ್ ಬ್ಯಾಲೆನ್ಸ್ $balance';
  }

  @override
  String get spinEyebrow => 'ತಿರುಗಿಸಿ ಗೆಲ್ಲಿ';

  @override
  String get spinTitle => 'ರೀಚಾರ್ಜ್ ಮೇಲೆ ರಿಯಾಯಿತಿ';

  @override
  String spinSegment(int percent) {
    return '$percent% ರಿಯಾಯಿತಿ';
  }

  @override
  String spinWheelSemantics(String prizes) {
    return 'ಬಹುಮಾನ ಚಕ್ರ: $prizes. ತಿರುಗಿಸಿ';
  }

  @override
  String get spinButton => 'ತಿರುಗಿಸಿ';

  @override
  String get spinSpinning => 'ತಿರುಗುತ್ತಿದೆ…';

  @override
  String spinLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ಇಂದು $count ಸ್ಪಿನ್‌ಗಳು ಉಳಿದಿವೆ',
      one: 'ಇಂದು 1 ಸ್ಪಿನ್ ಉಳಿದಿದೆ',
    );
    return '$_temp0';
  }

  @override
  String get spinNoneLeft => 'ಇಂದು ಯಾವುದೇ ಸ್ಪಿನ್ ಉಳಿದಿಲ್ಲ. ನಾಳೆ ಮತ್ತೆ ಬನ್ನಿ.';

  @override
  String get spinFailed => 'ತಿರುಗಿಸಲು ಆಗಲಿಲ್ಲ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get spinLoadError => 'ಚಕ್ರವನ್ನು ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get spinRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get spinClose => 'ಮುಚ್ಚಿ';

  @override
  String get spinCongratsTitle => 'ಅಭಿನಂದನೆಗಳು!';

  @override
  String get spinCongratsBody => 'ನಿಮ್ಮ ಮುಂದಿನ ರೀಚಾರ್ಜ್ ಮೇಲೆ ರಿಯಾಯಿತಿ ಗೆದ್ದಿದ್ದೀರಿ';

  @override
  String spinCongratsUntil(String date) {
    return '$date ರೊಳಗೆ ಬಳಸಿ';
  }

  @override
  String get spinCongratsNext => 'ನಿಮ್ಮ ಮುಂದಿನ ರೀಚಾರ್ಜ್‌ಗೆ ಅನ್ವಯಿಸಲಾಗುತ್ತದೆ';

  @override
  String get spinCongratsRecharge => 'ಈಗ ರೀಚಾರ್ಜ್ ಮಾಡಿ';

  @override
  String get spinCongratsLater => 'ನಂತರ';

  @override
  String get leaderboardTitle => 'ಲೀಡರ್‌ಬೋರ್ಡ್';

  @override
  String get leaderboardSubtitle => 'ಇತ್ಯರ್ಥವಾದ ಸೇವಾ ಗಳಿಕೆಯ ಆಧಾರಿತ ರ್ಯಾಂಕ್.';

  @override
  String get leaderboardPlace1 => '1ನೇ ಸ್ಥಾನ';

  @override
  String get leaderboardPlace2 => '2ನೇ ಸ್ಥಾನ';

  @override
  String get leaderboardPlace3 => '3ನೇ ಸ್ಥಾನ';

  @override
  String leaderboardPodiumSemantics(String place, String name, String diamonds) {
    return '$place, $name, $diamonds ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String leaderboardRowSemantics(int rank, String name, String diamonds) {
    return 'ಸ್ಥಾನ $rank, $name, $diamonds ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String leaderboardRank(int rank) {
    return '#$rank';
  }

  @override
  String get leaderboardYou => 'ನೀವು';

  @override
  String leaderboardNudge(String diamonds, int rank) {
    return '#$rank ತಲುಪಲು ಇನ್ನೂ $diamonds ಗಳಿಸಿ';
  }

  @override
  String get leaderboardUnranked => 'ಬೋರ್ಡ್‌ಗೆ ಸೇರಲು ಇಂದು ಡೈಮಂಡ್‌ಗಳನ್ನು ಗಳಿಸಿ.';

  @override
  String leaderboardYouSemantics(int rank, String diamonds) {
    return 'ನೀವು, ಶ್ರೇಣಿ $rank, ಇಂದು $diamonds ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String leaderboardYouUnrankedSemantics(String diamonds) {
    return 'ನೀವು, ಇನ್ನೂ ಶ್ರೇಣಿ ಇಲ್ಲ, ಇಂದು $diamonds ಡೈಮಂಡ್‌ಗಳು';
  }

  @override
  String get leaderboardLoading => 'ಲೀಡರ್‌ಬೋರ್ಡ್ ಲೋಡ್ ಆಗುತ್ತಿದೆ';

  @override
  String get leaderboardEmptyTitle => 'ಇನ್ನೂ ಇತ್ಯರ್ಥವಾದ ಗಳಿಕೆ ಇಲ್ಲ';

  @override
  String get leaderboardEmptyBody => 'ಇತ್ಯರ್ಥವಾದ ಸೇವಾ ಗಳಿಕೆ ಇಲ್ಲಿ ಕಾಣುತ್ತದೆ.';

  @override
  String get leaderboardErrorTitle => 'ಲೀಡರ್‌ಬೋರ್ಡ್ ಲೋಡ್ ಮಾಡಲು ಆಗಲಿಲ್ಲ';

  @override
  String get leaderboardErrorBody => 'ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get leaderboardRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get verifyPositionCorrect => 'ಉದಾಹರಣೆ: ಸರಿಯಾದ ಸ್ಥಾನ';

  @override
  String get verifyPositionIncorrect => 'ಉದಾಹರಣೆ: ನಿಮ್ಮ ಮುಖವನ್ನು ಮಾರ್ಗದರ್ಶಿಯ ಒಳಗೆ ಇರಿಸಿ';

  @override
  String get verifyPositionSkip => 'ಬಿಟ್ಟುಬಿಡಿ';

  @override
  String get verifyPositionReplay => 'ಮಾರ್ಗದರ್ಶಿ ಮತ್ತೆ ನೋಡಿ';

  @override
  String get verifyScriptPending => 'ಸಿದ್ಧತೆ ಪೂರ್ಣಗೊಂಡ ನಂತರ ನಿಮ್ಮ ಸ್ಕ್ರಿಪ್ಟ್ ಇಲ್ಲಿ ಕಾಣಿಸುತ್ತದೆ.';

  @override
  String get verifyVideoReviewTitle => 'ನಿಮ್ಮ ಪರಿಶೀಲನಾ\nವೀಡಿಯೊ ನೋಡಿ';

  @override
  String get verifyVideoSendingTitle => 'ನಿಮ್ಮ ಪರಿಶೀಲನಾ\nವೀಡಿಯೊ ಸಲ್ಲಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get verifyVideoReviewHint => 'ಸಲ್ಲಿಸುವ ಮೊದಲು ನಿಮ್ಮ ವೀಡಿಯೊ ಪರಿಶೀಲಿಸಿ.';

  @override
  String get verifyVideoPause => 'ವೀಡಿಯೊ ವಿರಾಮಗೊಳಿಸಿ';

  @override
  String get verifyVideoPlaybackError => 'ಈ ವೀಡಿಯೊ ಪ್ಲೇ ಮಾಡಲು ಆಗಲಿಲ್ಲ.';

  @override
  String get verifyVideoPreparingPlayback => 'ಪ್ಲೇ ಮಾಡಲು ಸಿದ್ಧಪಡಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get verifyCameraUnavailable => 'ನಿಮ್ಮ ಕ್ಯಾಮೆರಾ ಆರಂಭವಾಗಲಿಲ್ಲ. ಅದು ಲಭ್ಯವಿದೆಯೇ ಎಂದು ಪರಿಶೀಲಿಸಿ, ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get verifyCameraRetry => 'ಕ್ಯಾಮೆರಾ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get verifyVideoPreparing => 'ವೀಡಿಯೊ ಸಿದ್ಧಪಡಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get verifyVideoFinalizing => 'ಪೂರ್ಣಗೊಳ್ಳುತ್ತಿದೆ… 100%';

  @override
  String get verifyVideoPreparationFailed => 'ಈ ವೀಡಿಯೊ ಸಿದ್ಧಪಡಿಸಲು ಆಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ರೆಕಾರ್ಡ್ ಮಾಡಿ.';

  @override
  String get verifyVideoSubmitFailed => 'ನಿಮ್ಮ ವೀಡಿಯೊ ಸಲ್ಲಿಸಲು ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get resultPermanentTitle => 'ಈ ಅರ್ಜಿಗೆ ಅನುಮೋದನೆ ಸಿಗಲಿಲ್ಲ';

  @override
  String get resultReasonLabel => 'ತಿರಸ್ಕಾರದ ಕಾರಣ';

  @override
  String get resultReasonPoorLightingTitle => 'ಬೆಳಕು ಕಡಿಮೆಯಿದೆ';

  @override
  String get resultReasonScriptMismatchTitle => 'ನಿಗದಿತ ಪಠ್ಯಕ್ಕೆ ಹೊಂದಿಕೆಯಾಗಿಲ್ಲ';

  @override
  String get resultReasonLivenessFailedTitle => 'ನೇರ ರೆಕಾರ್ಡಿಂಗ್ ದೃಢಪಟ್ಟಿಲ್ಲ';

  @override
  String get resultReasonFaceNotVisibleTitle => 'ಮುಖ ಸ್ಪಷ್ಟವಾಗಿ ಕಾಣುತ್ತಿಲ್ಲ';

  @override
  String get resultReasonSuspectedMinorTitle => 'ಅರ್ಜಿದಾರರ ವಯಸ್ಸು 18ಕ್ಕಿಂತ ಕಡಿಮೆ ಇರಬಹುದು';

  @override
  String get resultReasonDuplicateAccountTitle => 'ನಕಲಿ ಖಾತೆ';

  @override
  String get resultRetryUnavailable => 'ಈಗ ರೆಕಾರ್ಡಿಂಗ್ ಲಭ್ಯವಿಲ್ಲ. ದಯವಿಟ್ಟು ನಂತರ ಮತ್ತೆ ಪರಿಶೀಲಿಸಿ.';

  @override
  String resultRetryAfter(String time) {
    return 'ನೀವು $time ನಂತರ ಮತ್ತೆ ದಾಖಲಿಸಬಹುದು.';
  }

  @override
  String get dashConnectingTitle => 'ಆನ್‌ಲೈನ್ ಆಗುತ್ತಿದೆ…';

  @override
  String get dashDisconnectingTitle => 'ಆಫ್‌ಲೈನ್ ಆಗುತ್ತಿದೆ…';

  @override
  String get dashElsewhereTitle => 'ಬೇರೆ ಸಾಧನದಲ್ಲಿ ಆನ್‌ಲೈನ್';

  @override
  String get dashElsewhereBody =>
      'ನೀವು ಬೇರೆ ಸಾಧನದಲ್ಲಿ ಆನ್‌ಲೈನ್ ಇದ್ದೀರಿ. ಅಲ್ಲಿ ಆಫ್‌ಲೈನ್ ಆಗಿ ಅಥವಾ ಸಂಪರ್ಕದ ಅವಧಿ ಮುಗಿಯುವವರೆಗೆ ಕಾಯಿರಿ.';

  @override
  String get dashReconnectingTitle => 'ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get dashReconnectingBody => 'ಲಭ್ಯತೆಯನ್ನು ದೃಢಪಡಿಸಲಾಗಿಲ್ಲ. ಮತ್ತೆ ಸಂಪರ್ಕಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get dashActivityUnavailable => 'ಕರೆ ಸೌಲಭ್ಯ ಲಭ್ಯವಾದಾಗ ಚಟುವಟಿಕೆ ಇಲ್ಲಿ ಕಾಣಿಸುತ್ತದೆ.';

  @override
  String get dashEarningsUnavailable => 'ಗಳಿಕೆ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ. ಗಳಿಕೆಯ ಮೊತ್ತವನ್ನು ಇನ್ನೂ ಲೆಕ್ಕ ಹಾಕಿಲ್ಲ.';

  @override
  String get dashStatsError => 'ಚಟುವಟಿಕೆ ಲೋಡ್ ಆಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get dashNoActivity => 'ಇನ್ನೂ ಯಾವುದೇ ಚಟುವಟಿಕೆ ಇಲ್ಲ.';

  @override
  String get dashProfilePreview => 'ಪೂರ್ವವೀಕ್ಷಣೆ';

  @override
  String get dashChannelsPreviewHint => 'ನಿಮ್ಮ ಚಾನಲ್ ಆದ್ಯತೆಗಳನ್ನು ಉಳಿಸಲಾಗಿದೆ. ಕರೆಗಳು ಮತ್ತು ಚಾಟ್ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get dashReviewRequirements => 'ಅಗತ್ಯಗಳನ್ನು ಪರಿಶೀಲಿಸಿ';

  @override
  String get dashWelcomeBack => 'ಮತ್ತೆ ಸ್ವಾಗತ 👋';

  @override
  String get dashHostAvailability => 'ಹೋಸ್ಟ್ ಲಭ್ಯತೆ';

  @override
  String get dashGoOnline => 'ಆನ್‌ಲೈನ್‌ಗೆ ಬನ್ನಿ';

  @override
  String get dashGoOffline => 'ಆಫ್‌ಲೈನ್‌ಗೆ ಹೋಗಿ';

  @override
  String get dashCallPreferences => 'ಕರೆ ಆದ್ಯತೆಗಳು';

  @override
  String get dashCallPreferencesBody => 'ಕರೆಗಳನ್ನು ಹೇಗೆ ಸ್ವೀಕರಿಸಬೇಕೆಂದು ಆರಿಸಿ.';

  @override
  String get dashVoiceCalls => 'ಧ್ವನಿ ಕರೆಗಳು';

  @override
  String get dashVoiceCallsBody => 'ಬಳಕೆದಾರರಿಂದ ಧ್ವನಿ ಕರೆಗಳನ್ನು ಸ್ವೀಕರಿಸಿ';

  @override
  String get dashVideoCalls => 'ವೀಡಿಯೊ ಕರೆಗಳು';

  @override
  String get dashVideoCallsBody => 'ಬಳಕೆದಾರರಿಂದ ವೀಡಿಯೊ ಕರೆಗಳನ್ನು ಸ್ವೀಕರಿಸಿ';

  @override
  String get dashMetricUnavailable => '—';

  @override
  String get dashMetricsUnavailableBody => 'ಚಟುವಟಿಕೆ ಮತ್ತು ಗಳಿಕೆ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get profilePersonalDetails => 'ವೈಯಕ್ತಿಕ ವಿವರಗಳು';

  @override
  String get profilePhoneLabel => 'ಫೋನ್ ಸಂಖ್ಯೆ';

  @override
  String get profileWalletTitle => 'ನಿಮ್ಮ ವಾಲೆಟ್';

  @override
  String get profileDiamondBalance => 'ಡೈಮಂಡ್ ಬ್ಯಾಲೆನ್ಸ್';

  @override
  String get profileUserAccount => 'ವೈಯಕ್ತಿಕ ಪ್ರೊಫೈಲ್';

  @override
  String get profileHostAccount => 'ಹೋಸ್ಟ್ ಪ್ರೊಫೈಲ್';

  @override
  String profileId(String id) {
    return 'ಐಡಿ: $id';
  }

  @override
  String get profileValueUnavailable => 'ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get profileCoverTitle => 'ಕವರ್ ಫೋಟೋ';

  @override
  String get profileIntroAudioTitle => 'ಪರಿಚಯ ಆಡಿಯೊ';

  @override
  String get profileIntroRecord => 'ಪರಿಚಯ ರೆಕಾರ್ಡ್ ಮಾಡಿ';

  @override
  String get profileDuration => 'ಅವಧಿ';

  @override
  String get profileCallRatesTitle => 'ಕರೆ ದರಗಳು';

  @override
  String get profileRateUnit => 'ಡೈಮಂಡ್ / ನಿಮಿಷ';

  @override
  String get profileRateLimits => 'ಅನುಮತಿಸಿದ ಮಿತಿ';

  @override
  String get profileEditingUnavailable => 'ಪ್ರೊಫೈಲ್ ಸಂಪಾದನೆ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get profileAudioLimit => 'ಗರಿಷ್ಠ ಅವಧಿ';

  @override
  String get profileMediaReview => 'ಪರಿಶೀಲನೆ ಸ್ಥಿತಿ';

  @override
  String get profileAudioUpload => 'ಆಡಿಯೊ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ';

  @override
  String get callNonBillable => 'ಪರೀಕ್ಷಾ ಕರೆ · ಶುಲ್ಕವಿಲ್ಲ';

  @override
  String get callConnectingAudio => 'ಆಡಿಯೋ ಸಂಪರ್ಕಿಸಲಾಗುತ್ತಿದೆ…';

  @override
  String get callAudioResult => 'ಆಡಿಯೋ ಕರೆ';

  @override
  String get callEndReasonTitle => 'ಫಲಿತಾಂಶ';

  @override
  String get callEndHungUp => 'ಕರೆ ಪೂರ್ಣಗೊಂಡಿದೆ';

  @override
  String get callEndCancelled => 'ಕರೆ ಮಾಡಿದವರು ರದ್ದುಗೊಳಿಸಿದ್ದಾರೆ';

  @override
  String get callEndDeclined => 'ಹೋಸ್ಟ್ ನಿರಾಕರಿಸಿದ್ದಾರೆ';

  @override
  String get callEndNoAnswer => 'ಉತ್ತರವಿಲ್ಲ';

  @override
  String get callEndUnavailable => 'ಹೋಸ್ಟ್ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get callEndDropped => 'ಸಂಪರ್ಕ ಕಡಿತಗೊಂಡಿದೆ';

  @override
  String get callEndOther => 'ಕರೆ ಮುಗಿದಿದೆ';

  @override
  String get callControlAudio => 'ಆಡಿಯೊ';

  @override
  String get callControlEnd => 'ಮುಗಿಸಿ';

  @override
  String get callControlAnswer => 'ಉತ್ತರಿಸಿ';

  @override
  String get callAgain => 'ಮತ್ತೆ ಕರೆ ಮಾಡಿ';

  @override
  String get callKeepVoice => 'ಧ್ವನಿ ಮುಂದುವರಿಸಿ';

  @override
  String get callAcceptVideo => 'ವೀಡಿಯೊ ಸ್ವೀಕರಿಸಿ';

  @override
  String get callVoiceContinues => 'ಧ್ವನಿ ಕರೆ ಮುಂದುವರಿಯುತ್ತದೆ';

  @override
  String get callVideoUnavailableTitle => 'ವೀಡಿಯೊ ಕರೆ ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ';

  @override
  String get callVideoUnavailableBody => 'ನೀವು ಈ ಧ್ವನಿ ಕರೆಯನ್ನು ಮುಂದುವರಿಸಬಹುದು.';

  @override
  String get callControlEmojis => 'ಇಮೋಜಿಗಳು';

  @override
  String get callMinimize => 'ಕರೆಯನ್ನು ಚಿಕ್ಕದಾಗಿಸಿ';

  @override
  String get callFloatingSoon => 'ತೇಲುವ ಕರೆಗಳು ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿವೆ. ಕರೆ ಮುಂದುವರಿಸಲು Dilki ತೆರೆದಿಡಿ.';

  @override
  String get callChatSoon => 'ಚಾಟ್ ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿದೆ. ನಿಮ್ಮ ಕರೆ ಮುಂದುವರಿಯುತ್ತದೆ.';

  @override
  String get callReactionsSoon => 'ಪ್ರತಿಕ್ರಿಯೆಗಳು ಶೀಘ್ರದಲ್ಲೇ ಬರಲಿವೆ. ನಿಮ್ಮ ಕರೆ ಮುಂದುವರಿಯುತ್ತದೆ.';

  @override
  String get callPreviewOnly => 'ಶೀಘ್ರದಲ್ಲೇ';

  @override
  String get callShowControls => 'ಕರೆ ನಿಯಂತ್ರಣಗಳನ್ನು ತೋರಿಸಿ';

  @override
  String get callHideControls => 'ಕರೆ ನಿಯಂತ್ರಣಗಳನ್ನು ಮರೆಮಾಡಿ';

  @override
  String get callSwapVideo => 'ವೀಡಿಯೊ ಪೂರ್ವವೀಕ್ಷಣೆಗಳನ್ನು ಬದಲಿಸಿ';

  @override
  String get callReactionLove => '❤️';

  @override
  String get callReactionLoveLabel => 'ಪ್ರೀತಿ';

  @override
  String get callReactionSmile => '😊';

  @override
  String get callReactionSmileLabel => 'ನಗುಮುಖ';

  @override
  String get callReactionLaugh => '😂';

  @override
  String get callReactionLaughLabel => 'ನಗು';

  @override
  String get callReactionClap => '👏';

  @override
  String get callReactionClapLabel => 'ಚಪ್ಪಾಳೆ';

  @override
  String get callReactionWave => '👋';

  @override
  String get callReactionWaveLabel => 'ಕೈಬೀಸು';

  @override
  String get callReactionCelebrate => '🎉';

  @override
  String get callReactionCelebrateLabel => 'ಸಂಭ್ರಮ';

  @override
  String dashAvailableUntil(String time) {
    return '$time (IST) ವರೆಗೆ ಲಭ್ಯ.';
  }

  @override
  String get dashBackgroundUnavailable =>
      'ಹಿನ್ನೆಲೆ ಕರೆಗಳಿಗೆ ಅಧಿಸೂಚನೆಗಳು ಮತ್ತು ನೋಂದಾಯಿತ ಸಾಧನ ಬೇಕು. ನೋಂದಣಿ ಆಗುವವರೆಗೆ Dilki ತೆರೆದಿಡಿ.';

  @override
  String get dashAvailabilityExpired => 'ನಿಮ್ಮ ಲಭ್ಯತೆ ಮುಗಿದಿದೆ. ಹೊಸ 30 ನಿಮಿಷದ ಅವಧಿಗಾಗಿ ಆನ್‌ಲೈನ್‌ಗೆ ಹೋಗಿ ಒತ್ತಿ.';

  @override
  String get callHistoryCompleted => 'ಪೂರ್ಣಗೊಂಡಿದೆ';

  @override
  String get callHistoryUnanswered => 'ಉತ್ತರಿಸಿಲ್ಲ';

  @override
  String get callHistoryDeclined => 'ನಿರಾಕರಿಸಲಾಗಿದೆ';

  @override
  String get callHistoryCancelled => 'ರದ್ದಾಗಿದೆ';

  @override
  String get callHistoryFailed => 'ವಿಫಲವಾಗಿದೆ';

  @override
  String get callHistoryInterrupted => 'ಅಡಚಣೆಯಾಗಿದೆ';

  @override
  String get callHistoryUnavailable => 'ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get callEndBlocked => 'ನಿಮ್ಮಲ್ಲಿ ಒಬ್ಬರು ಇನ್ನೊಬ್ಬರನ್ನು ಬ್ಲಾಕ್ ಮಾಡಿರುವುದರಿಂದ ಕರೆ ಕೊನೆಗೊಂಡಿದೆ.';

  @override
  String get callInteractionBlocked => 'ನೀವು ಈ ಖಾತೆಯನ್ನು ಸಂಪರ್ಕಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ.';

  @override
  String hostsProfileRetryAfter(String time) {
    return 'ದಯವಿಟ್ಟು $time ಕಾಯಿರಿ, ನಂತರ ಈ ಪ್ರೊಫೈಲ್ ಅನ್ನು ಮತ್ತೆ ತೆರೆಯಿರಿ.';
  }

  @override
  String get failureOfflineBody => 'ಇಂಟರ್ನೆಟ್‌ಗೆ ಸಂಪರ್ಕಿಸಿ, ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureConnectionBody => 'Dilki ಅನ್ನು ಸಂಪರ್ಕಿಸಲಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureTimeoutBody => 'ವಿನಂತಿಗೆ ಹೆಚ್ಚು ಸಮಯ ಹಿಡಿಯಿತು. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureServerBody => 'Dilki ಈ ವಿನಂತಿಯನ್ನು ಪೂರ್ಣಗೊಳಿಸಲಾಗಲಿಲ್ಲ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureUnavailableBody => 'ಈ ವಿಷಯ ಈಗ ಲಭ್ಯವಿಲ್ಲ. ಹಿಂದಿರುಗಿ ಬೇರೆ ಆಯ್ಕೆಯನ್ನು ಆರಿಸಿ.';

  @override
  String get failureForbiddenBody => 'ನಿಮ್ಮ ಖಾತೆಗೆ ಈ ವಿಷಯ ಅಥವಾ ಕ್ರಿಯೆಗೆ ಪ್ರವೇಶವಿಲ್ಲ.';

  @override
  String get failureSessionBody => 'ನಿಮ್ಮ ಸೆಷನ್ ಅವಧಿ ಮುಗಿದಿದೆ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಸೈನ್ ಇನ್ ಮಾಡಿ.';

  @override
  String failureRateLimitBody(String time) {
    return 'ದಯವಿಟ್ಟು $time ಕಾಯಿರಿ, ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';
  }

  @override
  String get failureRateLimitUnknownBody => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸುವ ಮೊದಲು ಸ್ವಲ್ಪ ಕಾಯಿರಿ.';

  @override
  String get failureUnexpectedBody => 'ಇದನ್ನು ಸರಿಯಾಗಿ ಲೋಡ್ ಮಾಡಲಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureSecureBody => 'ಸುರಕ್ಷಿತ ಸಂಪರ್ಕವನ್ನು ಸ್ಥಾಪಿಸಲಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureValidationBody => 'ಕೆಲವು ವಿವರಗಳನ್ನು ಸ್ವೀಕರಿಸಲಾಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸುವ ಮೊದಲು ಅವನ್ನು ಪರಿಶೀಲಿಸಿ.';

  @override
  String failureRetryIn(String time) {
    return '$time ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';
  }

  @override
  String get homeLoadFailedTitle => 'ಹೋಸ್ಟ್‌ಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗಲಿಲ್ಲ';

  @override
  String get homeRefreshFailedTitle => 'ಹೋಸ್ಟ್‌ಗಳ ಮಾಹಿತಿಯನ್ನು ನವೀಕರಿಸಲಾಗಲಿಲ್ಲ';

  @override
  String get hostsProfileLoadFailedTitle => 'ಪ್ರೊಫೈಲ್ ಲೋಡ್ ಮಾಡಲಾಗಲಿಲ್ಲ';

  @override
  String get hostsProfileRefreshFailedTitle => 'ಪ್ರೊಫೈಲ್ ಮಾಹಿತಿಯನ್ನು ನವೀಕರಿಸಲಾಗಲಿಲ್ಲ';

  @override
  String get hostsFiltersLoadFailedTitle => 'ಫಿಲ್ಟರ್‌ಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗಲಿಲ್ಲ';

  @override
  String get verificationStatusUnavailableTitle => 'ಪರಿಶೀಲನೆಯ ಸ್ಥಿತಿ ಲಭ್ಯವಿಲ್ಲ';

  @override
  String get editProfilePhotoRejected => 'ಈ ಫೋಟೋವನ್ನು ಸ್ವೀಕರಿಸಲಾಗಲಿಲ್ಲ. ಬೇರೆ ಫೋಟೋ ಆರಿಸಿ.';

  @override
  String get editProfilePhotoTooLarge => 'ಈ ಫೋಟೋ ತುಂಬಾ ದೊಡ್ಡದಾಗಿದೆ. ಚಿಕ್ಕ ಫೋಟೋ ಆರಿಸಿ.';

  @override
  String get editProfilePhotoPermission =>
      'ಫೋಟೋ ಪ್ರವೇಶ ಆಫ್ ಆಗಿದೆ. ಸೆಟ್ಟಿಂಗ್‌ಗಳಲ್ಲಿ ಅನುಮತಿ ನೀಡಿ, ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get editProfilePhotoReadFailed => 'ಈ ಫೋಟೋವನ್ನು ತೆರೆಯಲಾಗಲಿಲ್ಲ. ಬೇರೆ ಫೋಟೋ ಆರಿಸಿ ಅಥವಾ ಹೊಸದನ್ನು ತೆಗೆಯಿರಿ.';

  @override
  String get verificationUploadFailedTitle => 'ವೀಡಿಯೊ ಸಲ್ಲಿಸಲಾಗಲಿಲ್ಲ';

  @override
  String get editProfilePhotoProcessing => 'ಈ ಫೋಟೋವನ್ನು ಇನ್ನೂ ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ. ಸ್ವಲ್ಪ ಸಮಯದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureStorageBody => 'ಉಳಿಸಿದ ಅಪ್ಲಿಕೇಶನ್ ಡೇಟಾವನ್ನು ಪ್ರವೇಶಿಸಲಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get failureConfigurationBody =>
      'ಪ್ರಸ್ತುತ ಸೆಟ್ಟಿಂಗ್‌ಗಳೊಂದಿಗೆ Dilki ಸಂಪರ್ಕಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ದಯವಿಟ್ಟು ಬೆಂಬಲವನ್ನು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get editProfileSaveFailedTitle => 'ಬದಲಾವಣೆಗಳನ್ನು ಉಳಿಸಲಾಗಲಿಲ್ಲ';

  @override
  String get editProfilePhotoFailedTitle => 'ಫೋಟೋ ನವೀಕರಿಸಲಾಗಲಿಲ್ಲ';

  @override
  String get restoreLoadFailedTitle => 'ಖಾತೆಯ ವಿವರಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗಲಿಲ್ಲ';

  @override
  String get restoreActionFailedTitle => 'ಖಾತೆಯನ್ನು ಮರುಸ್ಥಾಪಿಸಲಾಗಲಿಲ್ಲ';

  @override
  String get chatNoticesLoadFailedTitle => 'ಸೂಚನೆಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗಲಿಲ್ಲ';

  @override
  String get chatRequestsLoadFailedTitle => 'ಸಂದೇಶ ವಿನಂತಿಗಳನ್ನು ಲೋಡ್ ಮಾಡಲಾಗಲಿಲ್ಲ';

  @override
  String get qmSetupFailedTitle => 'ಕ್ವಿಕ್ ಮ್ಯಾಚ್ ಲೋಡ್ ಆಗಲಿಲ್ಲ';

  @override
  String get qmLanguagePreferenceBody =>
      'ಮೊದಲು ನಾನು ಆಯ್ದ ಭಾಷೆಗಳ ಹೋಸ್ಟ್‌ಗಳನ್ನು ಹುಡುಕಿ. ಯಾರೂ ಲಭ್ಯವಿಲ್ಲದಿದ್ದರೆ ಬೇರೆ ಲಭ್ಯವಿರುವ ಹೋಸ್ಟ್‌ಗೆ ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get qmAlreadyInCall => 'ನೀವು ಈಗಾಗಲೇ ಒಂದು ಕರೆಯಲ್ಲಿದ್ದೀರಿ.';

  @override
  String get qmUnavailable => 'ಈ ಖಾತೆಗೆ ಕ್ವಿಕ್ ಮ್ಯಾಚ್ ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String get qmMicrophoneRequired => 'ಕರೆ ಪ್ರಾರಂಭಿಸಲು ಮೈಕ್ರೋಫೋನ್ ಅನುಮತಿ ನೀಡಿ.';

  @override
  String get qmCameraRequired => 'ವೀಡಿಯೊ ಕರೆ ಪ್ರಾರಂಭಿಸಲು ಕ್ಯಾಮೆರಾ ಮತ್ತು ಮೈಕ್ರೋಫೋನ್ ಅನುಮತಿ ನೀಡಿ.';

  @override
  String get qmLanguageFallback => 'ಬೇರೆ ಲಭ್ಯವಿರುವ ಹೋಸ್ಟ್‌ಗೆ ಸಂಪರ್ಕಿಸಲಾಗುತ್ತಿದೆ';

  @override
  String get qmAnyLanguageBody => 'ಭಾಷೆಯನ್ನು ಪರಿಗಣಿಸದೆ ಲಭ್ಯವಿರುವ ಯಾವುದೇ ಹೋಸ್ಟ್ ಅನ್ನು ಹುಡುಕಿ.';

  @override
  String get chatFreeTest => 'ಪರೀಕ್ಷಾ ಚಾಟ್ ಉಚಿತ. ಡೈಮಂಡ್ ಕಡಿತವಾಗುವುದಿಲ್ಲ.';

  @override
  String get chatAcceptRequests => 'ಹೊಸ ಸಂದೇಶ ವಿನಂತಿಗಳನ್ನು ಸ್ವೀಕರಿಸಿ';

  @override
  String get chatAcceptRequestsBody => 'ವಿನಂತಿಗಳನ್ನು ನಿಲ್ಲಿಸಿದರೂ ಈಗಿರುವ ಸಂಭಾಷಣೆಗಳು ಮುಂದುವರಿಯುತ್ತವೆ.';

  @override
  String get chatOfflineDelivery => 'ಸಂದೇಶಗಳು ಉಳಿದಿವೆ. ಹೋಸ್ಟ್ ಮರಳಿದಾಗ ಓದಬಹುದು.';

  @override
  String get chatPushMessage => 'ನಿಮಗೆ ಹೊಸ ಸಂದೇಶ ಬಂದಿದೆ';

  @override
  String get chatPushRequest => 'ನಿಮಗೆ ಹೊಸ ಸಂದೇಶ ವಿನಂತಿ ಬಂದಿದೆ';

  @override
  String get paymentCongratulations => 'ಅಭಿನಂದನೆಗಳು!';

  @override
  String get paymentCelebrationBody => 'ನಿಮ್ಮ ಡೈಮಂಡ್‌ಗಳು ಬಳಕೆಗೆ ಸಿದ್ಧವಾಗಿವೆ.';

  @override
  String get paymentCelebrationAction => 'ಮುಂದುವರಿಯೋಣ';

  @override
  String get paymentInitiatedTitle => 'ಪಾವತಿ ಪ್ರಾರಂಭವಾಗಿದೆ';

  @override
  String get paymentInitiatedBody => 'ನಿಮ್ಮ ಪಾವತಿ ವಿನಂತಿಯನ್ನು ಸ್ವೀಕರಿಸಲಾಗಿದೆ.';

  @override
  String get paymentBankTitle => 'ಬ್ಯಾಂಕ್ ದೃಢೀಕರಣ';

  @override
  String get paymentBankBody => 'ಬ್ಯಾಂಕ್ ದೃಢೀಕರಣಕ್ಕಾಗಿ ಕಾಯುತ್ತಿದ್ದೇವೆ.';

  @override
  String get paymentCreditTitle => 'ಡೈಮಂಡ್‌ಗಳು ಜಮೆಯಾಗುತ್ತವೆ';

  @override
  String get paymentCreditBody => 'ನಿಮ್ಮ ಡೈಮಂಡ್‌ಗಳು ವಾಲೆಟ್‌ನಲ್ಲಿ ಕಾಣಿಸಿಕೊಳ್ಳುತ್ತವೆ.';

  @override
  String get storeAddDiamonds => 'ಡೈಮಂಡ್‌ಗಳನ್ನು ಸೇರಿಸಿ';

  @override
  String get storeDiamonds => 'ಡೈಮಂಡ್‌ಗಳು';

  @override
  String get storeRecommended => 'ಶಿಫಾರಸು';

  @override
  String storeDiamondValue(String price) {
    return '1 ಡೈಮಂಡ್ = $price';
  }

  @override
  String get storePopular => 'ಜನಪ್ರಿಯ';

  @override
  String get storeMoreBundles => 'ಇನ್ನಷ್ಟು ಬಂಡಲ್‌ಗಳು';

  @override
  String get storeLearnMoreDiamonds => 'ವಜ್ರಗಳ ಬಗ್ಗೆ ಇನ್ನಷ್ಟು ತಿಳಿಯಿರಿ';

  @override
  String get storeDiamondInfoTitle => 'ವಜ್ರಗಳ ಬಗ್ಗೆ';

  @override
  String get storeDiamondInfoBody =>
      'ವಾಯ್ಸ್ ಕರೆಗಳು, ವೀಡಿಯೊ ಕರೆಗಳು ಮತ್ತು ಪಾವತಿಸಿದ ಸಂದೇಶಗಳಿಗೆ ವಜ್ರಗಳನ್ನು ಬಳಸಿ. ಪಾವತಿ ಯಶಸ್ವಿಯಾದ ನಂತರ ವಾಲೆಟ್ ಬ್ಯಾಲೆನ್ಸ್ ನವೀಕರಿಸುತ್ತದೆ.';

  @override
  String get storeInfoClose => 'ಮುಚ್ಚಿ';

  @override
  String get storeDiamondRounding =>
      'ವಾಲೆಟ್ ಬ್ಯಾಲೆನ್ಸ್ ಮತ್ತು ಬಂಡಲ್‌ನ ಒಟ್ಟು ವಜ್ರಗಳನ್ನು ಪ್ರದರ್ಶನಕ್ಕಾಗಿ ಹತ್ತಿರದ ಪೂರ್ಣ ವಜ್ರಕ್ಕೆ ಪೂರ್ಣಾಂಕಗೊಳಿಸಲಾಗುತ್ತದೆ. 0.5 ಅಥವಾ ಹೆಚ್ಚಿನ ಭಾಗವನ್ನು ಮೇಲಕ್ಕೆ ಪೂರ್ಣಾಂಕಗೊಳಿಸಲಾಗುತ್ತದೆ; ಉದಾಹರಣೆಗೆ, 20.67 ವಜ್ರಗಳು 21 ಎಂದು ಕಾಣಿಸುತ್ತವೆ. ನಿಮ್ಮ ನಿಖರವಾದ ಭಾಗಶಃ ಬ್ಯಾಲೆನ್ಸ್ ಉಳಿಯುತ್ತದೆ ಮತ್ತು ಜಮೆ ಹಾಗೂ ಬಳಕೆಯ ಶುಲ್ಕಗಳಿಗೆ ಅದನ್ನೇ ಬಳಸಲಾಗುತ್ತದೆ. ಪ್ರದರ್ಶನಕ್ಕಾಗಿ ಪೂರ್ಣಾಂಕಗೊಳಿಸುವುದರಿಂದ ವಜ್ರಗಳು ಸೇರುವುದಿಲ್ಲ ಅಥವಾ ಕಡಿಮೆಯಾಗುವುದಿಲ್ಲ.';

  @override
  String get hostEarningsLast7 => 'ಕಳೆದ 7 ದಿನಗಳು';

  @override
  String get hostEarningsLast30 => 'ಕಳೆದ 30 ದಿನಗಳು';

  @override
  String get hostEarningsLast90 => 'ಕಳೆದ 90 ದಿನಗಳು';

  @override
  String get hostEarningsLastYear => 'ಕಳೆದ ಒಂದು ವರ್ಷ';

  @override
  String get hostEarningsFilterTitle => 'ಗಳಿಕೆಯನ್ನು ಫಿಲ್ಟರ್ ಮಾಡಿ';

  @override
  String get hostEarningsPeriodTotal => 'ಈ ಅವಧಿಯಲ್ಲಿ ಜಮೆ';

  @override
  String get hostEarningsVoice => 'ವಾಯ್ಸ್ ಕರೆಗಳು';

  @override
  String get hostEarningsVideo => 'ವೀಡಿಯೊ ಕರೆಗಳು';

  @override
  String get hostEarningsMessages => 'ಸಂದೇಶಗಳು';

  @override
  String hostEarningsMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ಪಾವತಿಸಿದ ಸಂದೇಶಗಳು',
      one: '1 ಪಾವತಿಸಿದ ಸಂದೇಶ',
    );
    return '$_temp0';
  }

  @override
  String get hostEarningsActivity => 'ಗಳಿಕೆಯ ವಿವರ';

  @override
  String get hostEarningsTimeNote =>
      'ದಿನಾಂಕಗಳು ಭಾರತದ ಸಮಯದಲ್ಲಿವೆ. ಕರೆ ಅವಧಿಯು ಈ ಅವಧಿಗೆ ಜಮೆಯಾದ ಪಾವತಿಸಿದ ಸಮಯವನ್ನು ಒಳಗೊಂಡಿದೆ.';

  @override
  String get hostEarningsEmptyTitle => 'ಈ ಅವಧಿಯಲ್ಲಿ ಗಳಿಕೆ ಇಲ್ಲ';

  @override
  String get hostEarningsEmptyBody =>
      'ಕರೆ ಮತ್ತು ಸಂದೇಶಗಳ ಗಳಿಕೆ ಇಲ್ಲಿ ಕಾಣಿಸುತ್ತದೆ. ಬೇರೆ ದಿನಾಂಕದ ಅವಧಿಯನ್ನೂ ಆಯ್ಕೆ ಮಾಡಬಹುದು.';

  @override
  String get hostEarningsRefreshFailed => 'ಗಳಿಕೆಯನ್ನು ನವೀಕರಿಸಲಾಗಲಿಲ್ಲ. ಹಿಂದೆ ಲೋಡ್ ಆದ ಮಾಹಿತಿಯನ್ನು ತೋರಿಸಲಾಗುತ್ತಿದೆ.';

  @override
  String get hostEarningsLoadMore => 'ಇನ್ನಷ್ಟು ಗಳಿಕೆ ತೋರಿಸಿ';

  @override
  String get hostEarningVoiceCall => 'ವಾಯ್ಸ್ ಕರೆ';

  @override
  String get hostEarningVideoCall => 'ವೀಡಿಯೊ ಕರೆ';

  @override
  String get hostEarningMixedCall => 'ವಾಯ್ಸ್ + ವೀಡಿಯೊ ಕರೆ';

  @override
  String get hostEarningMessage => 'ಪಾವತಿಸಿದ ಸಂದೇಶ';

  @override
  String get hostEarningsAdjustment => 'ವಾಲೆಟ್ ಹೊಂದಾಣಿಕೆ';

  @override
  String hostEarningsFrom(String name) {
    return '$name ಅವರಿಂದ';
  }

  @override
  String get hostEarningsUnknownMember => 'ಒಬ್ಬ ಸದಸ್ಯ';

  @override
  String hostEarningsCreditedAt(String date) {
    return '$date IST ರಂದು ಜಮೆ';
  }

  @override
  String hostEarningsDuration(String duration) {
    return 'ಪಾವತಿಸಿದ ಕರೆ ಅವಧಿ: $duration';
  }

  @override
  String hostEarningsModeSplit(String voice, String video) {
    return 'ವಾಯ್ಸ್ $voice · ವೀಡಿಯೊ $video';
  }

  @override
  String get hostEarningsDurationLabel => 'ಪಾವತಿಸಿದ ಕರೆ ಅವಧಿ';

  @override
  String get hostEarningsLifetimeInfo =>
      'ನೀವು ಸೇರಿದಾಗಿನಿಂದ ಕರೆಗಳು ಮತ್ತು ಸಂದೇಶಗಳಿಂದ ಗಳಿಸಿದ ಒಟ್ಟು ಕ್ರೆಡಿಟ್‌ಗಳು. ಆಯ್ಕೆ ಮಾಡಿದ ಅವಧಿಯ ಹೊರಗಿನ ಕ್ರೆಡಿಟ್‌ಗಳೂ ಸೇರಿವೆ. ಇದು ಲಭ್ಯವಿರುವಶಿಲ್ಕುವಲ್ಲ.';

  @override
  String get storeCheckoutBusy =>
      'ನಿಮ್ಮ ಹಲವು ಪಾವತಿಗಳು ಈಗಾಗಲೇ ಪ್ರಗತಿಯಲ್ಲಿವೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸುವ ಮೊದಲು ವಹಿವಾಟಿನ ಇತಿಹಾಸ ನೋಡಿ.';

  @override
  String get storeRechargeLimit => 'ಸದ್ಯಕ್ಕೆ ರೀಚಾರ್ಜ್ ಮಿತಿ ತಲುಪಿದ್ದೀರಿ. ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get storePlanChanged => 'ಈ ಯೋಜನೆ ಬದಲಾಗಿದೆ. ಬೆಲೆಗಳನ್ನು ನವೀಕರಿಸಿದ್ದೇವೆ; ದಯವಿಟ್ಟು ಮತ್ತೆ ಆಯ್ಕೆ ಮಾಡಿ.';

  @override
  String get storePaymentUnavailable => 'ಸದ್ಯ ಪಾವತಿಗಳು ಲಭ್ಯವಿಲ್ಲ. ದಯವಿಟ್ಟು ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get storePurchaseOffline => 'ಪಾವತಿಗಳಿಗೆ ಸಂಪರ್ಕಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ. ನಿಮ್ಮ ಸಂಪರ್ಕ ಪರಿಶೀಲಿಸಿ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get paymentCheckoutIncompleteBody =>
      'ಪಾವತಿ ಪೂರ್ಣಗೊಳ್ಳುವ ಮೊದಲು ಚೆಕ್‌ಔಟ್ ಮುಚ್ಚಲಾಗಿದೆ ಅಥವಾ ಅವಧಿ ಮುಗಿದಿದೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಬಹುದು. ಹಣ ಕಡಿತವಾಗಿದ್ದರೆ, ದೃಢೀಕರಣ ಪರಿಶೀಲಿಸಿ ವಾಲೆಟ್‌ಗೆ ಜಮಾ ಮಾಡುತ್ತೇವೆ.';

  @override
  String get paymentCompactCheckoutIncompleteBody => 'ಪಾವತಿ ಪೂರ್ಣಗೊಂಡಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get paymentNotCompletedTitle => 'ಪಾವತಿ\nಪೂರ್ಣಗೊಂಡಿಲ್ಲ';

  @override
  String get paymentRecoveryTitle => 'ಪಾವತಿ ದೃಢೀಕರಣ';

  @override
  String get paymentRecoveryBody => 'ದೃಢೀಕೃತ ಪಾವತಿ ನಿಮ್ಮ ವ್ಯಾಲೆಟ್‌ಗೆ ಸ್ವಯಂಚಾಲಿತವಾಗಿ ಸೇರುತ್ತದೆ.';

  @override
  String get paymentWalletSafeTitle => 'ನಿಮ್ಮ ವ್ಯಾಲೆಟ್ ಸುರಕ್ಷಿತವಾಗಿದೆ';

  @override
  String get paymentWalletSafeBody => 'ದೃಢೀಕೃತ ಪಾವತಿಗಳಿಗೆ ಮಾತ್ರ ಡೈಮಂಡ್‌ಗಳು ಸೇರುತ್ತವೆ.';

  @override
  String get storeCheckoutRateLimited =>
      'ಚೆಕ್‌ಔಟ್ ಕಾರ್ಯನಿರತವಾಗಿದೆ. ಒಂದು ನಿಮಿಷದ ನಂತರ ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ. ಹಣ ಕಡಿತವಾಗಿದ್ದರೆ ಮೊದಲು ಖರೀದಿ ಇತಿಹಾಸ ನೋಡಿ.';

  @override
  String get promoReminderEyebrow => 'ನಿಮ್ಮ ವ್ಯಾಲೆಟ್';

  @override
  String get promoReminderHeadline => 'ಮಾತುಕತೆ ಮುಂದುವರಿಸಿ';

  @override
  String get promoReminderTitle => 'ಡೈಮಂಡ್ ಸೇರಿಸಿ';

  @override
  String promoTerms(String maximum, String minimum) {
    return '$maximum ವರೆಗೆ ರಿಯಾಯಿತಿ · ಕನಿಷ್ಠ ರೀಚಾರ್ಜ್ $minimum';
  }

  @override
  String get promoSpinOdds => 'ದಿನಕ್ಕೆ ಒಂದು ಉಚಿತ ಸ್ಪಿನ್. ಪ್ರತಿ ವಿಭಾಗಕ್ಕೂ ಸಮಾನ ಅವಕಾಶ.';

  @override
  String get promoQuoteTitle => 'ನಿಮ್ಮ ರೀಚಾರ್ಜ್ ಪರಿಶೀಲಿಸಿ';

  @override
  String promoQuoteSavings(String amount) {
    return 'ನಿಮ್ಮ ಉಳಿತಾಯ $amount';
  }

  @override
  String promoPay(String amount) {
    return '$amount ಪಾವತಿಸಿ';
  }

  @override
  String get promoResume => 'ರಿಯಾಯಿತಿ ರೀಚಾರ್ಜ್ ಮುಂದುವರಿಸಿ';

  @override
  String get receiptExportTitle => 'ಖರೀದಿ ರಸೀದಿಗಳನ್ನು ಇಮೇಲ್ ಮಾಡಿ';

  @override
  String get receiptEmailLabel => 'ಇಮೇಲ್ ವಿಳಾಸ';

  @override
  String get receiptCodeLabel => 'ಪರಿಶೀಲನಾ ಕೋಡ್';

  @override
  String get receiptSendCode => 'ಕೋಡ್ ಕಳುಹಿಸಿ';

  @override
  String get receiptVerifyAndQueue => 'ಪರಿಶೀಲಿಸಿ ರಫ್ತನ್ನು ಸರದಿಗೆ ಸೇರಿಸಿ';

  @override
  String get receiptCheckStatus => 'ಸ್ಥಿತಿ ಪರಿಶೀಲಿಸಿ';

  @override
  String get receiptQueued => 'ರಸೀದಿ ರಫ್ತು ಸರದಿಯಲ್ಲಿದೆ. ಅದರ ಸ್ಥಿತಿಯನ್ನು ಇಲ್ಲಿ ಪರಿಶೀಲಿಸಿ.';

  @override
  String get receiptAccepted => 'ಇಮೇಲ್ ಸೇವೆಯು ನಿಮ್ಮ ರಫ್ತನ್ನು ಸ್ವೀಕರಿಸಿದೆ. ಇನ್‌ಬಾಕ್ಸ್‌ಗೆ ತಲುಪಲು ಸಮಯ ಬೇಕಾಗಬಹುದು.';

  @override
  String get receiptCaptured => 'ಈ ಸ್ಥಳೀಯ ಪರೀಕ್ಷೆಯಲ್ಲಿ ರಫ್ತು ದಾಖಲಾಗಿದೆ. ಯಾವುದೇ ಇಮೇಲ್ ಕಳುಹಿಸಿಲ್ಲ.';

  @override
  String get receiptEmpty => 'ಈ ಅವಧಿಯಲ್ಲಿ ಯಾವುದೇ ಯಶಸ್ವಿ ಖರೀದಿಗಳು ಕಂಡುಬಂದಿಲ್ಲ.';

  @override
  String get receiptFailed => 'ಈ ರಫ್ತನ್ನು ಕಳುಹಿಸಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸುವ ಮೊದಲು ಅದರ ಸ್ಥಿತಿ ಪರಿಶೀಲಿಸಿ.';

  @override
  String get receiptReview => 'ವಿತರಣೆ ದೃಢಪಡಿಸಲು ಸಾಧ್ಯವಾಗಿಲ್ಲ. ಮತ್ತೊಂದು ರಫ್ತಿಗೆ ಮೊದಲು ಸಹಾಯ ತಂಡವನ್ನು ಸಂಪರ್ಕಿಸಿ.';

  @override
  String get receiptCodeSent => 'ಪರಿಶೀಲನಾ ಕೋಡ್ ಕಳುಹಿಸಲಾಗಿದೆ. ಅದು 10 ನಿಮಿಷಗಳಲ್ಲಿ ಮುಕ್ತಾಯವಾಗುತ್ತದೆ.';

  @override
  String get receiptRetry => 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ';

  @override
  String get receiptClose => 'ಮುಚ್ಚಿ';

  @override
  String get safetyIndiaRegion => 'ಭಾರತ';

  @override
  String get safetyBundledEmergency => 'ಪೊಲೀಸ್, ಅಗ್ನಿಶಾಮಕ ಮತ್ತು ವೈದ್ಯಕೀಯ ತುರ್ತು ಸೇವೆ';

  @override
  String get safetyBundledNote => 'ಭಾರತಕ್ಕಾಗಿ ಪರಿಶೀಲಿಸಲಾದ ತುರ್ತು ಸಂಪನ್ಮೂಲ. ತುರ್ತು ಸೇವೆಗಳನ್ನು ಸಂಪರ್ಕಿಸಲು ಡಯಲರ್ ಬಳಸಿ.';

  @override
  String get receiptNewExport => 'ಹೊಸ ರಫ್ತು';

  @override
  String get receiptRecoverPending => 'ರಫ್ತಿನ ಫಲಿತಾಂಶ ತಿಳಿದಿಲ್ಲ. ಅದೇ ವಿನಂತಿಯ ಸ್ಥಿತಿ ಪಡೆಯಲು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.';

  @override
  String get payoutTestNotice =>
      'ಪರೀಕ್ಷಾ ಮೋಡ್: ನೈಜ ಹಣ ಪಾವತಿಯಾಗುವುದಿಲ್ಲ. ಕಲ್ಪಿತ ಗುರುತು ಮತ್ತು ಬ್ಯಾಂಕ್ ವಿವರಗಳನ್ನು ಮಾತ್ರ ಬಳಸಿ.';

  @override
  String get payoutWithdrawalRule =>
      'ಕನಿಷ್ಠ ₹100. ಸ್ವೀಕಾರದ ನಂತರ ಪ್ರತಿ 24 ಗಂಟೆಗೆ ಒಂದು ಹಿಂಪಡೆಯುವಿಕೆ. ಪರಿಶೀಲಿತ KYC ಮತ್ತು OTP ಅಗತ್ಯ.';

  @override
  String payoutNextWithdrawal(String time) {
    return 'ಮುಂದಿನ ಹಿಂಪಡೆಯುವಿಕೆ: $time';
  }

  @override
  String get payoutFundsHeld => 'ಪ್ರದಾತರ ಫಲಿತಾಂಶ ಪರಿಶೀಲಿಸುವವರೆಗೆ ಹಣ ಕಾಯ್ದಿರಿಸಲಾಗಿದೆ.';

  @override
  String get payoutFundsReturned => 'ಹಣ ಬಿಡುಗಡೆ ಮಾಡಲಾಗಿದೆ ಅಥವಾ ನಿಮ್ಮ ಗಳಿಕೆಗೆ ಮರಳಿಸಲಾಗಿದೆ.';

  @override
  String get payoutStatusReview => 'ಪರಿಶೀಲನೆಯಲ್ಲಿದೆ';

  @override
  String get payoutStatusCancelled => 'ರದ್ದು';

  @override
  String get payoutStatusReversed => 'ಮರಳಿಸಲಾಗಿದೆ';

  @override
  String get payoutCurrencySymbol => '₹';

  @override
  String payoutMaximum(String amount) {
    return 'ಪ್ರತಿ ಪರೀಕ್ಷಾ ಹಿಂಪಡೆಯುವಿಕೆಗೆ ಗರಿಷ್ಠ $amount.';
  }

  @override
  String get payoutKycRejectedTitle => 'ನಿಮ್ಮ ವಿವರಗಳನ್ನು ನವೀಕರಿಸಿ';

  @override
  String get payoutKycRejectedBody =>
      'ನಿಮ್ಮ ವಿವರಗಳಲ್ಲಿ ಬದಲಾವಣೆ ಅಗತ್ಯವಿದೆ. ವಿವರಗಳನ್ನು ಪರಿಶೀಲಿಸಿ, ಸರಿಪಡಿಸಿ ಮತ್ತೆ ಸಲ್ಲಿಸಿ.';

  @override
  String get withdrawTds => 'ಟಿಡಿಎಸ್';

  @override
  String get withdrawGst => 'ಜಿಎಸ್‌ಟಿ';

  @override
  String get withdrawTaxReviewPending =>
      'ತೆರಿಗೆ ನೀತಿಯ ಪರಿಶೀಲನೆ ನಡೆಯುತ್ತಿರುವಾಗ ಟಿಡಿಎಸ್ ಮತ್ತು ಜಿಎಸ್‌ಟಿ ಕಡಿತಗಳನ್ನು ನಿಷ್ಕ್ರಿಯಗೊಳಿಸಲಾಗಿದೆ.';

  @override
  String get hostEarningsAvailable => 'ಹಿಂಪಡೆಯಲು ಲಭ್ಯ';

  @override
  String get hostEarningsToday => 'ಇಂದಿನ ಗಳಿಕೆ';

  @override
  String get hostEarningsVerifyToWithdraw => 'ಹಿಂಪಡೆಯಲು ನಿಮ್ಮ ಗುರುತನ್ನು ದೃಢೀಕರಿಸಿ';

  @override
  String get hostEarningsIdentity => 'ಗುರುತಿನ ಪರಿಶೀಲನೆ';

  @override
  String get hostEarningsRequired => 'ಅಗತ್ಯವಿದೆ';

  @override
  String get hostEarningsAccount => 'ಪಾವತಿ ಖಾತೆ';

  @override
  String get hostEarningsAddAccount => 'ಖಾತೆ ಸೇರಿಸಿ';

  @override
  String get hostEarningsWithdraw => 'ಹಿಂಪಡೆಯಿರಿ';

  @override
  String hostEarningsWithdrawalRule(String amount) {
    return 'ಕನಿಷ್ಠ $amount · ಪ್ರತಿ 24 ಗಂಟೆಗೆ ಒಮ್ಮೆ';
  }

  @override
  String get hostEarningsEmptyToday => 'ಇಂದು ಗಳಿಕೆ ಇಲ್ಲ';

  @override
  String get hostEarningsEmptyShort => 'ನಿಮ್ಮ ಕರೆ ಮತ್ತು ಸಂದೇಶಗಳ ಗಳಿಕೆ ಇಲ್ಲಿ ಕಾಣಿಸುತ್ತದೆ.';

  @override
  String get hostEarningsViewKyc => 'KYC ಸ್ಥಿತಿ ನೋಡಿ';

  @override
  String get hostEarningsWithdrawUnavailable => 'ಪ್ರಸ್ತುತ ಹಿಂಪಡೆಯುವಿಕೆ ಲಭ್ಯವಿಲ್ಲ.';

  @override
  String hostEarningsPaidCount(int count) {
    return 'ಪಾವತಿಸಿದವು: $count';
  }

  @override
  String get kycBackToEarnings => 'ಗಳಿಕೆಗೆ ಹಿಂತಿರುಗಿ';

  @override
  String get kycReuploadDocument => 'ದಾಖಲೆಯನ್ನು ಮತ್ತೆ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ';

  @override
  String get kycActionRequired => 'ಕ್ರಮ ಅಗತ್ಯವಿದೆ';

  @override
  String get kycReviewerNote => 'ಪರಿಶೀಲಕರ ಟಿಪ್ಪಣಿ';

  @override
  String get kycReviewInProgress => 'ಪರಿಶೀಲನೆ ನಡೆಯುತ್ತಿದೆ';

  @override
  String get kycVerificationComplete => 'ಪರಿಶೀಲನೆ ಪೂರ್ಣಗೊಂಡಿದೆ';

  @override
  String get kycChangesRequested => 'ಬದಲಾವಣೆಗಳನ್ನು ಕೋರಲಾಗಿದೆ';

  @override
  String get callBalanceWarningTitle => 'ಕರೆ ಸಮಯ ಮುಗಿಯುತ್ತಿದೆ';

  @override
  String callBalanceWarningMinutes(int minutes, int seconds) {
    return 'ನಿಮ್ಮ ಕರೆ $minutes ನಿಮಿಷ $seconds ಸೆಕೆಂಡುಗಳಲ್ಲಿ ಮುಗಿಯುತ್ತದೆ. ಮಾತು ಮುಂದುವರಿಸಲು ಈಗಲೇ ಡೈಮಂಡ್ ಸೇರಿಸಿ.';
  }

  @override
  String callBalanceWarningSeconds(int seconds) {
    return 'ನಿಮ್ಮ ಕರೆ $seconds ಸೆಕೆಂಡುಗಳಲ್ಲಿ ಮುಗಿಯುತ್ತದೆ. ಮಾತು ಮುಂದುವರಿಸಲು ಈಗಲೇ ಡೈಮಂಡ್ ಸೇರಿಸಿ.';
  }

  @override
  String get callBalanceAddNow => 'ಈಗಲೇ ಡೈಮಂಡ್ ಸೇರಿಸಿ';
}
