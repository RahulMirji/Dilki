// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get leaderboardHeroTitle => 'Top Earners';

  @override
  String get leaderboardDaily => 'Daily';

  @override
  String get leaderboardWeekly => 'Weekly';

  @override
  String get leaderboardMonthly => 'Monthly';

  @override
  String get leaderboardVisibility => 'Show me on the leaderboard';

  @override
  String leaderboardUpdated(String time) {
    return 'Updated $time IST · Refreshes every 5 min';
  }

  @override
  String get leaderboardActionFailed => 'Couldn’t update. Please try again.';

  @override
  String get leaderboardShowMore => 'Show more hosts';

  @override
  String get leaderboardHidden => 'Hidden from the leaderboard';

  @override
  String leaderboardNext(String amount) {
    return '$amount to move ahead';
  }

  @override
  String leaderboardPodiumEarnings(String place, String name, String amount) {
    return '$place, $name, $amount earned';
  }

  @override
  String leaderboardRowEarnings(int rank, String name, String amount) {
    return 'Rank $rank, $name, $amount earned';
  }

  @override
  String leaderboardOwnEarnings(int rank, String amount) {
    return 'You, rank $rank, $amount earned';
  }

  @override
  String leaderboardOwnUnranked(String amount) {
    return 'You, unranked, $amount earned';
  }

  @override
  String get offerPlayfulLineOne => 'A Little More.';

  @override
  String get offerPlayfulLineTwo => 'A Lot More Fun.';

  @override
  String get offerPlayfulSubtitle => 'Your exclusive diamond deal is here!';

  @override
  String get offerPlayfulReminderSubtitle => 'Your next conversation starts here!';

  @override
  String offerTreasureSavings(String amount, String percent) {
    return 'Save $amount · $percent% off';
  }

  @override
  String get offerTreasureSecure => 'Secure payment by Razorpay';

  @override
  String get offerClaim => 'Claim This Offer';

  @override
  String get offerLimitedRibbon => 'LIMITED-TIME OFFER';

  @override
  String get offerStandardRibbon => 'DIAMOND OFFER';

  @override
  String get offerSpecialRibbon => 'SPECIAL\nDEAL';

  @override
  String get offerPackageRibbon => 'DIAMOND\nPACK';

  @override
  String offerTopUpTitle(String wallet) {
    return 'Top Up Your $wallet';
  }

  @override
  String get purchaseBadge => 'DIAMOND PACKAGE';

  @override
  String purchaseTitle(String name) {
    return '$name Package';
  }

  @override
  String get purchaseDefaultTitle => 'Diamond Package';

  @override
  String get purchaseSubtitle => 'Get more diamonds, enjoy more!';

  @override
  String get purchaseOneTime => 'One-time purchase';

  @override
  String get purchaseBenefitsTitle => 'What you get';

  @override
  String get purchaseBenefitsEquivalentUsage => 'Equivalent usage';

  @override
  String get purchaseVoice => 'Voice Calls';

  @override
  String get purchaseVideo => 'Video Calls';

  @override
  String get purchaseChat => 'Chat Messages';

  @override
  String purchaseMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String purchaseMinutesSeconds(int minutes, int seconds) {
    return '$minutes min $seconds sec';
  }

  @override
  String purchaseSeconds(int seconds) {
    return '$seconds sec';
  }

  @override
  String purchaseMinuteRate(String diamonds) {
    return '$diamonds diamonds/min';
  }

  @override
  String purchaseChatRate(String diamonds, int messages) {
    return '$diamonds diamond / $messages messages';
  }

  @override
  String get purchaseUsageDisclaimer =>
      'Usage shown is an estimate. Your diamonds can be used across all three services.';

  @override
  String purchaseContinue(String price) {
    return 'Pay $price';
  }

  @override
  String get purchaseSecurePrefix => 'Secure payment powered by';

  @override
  String get purchasePaymentBrand => 'Razorpay';

  @override
  String get purchaseUnavailable => 'Usage estimates are unavailable right now.';

  @override
  String storeLegacyBalance(String amount) {
    return 'Legacy balance: $amount diamonds';
  }

  @override
  String storeNewBalance(String amount) {
    return 'New balance: $amount diamonds';
  }

  @override
  String get storeWholeDiamondPolicy =>
      'New packages and charges use whole diamonds. Legacy funds keep their original service rates and exact fractions.';

  @override
  String chatPaidBlockPrice(int diamonds, int messages) {
    return 'After your free allowance: $diamonds diamond(s) per $messages delivered messages';
  }

  @override
  String chatPaidBlockProgress(int delivered, int messages) {
    return 'Delivered: $delivered/$messages in this paid block';
  }

  @override
  String get hostEarningsApproved => 'Approved earnings';

  @override
  String get hostEarningsPending => 'Pending earnings';

  @override
  String chatPaidMessagePrice(String price) {
    return '$price per message after your free allowance';
  }

  @override
  String get incomingIsCalling => 'is calling you';

  @override
  String get incomingTapToAnswer => 'Tap to answer';

  @override
  String get incomingOneTap => 'One tap to connect';

  @override
  String get callFloatingUnavailable =>
      'Floating view is unavailable. Keep Dilki open, or continue audio from the ongoing call notification.';

  @override
  String get inCallBackgroundUnavailable => 'Keep Dilki open to continue this call. Background calling is unavailable.';

  @override
  String get languageNativeName => 'English';

  @override
  String get languageEnglishName => 'English';

  @override
  String get brandName => 'Dilki';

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
  String get phoneEntryHint => 'Enter phone number';

  @override
  String get phoneGetOtp => 'Get OTP';

  @override
  String phoneCountryCode(String dialCode) {
    return 'Country code $dialCode';
  }

  @override
  String get phoneFieldLabel => 'Phone number';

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
  String get roleTitle => 'How would you like to use Dilki?';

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
  String get restoreWarning =>
      'Your profile and app access will be removed. Financial records and unpaid earnings remain linked to your retained account reference.';

  @override
  String get restoreButton => 'Restore My Account';

  @override
  String get restoreContinueDeletion => 'Continue with Deletion';

  @override
  String get restoreContactSupport => 'Contact Support';

  @override
  String get restoreAdminOnly => 'Only an administrator can cancel this deletion. Contact support if you need help.';

  @override
  String get restoreLimitReached => 'You\'ve reached the restore limit. Contact support.';

  @override
  String get cameraLookTitle => 'Look at the camera';

  @override
  String get cameraFaceCircleBody => 'Keep your face inside the circle.';

  @override
  String get cameraShutter => 'Take photo';

  @override
  String get cameraOffTitle => 'Camera access is off';

  @override
  String get cameraOffBody => 'Turn it on in Settings to use the camera.';

  @override
  String get cameraOpenSettings => 'Open Settings';

  @override
  String get cameraNotNow => 'Not now';

  @override
  String get underageTitle => 'You must be 18 or older to use this app';

  @override
  String get underageBody =>
      'Dilki is for adults only. If you think this is a mistake, contact support and we\'ll look into it.';

  @override
  String get underageReadPolicy => 'Read our policy';

  @override
  String get underageContactSupport => 'Contact Support';

  @override
  String get underageLogOut => 'Log Out';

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
  String get restrictedBannedInfo => 'You can no longer use Dilki. Contact support if you think this is a mistake.';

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
  String get underageHeading => 'You must be 18 or older to use this app';

  @override
  String get underageMessage =>
      'Dilki is for adults only. If you think this is a mistake, contact support and we\'ll look into it.';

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
  String get systemForceUpdateBody => 'This version of Dilki is no longer supported. Update to keep using the app.';

  @override
  String get systemUpdateNow => 'Update Now';

  @override
  String get systemRegionTitle => 'Dilki isn\'t available in your country';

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
  String get profileChoosePhoto => 'Choose photo';

  @override
  String get profileChooseFromGallery => 'Choose from gallery';

  @override
  String get profileRemovePhoto => 'Remove photo';

  @override
  String get profileChooseAvatar => 'Choose an avatar';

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
  String get navLeaderboard => 'Leaderboard';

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
  String get drawerAbout => 'About Dilki';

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
    return 'Dilki v$version';
  }

  @override
  String get drawerLogOutTitle => 'Log out of Dilki?';

  @override
  String get drawerLogOutBody => 'You can log in again with your phone number.';

  @override
  String get drawerCancel => 'Cancel';

  @override
  String get drawerCloseMenu => 'Close menu';

  @override
  String get drawerLoadError => 'Couldn\'t load your profile. Tap to try again.';

  @override
  String get hostsClose => 'Close';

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
  String get hostsFollowersLabel => 'followers';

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
      'A 15-second video of you reading a short script aloud. Review in 1 to 2 hours.';

  @override
  String get verifyMethodPrivacyTitle => 'Your privacy matters';

  @override
  String get verifyMethodPrivacyBody =>
      'Only our review team sees your video. It is never public and is automatically deleted 7 days after your review is completed.';

  @override
  String get verifyMethodProceed => 'Proceed with Selected Method';

  @override
  String get verifyVideoTitle => 'Record your\nverification video';

  @override
  String get verifyVideoSubtitle => 'Keep your face inside the guide.';

  @override
  String get verifyScriptLanguageTitle => 'Choose your script language';

  @override
  String get verifyScriptLanguageBody => 'You\'ll read a short script aloud on camera.';

  @override
  String get verifyScriptLanguageContinue => 'Continue';

  @override
  String verifyScriptLanguageChange(String language) {
    return 'Change script language, now $language';
  }

  @override
  String get verifyScriptStepLight => 'Good lighting';

  @override
  String get verifyScriptStepLightHint => 'Sit facing a light and keep your face inside the guide.';

  @override
  String get verifyScriptStepRead => 'Speak clearly';

  @override
  String get verifyScriptStepReadHint => 'Read every line of the script aloud, clearly.';

  @override
  String verifyScriptStepTime(int seconds) {
    return '$seconds seconds';
  }

  @override
  String get verifyScriptStepTimeHint => 'The recording stops by itself.';

  @override
  String get verifyScriptCardTitle => 'Your script';

  @override
  String get verifyScriptNow => 'Read this line now';

  @override
  String verifyScriptCountdown(int seconds) {
    return 'Recording starts in $seconds';
  }

  @override
  String get verifyMicOffTitle => 'Microphone is off';

  @override
  String get verifyMicOffBody => 'Turn on the microphone in Settings so our team can hear you read the script.';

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
  String get verifyVideoStart => 'Start recording';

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
  String get homeNewHosts => 'New hosts ↑';

  @override
  String get homeNewHostsSemantics => 'New hosts online, scroll to top';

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
  String get pendingUsually => 'Video reviews usually take 1 to 2 hours.';

  @override
  String get pendingTakingLonger => 'This is taking a little longer than usual. We\'re on it.';

  @override
  String get pendingNotify => 'Your application updates here once a decision is ready.';

  @override
  String get pendingExploreGuest => 'Explore App as Guest User';

  @override
  String get pendingBanner => 'Host verification in progress';

  @override
  String get resultHostMode => 'Host Mode';

  @override
  String get resultVerified => 'Verification successful';

  @override
  String get resultWelcome => 'Your video is approved. Complete the final setup to start hosting.';

  @override
  String get resultLaunchDashboard => 'Launch Host Dashboard';

  @override
  String get resultContinueSetup => 'Continue setup';

  @override
  String get resultRejectedTitle => 'Your video needs another try';

  @override
  String get resultReapply => 'Record again';

  @override
  String get resultPermanentBody =>
      'No further recordings can be submitted. Contact support if you think this is a mistake.';

  @override
  String get resultContactSupport => 'Contact Support';

  @override
  String get resultReasonPoorLighting => 'The light was too low. Try again in a brighter place.';

  @override
  String get resultReasonScriptMismatch => 'We couldn\'t match what you said to the script. Try again.';

  @override
  String get resultReasonLivenessFailed =>
      'We couldn’t confirm a live recording. Record a new video yourself and follow the script.';

  @override
  String get resultReasonFaceNotVisible => 'Keep your whole face clearly visible throughout the recording.';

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
  String get dashOfflineCaption => 'Go online when you’re ready.';

  @override
  String get dashOnlineCaption => 'Other users can see that you are available.';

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
  String get dashHealthSubtitle => 'Your devices are ready to go';

  @override
  String get dashHealthSubtitleIssue => 'Fix the items below to take calls';

  @override
  String get dashHealthAllReady => 'All systems ready';

  @override
  String get dashHealthAttention => 'Needs attention';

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
  String get dashLinkProfile => 'Profile';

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
  String get paymentPendingBody => 'We’re waiting for confirmation from your bank.';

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
  String get paymentCompactPendingBody => 'We’re waiting for confirmation from your bank.';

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
  String get storeBalanceLabel => 'Your Balance';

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
  String get storeSecurityNotice => 'Payments are processed securely by Razorpay.';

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
  String get inCallWeakTitle => 'Your connection is weak. Video may freeze for a moment.';

  @override
  String get inCallWeakOk => 'OK';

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
  String get inCallBrand => 'Dilki';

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
  String get blockedTitle => 'Blocked users';

  @override
  String blockedSince(String date) {
    return 'Blocked $date';
  }

  @override
  String get blockedUnblock => 'Unblock';

  @override
  String blockedUnblockLabel(String name) {
    return 'Unblock $name';
  }

  @override
  String get blockedNote => 'Blocked people can\'t call or message you, and you won\'t see them in the app.';

  @override
  String get blockedEmptyTitle => 'You haven\'t blocked anyone.';

  @override
  String get blockedEmptyBody => 'People you block show up here.';

  @override
  String get blockedErrorTitle => 'We couldn\'t load this list.';

  @override
  String get blockedErrorBody => 'Try again in a moment.';

  @override
  String get blockedOfflineTitle => 'You\'re offline.';

  @override
  String get blockedOfflineBody => 'Connect to the internet to see who you\'ve blocked.';

  @override
  String get blockedRetry => 'Try again';

  @override
  String get blockedLoading => 'Loading blocked users';

  @override
  String blockedConfirmTitle(String name) {
    return 'Unblock $name?';
  }

  @override
  String get blockedConfirmBody => 'They will be able to see your profile, call and message you again.';

  @override
  String get blockedCancel => 'Cancel';

  @override
  String blockedDone(String name) {
    return '$name unblocked';
  }

  @override
  String blockedFailed(String name) {
    return 'Couldn\'t unblock $name. Try again.';
  }

  @override
  String blockedFailedOffline(String name) {
    return 'You\'re offline. Connect to unblock $name.';
  }

  @override
  String get safetyTitle => 'Safety Center';

  @override
  String get safetyHeroTitle => 'Your safety comes first';

  @override
  String get safetyHeroBody => 'Tips, tools and help if something goes wrong.';

  @override
  String get safetyTipsLabel => 'Safety tips';

  @override
  String get safetyTipPrivateTitle => 'Keep personal details private';

  @override
  String get safetyTipPrivateBody => 'Never share your phone number, address, OTPs or bank details.';

  @override
  String get safetyTipMoneyTitle => 'Never send money';

  @override
  String get safetyTipMoneyBody => 'Dilki staff and hosts will never ask you for money or gift cards.';

  @override
  String get safetyTipStayTitle => 'Stay on Dilki';

  @override
  String get safetyTipStayBody => 'Don\'t move to other apps. We can only protect you here.';

  @override
  String get safetyTipScamsTitle => 'Spot scams';

  @override
  String get safetyTipScamsBody => 'Be careful with links, urgent requests or offers that sound too good.';

  @override
  String get safetyProtectLabel => 'How we protect you';

  @override
  String get safetyProtectVerifiedTitle => 'Verified hosts';

  @override
  String get safetyProtectVerifiedBody => 'Every host passes a video check before taking calls.';

  @override
  String get safetyProtectContactTitle => 'Contact details hidden';

  @override
  String get safetyProtectContactBody => 'Phone numbers and emails in chat are hidden automatically.';

  @override
  String get safetyProtectModeratedTitle => 'Calls are moderated';

  @override
  String get safetyProtectModeratedBody => 'We blur and end calls that break our rules.';

  @override
  String get safetyReportLabel => 'Report and block';

  @override
  String get safetyHowToReport => 'How to report someone';

  @override
  String get safetyBlockedUsers => 'Blocked users';

  @override
  String get safetyGuidelines => 'Community Guidelines';

  @override
  String safetyEmergencyLabel(String region) {
    return 'Emergency help ($region)';
  }

  @override
  String safetyCallHelpline(String label, String number) {
    return 'Call $label, $number';
  }

  @override
  String get safetyAdultsOnly => 'Dilki is for adults 18+ only.';

  @override
  String get safetyHelplinesLoading => 'Loading helplines';

  @override
  String get safetyHelplinesError => 'We couldn\'t load the helplines.';

  @override
  String get safetyHelplinesOffline => 'You\'re offline. Connect to load the helplines.';

  @override
  String get safetyRetry => 'Try again';

  @override
  String get safetyReportEmergency => 'Report an emergency';

  @override
  String get safetyDangerTitle => 'Are you in danger right now?';

  @override
  String safetyDangerBody(String number) {
    return 'Call $number first. Then tell us what happened and our safety team will act right away.';
  }

  @override
  String get safetyDangerBodyNoNumber =>
      'Call your local emergency number first. Then tell us what happened and our safety team will act right away.';

  @override
  String safetyCallNumber(String number) {
    return 'Call $number';
  }

  @override
  String get safetyReportToDilki => 'Report to Dilki';

  @override
  String get safetyCancel => 'Cancel';

  @override
  String get safetyEmergencyLabelPlain => 'Emergency help';

  @override
  String safetyAdultsOnlyWithNote(String note) {
    return 'Dilki is for adults 18+ only. $note';
  }

  @override
  String get notifPrefsTitle => 'Notifications';

  @override
  String get notifPrefsOsOff => 'Notifications are off for Dilki on this phone.';

  @override
  String get notifPrefsOpenSettings => 'Open Settings';

  @override
  String get notifPrefsOffline => 'You\'re offline. Changes can\'t be saved right now.';

  @override
  String get notifPrefsGroupFavourites => 'Favourite hosts';

  @override
  String get notifPrefsGroupHost => 'Host alerts';

  @override
  String get notifPrefsGroupOther => 'Other';

  @override
  String get notifPrefsPresence => 'Presence alerts';

  @override
  String get notifPrefsPresenceSub => 'When a favourite host comes online';

  @override
  String get notifPrefsIncomingCalls => 'Incoming calls';

  @override
  String get notifPrefsChatMessages => 'Chat messages';

  @override
  String get notifPrefsChatRequests => 'Chat requests';

  @override
  String get notifPrefsPayoutsKyc => 'Payouts & KYC';

  @override
  String get notifPrefsOffers => 'Offers & promotions';

  @override
  String get notifPrefsPayments => 'Payments & wallet';

  @override
  String get notifPrefsAccountSafety => 'Account & safety';

  @override
  String get notifPrefsLockOnline => 'Can\'t be turned off while you\'re online';

  @override
  String get notifPrefsLockSecurity => 'Always on for your security';

  @override
  String get notifPrefsLocked => 'Locked';

  @override
  String get notifPrefsSaving => 'Saving';

  @override
  String get notifPrefsFreqAll => 'All alerts';

  @override
  String get notifPrefsFreqDaily => 'Max 1 per day';

  @override
  String get notifPrefsQuietSection => 'Quiet hours';

  @override
  String get notifPrefsQuietRow => 'Quiet hours';

  @override
  String notifPrefsQuietOn(String from, String to) {
    return '$from – $to · presence and promotions';
  }

  @override
  String get notifPrefsQuietOff => 'Off';

  @override
  String get notifPrefsQuietTitle => 'Quiet hours';

  @override
  String get notifPrefsQuietBody => 'No presence or promotion alerts during these hours.';

  @override
  String get notifPrefsQuietFrom => 'From';

  @override
  String get notifPrefsQuietTo => 'To';

  @override
  String get notifPrefsQuietPick => 'Choose';

  @override
  String get notifPrefsQuietSave => 'Save';

  @override
  String get notifPrefsQuietTurnOff => 'Turn off quiet hours';

  @override
  String get notifPrefsQuietSameTime => 'Choose a different end time.';

  @override
  String get notifPrefsQuietDone => 'Done';

  @override
  String get notifPrefsQuietHour => 'Hour';

  @override
  String get notifPrefsQuietMinute => 'Minute';

  @override
  String get notifPrefsSaveFailed => 'Couldn\'t save. Try again.';

  @override
  String get notifPrefsLoading => 'Loading notification settings';

  @override
  String get notifPrefsErrorTitle => 'We couldn\'t load your settings.';

  @override
  String get notifPrefsErrorBody => 'Try again in a moment.';

  @override
  String get notifPrefsOfflineTitle => 'You\'re offline.';

  @override
  String get notifPrefsOfflineBody => 'Check your connection and try again.';

  @override
  String get notifPrefsRetry => 'Try again';

  @override
  String get aboutTitle => 'About Dilki';

  @override
  String get aboutAppName => 'Dilki';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Version $version (build $build)';
  }

  @override
  String get aboutCheckUpdate => 'Check for update';

  @override
  String get aboutChecking => 'Checking for updates';

  @override
  String aboutUpdateAvailable(String version) {
    return 'Update available · $version';
  }

  @override
  String get aboutLatest => 'You\'re on the latest version';

  @override
  String get aboutCheckFailed => 'Couldn\'t check for updates. Try again.';

  @override
  String get aboutSectionLegal => 'Legal';

  @override
  String get aboutSectionMore => 'More';

  @override
  String get aboutSectionCompany => 'Company';

  @override
  String get aboutLicences => 'Open-source licences';

  @override
  String get aboutRate => 'Rate Dilki';

  @override
  String get aboutCopyDiagnostic => 'Copy diagnostic ID';

  @override
  String get aboutDiagnosticCopied => 'Diagnostic ID copied';

  @override
  String get aboutDiagnosticFailed => 'Couldn\'t copy the diagnostic ID.';

  @override
  String get aboutCompany => 'Company';

  @override
  String get aboutGrievance => 'Grievance Officer';

  @override
  String get aboutSupport => 'Support';

  @override
  String get aboutLoading => 'Loading app info';

  @override
  String get aboutErrorTitle => 'We couldn\'t load this page.';

  @override
  String get aboutErrorBody => 'Try again in a moment.';

  @override
  String get aboutOfflineTitle => 'You\'re offline.';

  @override
  String get aboutOfflineBody => 'Check your connection and try again.';

  @override
  String get aboutRetry => 'Try again';

  @override
  String get helpTitle => 'Help & Support';

  @override
  String get helpSearchHint => 'Search help articles';

  @override
  String get helpBrowse => 'Browse by topic';

  @override
  String get helpTopQuestions => 'Top questions';

  @override
  String helpResults(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results for \"$query\"',
      one: '1 result for \"$query\"',
    );
    return '$_temp0';
  }

  @override
  String get helpNoResultsTitle => 'No articles found.';

  @override
  String get helpNoResultsBody => 'Try other words, or contact support.';

  @override
  String get helpWasHelpful => 'Was this helpful?';

  @override
  String get helpYes => 'Yes';

  @override
  String get helpNo => 'No';

  @override
  String get helpThanks => 'Thanks for your feedback';

  @override
  String get helpContact => 'Contact Support';

  @override
  String get helpOfflineCached => 'You\'re offline. Showing saved articles.';

  @override
  String get helpLoading => 'Loading help articles';

  @override
  String get helpErrorTitle => 'We couldn\'t load help articles.';

  @override
  String get helpErrorBody => 'Try again in a moment.';

  @override
  String get helpOfflineTitle => 'You\'re offline.';

  @override
  String get helpOfflineBody => 'Check your connection and try again.';

  @override
  String get helpRetry => 'Try again';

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
    return 'You keep $keep% of what callers spend. Dilki keeps $fee% to run the app, payments and safety.';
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
  String get kycNotStartedBody => 'Add your PAN and payout details, then upload your identity document for review.';

  @override
  String get kycInReviewTitle => 'We’re checking your details';

  @override
  String get kycInReviewBody => 'Your details are with our review team.';

  @override
  String get kycVerifiedTitle => 'KYC verified';

  @override
  String get kycVerifiedBody => 'Your identity details are approved.';

  @override
  String get kycManualTitle => 'Our team will review this';

  @override
  String get kycManualBody =>
      'A person must review the identity document and payout details. No automatic bank or PAN verification is claimed.';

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
  String get kycRejectedDocumentTitle => 'Update your document';

  @override
  String get kycRejectedDocumentBody => 'Document photo is unclear. Upload a clear, complete image.';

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
  String get kycDocumentUnavailable => 'We couldn\'t open the camera. Allow camera access in Settings, then try again.';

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

  @override
  String get withdrawTitle => 'Cash out';

  @override
  String get withdrawAmountLabel => 'Amount in rupees';

  @override
  String withdrawAvailable(String amount) {
    return '$amount available';
  }

  @override
  String get withdrawAmountHint => '0';

  @override
  String get withdrawAmountField => 'Amount in diamonds';

  @override
  String get withdrawMax => 'Max';

  @override
  String get withdrawMaxLabel => 'Withdraw everything available';

  @override
  String withdrawBelowMinimum(String amount) {
    return 'Minimum withdrawal is $amount.';
  }

  @override
  String withdrawAboveAvailable(String amount) {
    return 'Amount exceeds available earnings of $amount.';
  }

  @override
  String get withdrawPayoutEstimate => 'Withdrawal amount';

  @override
  String get withdrawFee => 'Platform fee';

  @override
  String withdrawFeeValue(String amount) {
    return '−$amount';
  }

  @override
  String get withdrawYouReceive => 'You receive';

  @override
  String get withdrawSentTo => 'Sent to';

  @override
  String withdrawDestUpi(String account) {
    return 'UPI $account';
  }

  @override
  String withdrawDestBank(String account) {
    return 'Bank $account';
  }

  @override
  String get withdrawArrival => 'Payouts usually arrive in 3 to 5 business days.';

  @override
  String get withdrawConfirm => 'Confirm Withdrawal';

  @override
  String get withdrawQuoteFailed => 'Couldn\'t get the estimate.';

  @override
  String get withdrawTryAgain => 'Try again';

  @override
  String get withdrawCheckingQuote => 'Getting the estimate';

  @override
  String get withdrawBlockedTitle => 'Complete KYC to withdraw';

  @override
  String get withdrawBlockedBody => 'Withdrawals open once your identity and payout details are verified.';

  @override
  String get withdrawGoToKyc => 'Go to KYC status';

  @override
  String get withdrawBackToWallet => 'Back to wallet';

  @override
  String get withdrawRequestedTitle => 'Withdrawal requested';

  @override
  String withdrawRequestedBody(String amount, String destination) {
    return 'We will send $amount to $destination. It usually arrives in 3 to 5 business days.';
  }

  @override
  String get withdrawViewWithdrawal => 'View withdrawal';

  @override
  String get withdrawLoading => 'Loading cash out';

  @override
  String get withdrawErrorTitle => 'Couldn\'t load cash out';

  @override
  String get withdrawErrorBody => 'Check your connection and try again.';

  @override
  String get withdrawOffline => 'You\'re offline. Connect to request a cash out.';

  @override
  String get withdrawSubmitFailed => 'We couldn\'t request the withdrawal. Try again.';

  @override
  String get reauthTitle => 'Confirm it’s you';

  @override
  String reauthSentTo(int length, String destination) {
    return 'Enter the $length-digit code we sent to $destination.';
  }

  @override
  String get reauthCodeField => 'Verification code';

  @override
  String reauthResendIn(String time) {
    return 'Resend code in $time';
  }

  @override
  String get reauthResend => 'Resend code';

  @override
  String get reauthConfirm => 'Confirm';

  @override
  String get reauthClose => 'Close';

  @override
  String reauthWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count tries left.', one: '1 try left.');
    return 'That code is wrong. $_temp0';
  }

  @override
  String get reauthWrongNoCount => 'That code is wrong. Try again.';

  @override
  String get reauthExpired => 'This code has expired. Request a new one.';

  @override
  String get reauthLocked => 'Too many tries. Try again later.';

  @override
  String get reauthNetwork => 'Couldn\'t reach Dilki. Check your connection and try again.';

  @override
  String get reauthFailed => 'Something went wrong. Try again.';

  @override
  String get reauthSending => 'Sending a code…';

  @override
  String get reauthSendFailed => 'We couldn\'t send a code.';

  @override
  String get reauthTryAgain => 'Try again';

  @override
  String get reauthBiometricTitle => 'Confirm with fingerprint';

  @override
  String get reauthBiometricLabel => 'Touch the fingerprint sensor';

  @override
  String get reauthUseCode => 'Use code instead';

  @override
  String get wdHistoryTitle => 'Withdrawals';

  @override
  String wdHistoryAmount(String amount) {
    return '$amount';
  }

  @override
  String get wdHistoryPending => 'Pending';

  @override
  String get wdHistoryProcessing => 'Processing';

  @override
  String get wdHistoryCompleted => 'Completed';

  @override
  String get wdHistoryFailed => 'Failed';

  @override
  String wdHistoryRowLabel(String amount, String date, String status) {
    return '$amount, $date, $status';
  }

  @override
  String get wdHistoryEmptyTitle => 'No withdrawals yet.';

  @override
  String get wdHistoryEmptyBody => 'Cash outs you request show up here.';

  @override
  String get wdHistoryErrorTitle => 'Couldn\'t load withdrawals';

  @override
  String get wdHistoryErrorBody => 'Check your connection and try again.';

  @override
  String get wdHistoryOfflineTitle => 'You\'re offline';

  @override
  String get wdHistoryOfflineBody => 'Connect to see your withdrawals.';

  @override
  String get wdHistoryOffline => 'You\'re offline. This list may be out of date.';

  @override
  String get wdHistoryRetry => 'Try again';

  @override
  String get wdHistoryLoading => 'Loading withdrawals';

  @override
  String get wdHistoryLoadingMore => 'Loading more withdrawals';

  @override
  String get wdHistoryDetailsTitle => 'Withdrawal details';

  @override
  String get wdHistoryAmountLabel => 'Amount';

  @override
  String get wdHistoryReceived => 'You received';

  @override
  String get wdHistoryPayout => 'Payout';

  @override
  String get wdHistorySentTo => 'Sent to';

  @override
  String get wdHistoryReference => 'Reference ID';

  @override
  String wdHistoryRefunded(String reason, String amount) {
    return '$reason Your $amount diamonds are back in your wallet.';
  }

  @override
  String get wdHistoryDownloadReceipt => 'Download receipt';

  @override
  String get wdHistoryClose => 'Close';

  @override
  String get chatConvOnline => 'Online';

  @override
  String get chatConvVoiceCall => 'Voice call';

  @override
  String get chatConvVideoCall => 'Video call';

  @override
  String get chatConvMore => 'More options';

  @override
  String chatConvOpenProfile(String name) {
    return 'Open $name\'s profile';
  }

  @override
  String chatConvQuotaLeft(int left, int limit) {
    return '$left of $limit free messages left today';
  }

  @override
  String chatConvQuotaUsed(int price) {
    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'Free messages used for today. Each message now costs $price diamonds.',
      one: 'Free messages used for today. Each message now costs 1 diamond.',
    );
    return '$_temp0';
  }

  @override
  String get chatConvHostNotAccepting => 'This host isn\'t accepting messages';

  @override
  String get chatConvOffline => 'You\'re offline. Messages will send when you reconnect.';

  @override
  String get chatConvToday => 'Today';

  @override
  String get chatConvYesterday => 'Yesterday';

  @override
  String chatConvTyping(String name) {
    return '$name is typing';
  }

  @override
  String get chatConvStatusSending => 'Sending';

  @override
  String get chatConvStatusSent => 'Sent';

  @override
  String get chatConvStatusDelivered => 'Delivered';

  @override
  String get chatConvStatusRead => 'Read';

  @override
  String get chatConvStatusFailed => 'Failed · Tap to retry';

  @override
  String chatConvRetryLabel(String text) {
    return 'Message not sent: $text. Double tap to retry';
  }

  @override
  String get chatConvHint => 'Type a message';

  @override
  String get chatConvMessageField => 'Message';

  @override
  String get chatConvSend => 'Send';

  @override
  String chatConvEmptyTitle(String name) {
    return 'Say hi to $name';
  }

  @override
  String get chatConvEmptyBody => 'Start with something friendly.';

  @override
  String chatConvPendingNote(String name) {
    return 'Message sent. Waiting for $name.';
  }

  @override
  String chatConvPendingComposer(String name) {
    return 'Waiting for $name to accept';
  }

  @override
  String get chatConvBlockedNote => 'You blocked this person.';

  @override
  String get chatConvUnblock => 'Unblock';

  @override
  String get chatConvLowBalance => 'Add diamonds to keep chatting';

  @override
  String get chatConvRecharge => 'Recharge';

  @override
  String get chatConvViewProfile => 'View profile';

  @override
  String get chatConvMute => 'Mute';

  @override
  String get chatConvUnmute => 'Unmute';

  @override
  String get chatConvReport => 'Report';

  @override
  String get chatConvBlock => 'Block';

  @override
  String get chatConvClear => 'Clear chat';

  @override
  String get chatConvMuteTitle => 'Mute notifications';

  @override
  String get chatConvMuteHour => '1 hour';

  @override
  String get chatConvMuteEightHours => '8 hours';

  @override
  String get chatConvMuteWeek => '1 week';

  @override
  String get chatConvMuteAlways => 'Always';

  @override
  String get chatConvMuted => 'Notifications muted';

  @override
  String chatConvBlockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get chatConvBlockBody => 'She won\'t be able to message or call you.';

  @override
  String get chatConvBlockBodyHost => 'He won\'t be able to message or call you.';

  @override
  String get chatConvCancel => 'Cancel';

  @override
  String get chatConvClearTitle => 'Clear this chat?';

  @override
  String get chatConvClearBody => 'Messages are removed from this phone only.';

  @override
  String get chatConvActionFailed => 'That didn\'t work. Try again.';

  @override
  String get chatConvErrorTitle => 'We couldn\'t load this chat';

  @override
  String get chatConvErrorBody => 'Check your connection and try again.';

  @override
  String get chatConvRetry => 'Try again';

  @override
  String get chatConvLoading => 'Loading messages';

  @override
  String get settingsTitle => 'Profile';

  @override
  String get settingsHostTitle => 'Account settings';

  @override
  String get settingsLoading => 'Loading your profile';

  @override
  String get settingsLoadError => 'Couldn\'t load your profile.';

  @override
  String get settingsRetry => 'Try again';

  @override
  String settingsUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get settingsCopyId => 'Copy ID';

  @override
  String get settingsIdCopied => 'ID copied';

  @override
  String get settingsEdit => 'Edit';

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsSectionActivity => 'Activity';

  @override
  String get settingsSectionHelp => 'Help';

  @override
  String get settingsSectionAbout => 'About';

  @override
  String get settingsEditProfile => 'Edit profile';

  @override
  String get settingsNotifications => 'Notification preferences';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsPurchaseHistory => 'Purchase history';

  @override
  String get settingsBlocked => 'Blocked users';

  @override
  String get settingsHelp => 'Help & Support';

  @override
  String get settingsSafety => 'Safety Center';

  @override
  String get settingsAbout => 'About Dilki';

  @override
  String get settingsTerms => 'Terms of Service';

  @override
  String get settingsPrivacy => 'Privacy Policy';

  @override
  String get settingsLogOut => 'Log Out';

  @override
  String get settingsDelete => 'Delete account';

  @override
  String settingsVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get settingsLogOutTitle => 'Log out of Dilki?';

  @override
  String get settingsLogOutBody => 'You can log back in with your phone number.';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get editProfileTitle => 'Edit profile';

  @override
  String get editProfileChangePhoto => 'Change photo';

  @override
  String get editProfileNicknameInvalid => 'Use 3 to 20 letters, numbers or underscores.';

  @override
  String editProfileDobValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('dd / MM / yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get editProfileGender => 'Gender';

  @override
  String get editProfileLockedNote => 'Date of birth and gender can\'t be changed.';

  @override
  String get editProfileDobLocked => 'Date of birth can\'t be changed';

  @override
  String get editProfileGenderLocked => 'Gender can\'t be changed';

  @override
  String get editProfileSave => 'Save';

  @override
  String get editProfileSaved => 'Profile updated';

  @override
  String get editProfileSaveFailed => 'We couldn\'t save your changes. Try again.';

  @override
  String get editProfilePhotoFailed => 'We couldn\'t upload that photo. Try again.';

  @override
  String get editProfileLoadError => 'We couldn\'t load your profile.';

  @override
  String get editProfileRetry => 'Try again';

  @override
  String get editProfileGoBack => 'Go back';

  @override
  String get editProfileUnsavedTitle => 'Discard your changes?';

  @override
  String get editProfileUnsavedBody => 'You\'ve edited your profile. Save before you leave?';

  @override
  String get editProfileDiscard => 'Discard';

  @override
  String get editProfileKeepEditing => 'Keep editing';

  @override
  String get deletionTitle => 'Delete account';

  @override
  String get deletionHeading => 'Delete your account';

  @override
  String get deletionIntro =>
      'Your account is hidden right away. You have 14 days to change your mind by logging in again.';

  @override
  String get deletionEarningsUnpaid =>
      'Unpaid host earnings remain payable after deletion. Financial records are kept for settlement.';

  @override
  String deletionFinancialReference(String reference) {
    return 'Save this account reference for settlement: $reference';
  }

  @override
  String get deletionRestoreLimitWarning =>
      'You have used all three restores allowed in twelve months. You cannot restore this account after requesting deletion.';

  @override
  String get deletionNoRestoreAcknowledge =>
      'I understand that I cannot restore this account after requesting deletion.';

  @override
  String get restoreErasurePending => 'Permanent deletion is pending';

  @override
  String get leaderboardUnavailableTitle => 'Leaderboard is not available yet';

  @override
  String get leaderboardUnavailableBody =>
      'Rankings will appear when earnings leaderboards are enabled for your account.';

  @override
  String chatPaidPendingProgress(int delivered, int messages, int blocks) {
    return 'Paid blocks pending: $blocks · Delivered: $delivered/$messages';
  }

  @override
  String deletionPayoutPending(String amount) {
    return 'You have a pending withdrawal of $amount. Wait for it to finish before deleting.';
  }

  @override
  String get deletionPayoutPendingNoAmount => 'You have a pending withdrawal. Wait for it to finish before deleting.';

  @override
  String get deletionDiamondsTitle => 'Diamonds are lost';

  @override
  String deletionDiamondsBody(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Your balance of $countString diamonds will be forfeited. This cannot be refunded.';
  }

  @override
  String get deletionChatsTitle => 'Chats and history';

  @override
  String get deletionChatsBody => 'Your chats, favourites and call history are deleted after 14 days.';

  @override
  String get deletionRecordsTitle => 'Some records are kept';

  @override
  String get deletionRecordsBody =>
      'Payment and legal records are kept as the law requires, without your personal details.';

  @override
  String get deletionUnderstand => 'I understand my diamonds will be lost and this cannot be undone after 14 days.';

  @override
  String get deletionDelete => 'Permanently Delete Account';

  @override
  String get deletionKeep => 'Keep my account';

  @override
  String get deletionOtpTitle => 'Confirm deletion';

  @override
  String deletionOtpBody(int length, String phone) {
    return 'Enter the $length-digit code we sent to $phone.';
  }

  @override
  String get deletionOtpButton => 'Delete account';

  @override
  String get deletionOtpFailed => 'We couldn\'t check the code. Try again.';

  @override
  String get deletionSendFailed => 'We couldn\'t send a code. Try again.';

  @override
  String get deletionDoneTitle => 'Your account is scheduled for deletion';

  @override
  String deletionDoneBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'It will be deleted on $dateString. Log in before then to restore it.';
  }

  @override
  String get deletionOk => 'OK';

  @override
  String get deletionLoadError => 'We couldn\'t load your account details.';

  @override
  String get deletionRetry => 'Try again';

  @override
  String get deletionGoBack => 'Go back';

  @override
  String get deletionClose => 'Close';

  @override
  String get chatListTitle => 'Messages';

  @override
  String get chatListSearchHint => 'Search messages';

  @override
  String get chatListTabChats => 'Chats';

  @override
  String get chatListTabRequests => 'Requests';

  @override
  String get chatListTabNotices => 'System Notices';

  @override
  String get chatListOffline => 'You\'re offline. Check your connection and try again.';

  @override
  String get chatListChatOff => 'Chat is off. Turn it on from your dashboard to get messages.';

  @override
  String get chatListTurnOn => 'Turn on';

  @override
  String get chatListTurnOnFailed => 'We couldn\'t turn chat on. Try again.';

  @override
  String get chatListTyping => 'Typing…';

  @override
  String get chatListYesterday => 'Yesterday';

  @override
  String chatListUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
    );
    return '$_temp0';
  }

  @override
  String get chatListMute => 'Mute';

  @override
  String get chatListUnmute => 'Unmute';

  @override
  String get chatListDelete => 'Delete';

  @override
  String get chatListDeleteTitle => 'Delete this chat?';

  @override
  String get chatListDeleteBody => 'The conversation will be removed from your list. You can undo for 5 seconds.';

  @override
  String get chatListRemoved => 'Conversation removed';

  @override
  String get chatListUndo => 'Undo';

  @override
  String get chatListCancel => 'Cancel';

  @override
  String get chatListActionFailed => 'That didn\'t work. Try again.';

  @override
  String get chatListLoading => 'Loading conversations';

  @override
  String get chatListLoadingMore => 'Loading more';

  @override
  String get chatListEmptyTitle => 'No conversations yet.';

  @override
  String get chatListEmptyBody => 'Find someone to talk to.';

  @override
  String get chatListHostEmptyBody => 'Messages from people you talk to show up here.';

  @override
  String get chatListExplore => 'Explore hosts';

  @override
  String get chatListNoResultsTitle => 'No results';

  @override
  String get chatListNoResultsBody => 'Try a different name or word.';

  @override
  String get chatListNoticesEmptyTitle => 'Nothing new.';

  @override
  String get chatListNoticesEmptyBody => 'Updates about your account and wallet show up here.';

  @override
  String get chatListRequestsEmptyTitle => 'No new requests.';

  @override
  String get chatListRequestsEmptyBody => 'New messages from people you haven’t talked to show up here.';

  @override
  String get chatListErrorTitle => 'Couldn\'t load your messages';

  @override
  String get chatListErrorBody => 'Check your connection and try again.';

  @override
  String get chatListRetry => 'Try again';

  @override
  String chatListRecharged(String amount) {
    return 'Recharged $amount+';
  }

  @override
  String get chatListNewUser => 'New user';

  @override
  String get chatListAccept => 'Accept';

  @override
  String get chatListDecline => 'Decline';

  @override
  String chatListAcceptLabel(String name) {
    return 'Accept request from $name';
  }

  @override
  String chatListDeclineLabel(String name) {
    return 'Decline request from $name';
  }

  @override
  String chatListRequestsExpire(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Requests expire after $days days',
      one: 'Requests expire after 1 day',
    );
    return '$_temp0';
  }

  @override
  String reportTitle(String name) {
    return 'Report $name';
  }

  @override
  String get reportClose => 'Close';

  @override
  String get reportLoading => 'Loading';

  @override
  String get reportPrivacy => 'Your report is private. They won\'t know it was you.';

  @override
  String get reportReasonNudity => 'Nudity or inappropriate content';

  @override
  String get reportReasonHarassment => 'Harassment or abuse';

  @override
  String get reportReasonUnderage => 'Underage suspect';

  @override
  String get reportReasonFraud => 'Fraud or scam';

  @override
  String get reportReasonImpersonation => 'Impersonation';

  @override
  String get reportScreenshot => 'Screenshot (optional)';

  @override
  String get reportAddScreenshot => 'Add a screenshot';

  @override
  String get reportRemoveScreenshot => 'Remove screenshot';

  @override
  String get reportScreenshotUploading => 'Uploading screenshot';

  @override
  String get reportScreenshotFailed => 'The screenshot didn\'t upload. Try again or remove it.';

  @override
  String get reportScreenshotRejected => 'This picture can\'t be attached. Try another one.';

  @override
  String get reportCommentHint => 'Tell us what happened (optional)';

  @override
  String get reportAlsoBlocks => 'Reporting also blocks this person.';

  @override
  String get reportSubmit => 'Submit Report & Block';

  @override
  String get reportSendFailed => 'We couldn\'t send your report. Try again.';

  @override
  String get reportOffline => 'You\'re offline. Check your connection and try again.';

  @override
  String get reportTargetFailed => 'We couldn\'t load this report.';

  @override
  String get reportRetry => 'Try again';

  @override
  String get reportDoneTitle => 'Thanks for letting us know';

  @override
  String reportDoneBody(String name) {
    return '$name has been blocked. Our safety team will review your report.';
  }

  @override
  String get reportDoneBodyNoName => 'This person has been blocked. Our safety team will review your report.';

  @override
  String reportCaseId(String id) {
    return 'Case ID: $id';
  }

  @override
  String get reportDone => 'Done';

  @override
  String get reportMissingTitle => 'Nothing to report';

  @override
  String get reportMissingBody =>
      'This link doesn\'t say who to report. Open the report from their profile, the call or the chat.';

  @override
  String get reportGoBack => 'Go back';

  @override
  String blockConfirmTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get blockConfirmBody =>
      'They won\'t be able to find, call or message you. You can unblock them later in Blocked users.';

  @override
  String get blockConfirm => 'Block';

  @override
  String get blockCancel => 'Cancel';

  @override
  String blockFailed(String name) {
    return 'Couldn\'t block $name. Try again.';
  }

  @override
  String blockFailedOffline(String name) {
    return 'You\'re offline. Connect to block $name.';
  }

  @override
  String blockDone(String name) {
    return '$name blocked';
  }

  @override
  String get reportScreenshotUnavailable => 'Screenshots can\'t be attached yet. Describe what happened below.';

  @override
  String get chatConvMissingTitle => 'Chat not available';

  @override
  String get chatConvMissingBody => 'This link doesn\'t open a chat. Open it from Messages or the person\'s profile.';

  @override
  String get chatConvGoBack => 'Go back';

  @override
  String get chatListNoConversation => 'You don\'t have a chat with this person yet.';

  @override
  String withdrawDestOther(String type, String account) {
    return '$type $account';
  }

  @override
  String get chatConvUnmuted => 'Notifications on';

  @override
  String get kycDocumentRetake =>
      'That photo didn\'t go through. Retake it in good light, with the whole card in view.';

  @override
  String get videoRequest => 'Request Video';

  @override
  String videoRequestWait(int seconds) {
    return 'Video in $seconds s';
  }

  @override
  String videoAskTitle(String name) {
    return 'Asking $name to switch to video…';
  }

  @override
  String videoRate(int rate) {
    return 'Video: $rate/min';
  }

  @override
  String videoAskBilling(String name) {
    return 'You pay the voice rate until $name accepts.';
  }

  @override
  String get videoAskCancel => 'Cancel request';

  @override
  String videoOfferTitle(String name) {
    return '$name wants to switch to video';
  }

  @override
  String videoOfferEarn(int net) {
    return 'You earn about $net/min';
  }

  @override
  String get videoOfferAccept => 'Accept';

  @override
  String get videoOfferDecline => 'Decline';

  @override
  String get videoOfferCameraBody => 'Allow the camera in Settings to switch to video.';

  @override
  String get videoOfferOpenSettings => 'Open Settings';

  @override
  String videoSecondsLeft(int seconds) {
    return '$seconds s left';
  }

  @override
  String get videoDeclinedToast => 'Host prefers voice only';

  @override
  String videoTimedOutToast(String name) {
    return '$name didn\'t answer. You can ask again in a minute.';
  }

  @override
  String get videoStartedToast => 'You\'re on video now';

  @override
  String get videoCooldownToast => 'Wait a minute before asking again.';

  @override
  String get videoLimitToast => 'You can ask for video 3 times per call.';

  @override
  String videoWithdrawnToast(String name) {
    return '$name cancelled the video request';
  }

  @override
  String get videoFailedToast => 'Couldn\'t send that. Try again.';

  @override
  String homeCardSemantics(String name, String status, String languages, String rating) {
    return '$name, $status, $languages, rated $rating';
  }

  @override
  String homeCardSemanticsWithState(String name, String status, String state, String languages, String rating) {
    return '$name, $status, from $state, $languages, rated $rating';
  }

  @override
  String homeCardVoiceCall(String name) {
    return 'Voice call $name';
  }

  @override
  String homeCardVideoCall(String name) {
    return 'Video call $name';
  }

  @override
  String homeCardMessage(String name) {
    return 'Message $name';
  }

  @override
  String homeCardRate(int rate) {
    return '$rate/min';
  }

  @override
  String get homeCardVoice => 'Voice';

  @override
  String get homeCardVideo => 'Video';

  @override
  String get offerEyebrowFirst => 'First recharge';

  @override
  String get offerHeadlineFirst => 'Welcome offer';

  @override
  String get offerTitleFirst => 'First recharge welcome offer';

  @override
  String get offerEyebrowPromo => 'Limited time';

  @override
  String get offerHeadlinePromo => 'Discount offer';

  @override
  String get offerTitlePromo => 'Limited time discount offer';

  @override
  String get offerExpiresIn => 'Expiring in';

  @override
  String offerExpiresSemantics(String time) {
    return 'Expiring in $time';
  }

  @override
  String offerDiamondsSemantics(String diamonds) {
    return '$diamonds diamonds';
  }

  @override
  String offerBonus(String diamonds) {
    return '+$diamonds bonus diamonds';
  }

  @override
  String offerPriceSemantics(String price) {
    return 'Price $price';
  }

  @override
  String offerDiscountSemantics(String price, String was) {
    return 'Now $price, was $was';
  }

  @override
  String offerDiscountTag(int percent) {
    return '-$percent%';
  }

  @override
  String get offerBuyNow => 'Buy Now';

  @override
  String get offerFootnote => 'One-time offer. Paid through Google Play or the App Store.';

  @override
  String get offerClose => 'Close offer';

  @override
  String offerBalanceSemantics(String balance) {
    return 'Diamond balance $balance';
  }

  @override
  String get spinEyebrow => 'Spin & win';

  @override
  String get spinTitle => 'A discount on recharge';

  @override
  String spinSegment(int percent) {
    return '$percent% OFF';
  }

  @override
  String spinWheelSemantics(String prizes) {
    return 'Prize wheel: $prizes. Spin';
  }

  @override
  String get spinButton => 'Spin';

  @override
  String get spinSpinning => 'Spinning…';

  @override
  String spinLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spins left today',
      one: '1 spin left today',
    );
    return '$_temp0';
  }

  @override
  String get spinNoneLeft => 'No spins left today. Come back tomorrow.';

  @override
  String get spinFailed => 'Couldn\'t spin. Check your connection and try again.';

  @override
  String get spinLoadError => 'Couldn\'t load the wheel.';

  @override
  String get spinRetry => 'Try again';

  @override
  String get spinClose => 'Close';

  @override
  String get spinCongratsTitle => 'Congratulations!';

  @override
  String get spinCongratsBody => 'You won a discount on your next recharge';

  @override
  String spinCongratsUntil(String date) {
    return 'Use it by $date';
  }

  @override
  String get spinCongratsNext => 'Applied to your next recharge';

  @override
  String get spinCongratsRecharge => 'Recharge now';

  @override
  String get spinCongratsLater => 'Later';

  @override
  String get leaderboardTitle => 'Leaderboard';

  @override
  String get leaderboardSubtitle => 'Ranked by settled service earnings.';

  @override
  String get leaderboardPlace1 => '1st place';

  @override
  String get leaderboardPlace2 => '2nd place';

  @override
  String get leaderboardPlace3 => '3rd place';

  @override
  String leaderboardPodiumSemantics(String place, String name, String diamonds) {
    return '$place, $name, $diamonds diamonds';
  }

  @override
  String leaderboardRowSemantics(int rank, String name, String diamonds) {
    return 'Rank $rank, $name, $diamonds diamonds';
  }

  @override
  String leaderboardRank(int rank) {
    return '#$rank';
  }

  @override
  String get leaderboardYou => 'You';

  @override
  String leaderboardNudge(String diamonds, int rank) {
    return 'Earn $diamonds more to reach #$rank';
  }

  @override
  String get leaderboardUnranked => 'Earn diamonds today to join the board.';

  @override
  String leaderboardYouSemantics(int rank, String diamonds) {
    return 'You, rank $rank, $diamonds diamonds today';
  }

  @override
  String leaderboardYouUnrankedSemantics(String diamonds) {
    return 'You, not ranked yet, $diamonds diamonds today';
  }

  @override
  String get leaderboardLoading => 'Loading the leaderboard';

  @override
  String get leaderboardEmptyTitle => 'No settled earnings yet';

  @override
  String get leaderboardEmptyBody => 'Settled service earnings will appear here.';

  @override
  String get leaderboardErrorTitle => 'We couldn\'t load the leaderboard';

  @override
  String get leaderboardErrorBody => 'Check your connection and try again.';

  @override
  String get leaderboardRetry => 'Try again';

  @override
  String get verifyPositionCorrect => 'Example: Correct position';

  @override
  String get verifyPositionIncorrect => 'Example: Keep your face inside the guide';

  @override
  String get verifyPositionSkip => 'Skip';

  @override
  String get verifyPositionReplay => 'Replay guide';

  @override
  String get verifyScriptPending => 'Your script will appear here once setup is complete.';

  @override
  String get verifyVideoReviewTitle => 'Review your\nverification video';

  @override
  String get verifyVideoSendingTitle => 'Submitting your\nverification video';

  @override
  String get verifyVideoReviewHint => 'Check your video before submitting.';

  @override
  String get verifyVideoPause => 'Pause video';

  @override
  String get verifyVideoPlaybackError => 'Couldn\'t play this video.';

  @override
  String get verifyVideoPreparingPlayback => 'Preparing playback…';

  @override
  String get verifyCameraUnavailable => 'Your camera couldn\'t start. Check that it is available, then try again.';

  @override
  String get verifyCameraRetry => 'Retry camera';

  @override
  String get verifyVideoPreparing => 'Preparing video…';

  @override
  String get verifyVideoFinalizing => 'Finishing… 100%';

  @override
  String get verifyVideoPreparationFailed => 'We couldn\'t prepare this video. Please record it again.';

  @override
  String get verifyVideoSubmitFailed => 'We couldn\'t submit your video. Try again.';

  @override
  String get resultPermanentTitle => 'This application wasn’t approved';

  @override
  String get resultReasonLabel => 'Reason for rejection';

  @override
  String get resultReasonPoorLightingTitle => 'Poor lighting';

  @override
  String get resultReasonScriptMismatchTitle => 'Script does not match';

  @override
  String get resultReasonLivenessFailedTitle => 'Liveness check failed';

  @override
  String get resultReasonFaceNotVisibleTitle => 'Face is not clearly visible';

  @override
  String get resultReasonSuspectedMinorTitle => 'Applicant may be under 18';

  @override
  String get resultReasonDuplicateAccountTitle => 'Duplicate account';

  @override
  String get resultRetryUnavailable => 'Recording is unavailable right now. Please check again later.';

  @override
  String resultRetryAfter(String time) {
    return 'You can record again after $time.';
  }

  @override
  String get dashConnectingTitle => 'Going online…';

  @override
  String get dashDisconnectingTitle => 'Going offline…';

  @override
  String get dashElsewhereTitle => 'Online elsewhere';

  @override
  String get dashElsewhereBody =>
      'You’re online on another device. Go offline there or wait for its connection to expire.';

  @override
  String get dashReconnectingTitle => 'Checking connection';

  @override
  String get dashReconnectingBody => 'Availability cannot be confirmed. Reconnecting…';

  @override
  String get dashActivityUnavailable => 'Activity will appear here when calling is available.';

  @override
  String get dashEarningsUnavailable => 'Earnings are not available yet. No earnings balance has been calculated.';

  @override
  String get dashStatsError => 'Activity could not be loaded. Try again.';

  @override
  String get dashNoActivity => 'No activity yet.';

  @override
  String get dashProfilePreview => 'Preview';

  @override
  String get dashChannelsPreviewHint => 'Your channel preferences are saved. Calls and chat are not available yet.';

  @override
  String get dashReviewRequirements => 'Review requirements';

  @override
  String get dashWelcomeBack => 'Welcome back 👋';

  @override
  String get dashHostAvailability => 'HOST AVAILABILITY';

  @override
  String get dashGoOnline => 'Go Online';

  @override
  String get dashGoOffline => 'Go Offline';

  @override
  String get dashCallPreferences => 'Call Preferences';

  @override
  String get dashCallPreferencesBody => 'Choose how you want to take calls.';

  @override
  String get dashVoiceCalls => 'Voice Calls';

  @override
  String get dashVoiceCallsBody => 'Receive voice calls from users';

  @override
  String get dashVideoCalls => 'Video Calls';

  @override
  String get dashVideoCallsBody => 'Receive video calls from users';

  @override
  String get dashMetricUnavailable => '—';

  @override
  String get dashMetricsUnavailableBody => 'Activity and earnings aren’t available yet.';

  @override
  String get profilePersonalDetails => 'Personal details';

  @override
  String get profilePhoneLabel => 'Phone number';

  @override
  String get profileWalletTitle => 'Your wallet';

  @override
  String get profileDiamondBalance => 'Diamond balance';

  @override
  String get profileUserAccount => 'PERSONAL PROFILE';

  @override
  String get profileHostAccount => 'HOST PROFILE';

  @override
  String profileId(String id) {
    return 'ID: $id';
  }

  @override
  String get profileValueUnavailable => 'Not available yet';

  @override
  String get profileCoverTitle => 'Cover photo';

  @override
  String get profileIntroAudioTitle => 'Intro audio';

  @override
  String get profileIntroRecord => 'Record introduction';

  @override
  String get profileDuration => 'Duration';

  @override
  String get profileCallRatesTitle => 'Call rates';

  @override
  String get profileRateUnit => 'diamonds / min';

  @override
  String get profileRateLimits => 'Allowed range';

  @override
  String get profileEditingUnavailable => 'Profile editing is not available yet.';

  @override
  String get profileAudioLimit => 'Maximum length';

  @override
  String get profileMediaReview => 'Review status';

  @override
  String get profileAudioUpload => 'Upload audio';

  @override
  String get callNonBillable => 'Test call · no charge';

  @override
  String get callConnectingAudio => 'Connecting audio…';

  @override
  String get callAudioResult => 'Audio call';

  @override
  String get callEndReasonTitle => 'Result';

  @override
  String get callEndHungUp => 'Call completed';

  @override
  String get callEndCancelled => 'Caller cancelled';

  @override
  String get callEndDeclined => 'Host declined';

  @override
  String get callEndNoAnswer => 'No answer';

  @override
  String get callEndUnavailable => 'Host unavailable';

  @override
  String get callEndDropped => 'Connection lost';

  @override
  String get callEndOther => 'Call ended';

  @override
  String get callControlAudio => 'Audio';

  @override
  String get callControlEnd => 'End';

  @override
  String get callControlAnswer => 'Answer';

  @override
  String get callAgain => 'Call again';

  @override
  String get callKeepVoice => 'Keep voice';

  @override
  String get callAcceptVideo => 'Accept video';

  @override
  String get callVoiceContinues => 'Voice stays connected';

  @override
  String get callVideoUnavailableTitle => 'Video calling is coming soon';

  @override
  String get callVideoUnavailableBody => 'You can continue this voice call.';

  @override
  String get callControlEmojis => 'Emojis';

  @override
  String get callMinimize => 'Minimize call';

  @override
  String get callFloatingSoon => 'Floating calls are coming soon. Keep Dilki open to continue this call.';

  @override
  String get callChatSoon => 'Chat is coming soon. Your call stays connected.';

  @override
  String get callReactionsSoon => 'Reactions are coming soon. Your call stays connected.';

  @override
  String get callPreviewOnly => 'Coming soon';

  @override
  String get callShowControls => 'Show call controls';

  @override
  String get callHideControls => 'Hide call controls';

  @override
  String get callSwapVideo => 'Swap video previews';

  @override
  String get callReactionLove => '❤️';

  @override
  String get callReactionLoveLabel => 'Love';

  @override
  String get callReactionSmile => '😊';

  @override
  String get callReactionSmileLabel => 'Smile';

  @override
  String get callReactionLaugh => '😂';

  @override
  String get callReactionLaughLabel => 'Laugh';

  @override
  String get callReactionClap => '👏';

  @override
  String get callReactionClapLabel => 'Clap';

  @override
  String get callReactionWave => '👋';

  @override
  String get callReactionWaveLabel => 'Wave';

  @override
  String get callReactionCelebrate => '🎉';

  @override
  String get callReactionCelebrateLabel => 'Celebrate';

  @override
  String dashAvailableUntil(String time) {
    return 'Available until $time (IST).';
  }

  @override
  String get dashBackgroundUnavailable =>
      'Background calls need notifications and a registered device. Keep Dilki open until registration succeeds.';

  @override
  String get dashAvailabilityExpired => 'Your availability expired. Tap Go Online to start another 30-minute session.';

  @override
  String get callHistoryCompleted => 'Completed';

  @override
  String get callHistoryUnanswered => 'Unanswered';

  @override
  String get callHistoryDeclined => 'Declined';

  @override
  String get callHistoryCancelled => 'Cancelled';

  @override
  String get callHistoryFailed => 'Failed';

  @override
  String get callHistoryInterrupted => 'Interrupted';

  @override
  String get callHistoryUnavailable => 'Unavailable';

  @override
  String get callEndBlocked => 'This call ended because one of you blocked the other.';

  @override
  String get callInteractionBlocked => 'You cannot contact this account.';

  @override
  String hostsProfileRetryAfter(String time) {
    return 'Please wait $time, then try loading this profile again.';
  }

  @override
  String get failureOfflineBody => 'Connect to the internet, then try again.';

  @override
  String get failureConnectionBody => 'We couldn’t reach Dilki. Please try again.';

  @override
  String get failureTimeoutBody => 'The request took too long. Please try again.';

  @override
  String get failureServerBody => 'Dilki couldn’t complete this request. Please try again shortly.';

  @override
  String get failureUnavailableBody =>
      'This content is no longer available. You can go back and choose something else.';

  @override
  String get failureForbiddenBody => 'Your account doesn’t have access to this content or action.';

  @override
  String get failureSessionBody => 'Your session has expired. Please sign in again.';

  @override
  String failureRateLimitBody(String time) {
    return 'Please wait $time, then try again.';
  }

  @override
  String get failureRateLimitUnknownBody => 'Please wait a moment before trying again.';

  @override
  String get failureUnexpectedBody => 'We couldn’t load this correctly. Please try again.';

  @override
  String get failureSecureBody => 'We couldn’t establish a secure connection. Please try again later.';

  @override
  String get failureValidationBody => 'Some details couldn’t be accepted. Review them before trying again.';

  @override
  String failureRetryIn(String time) {
    return 'Try again in $time';
  }

  @override
  String get homeLoadFailedTitle => 'Hosts couldn’t load';

  @override
  String get homeRefreshFailedTitle => 'Hosts couldn’t refresh';

  @override
  String get hostsProfileLoadFailedTitle => 'Profile couldn’t load';

  @override
  String get hostsProfileRefreshFailedTitle => 'Profile couldn’t refresh';

  @override
  String get hostsFiltersLoadFailedTitle => 'Filters couldn’t load';

  @override
  String get verificationStatusUnavailableTitle => 'Verification status unavailable';

  @override
  String get editProfilePhotoRejected => 'This photo couldn’t be accepted. Choose a different photo.';

  @override
  String get editProfilePhotoTooLarge => 'This photo is too large. Choose a smaller photo.';

  @override
  String get editProfilePhotoPermission => 'Photo access is off. Allow access in Settings, then try again.';

  @override
  String get editProfilePhotoReadFailed => 'We couldn’t open this photo. Choose another photo or take a new one.';

  @override
  String get verificationUploadFailedTitle => 'Video not submitted';

  @override
  String get editProfilePhotoProcessing => 'This photo is still being checked. Try again shortly.';

  @override
  String get failureStorageBody => 'We couldn’t access saved app data. Please try again.';

  @override
  String get failureConfigurationBody => 'Dilki can’t connect with its current settings. Please contact support.';

  @override
  String get editProfileSaveFailedTitle => 'Changes not saved';

  @override
  String get editProfilePhotoFailedTitle => 'Photo not updated';

  @override
  String get restoreLoadFailedTitle => 'Account details couldn’t load';

  @override
  String get restoreActionFailedTitle => 'Account not restored';

  @override
  String get chatNoticesLoadFailedTitle => 'Notices couldn’t load';

  @override
  String get chatRequestsLoadFailedTitle => 'Message requests couldn’t load';

  @override
  String get qmSetupFailedTitle => 'Quick Match couldn’t load';

  @override
  String get qmLanguagePreferenceBody =>
      'Try my selected languages first. If nobody is available, find another available host.';

  @override
  String get qmAlreadyInCall => 'You already have a call in progress.';

  @override
  String get qmUnavailable => 'Quick Match isn’t available for this account yet.';

  @override
  String get qmMicrophoneRequired => 'Allow microphone access to start a call.';

  @override
  String get qmCameraRequired => 'Allow camera and microphone access to start a video call.';

  @override
  String get qmLanguageFallback => 'Connecting with another available host';

  @override
  String get qmAnyLanguageBody => 'Find any available host, regardless of language.';

  @override
  String get chatFreeTest => 'Free test chat. No diamonds are charged.';

  @override
  String get chatAcceptRequests => 'Accept new message requests';

  @override
  String get chatAcceptRequestsBody => 'Existing conversations stay open when requests are off.';

  @override
  String get chatOfflineDelivery => 'Messages are saved. This host can read them when they return.';

  @override
  String get chatPushMessage => 'You have a new message';

  @override
  String get chatPushRequest => 'You have a new message request';

  @override
  String get paymentCongratulations => 'Congratulations!';

  @override
  String get paymentCelebrationBody => 'Your diamonds are ready to use.';

  @override
  String get paymentCelebrationAction => 'Let’s go';

  @override
  String get paymentInitiatedTitle => 'Payment initiated';

  @override
  String get paymentInitiatedBody => 'Your payment request was received.';

  @override
  String get paymentBankTitle => 'Bank confirmation';

  @override
  String get paymentBankBody => 'Waiting for bank confirmation.';

  @override
  String get paymentCreditTitle => 'Diamonds credited';

  @override
  String get paymentCreditBody => 'Your diamonds will appear in your wallet.';

  @override
  String get storeAddDiamonds => 'Add Diamonds';

  @override
  String get storeDiamonds => 'Diamonds';

  @override
  String get storeRecommended => 'Recommended';

  @override
  String storeDiamondValue(String price) {
    return '1 Diamond = $price';
  }

  @override
  String get storePopular => 'Popular';

  @override
  String get storeMoreBundles => 'More bundles';

  @override
  String get storeLearnMoreDiamonds => 'Learn more about Diamonds';

  @override
  String get storeDiamondInfoTitle => 'About Diamonds';

  @override
  String get storeDiamondInfoBody =>
      'Use diamonds for voice calls, video calls and paid messages. Your wallet balance updates after a successful payment.';

  @override
  String get storeInfoClose => 'Close';

  @override
  String get storeDiamondRounding =>
      'Wallet balances and bundle totals are rounded to the nearest whole diamond for display. Fractions of 0.5 or more round up; for example, 20.67 diamonds appear as 21. Your exact fractional balance is retained and used for credits and usage charges. Display rounding does not add or remove diamonds.';

  @override
  String get hostEarningsLast7 => 'Last 7 days';

  @override
  String get hostEarningsLast30 => 'Last 30 days';

  @override
  String get hostEarningsLast90 => 'Last 90 days';

  @override
  String get hostEarningsLastYear => 'Last year';

  @override
  String get hostEarningsFilterTitle => 'Filter earnings';

  @override
  String get hostEarningsPeriodTotal => 'Credited in this period';

  @override
  String get hostEarningsVoice => 'Voice calls';

  @override
  String get hostEarningsVideo => 'Video calls';

  @override
  String get hostEarningsMessages => 'Messages';

  @override
  String hostEarningsMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paid messages',
      one: '1 paid message',
    );
    return '$_temp0';
  }

  @override
  String get hostEarningsActivity => 'Earning activity';

  @override
  String get hostEarningsTimeNote => 'Dates use India time. Call durations cover paid time credited in this period.';

  @override
  String get hostEarningsEmptyTitle => 'No earnings in this period';

  @override
  String get hostEarningsEmptyBody =>
      'Your call and message credits will appear here. You can also choose another date range.';

  @override
  String get hostEarningsRefreshFailed => 'Couldn\'t refresh earnings. Showing the last loaded records.';

  @override
  String get hostEarningsLoadMore => 'Load more earnings';

  @override
  String get hostEarningVoiceCall => 'Voice call';

  @override
  String get hostEarningVideoCall => 'Video call';

  @override
  String get hostEarningMixedCall => 'Voice + video call';

  @override
  String get hostEarningMessage => 'Paid message';

  @override
  String get hostEarningsAdjustment => 'Wallet adjustment';

  @override
  String hostEarningsFrom(String name) {
    return 'From $name';
  }

  @override
  String get hostEarningsUnknownMember => 'a member';

  @override
  String hostEarningsCreditedAt(String date) {
    return 'Credited $date IST';
  }

  @override
  String hostEarningsDuration(String duration) {
    return 'Paid call duration: $duration';
  }

  @override
  String hostEarningsModeSplit(String voice, String video) {
    return 'Voice $voice · Video $video';
  }

  @override
  String get hostEarningsDurationLabel => 'Paid call duration';

  @override
  String get hostEarningsLifetimeInfo =>
      'Total call and message credits earned since you joined, including credits outside the selected period. This is not your available balance.';

  @override
  String get storeCheckoutBusy =>
      'You already have several payments in progress. Check transaction history before trying again.';

  @override
  String get storeRechargeLimit => 'You’ve reached the recharge limit for now. Try again later.';

  @override
  String get storePlanChanged => 'This plan changed. We’ve refreshed the prices; please select it again.';

  @override
  String get storePaymentUnavailable => 'Payments are temporarily unavailable. Please try again later.';

  @override
  String get storePurchaseOffline => 'Couldn’t connect to payments. Check your connection and try again.';

  @override
  String get paymentCheckoutIncompleteBody =>
      'Checkout was closed or expired before payment completed. You can try again. If money was deducted, we’ll check for confirmation and credit your wallet.';

  @override
  String get paymentCompactCheckoutIncompleteBody => 'Payment wasn’t completed. You can try again.';

  @override
  String get paymentNotCompletedTitle => 'Payment not\ncompleted';

  @override
  String get paymentRecoveryTitle => 'Payment recovery';

  @override
  String get paymentRecoveryBody => 'Confirmed payments are credited to your wallet automatically.';

  @override
  String get paymentWalletSafeTitle => 'Your wallet is safe';

  @override
  String get paymentWalletSafeBody => 'Only confirmed payments add diamonds.';

  @override
  String get storeCheckoutRateLimited =>
      'Checkout is busy. Please wait a minute and try again. If money was deducted, check your purchase history first.';

  @override
  String get promoReminderEyebrow => 'Your wallet';

  @override
  String get promoReminderHeadline => 'Keep the conversation going';

  @override
  String get promoReminderTitle => 'Add Diamonds';

  @override
  String promoTerms(String maximum, String minimum) {
    return 'Up to $maximum off · Minimum recharge $minimum';
  }

  @override
  String get promoSpinOdds => 'One free spin daily. Each segment is equally likely.';

  @override
  String get promoQuoteTitle => 'Review your recharge';

  @override
  String promoQuoteSavings(String amount) {
    return 'You save $amount';
  }

  @override
  String promoPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String get promoResume => 'Resume discounted recharge';

  @override
  String get receiptExportTitle => 'Email purchase receipts';

  @override
  String get receiptEmailLabel => 'Email address';

  @override
  String get receiptCodeLabel => 'Verification code';

  @override
  String get receiptSendCode => 'Send code';

  @override
  String get receiptVerifyAndQueue => 'Verify and queue export';

  @override
  String get receiptCheckStatus => 'Check status';

  @override
  String get receiptQueued => 'Receipt export queued. Check its status here.';

  @override
  String get receiptAccepted => 'The email provider accepted your export. Inbox delivery may take time.';

  @override
  String get receiptCaptured => 'Export captured in this local test. No email was sent.';

  @override
  String get receiptEmpty => 'No successful purchases were found in this period.';

  @override
  String get receiptFailed => 'This export was not sent. Check its status before trying again.';

  @override
  String get receiptReview => 'Delivery could not be confirmed. Contact support before another export.';

  @override
  String get receiptCodeSent => 'A verification code was sent. It expires in 10 minutes.';

  @override
  String get receiptRetry => 'Try again';

  @override
  String get receiptClose => 'Close';

  @override
  String get safetyIndiaRegion => 'India';

  @override
  String get safetyBundledEmergency => 'Police, fire and medical emergency';

  @override
  String get safetyBundledNote =>
      'Reviewed emergency resource for India. Use the dialer to contact emergency services.';

  @override
  String get receiptNewExport => 'New export';

  @override
  String get receiptRecoverPending => 'The export result is unknown. Retry to recover the same request.';

  @override
  String get payoutTestNotice => 'TEST MODE: No real money is paid. Use synthetic identity and bank details only.';

  @override
  String get payoutWithdrawalRule =>
      'Minimum ₹100. One withdrawal every 24 hours after acceptance. Verified KYC and OTP required.';

  @override
  String payoutNextWithdrawal(String time) {
    return 'Next withdrawal: $time';
  }

  @override
  String get payoutFundsHeld => 'Funds remain reserved while the provider outcome is checked.';

  @override
  String get payoutFundsReturned => 'Funds were released or returned to your earnings.';

  @override
  String get payoutStatusReview => 'Under review';

  @override
  String get payoutStatusCancelled => 'Cancelled';

  @override
  String get payoutStatusReversed => 'Reversed';

  @override
  String get payoutCurrencySymbol => '₹';

  @override
  String payoutMaximum(String amount) {
    return 'Maximum $amount per test withdrawal.';
  }

  @override
  String get payoutKycRejectedTitle => 'Update your details';

  @override
  String get payoutKycRejectedBody => 'Your details need changes. Check and correct your details, then submit again.';

  @override
  String get withdrawTds => 'TDS';

  @override
  String get withdrawGst => 'GST';

  @override
  String get withdrawTaxReviewPending => 'TDS and GST deductions are disabled while the tax policy is under review.';

  @override
  String get hostEarningsAvailable => 'Available to withdraw';

  @override
  String get hostEarningsToday => 'Earnings today';

  @override
  String get hostEarningsVerifyToWithdraw => 'Verify your identity to withdraw';

  @override
  String get hostEarningsIdentity => 'Identity verification';

  @override
  String get hostEarningsRequired => 'Required';

  @override
  String get hostEarningsAccount => 'Payout account';

  @override
  String get hostEarningsAddAccount => 'Add account';

  @override
  String get hostEarningsWithdraw => 'Withdraw';

  @override
  String hostEarningsWithdrawalRule(String amount) {
    return 'Minimum $amount · Once every 24 hours';
  }

  @override
  String get hostEarningsEmptyToday => 'No earnings today';

  @override
  String get hostEarningsEmptyShort => 'Your call and message earnings will appear here.';

  @override
  String get hostEarningsViewKyc => 'View KYC status';

  @override
  String get hostEarningsWithdrawUnavailable => 'Withdrawals are currently unavailable.';

  @override
  String hostEarningsPaidCount(int count) {
    return '$count paid';
  }

  @override
  String get kycBackToEarnings => 'Back to earnings';

  @override
  String get kycReuploadDocument => 'Re-upload document';

  @override
  String get kycActionRequired => 'Action required';

  @override
  String get kycReviewerNote => 'Reviewer’s note';

  @override
  String get kycReviewInProgress => 'Review in progress';

  @override
  String get kycVerificationComplete => 'Verification complete';

  @override
  String get kycChangesRequested => 'Changes requested';

  @override
  String get callBalanceWarningTitle => 'Call time running out';

  @override
  String callBalanceWarningMinutes(int minutes, int seconds) {
    return 'Your call ends in $minutes min $seconds sec. Add diamonds now to keep talking.';
  }

  @override
  String callBalanceWarningSeconds(int seconds) {
    return 'Your call ends in $seconds sec. Add diamonds now to keep talking.';
  }

  @override
  String get callBalanceAddNow => 'Add diamonds now';
}
