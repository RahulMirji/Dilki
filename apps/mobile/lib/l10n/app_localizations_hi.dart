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
  String get splashDescription => 'Real conversations with real people, anytime you need a friend.';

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
  String get offlineBanner => 'You\'re offline. Check your connection and try again.';

  @override
  String get genericError => 'We couldn\'t connect right now. Try again in a moment.';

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
  String get phoneInvalid => 'That number doesn\'t look right. Check it and try again.';

  @override
  String phoneRateLimited(String time) {
    return 'Too many tries. Try again in $time';
  }

  @override
  String get phoneSendFailed => 'We couldn\'t send the code right now. Try again in a moment.';

  @override
  String get phoneBlocked => 'This number can\'t be used. Please contact support.';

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
  String get genderDescription => 'This can\'t be changed later, so choose carefully.';

  @override
  String get genderFemale => 'Female';

  @override
  String get genderFemaleDescription => 'I\'m a woman';

  @override
  String get genderMale => 'Male';

  @override
  String get genderMaleDescription => 'I\'m a man';

  @override
  String get genderPermanence => 'Gender cannot be altered once confirmed. Choose carefully.';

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
  String get roleHostDescription => 'Get verified and earn from your conversations.';

  @override
  String get roleContinue => 'Continue';

  @override
  String get permissionsTitle => 'Let\'s get you set up';

  @override
  String get permissionsDescription => 'We\'ll ask for three permissions so calls and updates work.';

  @override
  String get permissionsCamera => 'Camera';

  @override
  String get permissionsCameraDescription => 'So you and your host can see each other on video calls.';

  @override
  String get permissionsMicrophone => 'Microphone';

  @override
  String get permissionsMicrophoneDescription => 'So you can talk on voice and video calls.';

  @override
  String get permissionsNotifications => 'Notifications';

  @override
  String get permissionsNotificationsDescription => 'So you don\'t miss incoming calls and messages.';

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
  String get permissionsMicrophoneOffBody => 'Turn it on in Settings to talk on calls.';

  @override
  String get permissionsNotificationsOffTitle => 'Notifications are off';

  @override
  String get permissionsNotificationsOffBody => 'Turn them on in Settings so you don\'t miss calls.';

  @override
  String get permissionsOpenSettings => 'Open Settings';

  @override
  String get restoreTitle => 'Your account is scheduled for deletion';

  @override
  String restoreDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days left', one: 'Last day');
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
  String get restoreWarning => 'Diamonds and earnings are lost when your account is deleted.';

  @override
  String get restoreButton => 'Restore My Account';

  @override
  String get restoreContinueDeletion => 'Continue with Deletion';

  @override
  String get restoreContactSupport => 'Contact Support';

  @override
  String get restoreLimitReached => 'You\'ve reached the restore limit. Contact support.';

  @override
  String get livePhotoIntroTitle => 'Add a live photo';

  @override
  String get livePhotoIntroBody => 'Take a quick selfie so hosts know they are talking to a real person.';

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
  String get livePhotoNoFace => 'We can\'t see your face. Move into the circle.';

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
  String get livePhotoUploadFailed => 'We couldn\'t save your photo. Try again.';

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
  String get underageTitle => 'इस ऐप का उपयोग करने के लिए आपकी उम्र 18 वर्ष या उससे अधिक होनी चाहिए';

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
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days days', one: '1 day');
    String _temp1 = intl.Intl.pluralLogic(hours, locale: localeName, other: ' $hours hours', one: ' 1 hour', zero: '');
    return '$_temp0$_temp1 left';
  }

  @override
  String restrictedTimeLeftHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours hours left', one: '1 hour left');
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
  String get restrictedBannedInfo => 'You can no longer use Frndu. Contact support if you think this is a mistake.';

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
  String get strikeConsequenceNone => 'This is a warning. No action has been taken on your account.';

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
  String get strikeConsequenceSuspension => 'One more strike suspends your account.';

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
  String get underageHeading => 'इस ऐप का उपयोग करने\nके लिए आपकी उम्र 18\nवर्ष या उससे अधिक\nहोनी चाहिए';

  @override
  String get underageMessage =>
      'Frndu केवल वयस्कों के लिए है। अगर आपको लगता है\nकि यह गलती है, तो सपोर्ट से संपर्क करें, हम इसे\nदेखेंगे।';

  @override
  String get systemNoInternetTitle => 'No internet connection';

  @override
  String get systemNoInternetBody => 'Check your Wi-Fi or mobile data and try again.';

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
    final intl.DateFormat timeDateFormat = intl.DateFormat('h:mm a', localeName);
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
  String get systemForceUpdateBody => 'This version of Frndu is no longer supported. Update to keep using the app.';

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
  String get systemSoftUpdateBody => 'Update for the latest fixes and features.';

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
  String get legalUpdatedBanner => 'We\'ve updated our Terms. Please read and accept to keep using Frndu.';

  @override
  String get legalAgreeUpdated => 'I have read and agree to the updated Terms of Service.';

  @override
  String get legalAcceptContinue => 'Accept & Continue';

  @override
  String legalVersionLine(String version, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM y', localeName);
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
  String get profilePhotoRejected => 'This photo can\'t be used. Try another one.';

  @override
  String get profileNicknameLabel => 'Nickname';

  @override
  String profileNicknameCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String get profileNicknameHint => 'Your nickname';

  @override
  String get profileNicknameHelper => 'Letters, numbers, spaces and underscore.';

  @override
  String get profileNicknameRejected => 'Please keep phone numbers and bad words out of your nickname.';

  @override
  String get profileDobLabel => 'Date of birth';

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
  String get profileReferralInvalid => 'That code doesn\'t look right. You can still continue.';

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

  @override
  String get navExplore => 'Explore';

  @override
  String get navMessages => 'Messages';

  @override
  String get navWallet => 'Wallet';

  @override
  String get navProfile => 'Profile';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navCalls => 'Calls';

  @override
  String get navEarnings => 'Earnings';

  @override
  String get navBadgeOverflow => '99+';

  @override
  String navUnreadSemantics(String label, int count) {
    return '$label, $count unread';
  }

  @override
  String drawerUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get drawerCopyId => 'Copy ID';

  @override
  String get drawerIdCopied => 'ID copied';

  @override
  String get drawerEditProfile => 'Edit profile';

  @override
  String drawerAvailable(String amount) {
    return 'Available $amount';
  }

  @override
  String get drawerProfileSettings => 'Profile & Settings';

  @override
  String get drawerRecharge => 'Recharge Diamonds';

  @override
  String get drawerTransactions => 'Transaction History';

  @override
  String get drawerBlocked => 'Blocked Users';

  @override
  String get drawerNotifications => 'Notifications';

  @override
  String get drawerLanguage => 'Language';

  @override
  String get drawerSafety => 'Safety Center';

  @override
  String get drawerHelp => 'Help Center';

  @override
  String get drawerAbout => 'About Frndu';

  @override
  String get drawerSwitchToHost => 'Switch to Host mode';

  @override
  String get drawerSwitchToUser => 'Switch to User view';

  @override
  String get drawerEarnings => 'Earnings';

  @override
  String get drawerCallHistory => 'Call History';

  @override
  String get drawerLogOut => 'Log Out';

  @override
  String drawerVersion(String version) {
    return 'Frndu v$version';
  }

  @override
  String get drawerLogOutTitle => 'Log out of Frndu?';

  @override
  String get drawerLogOutBody => 'You can log in again with your phone number.';

  @override
  String get drawerCancel => 'Cancel';

  @override
  String get drawerCloseMenu => 'Close menu';

  @override
  String get drawerLoadError => 'Couldn\'t load your profile. Tap to try again.';

  @override
  String get hostsSearchTitle => 'Search & filters';

  @override
  String get hostsSearchHint => 'Search by name or Host ID';

  @override
  String get hostsClose => 'Close';

  @override
  String get hostsRecentSearches => 'Recent searches';

  @override
  String get hostsClearAll => 'Clear all';

  @override
  String get hostsCallMode => 'Call mode';

  @override
  String get hostsModeAll => 'All';

  @override
  String get hostsModeVideo => 'Video Only';

  @override
  String get hostsModeVoice => 'Voice Only';

  @override
  String get hostsLanguage => 'Language';

  @override
  String get hostsShowAll => 'Show all';

  @override
  String get hostsAgeGroup => 'Age group';

  @override
  String get hostsAgeGroupBadge => 'Q2';

  @override
  String get hostsApplyFilters => 'Apply Filters';

  @override
  String get hostsResetFilters => 'Reset Filters';

  @override
  String get hostsNoResultsTitle => 'No hosts found.';

  @override
  String get hostsNoResultsBody => 'Try another name or Host ID.';

  @override
  String get hostsFiltersError => 'We couldn\'t load filters. Try again in a moment.';

  @override
  String get hostsTryAgain => 'Try again';

  @override
  String get hostsStatusOnline => 'Online';

  @override
  String get hostsStatusBusy => 'Busy';

  @override
  String get hostsStatusOffline => 'Offline';

  @override
  String get hostsPlayIntro => 'Play intro';

  @override
  String hostsHostId(String id) {
    return 'Host ID: $id';
  }

  @override
  String hostsLanguagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count languages', one: '1 language');
    return '$_temp0';
  }

  @override
  String hostsReviewsInBrackets(int count) {
    return '($count reviews)';
  }

  @override
  String hostsTalkHours(int hours) {
    return '$hours h';
  }

  @override
  String get hostsTalkTime => 'talk time';

  @override
  String get hostsReadMore => 'Read more';

  @override
  String get hostsVoice => 'Voice';

  @override
  String get hostsVideo => 'Video';

  @override
  String get hostsModeNotAvailable => 'Not available right now';

  @override
  String hostsRatePerMin(int rate) {
    return '$rate/min';
  }

  @override
  String get hostsReviews => 'Reviews';

  @override
  String hostsReviewsTotal(int count) {
    return '$count reviews';
  }

  @override
  String get hostsNoReviewsTitle => 'No reviews yet';

  @override
  String hostsNoReviewsBody(String name) {
    return 'Be the first to talk to $name.';
  }

  @override
  String get hostsShowMore => 'Show more';

  @override
  String hostsDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days ago', one: '1 day ago');
    return '$_temp0';
  }

  @override
  String hostsWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count weeks ago', one: '1 week ago');
    return '$_temp0';
  }

  @override
  String get hostsToday => 'Today';

  @override
  String get hostsOfflineNow => 'Host is offline right now';

  @override
  String hostsBusyNow(String name) {
    return '$name is on another call';
  }

  @override
  String get hostsChatOff => 'This host isn\'t accepting messages';

  @override
  String get hostsRechargeToCall => 'Recharge to call';

  @override
  String get hostsReport => 'Report';

  @override
  String get hostsBlock => 'Block';

  @override
  String get hostsProfileError => 'We couldn\'t load this profile. Try again in a moment.';

  @override
  String get hostsBack => 'Back';

  @override
  String get hostsFavorite => 'Favorite';

  @override
  String get hostsMore => 'More options';

  @override
  String get hostsMessage => 'Message';

  @override
  String get verifyMethodTitle => 'Verify Your Identity to Start Hosting';

  @override
  String get verifyMethodDescription => 'A quick video helps us make sure every host is real.';

  @override
  String get verifyMethodVideoTitle => 'Video (Fast Track)';

  @override
  String get verifyMethodVideoDescription =>
      'A 15-second recording with a few simple gestures. Review in 1 to 2 hours.';

  @override
  String get verifyMethodPrivacyTitle => 'Your privacy matters';

  @override
  String get verifyMethodPrivacyBody => 'Only our review team sees your video. It is never shown publicly.';

  @override
  String get verifyMethodProceed => 'Proceed with Selected Method';

  @override
  String get verifyVideoTitle => 'Follow the prompts';

  @override
  String get verifyVideoSubtitle => 'Keep your face in the circle.';

  @override
  String get verifyVideoPromptLookStraight => 'Look straight';

  @override
  String get verifyVideoPromptTurnRight => 'Turn your head right';

  @override
  String get verifyVideoPromptTurnLeft => 'Turn your head left';

  @override
  String get verifyVideoPromptSmile => 'Smile';

  @override
  String get verifyVideoPromptDone => 'All done. Check your video.';

  @override
  String get verifyVideoPromptSending => 'Sending your video…';

  @override
  String get verifyVideoCheckFace => 'Face centred';

  @override
  String get verifyVideoCheckLight => 'Good light';

  @override
  String get verifyVideoCheckMic => 'Mic on';

  @override
  String get verifyVideoLowLight => 'We need better light.';

  @override
  String get verifyVideoOffCentre => 'Centre your face in the circle.';

  @override
  String get verifyVideoFaceLost => 'We lost your face. Let\'s start again.';

  @override
  String get verifyVideoDailyLimit => 'You\'ve used all your tries for today. Come back tomorrow.';

  @override
  String get verifyVideoUploadPaused => 'Upload paused. Check your connection.';

  @override
  String get verifyVideoStart => 'Start';

  @override
  String get verifyVideoCancel => 'Cancel';

  @override
  String get verifyVideoSubmit => 'Submit';

  @override
  String get verifyVideoRetake => 'Retake';

  @override
  String get verifyVideoTryAgain => 'Try again';

  @override
  String verifyVideoUploading(int percent) {
    return 'Uploading… $percent%';
  }

  @override
  String get verifyVideoPlay => 'Play your video';

  @override
  String get verifyCameraOffTitle => 'Camera is off';

  @override
  String get verifyCameraOffBody => 'Turn on the camera in Settings to record your video.';

  @override
  String get verifyOpenSettings => 'Open Settings';

  @override
  String get verifyNotNow => 'Not now';

  @override
  String get verifyLanguagesTitle => 'Which languages can you speak?';

  @override
  String verifyLanguagesDescription(int max) {
    return 'Pick up to $max. Callers use this to find you.';
  }

  @override
  String get verifyLanguagesSearch => 'Search languages';

  @override
  String verifyLanguagesCount(int count, int max) {
    return '$count of $max selected';
  }

  @override
  String verifyLanguagesCountLimit(int count, int max) {
    return '$count of $max selected · That\'s the maximum';
  }

  @override
  String get verifyLanguagesLoadFailed => 'We couldn\'t load languages. Check your connection and try again.';

  @override
  String get verifyLanguagesRetry => 'Try again';

  @override
  String get verifyLanguagesNoResultTitle => 'We couldn\'t find that language';

  @override
  String get verifyLanguagesNoResultBody => 'Check the spelling or try another name.';

  @override
  String get verifyLanguagesContinue => 'Continue';

  @override
  String get verifyLanguagesSave => 'Save';

  @override
  String hostCardLanguagesMore(String languages, int count) {
    return '$languages +$count';
  }

  @override
  String hostCardSemantics(String name, String status, String languages, int rate) {
    return '$name, $status, $languages, $rate diamonds per minute';
  }

  @override
  String diamondPillSemantics(String balance) {
    return 'Diamond balance $balance. Recharge';
  }

  @override
  String get homeMenu => 'Open menu';

  @override
  String get homeSearchHint => 'Search by name or Host ID';

  @override
  String get homeFilters => 'Filters';

  @override
  String homeFiltersActive(int count) {
    return 'Filters, $count active';
  }

  @override
  String get homeCategoryPopular => 'Popular';

  @override
  String get homeCategoryNew => 'New';

  @override
  String get homeCategoryVideo => 'Video Hosts';

  @override
  String get homeCategoryAudio => 'Audio Hosts';

  @override
  String get homeCategoryNearby => 'Nearby';

  @override
  String get homeAllHosts => 'All hosts';

  @override
  String get homeQuickMatch => 'Quick Match';

  @override
  String get homeEmptyTitle => 'No hosts available right now.';

  @override
  String get homeEmptyBody => 'Try Quick Match.';

  @override
  String get homeOfflineCached => 'You\'re offline. Showing saved hosts.';

  @override
  String get homeGuestPending => 'Host verification in progress';

  @override
  String get homeLoadError => 'We couldn\'t load hosts. Pull down to try again.';

  @override
  String get qmTitle => 'How do you want to talk?';

  @override
  String get qmVoice => 'Voice';

  @override
  String get qmVideo => 'Video';

  @override
  String qmFrom(int price) {
    return 'from $price';
  }

  @override
  String get qmPerMinute => '/min';

  @override
  String get qmFewHosts => 'Few hosts\nonline';

  @override
  String qmBalanceCovers(int minutes) {
    return 'Your balance covers about $minutes min.';
  }

  @override
  String get qmBalanceLow => 'You need at least 1 minute of balance.';

  @override
  String get qmMatchLanguages => 'Match my languages first';

  @override
  String get qmStart => 'Start Matching';

  @override
  String get qmRecharge => 'Recharge to continue';

  @override
  String get radarVideoMatch => 'Video match';

  @override
  String get radarVoiceMatch => 'Voice match';

  @override
  String get radarSearching => 'Matching with available host…';

  @override
  String get radarStillLooking => 'Still looking…';

  @override
  String get radarCancelling => 'Cancelling…';

  @override
  String get radarWaiting => 'Waiting for connection…';

  @override
  String get radarUsually => 'This usually takes a few seconds.';

  @override
  String get radarStillBody => 'Hang on, we are checking more hosts.';

  @override
  String get radarCancel => 'Cancel Match';

  @override
  String get radarNoHostsTitle => 'No hosts available right now';

  @override
  String get radarNoHostsBody => 'Try again in a moment.';

  @override
  String get radarTryAgain => 'Try again';

  @override
  String get radarBackHome => 'Back to home';

  @override
  String get pendingTitle => 'Application Under Review';

  @override
  String get pendingUsually => 'Usually 1 to 2 hours for video.';

  @override
  String get pendingTakingLonger => 'This is taking a little longer than usual. We\'re on it.';

  @override
  String get pendingNotify => 'We\'ll let you know as soon as there\'s a decision.';

  @override
  String get pendingExploreGuest => 'Explore App as Guest User';

  @override
  String get pendingBanner => 'Host verification in progress';

  @override
  String get resultHostMode => 'Host Mode';

  @override
  String get resultVerified => 'You\'re verified!';

  @override
  String get resultWelcome => 'Welcome to Frndu hosting.';

  @override
  String get resultLaunchDashboard => 'Launch Host Dashboard';

  @override
  String get resultRejectedTitle => 'इस बार हम आपको सत्यापित नहीं कर सके';

  @override
  String get resultReapply => 'अभी फिर से आवेदन करें';

  @override
  String get resultPermanentBody => 'We can\'t approve this application.';

  @override
  String get resultContactSupport => 'Contact Support';

  @override
  String get resultReasonPoorLighting => 'रोशनी बहुत कम थी। किसी ज़्यादा रोशनी वाली जगह पर फिर से कोशिश करें।';

  @override
  String get resultReasonScriptMismatch => 'We couldn\'t match what you said to the script. Try again.';

  @override
  String get resultReasonLivenessFailed => 'We couldn\'t confirm the gestures. Follow the prompts and try again.';

  @override
  String get resultReasonFaceNotVisible => 'We couldn\'t see your face clearly. Keep it centred in the circle.';

  @override
  String get resultReasonSuspectedMinor => 'We couldn\'t confirm that you meet our age requirement.';

  @override
  String get resultReasonDuplicateAccount => 'This looks like an account that already exists.';

  @override
  String get tutorialTitle => 'Host guidelines';

  @override
  String get tutorialHeading => 'Before you start';

  @override
  String get tutorialTermsUpdated => 'Our Host Terms have been updated';

  @override
  String tutorialAccept(String terms) {
    return 'I accept the $terms';
  }

  @override
  String get tutorialTermsLink => 'Host Terms & Conditions';

  @override
  String get tutorialLockedHint => 'Finish the guidelines to continue';

  @override
  String tutorialVideoHint(int percent) {
    return 'Watch at least $percent% to continue';
  }

  @override
  String tutorialVideoDone(int percent) {
    return 'Watched $percent%. You can continue now.';
  }

  @override
  String get tutorialPlayVideo => 'Play the tutorial video';

  @override
  String get tutorialProceed => 'Proceed to Dashboard';

  @override
  String get tutorialTryAgain => 'Try again';

  @override
  String get ringVideoCall => 'Video call';

  @override
  String get ringVoiceCall => 'Voice call';

  @override
  String ringCalling(String name) {
    return 'Calling $name…';
  }

  @override
  String get ringCallingNoName => 'Calling…';

  @override
  String get ringConnecting => 'Connecting…';

  @override
  String ringBusyTitle(String name) {
    return '$name is on another call';
  }

  @override
  String get ringBusyBody => 'Try again in a few minutes.';

  @override
  String ringRate(int rate) {
    return '$rate/min, charged from pickup.';
  }

  @override
  String get ringUnavailableTitle => 'Host unavailable';

  @override
  String get ringNotCharged => 'You weren\'t charged.';

  @override
  String get ringDroppedTitle => 'Your connection dropped';

  @override
  String get ringDroppedBody => 'You weren\'t charged. Check your connection and try again.';

  @override
  String get ringOfflineTitle => 'You\'re offline';

  @override
  String ringOfflineBody(String name) {
    return 'Connect to the internet to call $name.';
  }

  @override
  String get ringOfflineBodyNoName => 'Connect to the internet to make this call.';

  @override
  String get ringBackToProfile => 'Back to profile';

  @override
  String get callMute => 'Mute';

  @override
  String get callCancel => 'Cancel Call';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callVerified => 'Verified';

  @override
  String callRatingLabel(String rating, int count) {
    return 'Rated $rating from $count reviews';
  }

  @override
  String callPhotoOf(String name) {
    return 'Photo of $name';
  }

  @override
  String get incomingVideoCall => 'Incoming Video Call…';

  @override
  String get incomingVoiceCall => 'Incoming Voice Call…';

  @override
  String incomingRecharged(int amount) {
    final intl.NumberFormat amountNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String amountString = amountNumberFormat.format(amount);

    return 'Recharged $amountString+';
  }

  @override
  String incomingSecondsLeft(int seconds) {
    return '$seconds s left to answer';
  }

  @override
  String get incomingAutoDeclined => 'Auto-declined';

  @override
  String get incomingMissedBody => 'You missed this call. We\'ll let you know if they call again.';

  @override
  String get incomingBackToDashboard => 'Back to dashboard';

  @override
  String get incomingAccepting => 'Accepting…';

  @override
  String get incomingActionFailed => 'Something went wrong. Please try again.';

  @override
  String get callMessage => 'Message';

  @override
  String get callDecline => 'Decline';

  @override
  String get callAccept => 'Accept';

  @override
  String get callAudioOnly => 'Audio Only';

  @override
  String get moderationTitle => 'Potential policy violation detected';

  @override
  String get moderationWarningBody =>
      'Please keep calls respectful. If this continues, the call will end and your account may be restricted.';

  @override
  String get moderationOwnCameraBody => 'Your camera was flagged. Please check what is visible.';

  @override
  String get moderationUnderstand => 'I understand';

  @override
  String get moderationTerminatedTitle => 'This call was ended because of a policy violation.';

  @override
  String get moderationTerminatedBody => 'If you think this is a mistake, contact support.';

  @override
  String get moderationOk => 'OK';

  @override
  String dashGreeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get dashMenu => 'Open menu';

  @override
  String get dashOfflineTitle => 'You\'re Offline';

  @override
  String get dashOnlineTitle => 'You\'re Online';

  @override
  String get dashOnCallTitle => 'On a call';

  @override
  String get dashOfflineCaption => 'Go online to receive calls.';

  @override
  String get dashOnlineCaption => 'You can receive calls now.';

  @override
  String get dashOnCallCaption => 'You\'re in a call right now.';

  @override
  String get dashMasterSwitch => 'Online';

  @override
  String get dashVoiceMode => 'Voice Mode';

  @override
  String get dashVideoMode => 'Video Mode';

  @override
  String get dashChatMode => 'Chat Mode';

  @override
  String get dashChannelsHint => 'Turn on at least Voice or Video to go online.';

  @override
  String get dashToday => 'Today';

  @override
  String get dashDiamondsEarned => 'Diamonds earned';

  @override
  String get dashCallsCompleted => 'Calls completed';

  @override
  String get dashTalkTime => 'Talk time';

  @override
  String get dashMissedCalls => 'Missed calls';

  @override
  String get dashHealthTitle => 'Connection health';

  @override
  String get dashNetwork => 'Network';

  @override
  String get dashMicrophone => 'Microphone';

  @override
  String get dashCamera => 'Camera';

  @override
  String get dashHealthGood => 'Good';

  @override
  String get dashHealthReady => 'Ready';

  @override
  String get dashHealthNoConnection => 'No connection';

  @override
  String get dashHealthOff => 'Off';

  @override
  String get dashLinkCallHistory => 'Call history';

  @override
  String get dashLinkEarnings => 'Earnings';

  @override
  String get dashLinkProfile => 'Profile & rates';

  @override
  String dashAutoOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You were set to Offline after $count missed calls.',
      one: 'You were set to Offline after $count missed call.',
    );
    return '$_temp0';
  }

  @override
  String get dashLoadError => 'We couldn\'t load your dashboard. Try again in a moment.';

  @override
  String get dashErrorTitle => 'Something didn\'t load';

  @override
  String get dashErrorBody => 'Check your connection and try again.';

  @override
  String get dashRetry => 'Try again';

  @override
  String get dashSaveError => 'We couldn\'t save that change. Try again.';

  @override
  String get dashBeforeTitle => 'Before you go online';

  @override
  String get dashBeforeBody => 'Fix these to start receiving calls.';

  @override
  String get dashPermissionsLabel => 'Permissions';

  @override
  String get dashPermissionsDetail => 'Camera, microphone, notifications';

  @override
  String get dashLanguagesLabel => 'Languages';

  @override
  String get dashLanguagesDetailEmpty => 'Choose the languages you speak';

  @override
  String get dashTermsLabel => 'Terms accepted';

  @override
  String get dashTermsDetail => 'Accept the latest Host Terms';

  @override
  String get dashDone => 'Done';

  @override
  String get dashFix => 'Fix';

  @override
  String dashFixSemantics(String item) {
    return 'Fix $item';
  }

  @override
  String get dashClose => 'Close';

  @override
  String get callHistoryTitle => 'Call history';

  @override
  String get callHistoryDates => 'Choose dates';

  @override
  String get callHistoryFilterAll => 'All';

  @override
  String get callHistoryFilterAnswered => 'Answered';

  @override
  String get callHistoryFilterMissed => 'Missed';

  @override
  String get callHistoryFilterRejected => 'Rejected';

  @override
  String get callHistoryToday => 'Today';

  @override
  String get callHistoryYesterday => 'Yesterday';

  @override
  String get callHistoryLoadingMore => 'Loading more calls…';

  @override
  String get callHistoryOfflineCached => 'You\'re offline. Showing your last saved calls.';

  @override
  String get callHistoryEmptyTitle => 'No calls yet.';

  @override
  String get callHistoryEmptyBody => 'Go online to start receiving calls.';

  @override
  String get callHistoryEmptyLink => 'Go to dashboard';

  @override
  String get callHistoryEmptyFilteredTitle => 'No calls match these filters.';

  @override
  String get callHistoryResetFilters => 'Reset filters';

  @override
  String get callHistoryErrorTitle => 'We couldn\'t load your calls';

  @override
  String get callHistoryErrorBody => 'Check your connection and try again.';

  @override
  String get callHistoryRetry => 'Try again';

  @override
  String get callHistoryQuick7 => '7 days';

  @override
  String get callHistoryQuick30 => '30 days';

  @override
  String get callHistoryFrom => 'From';

  @override
  String get callHistoryTo => 'To';

  @override
  String get callHistoryApply => 'Apply';

  @override
  String get callHistoryReset => 'Reset';

  @override
  String get callHistoryDay => 'Day';

  @override
  String get callHistoryMonth => 'Month';

  @override
  String get callHistoryYear => 'Year';

  @override
  String get callHistoryPickerDone => 'Done';

  @override
  String get callHistoryDetailDate => 'Date';

  @override
  String get callHistoryDetailDuration => 'Duration';

  @override
  String get callHistoryDetailType => 'Call type';

  @override
  String get callHistoryDetailStatus => 'Status';

  @override
  String get callHistoryTypeVideo => 'Video';

  @override
  String get callHistoryTypeVoice => 'Voice';

  @override
  String get callHistoryVideoCall => 'Video call';

  @override
  String get callHistoryVoiceCall => 'Voice call';

  @override
  String get callHistoryGross => 'Gross';

  @override
  String callHistoryCommission(int percent) {
    return 'Commission ($percent%)';
  }

  @override
  String callHistoryCommissionValue(String amount) {
    return '−$amount';
  }

  @override
  String get callHistoryNet => 'Net';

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
    return '${minutes}m ${seconds}s';
  }

  @override
  String callHistoryDurationHm(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String get inCallMute => 'Mute';

  @override
  String get inCallUnmute => 'Unmute';

  @override
  String get inCallMuted => 'Muted';

  @override
  String get inCallEndCall => 'End Call';

  @override
  String inCallRate(int rate) {
    return '-$rate/min';
  }

  @override
  String get inCallReconnecting => 'Reconnecting…';

  @override
  String get inCallLoading => 'Opening the call';

  @override
  String get inCallLoadFailedTitle => 'Couldn\'t open the call';

  @override
  String get inCallLoadFailedBody => 'Check your connection and try again.';

  @override
  String get inCallRetry => 'Try again';

  @override
  String get inCallLeave => 'Leave';

  @override
  String get videoCallStopVideo => 'Stop Video';

  @override
  String get videoCallStartVideo => 'Start Video';

  @override
  String get videoCallChat => 'Chat';

  @override
  String get videoCallFlip => 'Flip';

  @override
  String get videoCallSafety => 'Safety';

  @override
  String get videoCallSelfPreview => 'Your camera';

  @override
  String videoCallRemoteCameraOff(String name) {
    return '$name turned off the camera';
  }

  @override
  String get videoCallWeakTitle => 'Your connection is weak. Switch to audio only?';

  @override
  String get videoCallSwitchAudio => 'Switch to audio';

  @override
  String get videoCallKeepVideo => 'Keep video';

  @override
  String videoCallFaceHiddenTitle(String name) {
    return '$name\'s face isn\'t visible';
  }

  @override
  String videoCallFaceHiddenBody(String name) {
    return 'The video is blurred until $name is back in view.';
  }

  @override
  String videoCallOwnFaceHidden(String name) {
    return 'We can\'t see your face. $name sees a blurred video until you\'re back in view.';
  }

  @override
  String videoCallScreenRecording(String name) {
    return 'Screen recording is on. Please respect $name’s privacy.';
  }

  @override
  String get videoCallShieldTitle => 'Stay safe';

  @override
  String get videoCallReportBlock => 'Report or block';

  @override
  String get videoCallSafetyTips => 'Safety tips';

  @override
  String videoCallChatTitle(String name) {
    return 'Chat with $name';
  }

  @override
  String get videoCallChatHint => 'Type a message';

  @override
  String get videoCallChatSend => 'Send';

  @override
  String get videoCallChatClose => 'Close';

  @override
  String get videoCallChatError => 'Couldn\'t load the chat.';

  @override
  String get videoCallChatRetry => 'Try again';

  @override
  String get videoCallChatSendFailed => 'Message not sent. Try again.';

  @override
  String get voiceCallBluetooth => 'Bluetooth headset';

  @override
  String voiceCallHostMuted(String name) {
    return '$name muted her mic';
  }

  @override
  String get lowBalanceBannerRunningLow => 'Running low on diamonds.';

  @override
  String get lowBalanceBannerAdd => 'Add';

  @override
  String lowBalanceBannerEndsIn(String time) {
    return 'Your call will end in $time unless you add diamonds.';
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
  String get paymentSuccessTitle => 'Payment successful';

  @override
  String paymentAmountAdded(String amount) {
    return '+$amount added';
  }

  @override
  String paymentBonusDiamonds(String bonus) {
    return 'Includes $bonus bonus diamonds';
  }

  @override
  String get paymentNewBalanceLabel => 'New balance';

  @override
  String get paymentOrderIdLabel => 'Order ID';

  @override
  String get paymentContinue => 'Continue';

  @override
  String get paymentViewReceipt => 'View receipt';

  @override
  String get paymentPendingTitle => 'Payment processing…';

  @override
  String get paymentPendingBody =>
      'Your diamonds will arrive as soon as the bank confirms, usually in under 5 minutes.';

  @override
  String get paymentCheckStatus => 'Check status';

  @override
  String get paymentBackToApp => 'Back to app';

  @override
  String get paymentFailedTitle => 'That payment didn\'t go through.';

  @override
  String get paymentReasonDeclined => 'Your card or account declined the payment.';

  @override
  String get paymentReasonFunds => 'There wasn\'t enough money in the account.';

  @override
  String get paymentReasonStore => 'The store had a problem. Try again in a moment.';

  @override
  String get paymentReasonTimeout => 'The payment took too long to confirm.';

  @override
  String get paymentFailureNote => 'If any money was taken, it comes back automatically in 5 to 7 business days.';

  @override
  String get paymentTryAgain => 'Try again';

  @override
  String get paymentChooseAnotherBundle => 'Choose another bundle';

  @override
  String get paymentContactSupport => 'Contact support';

  @override
  String get paymentCompactFailedTitle => 'Payment didn\'t go through';

  @override
  String get paymentCompactDeclinedBody => 'Your card was declined.';

  @override
  String paymentCompactSuccessBody(String balance) {
    return 'New balance $balance. Keep talking!';
  }

  @override
  String get paymentCompactPendingBody => 'Diamonds arrive in under 5 minutes.';

  @override
  String get paymentCompactContinueCall => 'Continue call';

  @override
  String get paymentCompactBackToCall => 'Back to call';

  @override
  String get paymentLoading => 'Checking your payment…';

  @override
  String get paymentLoadErrorTitle => 'We couldn\'t check this payment.';

  @override
  String get paymentLoadErrorBody => 'Your diamonds are safe. Try again in a moment.';

  @override
  String get endedCallEnded => 'Call ended';

  @override
  String get endedDuration => 'Duration';

  @override
  String get endedSpent => 'Spent';

  @override
  String get endedGrossEarned => 'Gross earned';

  @override
  String endedCommission(int percent) {
    return 'Commission ($percent%)';
  }

  @override
  String get endedNetCredited => 'Net credited';

  @override
  String get endedHowWasCall => 'How was your call?';

  @override
  String get endedTagFriendly => 'Friendly';

  @override
  String get endedTagGreatVoice => 'Great Voice';

  @override
  String get endedTagPolite => 'Polite';

  @override
  String get endedCommentPlaceholder => 'Add a comment (optional)';

  @override
  String get endedAddFriend => 'Add Friend';

  @override
  String get endedAddedFriend => 'Added Friend';

  @override
  String get endedAddToFavorites => 'Add to Favorites';

  @override
  String get endedInFavorites => 'In Favorites';

  @override
  String get endedWantToReport => 'Want to report something?';

  @override
  String get endedReport => 'Report';

  @override
  String get endedSubmit => 'Submit';

  @override
  String get endedSkip => 'Skip';

  @override
  String get endedDone => 'Done';

  @override
  String get endedOfflineBanner => 'You\'re offline. Check your connection and try again.';

  @override
  String get endedErrorBanner => 'We couldn\'t send your rating. Try again.';

  @override
  String get endedClose => 'Close';

  @override
  String get endedRetry => 'Retry';

  @override
  String get endedLoading => 'Loading your call summary…';

  @override
  String get endedLoadErrorTitle => 'We couldn\'t load this call.';

  @override
  String get endedLoadErrorBody => 'Try again, or go back to the app.';

  @override
  String endedStarLabel(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '$stars stars', one: '1 star');
    return '$_temp0';
  }

  @override
  String get storeTabTitle => 'Wallet';

  @override
  String get storePushedTitle => 'Recharge';

  @override
  String get storeBalanceLabel => 'Your balance';

  @override
  String get storeHistory => 'History';

  @override
  String get storeChooseBundle => 'Choose a bundle';

  @override
  String get storeStarter => 'Starter';

  @override
  String storeBonusPercent(int percent) {
    return '+$percent% bonus';
  }

  @override
  String get storeVip => 'VIP';

  @override
  String get storeSecurityNotice => 'Payments are handled securely by the App Store or Google Play.';

  @override
  String get storeNegativeBalance => 'Your balance is below zero because of a refund. Add diamonds to continue.';

  @override
  String get storeOffline => 'You\'re offline. Check your connection and try again.';

  @override
  String get storeFailedTitle => 'We couldn\'t load prices.';

  @override
  String get storeFailedBody => 'Try again.';

  @override
  String get storeRetry => 'Retry';

  @override
  String get storeProcessing => 'Processing…';

  @override
  String get storePurchaseFailed => 'That purchase didn\'t go through. Try again.';

  @override
  String storeBundleLabel(String diamonds, String price) {
    return '$diamonds diamonds for $price';
  }

  @override
  String get storeLoading => 'Loading prices…';

  @override
  String get txTitle => 'Transaction history';

  @override
  String get txExport => 'Email my receipts';

  @override
  String get txExported => 'Receipts sent to your email';

  @override
  String get txExportFailed => 'We couldn\'t send your receipts. Try again.';

  @override
  String get txTabAll => 'All';

  @override
  String get txTabPurchases => 'Purchases';

  @override
  String get txFilterAllTypes => 'All types';

  @override
  String get txFilterRecharges => 'Recharges';

  @override
  String get txFilterCalls => 'Calls';

  @override
  String get txFilterChat => 'Chat';

  @override
  String get txFilterAll => 'All';

  @override
  String get txStatusSuccess => 'Success';

  @override
  String get txStatusPending => 'Pending';

  @override
  String get txStatusFailed => 'Failed';

  @override
  String get txRecharge => 'Recharge';

  @override
  String txCallWith(String name) {
    return 'Call with $name';
  }

  @override
  String txChatWith(String name) {
    return 'Chat with $name';
  }

  @override
  String txMinutes(String duration) {
    return '$duration min';
  }

  @override
  String txMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count messages', one: '1 message');
    return '$_temp0';
  }

  @override
  String get txDiamonds => 'diamonds';

  @override
  String get txEmptyTitle => 'No transactions yet.';

  @override
  String get txEmptyBody => 'Recharges, calls and chats show up here.';

  @override
  String get txErrorTitle => 'We couldn\'t load your history.';

  @override
  String get txErrorBody => 'Try again in a moment.';

  @override
  String get txRetry => 'Try again';

  @override
  String get txLoading => 'Loading your transactions…';

  @override
  String get txLoadingMore => 'Loading more…';

  @override
  String get txClose => 'Close';

  @override
  String get txReceipt => 'Receipt';

  @override
  String get txPaymentPending => 'Payment pending';

  @override
  String get txCallDetails => 'Call details';

  @override
  String get txBundle => 'Bundle';

  @override
  String txBundleBonus(String diamonds, String bonus) {
    return '$diamonds + $bonus bonus';
  }

  @override
  String get txAmountPaid => 'Amount paid';

  @override
  String get txPaymentMethod => 'Payment method';

  @override
  String get txStatus => 'Status';

  @override
  String get txOrderId => 'Order ID';

  @override
  String get txInvoice => 'Invoice';

  @override
  String get txDownloadPdf => 'Download PDF';

  @override
  String get txPaymentIssue => 'Payment issue?';

  @override
  String get txCheckStatus => 'Check status';

  @override
  String get txHost => 'Host';

  @override
  String get txType => 'Type';

  @override
  String get txVideoCall => 'Video call';

  @override
  String get txVoiceCall => 'Voice call';

  @override
  String get txDuration => 'Duration';

  @override
  String get txRate => 'Rate';

  @override
  String txRateValue(String rate) {
    return '$rate / min';
  }

  @override
  String get txCharged => 'Charged';

  @override
  String get txChargeNote => 'Report a charge arrives later.';

  @override
  String txRowLabel(String title, String amount, String time) {
    return '$title, $amount diamonds, $time';
  }

  @override
  String get lowBalanceRunningLow => 'Running low on diamonds.';

  @override
  String get lowBalanceAdd => 'Add';

  @override
  String lowBalanceGrace(String time) {
    return 'Balance is 0. Your call ends in $time unless you add diamonds.';
  }

  @override
  String get lowBalanceTitle => 'Add diamonds to keep talking';

  @override
  String lowBalanceMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'You have about $minutes minutes left.',
      one: 'You have about 1 minute left.',
      zero: 'You have less than a minute left.',
    );
    return '$_temp0';
  }

  @override
  String get lowBalanceFailed => 'That payment didn\'t go through. Try again.';

  @override
  String get lowBalanceSeeAll => 'See all bundles';

  @override
  String lowBalanceAdded(String diamonds) {
    return '+$diamonds diamonds added';
  }

  @override
  String get inCallSafety => 'Safety';

  @override
  String get inCallStopVideo => 'Stop Video';

  @override
  String get inCallStartVideo => 'Start Video';

  @override
  String get inCallChat => 'Chat';

  @override
  String get inCallFlip => 'Flip';

  @override
  String get inCallSpeaker => 'Speaker';

  @override
  String inCallRemoteCameraOff(String name) {
    return '$name turned off the camera';
  }

  @override
  String get inCallWeakTitle => 'Your connection is weak. Switch to audio only?';

  @override
  String get inCallSwitchAudio => 'Switch to audio';

  @override
  String get inCallKeepVideo => 'Keep video';

  @override
  String inCallRecording(String name) {
    return 'Screen recording is on. Please respect $name\'s privacy.';
  }

  @override
  String inCallOwnFaceHidden(String name) {
    return 'We can\'t see your face. $name sees a blurred video until you\'re back in view.';
  }

  @override
  String inCallFaceHiddenTitle(String name) {
    return '$name\'s face isn\'t visible';
  }

  @override
  String inCallFaceHiddenBody(String name) {
    return 'The video is blurred until $name is back in view.';
  }

  @override
  String get inCallStaySafe => 'Stay safe';

  @override
  String get inCallReportBlock => 'Report or block';

  @override
  String get inCallSafetyTips => 'Safety tips';

  @override
  String inCallChatWith(String name) {
    return 'Chat with $name';
  }

  @override
  String get inCallTypeMessage => 'Type a message';

  @override
  String get inCallSend => 'Send';

  @override
  String get inCallClose => 'Close';

  @override
  String inCallHostMuted(String name) {
    return '$name muted her mic';
  }

  @override
  String get inCallBluetooth => 'Bluetooth headset';

  @override
  String get inCallBrand => 'Frndu';

  @override
  String get inCallEnding => 'Ending the call…';

  @override
  String inCallGrace(String time) {
    return 'Your call will end in $time unless you add diamonds.';
  }

  @override
  String get hostProfileTitle => 'My profile';

  @override
  String get hostProfileSave => 'Save';

  @override
  String get hostProfileSaved => 'Saved';

  @override
  String get hostProfileSaveError => 'We couldn\'t save your changes. Try again in a moment.';

  @override
  String get hostProfileGreeting => 'Greeting';

  @override
  String get hostProfileGreetingHint => 'Say hello to your callers';

  @override
  String get hostProfileLimit => 'That\'s the limit';

  @override
  String get hostProfileLanguages => 'Languages';

  @override
  String get hostProfileEdit => 'Edit';

  @override
  String get hostProfileAddCover => 'Add cover photo';

  @override
  String get hostProfileChange => 'Change';

  @override
  String hostProfileUploading(int percent) {
    return 'Uploading… $percent%';
  }

  @override
  String get hostProfileUnderReview => 'Under review';

  @override
  String get hostProfileCoverRejected => 'This photo can\'t be used.';

  @override
  String get hostProfileCoverRejectedHint => 'Try another one.';

  @override
  String get hostProfileIntroAudio => 'Intro audio';

  @override
  String get hostProfileRecordHello => 'Record a short hello';

  @override
  String get hostProfileRecordTap => 'Tap to start recording';

  @override
  String hostProfileRecording(String time) {
    return 'Recording… $time';
  }

  @override
  String get hostProfileVoice => 'Voice';

  @override
  String get hostProfileVideo => 'Video';

  @override
  String hostProfilePerMinute(String value) {
    return '$value/min';
  }

  @override
  String get hostProfileRateNotice => 'New rates apply to new calls. You can change them once an hour.';

  @override
  String hostProfileRateLocked(int minutes) {
    return 'You can change your rate again in $minutes min.';
  }

  @override
  String get hostProfileAccountSettings => 'Account settings';

  @override
  String get hostProfileSwitchUser => 'Switch to User view';

  @override
  String get hostProfileUnsavedTitle => 'Save your changes?';

  @override
  String get hostProfileUnsavedBody => 'You\'ve edited your profile. Save before you leave?';

  @override
  String get hostProfileDiscard => 'Discard';

  @override
  String get hostProfileLoadError => 'We couldn\'t load your profile.';

  @override
  String get hostProfileRetry => 'Try again';

  @override
  String get hostWalletTitle => 'Earnings';

  @override
  String get hostWalletAvailable => 'Available to withdraw';

  @override
  String hostWalletEstimate(String amount) {
    return '≈ $amount estimated';
  }

  @override
  String hostWalletAvailableLabel(String amount) {
    return 'Available to withdraw: $amount diamonds';
  }

  @override
  String get hostWalletKycVerified => 'KYC verified';

  @override
  String get hostWalletKycPending => 'KYC pending';

  @override
  String get hostWalletKycActionNeeded => 'KYC action needed';

  @override
  String get hostWalletLifetime => 'Lifetime earned';

  @override
  String get hostWalletCommission => 'Commission';

  @override
  String hostWalletPercent(int percent) {
    return '$percent%';
  }

  @override
  String get hostWalletCommissionInfo => 'How earnings work';

  @override
  String get hostWalletPending => 'Pending payouts';

  @override
  String get hostWalletHistory => 'Withdrawal history';

  @override
  String get hostWalletMethod => 'Payout method';

  @override
  String get hostWalletMethodAdd => 'Add';

  @override
  String hostWalletMethodMasked(String type, String last4) {
    return '$type ••• $last4';
  }

  @override
  String get hostWalletTypeUpi => 'UPI';

  @override
  String get hostWalletTypeBank => 'Bank';

  @override
  String get hostWalletTypePaypal => 'PayPal';

  @override
  String get hostWalletTypeLocalWallet => 'Wallet';

  @override
  String get hostWalletKycRow => 'KYC status';

  @override
  String get hostWalletKycValueVerified => 'Verified';

  @override
  String get hostWalletKycValuePending => 'Pending';

  @override
  String get hostWalletKycValueActionNeeded => 'Action needed';

  @override
  String get hostWalletCashOut => 'Request Cash Out';

  @override
  String get hostWalletAddMethod => 'Add payout method';

  @override
  String get hostWalletKycNote => 'Complete KYC to withdraw.';

  @override
  String hostWalletMinimumNote(String amount) {
    return 'Minimum withdrawal is $amount diamonds.';
  }

  @override
  String get hostWalletOffline => 'You\'re offline. Check your connection and try again.';

  @override
  String get hostWalletLoading => 'Loading your earnings';

  @override
  String get hostWalletFailedTitle => 'We couldn\'t load your earnings.';

  @override
  String get hostWalletFailedBody => 'Check your connection and try again.';

  @override
  String get hostWalletRetry => 'Try again';

  @override
  String get hostWalletSheetTitle => 'How earnings work';

  @override
  String hostWalletSheetBody(int keep, int fee) {
    return 'You keep $keep% of what callers spend. Frndu keeps $fee% to run the app, payments and safety.';
  }

  @override
  String get hostWalletSheetSpends => 'Caller spends';

  @override
  String hostWalletSheetCommission(int percent) {
    return 'Commission ($percent%)';
  }

  @override
  String get hostWalletSheetEarn => 'You earn';

  @override
  String hostWalletSheetMinus(String amount) {
    return '−$amount';
  }

  @override
  String get payoutSetupTitle => 'Payout method';

  @override
  String get payoutSetupQuestion => 'Where should we send your money?';

  @override
  String get payoutSetupUpi => 'UPI';

  @override
  String get payoutSetupUpiDescription => 'Instant to any UPI ID';

  @override
  String get payoutSetupBank => 'Bank transfer';

  @override
  String get payoutSetupBankDescription => 'IFSC + account number';

  @override
  String get payoutSetupPaypal => 'PayPal';

  @override
  String get payoutSetupPaypalDescription => 'For hosts outside India';

  @override
  String get payoutSetupLocalWallet => 'Local wallet';

  @override
  String get payoutSetupLocalWalletDescription => 'Paytm, PhonePe and others';

  @override
  String get payoutSetupContinue => 'Continue';

  @override
  String get payoutSetupUnavailable => 'This payout method isn\'t available yet.';

  @override
  String payoutSetupCooldown(String changed, String after) {
    return 'You changed your payout details on $changed. You can withdraw again from $after.';
  }

  @override
  String get payoutSetupCooldownToast => 'You changed your payout details recently. Try again later.';

  @override
  String get payoutSetupUpiTitle => 'UPI details';

  @override
  String get payoutSetupBankTitle => 'Bank transfer details';

  @override
  String get payoutSetupNameLabel => 'Account holder name';

  @override
  String get payoutSetupUpiLabel => 'UPI ID';

  @override
  String get payoutSetupUpiHint => 'name@bank';

  @override
  String get payoutSetupAccountLabel => 'Account number';

  @override
  String payoutSetupAccountMasked(String last4) {
    return 'Account number ending $last4';
  }

  @override
  String get payoutSetupIfscLabel => 'IFSC code';

  @override
  String get payoutSetupPanLabel => 'PAN';

  @override
  String get payoutSetupNameError => 'Enter the name on your account.';

  @override
  String get payoutSetupUpiError => 'Enter a UPI ID like name@bank.';

  @override
  String get payoutSetupAccountError => 'Enter a valid account number, 9 to 18 digits.';

  @override
  String get payoutSetupIfscError => 'Enter a valid 11-character IFSC, like HDFC0001234.';

  @override
  String get payoutSetupPanError => 'Enter a valid 10-character PAN, like ABCDE1234F.';

  @override
  String get payoutSetupNote => 'Your details are encrypted. We check the name matches your PAN.';

  @override
  String get payoutSetupSubmit => 'Submit';

  @override
  String get payoutSetupSaveFailed => 'We couldn\'t save your payout method. Try again.';

  @override
  String get payoutSetupOffline => 'You\'re offline. Check your connection and try again.';

  @override
  String get payoutSetupLoading => 'Loading your payout method';

  @override
  String get payoutSetupFailedTitle => 'We couldn\'t load your payout method.';

  @override
  String get payoutSetupFailedBody => 'Check your connection and try again.';

  @override
  String get payoutSetupRetry => 'Try again';

  @override
  String get kycTitle => 'KYC status';

  @override
  String get kycStepIdentity => 'Identity';

  @override
  String get kycStepPayout => 'Bank / UPI';

  @override
  String get kycStepReview => 'Review';

  @override
  String kycStepState(String step, int number, String state) {
    return '$step, step $number of 3, $state';
  }

  @override
  String get kycStepTodo => 'not started';

  @override
  String get kycStepCurrent => 'in progress';

  @override
  String get kycStepDone => 'done';

  @override
  String get kycStepFailed => 'failed';

  @override
  String get kycPillNotStarted => 'Not started';

  @override
  String get kycPillInReview => 'In review';

  @override
  String get kycPillVerified => 'Verified';

  @override
  String get kycPillRejected => 'Rejected';

  @override
  String get kycNotStartedTitle => 'Verify to get paid';

  @override
  String get kycNotStartedBody => 'We need your PAN and payout details before your first withdrawal.';

  @override
  String get kycInReviewTitle => 'We are checking your details';

  @override
  String get kycInReviewBody => 'This usually takes under 24 hours. We will notify you.';

  @override
  String get kycVerifiedTitle => 'You are verified';

  @override
  String get kycVerifiedBody => 'You can now withdraw your earnings.';

  @override
  String get kycManualTitle => 'Our team will review this';

  @override
  String get kycManualBody => 'Automatic checks failed 3 times. A person will review your details within 48 hours.';

  @override
  String get kycRejectedNameTitle => 'The names don\'t match';

  @override
  String get kycRejectedNameBody => 'The name on your bank account must match the name on your PAN.';

  @override
  String get kycRejectedPanTitle => 'We couldn\'t verify your PAN';

  @override
  String get kycRejectedPanBody => 'The PAN is invalid or inactive. Check it and try again.';

  @override
  String get kycRejectedBankTitle => 'We couldn\'t check your account';

  @override
  String get kycRejectedBankBody => 'A test deposit to your account failed. Check the account number and IFSC.';

  @override
  String get kycRejectedDocumentTitle => 'Your document wasn\'t clear';

  @override
  String get kycRejectedDocumentBody => 'Upload a clear photo of your document where every detail can be read.';

  @override
  String get kycRejectedAgeTitle => 'You must be 18 or older';

  @override
  String get kycRejectedAgeBody => 'Hosts must be adults. Contact support if this is a mistake.';

  @override
  String get kycDetails => 'Your details';

  @override
  String get kycDetailPan => 'PAN';

  @override
  String get kycDetailName => 'Name';

  @override
  String get kycDetailPayout => 'Payout';

  @override
  String get kycTimeline => 'Timeline';

  @override
  String get kycEventSubmitted => 'Details submitted';

  @override
  String get kycEventPanVerified => 'PAN verified';

  @override
  String get kycEventBankCheck => 'Bank check';

  @override
  String get kycEventApproved => 'Approved';

  @override
  String get kycEventInReview => 'In review';

  @override
  String get kycEventNow => 'Now';

  @override
  String get kycComplete => 'Complete KYC';

  @override
  String get kycReupload => 'Re-upload details';

  @override
  String get kycCashOut => 'Request Cash Out';

  @override
  String get kycContactSupport => 'Contact support';

  @override
  String get kycActionFailed => 'We couldn\'t continue. Try again.';

  @override
  String get kycDocumentUnavailable => 'Document upload isn\'t available yet. Contact support.';

  @override
  String get kycOffline => 'You\'re offline. Check your connection and try again.';

  @override
  String get kycLoading => 'Loading your KYC status';

  @override
  String get kycFailedTitle => 'We couldn\'t load your KYC status.';

  @override
  String get kycFailedBody => 'Check your connection and try again.';

  @override
  String get kycRetry => 'Try again';
}
