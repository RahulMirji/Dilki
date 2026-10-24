// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get languageNativeName => 'हिन्दी';

  @override
  String get languageEnglishName => 'Hindi';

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

  @override
  String get genderTitle => 'Choose your gender';

  @override
  String get genderDescription =>
      'This can\'t be changed later, so choose carefully.';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderFemaleDescription => 'I\'m a woman';

  @override
  String get genderMale => 'Male';

  @override
  String get genderMaleDescription => 'I\'m a man';

  @override
  String get genderPermanence =>
      'Gender cannot be altered once confirmed. Choose carefully.';

  @override
  String get genderLocked => 'Your gender is locked.';

  @override
  String get genderContinue => 'Continue';

  @override
  String get genderConfirmFemale => 'Confirm Female?';

  @override
  String get genderConfirmMale => 'Confirm Male?';

  @override
  String get genderConfirmBody => 'This is permanent.';

  @override
  String get genderConfirm => 'Confirm';

  @override
  String get genderGoBack => 'Go back';

  @override
  String get roleTitle => 'How would you like to use Frndu?';

  @override
  String get roleDescription => 'You can change this later.';

  @override
  String get roleUser => 'Explore as User';

  @override
  String get roleUserDescription => 'Talk to hosts and enjoy conversations.';

  @override
  String get roleHost => 'Become a Host & Earn';

  @override
  String get roleHostDescription =>
      'Get verified and earn from your conversations.';

  @override
  String get roleContinue => 'Continue';

  @override
  String get permissionsTitle => 'Let\'s get you set up';

  @override
  String get permissionsDescription =>
      'We\'ll ask for three permissions so calls and updates work.';

  @override
  String get permissionsCamera => 'Camera';

  @override
  String get permissionsCameraDescription =>
      'So you and your host can see each other on video calls.';

  @override
  String get permissionsMicrophone => 'Microphone';

  @override
  String get permissionsMicrophoneDescription =>
      'So you can talk on voice and video calls.';

  @override
  String get permissionsNotifications => 'Notifications';

  @override
  String get permissionsNotificationsDescription =>
      'So you don\'t miss incoming calls and messages.';

  @override
  String get permissionsGrant => 'Grant Permissions';

  @override
  String get permissionsNotNow => 'Not now';

  @override
  String get permissionsCameraOffTitle => 'Camera access is off';

  @override
  String get permissionsCameraOffBody => 'Turn it on in Settings to use video.';

  @override
  String get permissionsMicrophoneOffTitle => 'Microphone access is off';

  @override
  String get permissionsMicrophoneOffBody =>
      'Turn it on in Settings to talk on calls.';

  @override
  String get permissionsNotificationsOffTitle => 'Notifications are off';

  @override
  String get permissionsNotificationsOffBody =>
      'Turn them on in Settings so you don\'t miss calls.';

  @override
  String get permissionsOpenSettings => 'Open Settings';

  @override
  String get restoreTitle => 'Your account is scheduled for deletion';

  @override
  String restoreDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: 'Last day',
    );
    return '$_temp0';
  }

  @override
  String restoreDeletionDate(String date) {
    return 'Your account will be permanently deleted on $date.';
  }

  @override
  String get restoreDiamondBalance => 'Diamond balance';

  @override
  String get restoreHostStatus => 'Host status';

  @override
  String get restoreApprovedHost => 'Approved host';

  @override
  String get restoreNotHost => 'Not a host';

  @override
  String get restorePendingWithdrawals => 'Pending withdrawals';

  @override
  String get restoreNoPendingWithdrawals => 'None';

  @override
  String get restoreWarning =>
      'Diamonds and earnings are lost when your account is deleted.';

  @override
  String get restoreButton => 'Restore My Account';

  @override
  String get restoreContinueDeletion => 'Continue with Deletion';

  @override
  String get restoreContactSupport => 'Contact Support';

  @override
  String get restoreLimitReached =>
      'You\'ve reached the restore limit. Contact support.';

  @override
  String get livePhotoIntroTitle => 'Add a live photo';

  @override
  String get livePhotoIntroBody =>
      'Take a quick selfie so hosts know they are talking to a real person.';

  @override
  String get livePhotoTipLight => 'Face the camera in good light';

  @override
  String get livePhotoTipNoFilters => 'No sunglasses, masks or filters';

  @override
  String get livePhotoTake => 'Take live photo';

  @override
  String get livePhotoSkip => 'Skip for now';

  @override
  String get livePhotoCameraTitle => 'Look at the camera';

  @override
  String get livePhotoCameraBody => 'Keep your face inside the circle.';

  @override
  String get livePhotoFaceFound => 'Face found';

  @override
  String get livePhotoNoFace =>
      'We can\'t see your face. Move into the circle.';

  @override
  String get livePhotoShutter => 'Take photo';

  @override
  String get livePhotoReviewTitle => 'Looking good!';

  @override
  String get livePhotoReviewBody => 'Use this photo or take another one.';

  @override
  String get livePhotoUse => 'Use photo';

  @override
  String get livePhotoRetake => 'Retake';

  @override
  String get livePhotoSavingTitle => 'Saving your photo…';

  @override
  String get livePhotoSavingBody => 'This only takes a moment.';

  @override
  String livePhotoSavingProgress(int percent) {
    return 'Saving… $percent%';
  }

  @override
  String get livePhotoUploadFailed =>
      'We couldn\'t save your photo. Try again.';

  @override
  String get livePhotoTryAgain => 'Try again';

  @override
  String get livePhotoCameraOffTitle => 'Camera access is off';

  @override
  String get livePhotoCameraOffBody => 'Turn it on in Settings to use video.';

  @override
  String get livePhotoOpenSettings => 'Open Settings';

  @override
  String get livePhotoNotNow => 'Not now';

  @override
  String get underageTitle =>
      'इस ऐप का उपयोग करने के लिए आपकी उम्र 18 वर्ष या उससे अधिक होनी चाहिए';

  @override
  String get underageBody =>
      'Frndu केवल वयस्कों के लिए है। अगर आपको लगता है कि यह गलती है, तो सपोर्ट से संपर्क करें, हम इसे देखेंगे।';

  @override
  String get underageReadPolicy => 'हमारी नीति पढ़ें';

  @override
  String get underageContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get underageLogOut => 'लॉग आउट';

  @override
  String restrictedSuspendedTitle(String date) {
    return 'Account suspended until $date';
  }

  @override
  String get restrictedBannedTitle => 'Account permanently banned';

  @override
  String restrictedTimeLeftDays(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: ' $hours hours',
      one: ' 1 hour',
      zero: '',
    );
    return '$_temp0$_temp1 left';
  }

  @override
  String restrictedTimeLeftHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours hours left',
      one: '1 hour left',
    );
    return '$_temp0';
  }

  @override
  String restrictedTimeLeftMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes left',
      one: '1 minute left',
    );
    return '$_temp0';
  }

  @override
  String get restrictedReasonLabel => 'Reason';

  @override
  String get restrictedReferenceLabel => 'Reference ID';

  @override
  String get restrictedDateLabel => 'Date';

  @override
  String get restrictedReasonInappropriateContent => 'Inappropriate content';

  @override
  String get restrictedReasonHarassment => 'Harassment or abuse';

  @override
  String get restrictedReasonFraud => 'Fraud or scam';

  @override
  String get restrictedReasonImpersonation => 'Impersonation';

  @override
  String get restrictedSuspendedInfo =>
      'You can’t make or take calls or send messages until then. Your diamonds stay in your wallet.';

  @override
  String get restrictedSuspendedHostInfo =>
      'You can’t go online until then. Your pending earnings are on hold while we review.';

  @override
  String get restrictedBannedInfo =>
      'You can no longer use Frndu. Contact support if you think this is a mistake.';

  @override
  String get restrictedContactSupport => 'Contact Support';

  @override
  String get restrictedGuidelines => 'Community Guidelines';

  @override
  String get restrictedLogOut => 'Log Out';

  @override
  String get restrictedRetry => 'Try again';

  @override
  String get strikeTagWarning => 'Warning';

  @override
  String strikeTagStrike(int number, int limit) {
    return 'Strike $number of $limit';
  }

  @override
  String get strikeTagFinal => 'Final warning';

  @override
  String get strikeTitle => 'We found a problem with a recent call';

  @override
  String get strikeViolationLabel => 'Violation';

  @override
  String get strikeCallLabel => 'Call on';

  @override
  String get strikeExpiresLabel => 'Expires';

  @override
  String get strikeViolationInappropriateContent => 'Inappropriate content';

  @override
  String get strikeViolationHarassment => 'Harassment or abuse';

  @override
  String get strikeViolationFraud => 'Fraud or scam';

  @override
  String get strikeViolationImpersonation => 'Impersonation';

  @override
  String get strikeConsequenceNone =>
      'This is a warning. No action has been taken on your account.';

  @override
  String strikeConsequenceSearch(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Your profile is shown less in search for $days days.',
      one: 'Your profile is shown less in search for 1 day.',
    );
    return '$_temp0';
  }

  @override
  String strikeConsequenceVisibility(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Your profile is shown less for $days days.',
      one: 'Your profile is shown less for 1 day.',
    );
    return '$_temp0';
  }

  @override
  String get strikeConsequenceSuspension =>
      'One more strike suspends your account.';

  @override
  String get strikeAcknowledge => 'I Understand';

  @override
  String get strikeGuidelines => 'Community guidelines';

  @override
  String get strikeAppeal => 'Disagree? Appeal';

  @override
  String get strikeRetry => 'Try again';

  @override
  String get strikeLoading => 'Loading';

  @override
  String get strikeThumbnailLabel => 'Blurred preview of the flagged content';

  @override
  String get underageHeading =>
      'इस ऐप का उपयोग करने\nके लिए आपकी उम्र 18\nवर्ष या उससे अधिक\nहोनी चाहिए';

  @override
  String get underageMessage =>
      'Frndu केवल वयस्कों के लिए है। अगर आपको लगता है\nकि यह गलती है, तो सपोर्ट से संपर्क करें, हम इसे\nदेखेंगे।';

  @override
  String get systemNoInternetTitle => 'No internet connection';

  @override
  String get systemNoInternetBody =>
      'Check your Wi-Fi or mobile data and try again.';

  @override
  String get systemRetry => 'Retry';

  @override
  String get systemOpenSettings => 'Open Settings';

  @override
  String get systemServerErrorTitle => 'Something went wrong';

  @override
  String get systemServerErrorBody => 'Please try again in a moment.';

  @override
  String systemErrorCode(String code) {
    return 'Error code: $code';
  }

  @override
  String get systemCopyErrorCode => 'Copy error code';

  @override
  String systemMaintenanceBackBy(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat(
      'h:mm a',
      localeName,
    );
    final String timeString = timeDateFormat.format(time);

    return 'Back by $timeString.';
  }

  @override
  String get systemMaintenanceAutoRetry => 'We will retry automatically.';

  @override
  String systemMaintenanceRetryEvery(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Retrying every $seconds seconds',
      one: 'Retrying every second',
    );
    return '$_temp0';
  }

  @override
  String get systemForceUpdateTitle => 'Update required';

  @override
  String get systemForceUpdateBody =>
      'This version of Frndu is no longer supported. Update to keep using the app.';

  @override
  String get systemUpdateNow => 'Update Now';

  @override
  String get systemRegionTitle => 'Frndu isn\'t available in your country';

  @override
  String get systemRegionBody => 'We hope to be there soon.';

  @override
  String get systemContactSupport => 'Contact Support';

  @override
  String get systemSoftUpdateTitle => 'A new version is ready';

  @override
  String get systemSoftUpdateBody =>
      'Update for the latest fixes and features.';

  @override
  String get systemSoftUpdateUpdate => 'Update';

  @override
  String get systemSoftUpdateNotNow => 'Not now';

  @override
  String get legalTitleTerms => 'Terms of Service';

  @override
  String get legalTitlePrivacy => 'Privacy Policy';

  @override
  String get legalTitleCommunityGuidelines => 'Community Guidelines';

  @override
  String get legalUpdatedTitle => 'Updated Terms';

  @override
  String get legalUpdatedBanner =>
      'We\'ve updated our Terms. Please read and accept to keep using Frndu.';

  @override
  String get legalAgreeUpdated =>
      'I have read and agree to the updated Terms of Service.';

  @override
  String get legalAcceptContinue => 'Accept & Continue';

  @override
  String legalVersionLine(String version, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'd MMM y',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return 'Version $version · Effective $dateString';
  }

  @override
  String get legalOpenInBrowser => 'Open in browser';

  @override
  String get legalOfflineCached => 'You\'re offline. Showing the saved copy.';

  @override
  String get legalLoadFailed => 'We couldn\'t load this. Try again.';

  @override
  String get legalTryAgain => 'Try again';

  @override
  String get legalTextSizeSymbol => 'A';

  @override
  String get legalTextSmaller => 'Smaller text';

  @override
  String get legalTextLarger => 'Larger text';

  @override
  String get profileTitle => 'Set up your profile';

  @override
  String get profileSubtitle => 'This is how people will see you.';

  @override
  String get profileSubtitleHost => 'This is how callers will see you.';

  @override
  String get profileAddPhoto => 'Add photo';

  @override
  String get profileChangePhoto => 'Change photo';

  @override
  String get profilePhotoUploading => 'Uploading your photo';

  @override
  String get profilePhotoRejected =>
      'This photo can\'t be used. Try another one.';

  @override
  String get profileNicknameLabel => 'Nickname';

  @override
  String profileNicknameCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String get profileNicknameHint => 'Your nickname';

  @override
  String get profileNicknameHelper =>
      'Letters, numbers, spaces and underscore.';

  @override
  String get profileNicknameRejected =>
      'Please keep phone numbers and bad words out of your nickname.';

  @override
  String get profileDobLabel => 'Date of birth';

  @override
  String get profileDobHint => 'DD / MM / YYYY';

  @override
  String profileDobValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'dd / MM / yyyy',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String profileAge(int age) {
    return 'Age $age';
  }

  @override
  String profileDobHelper(int age) {
    return 'You must be $age or older. You can\'t change this later.';
  }

  @override
  String get profileStateLabel => 'State';

  @override
  String get profileStateHint => 'Select your state';

  @override
  String get profileStateHelper => 'You can change this later.';

  @override
  String get profileLanguagesLabel => 'Languages you speak';

  @override
  String profileLanguagesCount(int count, int max) {
    return '$count of $max';
  }

  @override
  String profileLanguagesHelper(int min, int max) {
    return 'Choose $min to $max';
  }

  @override
  String profileLanguagesLimit(int max) {
    return 'You can pick up to $max';
  }

  @override
  String get profileReferralToggle => 'Have a referral code?';

  @override
  String get profileReferralHint => 'Enter code';

  @override
  String get profileReferralInvalid =>
      'That code doesn\'t look right. You can still continue.';

  @override
  String get profileCompleteSetup => 'Complete Setup';

  @override
  String get profileContinue => 'Continue';

  @override
  String get profilePhotoSheetTitle => 'Profile photo';

  @override
  String get profileTakePhoto => 'Take photo';

  @override
  String get profileChooseFromGallery => 'Choose from gallery';

  @override
  String get profileRemovePhoto => 'Remove photo';

  @override
  String get profileDatePickerDone => 'Done';

  @override
  String get profileDatePickerDay => 'Day';

  @override
  String get profileDatePickerMonth => 'Month';

  @override
  String get profileDatePickerYear => 'Year';

  @override
  String get profileStateSheetTitle => 'Choose your state';

  @override
  String get profileStateSearchHint => 'Search states';

  @override
  String get profileClose => 'Close';

  @override
  String get profileCropHint => 'Pinch and drag to adjust';

  @override
  String get profileCropArea => 'Photo to crop';

  @override
  String get profileUsePhoto => 'Use photo';

  @override
  String get profileChooseAnother => 'Choose another';
}
