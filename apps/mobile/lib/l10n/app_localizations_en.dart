// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageNativeName => 'English';

  @override
  String get languageEnglishName => 'English';

  @override
  String get brandName => 'Frndu';

  @override
  String get splashHeadline => 'Talk to someone who gets you.';

  @override
  String get splashDescription =>
      'Real conversations with real people, anytime you need a friend.';

  @override
  String get getStarted => 'Get Started';

  @override
  String get changeLanguage => 'Change language';

  @override
  String legalAgreement(String terms, String privacy) {
    return 'By continuing, you agree to our $terms and $privacy';
  }

  @override
  String get termsLink => 'Terms';

  @override
  String get privacyLink => 'Privacy Policy';

  @override
  String get languageSheetTitle => 'Choose your language';

  @override
  String get back => 'Back';

  @override
  String stepOf(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get offlineBanner =>
      'You\'re offline. Check your connection and try again.';

  @override
  String get genericError =>
      'We couldn\'t connect right now. Try again in a moment.';

  @override
  String get phoneTitle => 'How should we reach you?';

  @override
  String get phoneDescription => 'We\'ll text you a code to confirm it\'s you.';

  @override
  String get phoneHint => '98765 43210';

  @override
  String get phoneFieldLabel => 'Phone number';

  @override
  String phoneCountryButton(String dialCode) {
    return 'Country code $dialCode. Change country';
  }

  @override
  String get phoneCountryButtonEmpty => 'Choose your country';

  @override
  String get phonePrivacy => 'We only use your number to sign you in.';

  @override
  String get sendCode => 'Send Verification Code';

  @override
  String get phoneInvalid =>
      'That number doesn\'t look right. Check it and try again.';

  @override
  String phoneRateLimited(String time) {
    return 'Too many tries. Try again in $time';
  }

  @override
  String get phoneSendFailed =>
      'We couldn\'t send the code right now. Try again in a moment.';

  @override
  String get phoneBlocked =>
      'This number can\'t be used. Please contact support.';

  @override
  String get countrySheetTitle => 'Choose your country';

  @override
  String get countrySearchHint => 'Search countries';

  @override
  String get otpTitle => 'Enter the OTP';

  @override
  String otpSentTo(String phone) {
    return 'Code sent to $phone';
  }

  @override
  String get changeNumber => 'Change number';

  @override
  String get otpFieldLabel => 'Verification code';

  @override
  String otpResendIn(String time) {
    return 'Resend code in $time';
  }

  @override
  String get otpResend => 'Resend code';

  @override
  String get otpResending => 'Sending a new code…';

  @override
  String get otpCodeSent => 'Code sent again';

  @override
  String get verify => 'Verify';

  @override
  String get otpWrong => 'That code isn\'t right. Try again.';

  @override
  String otpLocked(String time) {
    return 'Too many tries. Try again in $time';
  }

  @override
  String get otpExpired => 'This code has expired. Request a new one.';
}
