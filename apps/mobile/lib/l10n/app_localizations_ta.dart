// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get leaderboardHeroTitle => 'அதிக வருமானம் பெறுவோர்';

  @override
  String get leaderboardDaily => 'தினசரி';

  @override
  String get leaderboardWeekly => 'வாராந்திர';

  @override
  String get leaderboardMonthly => 'மாதாந்திர';

  @override
  String get leaderboardVisibility => 'தரவரிசையில் என்னைக் காட்டு';

  @override
  String leaderboardUpdated(String time) {
    return 'புதுப்பிப்பு $time IST · ஒவ்வொரு 5 நிமிடமும்';
  }

  @override
  String get leaderboardActionFailed => 'புதுப்பிக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get leaderboardShowMore => 'மேலும் ஹோஸ்ட்கள்';

  @override
  String get leaderboardHidden => 'தரவரிசையில் மறைக்கப்பட்டது';

  @override
  String leaderboardNext(String amount) {
    return 'முன்னேற $amount';
  }

  @override
  String leaderboardPodiumEarnings(String place, String name, String amount) {
    return '$place, $name, வருமானம் $amount';
  }

  @override
  String leaderboardRowEarnings(int rank, String name, String amount) {
    return 'தரவரிசை $rank, $name, வருமானம் $amount';
  }

  @override
  String leaderboardOwnEarnings(int rank, String amount) {
    return 'நீங்கள், தரவரிசை $rank, வருமானம் $amount';
  }

  @override
  String leaderboardOwnUnranked(String amount) {
    return 'நீங்கள், தரவரிசை இல்லை, வருமானம் $amount';
  }

  @override
  String get offerPlayfulLineOne => 'இன்னும் கொஞ்சம்.';

  @override
  String get offerPlayfulLineTwo => 'இன்னும் அதிக மகிழ்ச்சி.';

  @override
  String get offerPlayfulSubtitle => 'உங்களுக்கான சிறப்பு டைமண்ட் சலுகை!';

  @override
  String get offerPlayfulReminderSubtitle => 'உங்கள் அடுத்த உரையாடல் இங்கே தொடங்குகிறது!';

  @override
  String offerTreasureSavings(String amount, String percent) {
    return '$amount சேமியுங்கள் · $percent% தள்ளுபடி';
  }

  @override
  String get offerTreasureSecure => 'Razorpay மூலம் பாதுகாப்பான கட்டணம்';

  @override
  String get offerClaim => 'இந்தச் சலுகையைப் பெறுங்கள்';

  @override
  String get offerLimitedRibbon => 'குறுகிய காலச் சலுகை';

  @override
  String get offerStandardRibbon => 'டைமண்ட் சலுகை';

  @override
  String get offerSpecialRibbon => 'சிறப்பு\nசலுகை';

  @override
  String get offerPackageRibbon => 'டைமண்ட்\nபேக்';

  @override
  String offerTopUpTitle(String wallet) {
    return 'உங்கள் $walletஐ டாப் அப் செய்யுங்கள்';
  }

  @override
  String get purchaseBadge => 'டைமண்ட் தொகுப்பு';

  @override
  String purchaseTitle(String name) {
    return '$name தொகுப்பு';
  }

  @override
  String get purchaseDefaultTitle => 'டைமண்ட் தொகுப்பு';

  @override
  String get purchaseSubtitle => 'அதிக டைமண்ட்கள், அதிக மகிழ்ச்சி!';

  @override
  String get purchaseOneTime => 'ஒருமுறை வாங்குதல்';

  @override
  String get purchaseBenefitsTitle => 'உங்களுக்கு என்ன கிடைக்கும்';

  @override
  String get purchaseBenefitsEquivalentUsage => 'சமமான பயன்பாட்டு தேர்வுகள்';

  @override
  String get purchaseVoice => 'குரல் அழைப்புகள்';

  @override
  String get purchaseVideo => 'வீடியோ அழைப்புகள்';

  @override
  String get purchaseChat => 'அரட்டைச் செய்திகள்';

  @override
  String purchaseMinutes(int minutes) {
    return '$minutes நிமிடம்';
  }

  @override
  String purchaseMinutesSeconds(int minutes, int seconds) {
    return '$minutes நிமிடம் $seconds வினாடி';
  }

  @override
  String purchaseSeconds(int seconds) {
    return '$seconds வினாடி';
  }

  @override
  String purchaseMinuteRate(String diamonds) {
    return '$diamonds டைமண்ட்/நிமிடம்';
  }

  @override
  String purchaseChatRate(String diamonds, int messages) {
    return '$diamonds டைமண்ட் / $messages செய்திகள்';
  }

  @override
  String get purchaseUsageDisclaimer =>
      'காட்டப்பட்ட பயன்பாடு ஒரு மதிப்பீடு. உங்கள் டைமண்ட்களை மூன்று சேவைகளிலும் பயன்படுத்தலாம்.';

  @override
  String purchaseContinue(String price) {
    return '$price செலுத்துக';
  }

  @override
  String get purchaseSecurePrefix => 'பாதுகாப்பான கட்டணச் சேவை';

  @override
  String get purchasePaymentBrand => 'Razorpay';

  @override
  String get purchaseUnavailable => 'பயன்பாட்டு மதிப்பீடுகள் தற்போது கிடைக்கவில்லை.';

  @override
  String storeLegacyBalance(String amount) {
    return 'பழைய இருப்பு: $amount டைமண்ட்';
  }

  @override
  String storeNewBalance(String amount) {
    return 'புதிய இருப்பு: $amount டைமண்ட்';
  }

  @override
  String get storeWholeDiamondPolicy =>
      'புதிய தொகுப்புகளும் கட்டணங்களும் முழு டைமண்ட்களைப் பயன்படுத்துகின்றன. பழைய இருப்பின் அசல் சேவைக் கட்டணங்களும் துல்லியமான பின்னங்களும் தக்கவைக்கப்படும்.';

  @override
  String chatPaidBlockPrice(int diamonds, int messages) {
    return 'இலவச வரம்பிற்குப் பிறகு: வழங்கப்பட்ட $messages செய்திகளுக்கு $diamonds டைமண்ட்';
  }

  @override
  String chatPaidBlockProgress(int delivered, int messages) {
    return 'இந்தக் கட்டணத் தொகுதியில் வழங்கப்பட்டவை: $delivered/$messages';
  }

  @override
  String get hostEarningsApproved => 'அங்கீகரிக்கப்பட்ட வருமானம்';

  @override
  String get hostEarningsPending => 'நிலுவையிலுள்ள வருமானம்';

  @override
  String chatPaidMessagePrice(String price) {
    return 'இலவச வரம்புக்குப் பிறகு ஒரு செய்திக்கு $price';
  }

  @override
  String get incomingIsCalling => 'உங்களை அழைக்கிறார்';

  @override
  String get incomingTapToAnswer => 'பதிலளிக்கத் தட்டவும்';

  @override
  String get incomingOneTap => 'இணைய ஒரு முறை தட்டவும்';

  @override
  String get callFloatingUnavailable =>
      'மிதக்கும் காட்சி கிடைக்கவில்லை. Dilki-ஐத் திறந்து வைத்திருக்கவும் அல்லது நடப்பு அழைப்பு அறிவிப்பு மூலம் ஆடியோவைத் தொடரவும்.';

  @override
  String get inCallBackgroundUnavailable =>
      'இந்த அழைப்பைத் தொடர Dilki-ஐத் திறந்து வைத்திருக்கவும். பின்னணி அழைப்பு வசதி கிடைக்கவில்லை.';

  @override
  String get languageNativeName => 'தமிழ்';

  @override
  String get languageEnglishName => 'Tamil';

  @override
  String get brandName => 'Dilki';

  @override
  String get splashHeadline => 'உங்களைப் புரிந்துகொள்ளும் ஒருவரிடம் பேசுங்கள்.';

  @override
  String get splashDescription =>
      'உங்களுக்கு ஒரு நண்பர் தேவைப்படும் எந்த நேரத்திலும், உண்மையான மனிதர்களுடன் உண்மையான உரையாடல்கள்.';

  @override
  String get getStarted => 'தொடங்குங்கள்';

  @override
  String get changeLanguage => 'மொழியை மாற்று';

  @override
  String legalAgreement(String terms, String privacy) {
    return 'தொடர்வதன் மூலம், எங்கள் $terms மற்றும் $privacy ஐ ஏற்கிறீர்கள்';
  }

  @override
  String get termsLink => 'விதிமுறைகள்';

  @override
  String get privacyLink => 'தனியுரிமைக் கொள்கை';

  @override
  String get languageSheetTitle => 'உங்கள் மொழியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get back => 'பின்செல்';

  @override
  String stepOf(int step, int total) {
    return 'படி $step / $total';
  }

  @override
  String get offlineBanner => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get genericError => 'இப்போது இணைக்க முடியவில்லை. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get phoneTitle => 'உங்களை எப்படித் தொடர்புகொள்வது?';

  @override
  String get phoneDescription => 'இது நீங்கள்தான் என உறுதிசெய்ய ஒரு குறியீட்டை அனுப்புவோம்.';

  @override
  String get phoneHint => '98765 43210';

  @override
  String get phoneEntryHint => 'தொலைபேசி எண்ணை உள்ளிடவும்';

  @override
  String get phoneGetOtp => 'OTP பெறவும்';

  @override
  String phoneCountryCode(String dialCode) {
    return 'நாட்டுக் குறியீடு $dialCode';
  }

  @override
  String get phoneFieldLabel => 'தொலைபேசி எண்';

  @override
  String get phonePrivacy => 'உங்கள் எண்ணை உள்நுழைய மட்டுமே பயன்படுத்துவோம்.';

  @override
  String get sendCode => 'சரிபார்ப்புக் குறியீட்டை அனுப்பு';

  @override
  String get phoneInvalid => 'இந்த எண் சரியாகத் தெரியவில்லை. சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String phoneRateLimited(String time) {
    return 'அதிக முயற்சிகள். $time இல் மீண்டும் முயலவும்';
  }

  @override
  String get phoneSendFailed => 'இப்போது குறியீட்டை அனுப்ப முடியவில்லை. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get phoneBlocked => 'இந்த எண்ணைப் பயன்படுத்த முடியாது. ஆதரவைத் தொடர்புகொள்ளவும்.';

  @override
  String get otpTitle => 'OTP ஐ உள்ளிடவும்';

  @override
  String otpSentTo(String phone) {
    return 'குறியீடு $phone க்கு அனுப்பப்பட்டது';
  }

  @override
  String get changeNumber => 'எண்ணை மாற்று';

  @override
  String get otpFieldLabel => 'சரிபார்ப்புக் குறியீடு';

  @override
  String otpResendIn(String time) {
    return '$time இல் குறியீட்டை மீண்டும் அனுப்பலாம்';
  }

  @override
  String get otpResend => 'குறியீட்டை மீண்டும் அனுப்பு';

  @override
  String get otpResending => 'புதிய குறியீடு அனுப்பப்படுகிறது…';

  @override
  String get otpCodeSent => 'குறியீடு மீண்டும் அனுப்பப்பட்டது';

  @override
  String get verify => 'சரிபார்';

  @override
  String get otpWrong => 'இந்தக் குறியீடு தவறு. மீண்டும் முயலவும்.';

  @override
  String otpLocked(String time) {
    return 'அதிக முயற்சிகள். $time இல் மீண்டும் முயலவும்';
  }

  @override
  String get otpExpired => 'இந்தக் குறியீடு காலாவதியானது. புதியதைக் கேளுங்கள்.';

  @override
  String get genderTitle => 'உங்கள் பாலினத்தைத் தேர்ந்தெடுக்கவும்';

  @override
  String get genderDescription => 'இதைப் பின்னர் மாற்ற முடியாது, கவனமாகத் தேர்ந்தெடுக்கவும்.';

  @override
  String get genderFemale => 'பெண்';

  @override
  String get genderFemaleDescription => 'நான் ஒரு பெண்';

  @override
  String get genderMale => 'ஆண்';

  @override
  String get genderMaleDescription => 'நான் ஒரு ஆண்';

  @override
  String get genderPermanence => 'உறுதிசெய்த பின் பாலினத்தை மாற்ற முடியாது. கவனமாகத் தேர்ந்தெடுக்கவும்.';

  @override
  String get genderLocked => 'உங்கள் பாலினம் பூட்டப்பட்டுள்ளது.';

  @override
  String get genderContinue => 'தொடர்க';

  @override
  String get genderConfirmFemale => 'பெண் என உறுதிசெய்யவா?';

  @override
  String get genderConfirmMale => 'ஆண் என உறுதிசெய்யவா?';

  @override
  String get genderConfirmBody => 'இது நிரந்தரமானது.';

  @override
  String get genderConfirm => 'உறுதிசெய்';

  @override
  String get genderGoBack => 'பின்செல்';

  @override
  String get roleTitle => 'Dilki ஐ எப்படிப் பயன்படுத்த விரும்புகிறீர்கள்?';

  @override
  String get roleDescription => 'இதைப் பின்னர் மாற்றலாம்.';

  @override
  String get roleUser => 'பயனராகப் பாருங்கள்';

  @override
  String get roleUserDescription => 'ஹோஸ்ட்களுடன் பேசி உரையாடல்களை அனுபவியுங்கள்.';

  @override
  String get roleHost => 'ஹோஸ்ட் ஆகி சம்பாதியுங்கள்';

  @override
  String get roleHostDescription => 'சரிபார்க்கப்பட்டு உங்கள் உரையாடல்களில் சம்பாதியுங்கள்.';

  @override
  String get roleContinue => 'தொடர்க';

  @override
  String get permissionsTitle => 'உங்களைத் தயார் செய்வோம்';

  @override
  String get permissionsDescription => 'அழைப்புகளும் அறிவிப்புகளும் செயல்பட மூன்று அனுமதிகளைக் கேட்போம்.';

  @override
  String get permissionsCamera => 'கேமரா';

  @override
  String get permissionsCameraDescription => 'வீடியோ அழைப்புகளில் நீங்களும் ஹோஸ்ட்டும் ஒருவரையொருவர் பார்க்க.';

  @override
  String get permissionsMicrophone => 'மைக்ரோஃபோன்';

  @override
  String get permissionsMicrophoneDescription => 'குரல் மற்றும் வீடியோ அழைப்புகளில் பேச.';

  @override
  String get permissionsNotifications => 'அறிவிப்புகள்';

  @override
  String get permissionsNotificationsDescription => 'வரும் அழைப்புகளையும் செய்திகளையும் தவறவிடாமல் இருக்க.';

  @override
  String get permissionsGrant => 'அனுமதி வழங்கு';

  @override
  String get permissionsNotNow => 'இப்போது வேண்டாம்';

  @override
  String get permissionsCameraOffTitle => 'கேமரா அனுமதி முடக்கப்பட்டுள்ளது';

  @override
  String get permissionsCameraOffBody => 'வீடியோவைப் பயன்படுத்த அமைப்புகளில் இதை இயக்கவும்.';

  @override
  String get permissionsMicrophoneOffTitle => 'மைக்ரோஃபோன் அனுமதி முடக்கப்பட்டுள்ளது';

  @override
  String get permissionsMicrophoneOffBody => 'அழைப்புகளில் பேச அமைப்புகளில் இதை இயக்கவும்.';

  @override
  String get permissionsNotificationsOffTitle => 'அறிவிப்புகள் முடக்கப்பட்டுள்ளன';

  @override
  String get permissionsNotificationsOffBody => 'அழைப்புகளைத் தவறவிடாமல் இருக்க அமைப்புகளில் இவற்றை இயக்கவும்.';

  @override
  String get permissionsOpenSettings => 'அமைப்புகளைத் திற';

  @override
  String get restoreTitle => 'உங்கள் கணக்கு நீக்கத் திட்டமிடப்பட்டுள்ளது';

  @override
  String restoreDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count நாட்கள் உள்ளன', one: 'கடைசி நாள்');
    return '$_temp0';
  }

  @override
  String restoreDeletionDate(String date) {
    return 'உங்கள் கணக்கு $date அன்று நிரந்தரமாக நீக்கப்படும்.';
  }

  @override
  String get restoreDiamondBalance => 'டைமண்ட் இருப்பு';

  @override
  String get restoreHostStatus => 'ஹோஸ்ட் நிலை';

  @override
  String get restoreApprovedHost => 'அங்கீகரிக்கப்பட்ட ஹோஸ்ட்';

  @override
  String get restoreNotHost => 'ஹோஸ்ட் அல்ல';

  @override
  String get restorePendingWithdrawals => 'நிலுவையிலுள்ள பணம் எடுப்புகள்';

  @override
  String get restoreNoPendingWithdrawals => 'எதுவும் இல்லை';

  @override
  String get restoreWarning =>
      'உங்கள் சுயவிவரமும் செயலி அணுகலும் அகற்றப்படும். நிதிப் பதிவுகளும் செலுத்தப்படாத வருவாயும் தக்கவைக்கப்பட்ட கணக்குக் குறிப்புடன் இணைந்திருக்கும்.';

  @override
  String get restoreButton => 'என் கணக்கை மீட்டெடு';

  @override
  String get restoreContinueDeletion => 'நீக்கத்தைத் தொடர்';

  @override
  String get restoreContactSupport => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get restoreAdminOnly =>
      'நிர்வாகி மட்டுமே இந்த நீக்கத்தை ரத்து செய்ய முடியும். உதவிக்கு ஆதரவைத் தொடர்புகொள்ளவும்.';

  @override
  String get restoreLimitReached => 'மீட்டெடுப்பு வரம்பை அடைந்துவிட்டீர்கள். ஆதரவைத் தொடர்புகொள்ளவும்.';

  @override
  String get cameraLookTitle => 'கேமராவைப் பாருங்கள்';

  @override
  String get cameraFaceCircleBody => 'உங்கள் முகத்தை வட்டத்திற்குள் வைக்கவும்.';

  @override
  String get cameraShutter => 'புகைப்படம் எடு';

  @override
  String get cameraOffTitle => 'கேமரா அனுமதி முடக்கப்பட்டுள்ளது';

  @override
  String get cameraOffBody => 'கேமராவைப் பயன்படுத்த அமைப்புகளில் இதை இயக்கவும்.';

  @override
  String get cameraOpenSettings => 'அமைப்புகளைத் திற';

  @override
  String get cameraNotNow => 'இப்போது வேண்டாம்';

  @override
  String get underageTitle => 'இந்த ஆப்பைப் பயன்படுத்த உங்களுக்கு 18 அல்லது அதற்கு மேல் வயது இருக்க வேண்டும்';

  @override
  String get underageBody =>
      'Dilki பெரியவர்களுக்கு மட்டுமே. இது தவறு என நினைத்தால், ஆதரவைத் தொடர்புகொள்ளுங்கள், நாங்கள் சரிபார்க்கிறோம்.';

  @override
  String get underageReadPolicy => 'எங்கள் கொள்கையைப் படிக்கவும்';

  @override
  String get underageContactSupport => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get underageLogOut => 'வெளியேறு';

  @override
  String restrictedSuspendedTitle(String date) {
    return 'கணக்கு $date வரை இடைநிறுத்தப்பட்டது';
  }

  @override
  String get restrictedBannedTitle => 'கணக்கு நிரந்தரமாகத் தடைசெய்யப்பட்டது';

  @override
  String restrictedTimeLeftDays(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days நாட்கள்', one: '1 நாள்');
    String _temp1 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: ' $hours மணிநேரம்',
      one: ' 1 மணிநேரம்',
      zero: '',
    );
    return '$_temp0$_temp1 உள்ளது';
  }

  @override
  String restrictedTimeLeftHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours மணிநேரம் உள்ளது',
      one: '1 மணிநேரம் உள்ளது',
    );
    return '$_temp0';
  }

  @override
  String restrictedTimeLeftMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes நிமிடங்கள் உள்ளன',
      one: '1 நிமிடம் உள்ளது',
    );
    return '$_temp0';
  }

  @override
  String get restrictedReasonLabel => 'காரணம்';

  @override
  String get restrictedReferenceLabel => 'குறிப்பு ID';

  @override
  String get restrictedDateLabel => 'தேதி';

  @override
  String get restrictedReasonInappropriateContent => 'பொருத்தமற்ற உள்ளடக்கம்';

  @override
  String get restrictedReasonHarassment => 'துன்புறுத்தல் அல்லது அவமதிப்பு';

  @override
  String get restrictedReasonFraud => 'மோசடி அல்லது ஏமாற்று';

  @override
  String get restrictedReasonImpersonation => 'வேறொருவர் போல நடித்தல்';

  @override
  String get restrictedSuspendedInfo =>
      'அதுவரை நீங்கள் அழைக்கவோ, அழைப்பை ஏற்கவோ, செய்தி அனுப்பவோ முடியாது. உங்கள் டைமண்ட்கள் வாலட்டில் இருக்கும்.';

  @override
  String get restrictedSuspendedHostInfo =>
      'அதுவரை நீங்கள் ஆன்லைனில் வர முடியாது. மதிப்பாய்வு முடியும் வரை நிலுவை வருமானம் நிறுத்தி வைக்கப்பட்டுள்ளது.';

  @override
  String get restrictedBannedInfo =>
      'இனி நீங்கள் Dilki ஐப் பயன்படுத்த முடியாது. இது தவறு என நினைத்தால் ஆதரவைத் தொடர்புகொள்ளுங்கள்.';

  @override
  String get restrictedContactSupport => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get restrictedGuidelines => 'சமூக வழிகாட்டுதல்கள்';

  @override
  String get restrictedLogOut => 'வெளியேறு';

  @override
  String get restrictedRetry => 'மீண்டும் முயல்க';

  @override
  String get strikeTagWarning => 'எச்சரிக்கை';

  @override
  String strikeTagStrike(int number, int limit) {
    return 'ஸ்ட்ரைக் $number / $limit';
  }

  @override
  String get strikeTagFinal => 'இறுதி எச்சரிக்கை';

  @override
  String get strikeTitle => 'சமீபத்திய ஒரு அழைப்பில் சிக்கலைக் கண்டோம்';

  @override
  String get strikeViolationLabel => 'மீறல்';

  @override
  String get strikeCallLabel => 'அழைப்பு நேரம்';

  @override
  String get strikeExpiresLabel => 'காலாவதி';

  @override
  String get strikeViolationInappropriateContent => 'பொருத்தமற்ற உள்ளடக்கம்';

  @override
  String get strikeViolationHarassment => 'துன்புறுத்தல் அல்லது அவமதிப்பு';

  @override
  String get strikeViolationFraud => 'மோசடி அல்லது ஏமாற்று';

  @override
  String get strikeViolationImpersonation => 'வேறொருவர் போல நடித்தல்';

  @override
  String get strikeConsequenceNone => 'இது ஒரு எச்சரிக்கை. உங்கள் கணக்கின் மீது எந்த நடவடிக்கையும் எடுக்கப்படவில்லை.';

  @override
  String strikeConsequenceSearch(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days நாட்களுக்குத் தேடலில் உங்கள் சுயவிவரம் குறைவாகக் காட்டப்படும்.',
      one: '1 நாளுக்குத் தேடலில் உங்கள் சுயவிவரம் குறைவாகக் காட்டப்படும்.',
    );
    return '$_temp0';
  }

  @override
  String strikeConsequenceVisibility(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days நாட்கள் உங்கள் சுயவிவரம் குறைவாகக் காட்டப்படும்.',
      one: '1 நாள் உங்கள் சுயவிவரம் குறைவாகக் காட்டப்படும்.',
    );
    return '$_temp0';
  }

  @override
  String get strikeConsequenceSuspension => 'இன்னும் ஒரு ஸ்ட்ரைக் வந்தால் உங்கள் கணக்கு இடைநிறுத்தப்படும்.';

  @override
  String get strikeAcknowledge => 'புரிந்தது';

  @override
  String get strikeGuidelines => 'சமூக வழிகாட்டுதல்கள்';

  @override
  String get strikeAppeal => 'உடன்படவில்லையா? மேல்முறையீடு செய்';

  @override
  String get strikeRetry => 'மீண்டும் முயல்க';

  @override
  String get strikeLoading => 'ஏற்றப்படுகிறது';

  @override
  String get strikeThumbnailLabel => 'புகாரளிக்கப்பட்ட உள்ளடக்கத்தின் மங்கலான முன்னோட்டம்';

  @override
  String get underageHeading => 'இந்த ஆப்பைப் பயன்படுத்த உங்களுக்கு 18 அல்லது அதற்கு மேல் வயது இருக்க வேண்டும்';

  @override
  String get underageMessage =>
      'Dilki பெரியவர்களுக்கு மட்டுமே. இது தவறு என நினைத்தால், ஆதரவைத் தொடர்புகொள்ளுங்கள், நாங்கள் சரிபார்க்கிறோம்.';

  @override
  String get systemNoInternetTitle => 'இணைய இணைப்பு இல்லை';

  @override
  String get systemNoInternetBody => 'உங்கள் Wi-Fi அல்லது மொபைல் டேட்டாவைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get systemRetry => 'மீண்டும் முயல்க';

  @override
  String get systemOpenSettings => 'அமைப்புகளைத் திற';

  @override
  String get systemServerErrorTitle => 'ஏதோ தவறு நடந்தது';

  @override
  String get systemServerErrorBody => 'சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String systemErrorCode(String code) {
    return 'பிழைக் குறியீடு: $code';
  }

  @override
  String get systemCopyErrorCode => 'பிழைக் குறியீட்டை நகலெடு';

  @override
  String systemMaintenanceBackBy(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat('h:mm a', localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString க்குள் திரும்புவோம்.';
  }

  @override
  String get systemMaintenanceAutoRetry => 'நாங்கள் தானாக மீண்டும் முயல்வோம்.';

  @override
  String systemMaintenanceRetryEvery(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'ஒவ்வொரு $seconds வினாடிக்கும் மீண்டும் முயல்கிறது',
      one: 'ஒவ்வொரு வினாடியும் மீண்டும் முயல்கிறது',
    );
    return '$_temp0';
  }

  @override
  String get systemForceUpdateTitle => 'புதுப்பிப்பு தேவை';

  @override
  String get systemForceUpdateBody =>
      'Dilki இன் இந்தப் பதிப்பு இனி ஆதரிக்கப்படாது. ஆப்பைத் தொடர்ந்து பயன்படுத்த புதுப்பிக்கவும்.';

  @override
  String get systemUpdateNow => 'இப்போது புதுப்பி';

  @override
  String get systemRegionTitle => 'Dilki உங்கள் நாட்டில் கிடைக்கவில்லை';

  @override
  String get systemRegionBody => 'விரைவில் அங்கு வருவோம் என நம்புகிறோம்.';

  @override
  String get systemContactSupport => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get systemSoftUpdateTitle => 'புதிய பதிப்பு தயார்';

  @override
  String get systemSoftUpdateBody => 'சமீபத்திய திருத்தங்கள் மற்றும் அம்சங்களுக்குப் புதுப்பிக்கவும்.';

  @override
  String get systemSoftUpdateUpdate => 'புதுப்பி';

  @override
  String get systemSoftUpdateNotNow => 'இப்போது வேண்டாம்';

  @override
  String get legalTitleTerms => 'சேவை விதிமுறைகள்';

  @override
  String get legalTitlePrivacy => 'தனியுரிமைக் கொள்கை';

  @override
  String get legalTitleCommunityGuidelines => 'சமூக வழிகாட்டுதல்கள்';

  @override
  String get legalUpdatedTitle => 'புதுப்பிக்கப்பட்ட விதிமுறைகள்';

  @override
  String get legalAgreeUpdated => 'புதுப்பிக்கப்பட்ட சேவை விதிமுறைகளைப் படித்து ஏற்கிறேன்.';

  @override
  String get legalAcceptContinue => 'ஏற்றுத் தொடர்க';

  @override
  String legalVersionLine(String version, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM y', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'பதிப்பு $version · $dateString முதல் அமல்';
  }

  @override
  String get legalOpenInBrowser => 'உலாவியில் திற';

  @override
  String get legalOfflineCached => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். சேமித்த நகல் காட்டப்படுகிறது.';

  @override
  String get legalLoadFailed => 'இதை ஏற்ற முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get legalTryAgain => 'மீண்டும் முயல்க';

  @override
  String get legalTextSizeSymbol => 'A';

  @override
  String get legalTextSmaller => 'சிறிய எழுத்து';

  @override
  String get legalTextLarger => 'பெரிய எழுத்து';

  @override
  String get profileTitle => 'உங்கள் சுயவிவரத்தை அமைக்கவும்';

  @override
  String get profileSubtitle => 'மற்றவர்கள் உங்களை இப்படித்தான் பார்ப்பார்கள்.';

  @override
  String get profileSubtitleHost => 'அழைப்பவர்கள் உங்களை இப்படித்தான் பார்ப்பார்கள்.';

  @override
  String get profileAddPhoto => 'புகைப்படம் சேர்';

  @override
  String get profileChangePhoto => 'புகைப்படத்தை மாற்று';

  @override
  String get profilePhotoUploading => 'உங்கள் புகைப்படம் பதிவேற்றப்படுகிறது';

  @override
  String get profilePhotoRejected => 'இந்தப் புகைப்படத்தைப் பயன்படுத்த முடியாது. வேறொன்றை முயலவும்.';

  @override
  String get profileNicknameLabel => 'புனைப்பெயர்';

  @override
  String profileNicknameCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String get profileNicknameHint => 'உங்கள் புனைப்பெயர்';

  @override
  String get profileNicknameHelper => 'எழுத்துகள், எண்கள், இடைவெளிகள் மற்றும் அடிக்கோடு.';

  @override
  String get profileNicknameRejected => 'உங்கள் புனைப்பெயரில் தொலைபேசி எண்களையும் தவறான சொற்களையும் தவிர்க்கவும்.';

  @override
  String get profileDobLabel => 'பிறந்த தேதி';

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
    return 'வயது $age';
  }

  @override
  String profileDobHelper(int age) {
    return 'உங்களுக்கு $age அல்லது அதற்கு மேல் வயது இருக்க வேண்டும். இதைப் பின்னர் மாற்ற முடியாது.';
  }

  @override
  String get profileStateLabel => 'மாநிலம்';

  @override
  String get profileStateHint => 'உங்கள் மாநிலத்தைத் தேர்ந்தெடுக்கவும்';

  @override
  String get profileStateHelper => 'இதைப் பின்னர் மாற்றலாம்.';

  @override
  String get profileLanguagesLabel => 'நீங்கள் பேசும் மொழிகள்';

  @override
  String profileLanguagesCount(int count, int max) {
    return '$count / $max';
  }

  @override
  String profileLanguagesHelper(int min, int max) {
    return '$min முதல் $max வரை தேர்ந்தெடுக்கவும்';
  }

  @override
  String profileLanguagesLimit(int max) {
    return 'அதிகபட்சம் $max தேர்ந்தெடுக்கலாம்';
  }

  @override
  String get profileReferralToggle => 'பரிந்துரைக் குறியீடு உள்ளதா?';

  @override
  String get profileReferralHint => 'குறியீட்டை உள்ளிடவும்';

  @override
  String get profileReferralInvalid => 'இந்தக் குறியீடு சரியாகத் தெரியவில்லை. இருந்தாலும் தொடரலாம்.';

  @override
  String get profileCompleteSetup => 'அமைப்பை முடி';

  @override
  String get profileContinue => 'தொடர்க';

  @override
  String get profilePhotoSheetTitle => 'சுயவிவரப் புகைப்படம்';

  @override
  String get profileTakePhoto => 'புகைப்படம் எடு';

  @override
  String get profileChoosePhoto => 'படத்தைத் தேர்ந்தெடு';

  @override
  String get profileChooseFromGallery => 'கேலரியிலிருந்து தேர்ந்தெடு';

  @override
  String get profileRemovePhoto => 'புகைப்படத்தை அகற்று';

  @override
  String get profileChooseAvatar => 'அவதாரைத் தேர்வுசெய்க';

  @override
  String get profileDatePickerDone => 'முடிந்தது';

  @override
  String get profileDatePickerDay => 'நாள்';

  @override
  String get profileDatePickerMonth => 'மாதம்';

  @override
  String get profileDatePickerYear => 'ஆண்டு';

  @override
  String get profileStateSheetTitle => 'உங்கள் மாநிலத்தைத் தேர்ந்தெடுக்கவும்';

  @override
  String get profileStateSearchHint => 'மாநிலங்களைத் தேடு';

  @override
  String get profileClose => 'மூடு';

  @override
  String get profileCropHint => 'சரிசெய்ய பிஞ்ச் செய்து இழுக்கவும்';

  @override
  String get profileCropArea => 'செதுக்க வேண்டிய புகைப்படம்';

  @override
  String get profileUsePhoto => 'புகைப்படத்தைப் பயன்படுத்து';

  @override
  String get profileChooseAnother => 'வேறொன்றைத் தேர்ந்தெடு';

  @override
  String get navExplore => 'ஆராயுங்கள்';

  @override
  String get navMessages => 'செய்திகள்';

  @override
  String get navWallet => 'வாலட்';

  @override
  String get navProfile => 'சுயவிவரம்';

  @override
  String get navDashboard => 'டாஷ்போர்டு';

  @override
  String get navLeaderboard => 'லீடர்போர்டு';

  @override
  String get navEarnings => 'வருமானம்';

  @override
  String get navBadgeOverflow => '99+';

  @override
  String navUnreadSemantics(String label, int count) {
    return '$label, $count படிக்காதவை';
  }

  @override
  String drawerUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get drawerCopyId => 'ID ஐ நகலெடு';

  @override
  String get drawerIdCopied => 'ID நகலெடுக்கப்பட்டது';

  @override
  String get drawerEditProfile => 'சுயவிவரத்தைத் திருத்து';

  @override
  String drawerAvailable(String amount) {
    return 'கிடைப்பது $amount';
  }

  @override
  String get drawerProfileSettings => 'சுயவிவரம் & அமைப்புகள்';

  @override
  String get drawerRecharge => 'டைமண்ட் ரீசார்ஜ்';

  @override
  String get drawerTransactions => 'பரிவர்த்தனை வரலாறு';

  @override
  String get drawerBlocked => 'தடுக்கப்பட்ட பயனர்கள்';

  @override
  String get drawerNotifications => 'அறிவிப்புகள்';

  @override
  String get drawerLanguage => 'மொழி';

  @override
  String get drawerSafety => 'பாதுகாப்பு மையம்';

  @override
  String get drawerHelp => 'உதவி மையம்';

  @override
  String get drawerAbout => 'Dilki பற்றி';

  @override
  String get drawerSwitchToHost => 'ஹோஸ்ட் பயன்முறைக்கு மாறு';

  @override
  String get drawerSwitchToUser => 'பயனர் காட்சிக்கு மாறு';

  @override
  String get drawerEarnings => 'வருமானம்';

  @override
  String get drawerCallHistory => 'அழைப்பு வரலாறு';

  @override
  String get drawerLogOut => 'வெளியேறு';

  @override
  String drawerVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get drawerLogOutTitle => 'Dilki இலிருந்து வெளியேறவா?';

  @override
  String get drawerLogOutBody => 'உங்கள் தொலைபேசி எண்ணுடன் மீண்டும் உள்நுழையலாம்.';

  @override
  String get drawerCancel => 'ரத்துசெய்';

  @override
  String get drawerCloseMenu => 'மெனுவை மூடு';

  @override
  String get drawerLoadError => 'உங்கள் சுயவிவரத்தை ஏற்ற முடியவில்லை. மீண்டும் முயல தட்டவும்.';

  @override
  String get hostsClose => 'மூடு';

  @override
  String get hostsCallMode => 'அழைப்பு வகை';

  @override
  String get hostsModeAll => 'அனைத்தும்';

  @override
  String get hostsModeVideo => 'வீடியோ மட்டும்';

  @override
  String get hostsModeVoice => 'குரல் மட்டும்';

  @override
  String get hostsLanguage => 'மொழி';

  @override
  String get hostsShowAll => 'அனைத்தையும் காட்டு';

  @override
  String get hostsAgeGroup => 'வயதுப் பிரிவு';

  @override
  String get hostsAgeGroupBadge => 'Q2';

  @override
  String get hostsApplyFilters => 'வடிப்பான்களைப் பயன்படுத்து';

  @override
  String get hostsResetFilters => 'வடிப்பான்களை மீட்டமை';

  @override
  String get hostsFiltersError => 'வடிப்பான்களை ஏற்ற முடியவில்லை. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get hostsTryAgain => 'மீண்டும் முயல்க';

  @override
  String get hostsStatusOnline => 'ஆன்லைன்';

  @override
  String get hostsStatusBusy => 'பிஸி';

  @override
  String get hostsStatusOffline => 'ஆஃப்லைன்';

  @override
  String get hostsPlayIntro => 'அறிமுகத்தை இயக்கு';

  @override
  String hostsHostId(String id) {
    return 'ஹோஸ்ட் ID: $id';
  }

  @override
  String hostsLanguagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count மொழிகள்', one: '1 மொழி');
    return '$_temp0';
  }

  @override
  String hostsReviewsInBrackets(int count) {
    return '($count மதிப்புரைகள்)';
  }

  @override
  String hostsTalkHours(int hours) {
    return '$hours மணி';
  }

  @override
  String get hostsTalkTime => 'பேசிய நேரம்';

  @override
  String get hostsFollowersLabel => 'பின்தொடர்பவர்கள்';

  @override
  String get hostsReadMore => 'மேலும் படி';

  @override
  String get hostsVoice => 'குரல்';

  @override
  String get hostsVideo => 'வீடியோ';

  @override
  String get hostsModeNotAvailable => 'இப்போது கிடைக்கவில்லை';

  @override
  String hostsRatePerMin(int rate) {
    return '$rate/நிமி';
  }

  @override
  String get hostsReviews => 'மதிப்புரைகள்';

  @override
  String hostsReviewsTotal(int count) {
    return '$count மதிப்புரைகள்';
  }

  @override
  String get hostsNoReviewsTitle => 'இன்னும் மதிப்புரைகள் இல்லை';

  @override
  String hostsNoReviewsBody(String name) {
    return '$name உடன் பேசும் முதல் நபராக இருங்கள்.';
  }

  @override
  String get hostsShowMore => 'மேலும் காட்டு';

  @override
  String hostsDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count நாட்கள் முன்பு',
      one: '1 நாள் முன்பு',
    );
    return '$_temp0';
  }

  @override
  String hostsWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count வாரங்கள் முன்பு',
      one: '1 வாரம் முன்பு',
    );
    return '$_temp0';
  }

  @override
  String get hostsToday => 'இன்று';

  @override
  String get hostsOfflineNow => 'ஹோஸ்ட் இப்போது ஆஃப்லைனில் உள்ளார்';

  @override
  String hostsBusyNow(String name) {
    return '$name வேறொரு அழைப்பில் உள்ளார்';
  }

  @override
  String get hostsChatOff => 'இந்த ஹோஸ்ட் செய்திகளை ஏற்கவில்லை';

  @override
  String get hostsRechargeToCall => 'அழைக்க ரீசார்ஜ் செய்யவும்';

  @override
  String get hostsReport => 'புகாரளி';

  @override
  String get hostsBlock => 'தடு';

  @override
  String get hostsProfileError => 'இந்தச் சுயவிவரத்தை ஏற்ற முடியவில்லை. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get hostsBack => 'பின்செல்';

  @override
  String get hostsFavorite => 'பிடித்தவை';

  @override
  String get hostsMore => 'மேலும் விருப்பங்கள்';

  @override
  String get hostsMessage => 'செய்தி';

  @override
  String get verifyMethodTitle => 'ஹோஸ்டிங் தொடங்க உங்கள் அடையாளத்தைச் சரிபார்க்கவும்';

  @override
  String get verifyMethodDescription => 'ஒவ்வொரு ஹோஸ்ட்டும் உண்மையானவர் என உறுதிசெய்ய ஒரு சிறிய வீடியோ உதவுகிறது.';

  @override
  String get verifyMethodVideoTitle => 'வீடியோ (விரைவுப் பாதை)';

  @override
  String get verifyMethodVideoDescription =>
      'ஒரு சிறிய ஸ்கிரிப்டை உரக்கப் படிக்கும் உங்கள் 15 வினாடி வீடியோ. 1 முதல் 2 மணிநேரத்தில் மதிப்பாய்வு.';

  @override
  String get verifyMethodPrivacyTitle => 'உங்கள் தனியுரிமை முக்கியம்';

  @override
  String get verifyMethodPrivacyBody =>
      'உங்கள் வீடியோவை எங்கள் மதிப்பாய்வுக் குழு மட்டுமே பார்க்கும். அது ஒருபோதும் பொதுவில் காட்டப்படாது. உங்கள் மதிப்பாய்வு முடிந்த 7 நாட்களுக்குப் பிறகு அது தானாக நீக்கப்படும்.';

  @override
  String get verifyMethodProceed => 'தேர்ந்தெடுத்த முறையில் தொடர்க';

  @override
  String get verifyVideoTitle => 'சரிபார்ப்பு வீடியோவை\nபதிவு செய்யுங்கள்';

  @override
  String get verifyVideoSubtitle => 'முகத்தை வட்டத்தில் வைத்துத் தெளிவாகப் படியுங்கள்.';

  @override
  String get verifyScriptLanguageTitle => 'ஸ்கிரிப்ட் மொழியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get verifyScriptLanguageBody => 'கேமராவின் முன் ஒரு சிறிய ஸ்கிரிப்டை உரக்கப் படிப்பீர்கள்.';

  @override
  String get verifyScriptLanguageContinue => 'தொடர்க';

  @override
  String verifyScriptLanguageChange(String language) {
    return 'ஸ்கிரிப்ட் மொழியை மாற்று, இப்போது $language';
  }

  @override
  String get verifyScriptStepLight => 'நல்ல வெளிச்சம்';

  @override
  String get verifyScriptStepLightHint => 'வெளிச்சத்தை நோக்கி அமர்ந்து முகத்தை வட்டத்தில் வைக்கவும்.';

  @override
  String get verifyScriptStepRead => 'உரக்கப் படியுங்கள்';

  @override
  String get verifyScriptStepReadHint => 'ஸ்கிரிப்டின் ஒவ்வொரு வரியையும் உரக்க, தெளிவாகப் படியுங்கள்.';

  @override
  String verifyScriptStepTime(int seconds) {
    return '$seconds வினாடிகள்';
  }

  @override
  String get verifyScriptStepTimeHint => 'பதிவு தானாகவே நிற்கும்.';

  @override
  String get verifyScriptCardTitle => 'உங்கள் ஸ்கிரிப்ட்';

  @override
  String get verifyScriptNow => 'இந்த வரியை இப்போது படியுங்கள்';

  @override
  String verifyScriptCountdown(int seconds) {
    return '$seconds இல் பதிவு தொடங்கும்';
  }

  @override
  String get verifyMicOffTitle => 'மைக்ரோஃபோன் முடக்கத்தில் உள்ளது';

  @override
  String get verifyMicOffBody => 'நீங்கள் ஸ்கிரிப்டைப் படிப்பதை எங்கள் குழு கேட்க அமைப்புகளில் மைக்ரோஃபோனை இயக்கவும்.';

  @override
  String get verifyVideoPromptDone => 'முடிந்தது. உங்கள் வீடியோவைப் பாருங்கள்.';

  @override
  String get verifyVideoPromptSending => 'உங்கள் வீடியோ அனுப்பப்படுகிறது…';

  @override
  String get verifyVideoCheckFace => 'முகம் மையத்தில்';

  @override
  String get verifyVideoCheckLight => 'நல்ல வெளிச்சம்';

  @override
  String get verifyVideoCheckMic => 'மைக் இயக்கத்தில்';

  @override
  String get verifyVideoLowLight => 'இன்னும் நல்ல வெளிச்சம் தேவை.';

  @override
  String get verifyVideoOffCentre => 'முகத்தை வட்டத்தின் மையத்தில் வைக்கவும்.';

  @override
  String get verifyVideoFaceLost => 'உங்கள் முகம் தெரியவில்லை. மீண்டும் தொடங்குவோம்.';

  @override
  String get verifyVideoDailyLimit => 'இன்றைய முயற்சிகள் அனைத்தும் முடிந்தன. நாளை வாருங்கள்.';

  @override
  String get verifyVideoUploadPaused => 'பதிவேற்றம் நிறுத்தப்பட்டது. உங்கள் இணைப்பைச் சரிபார்க்கவும்.';

  @override
  String get verifyVideoStart => 'தொடங்கு';

  @override
  String get verifyVideoCancel => 'ரத்துசெய்';

  @override
  String get verifyVideoSubmit => 'சமர்ப்பி';

  @override
  String get verifyVideoRetake => 'மீண்டும் எடு';

  @override
  String get verifyVideoTryAgain => 'மீண்டும் முயல்க';

  @override
  String verifyVideoUploading(int percent) {
    return 'பதிவேற்றுகிறது… $percent%';
  }

  @override
  String get verifyVideoPlay => 'உங்கள் வீடியோவை இயக்கு';

  @override
  String get verifyCameraOffTitle => 'கேமரா முடக்கத்தில் உள்ளது';

  @override
  String get verifyCameraOffBody => 'உங்கள் வீடியோவைப் பதிவுசெய்ய அமைப்புகளில் கேமராவை இயக்கவும்.';

  @override
  String get verifyOpenSettings => 'அமைப்புகளைத் திற';

  @override
  String get verifyNotNow => 'இப்போது வேண்டாம்';

  @override
  String get verifyLanguagesTitle => 'நீங்கள் எந்த மொழிகளைப் பேசுவீர்கள்?';

  @override
  String verifyLanguagesDescription(int max) {
    return 'அதிகபட்சம் $max தேர்ந்தெடுக்கவும். அழைப்பவர்கள் இதைக் கொண்டு உங்களைக் கண்டுபிடிப்பார்கள்.';
  }

  @override
  String get verifyLanguagesSearch => 'மொழிகளைத் தேடு';

  @override
  String verifyLanguagesCount(int count, int max) {
    return '$max இல் $count தேர்ந்தெடுக்கப்பட்டன';
  }

  @override
  String verifyLanguagesCountLimit(int count, int max) {
    return '$max இல் $count தேர்ந்தெடுக்கப்பட்டன · இதுவே அதிகபட்சம்';
  }

  @override
  String get verifyLanguagesLoadFailed => 'மொழிகளை ஏற்ற முடியவில்லை. உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get verifyLanguagesRetry => 'மீண்டும் முயல்க';

  @override
  String get verifyLanguagesNoResultTitle => 'அந்த மொழி கிடைக்கவில்லை';

  @override
  String get verifyLanguagesNoResultBody => 'எழுத்துப்பிழையைச் சரிபார்க்கவும் அல்லது வேறு பெயரை முயலவும்.';

  @override
  String get verifyLanguagesContinue => 'தொடர்க';

  @override
  String get verifyLanguagesSave => 'சேமி';

  @override
  String hostCardLanguagesMore(String languages, int count) {
    return '$languages +$count';
  }

  @override
  String hostCardSemantics(String name, String status, String languages, int rate) {
    return '$name, $status, $languages, நிமிடத்திற்கு $rate டைமண்ட்';
  }

  @override
  String diamondPillSemantics(String balance) {
    return 'டைமண்ட் இருப்பு $balance. ரீசார்ஜ் செய்';
  }

  @override
  String get homeMenu => 'மெனுவைத் திற';

  @override
  String get homeFilters => 'வடிப்பான்கள்';

  @override
  String homeFiltersActive(int count) {
    return 'வடிப்பான்கள், $count செயலில்';
  }

  @override
  String get homeCategoryPopular => 'பிரபலமானவை';

  @override
  String get homeCategoryNew => 'புதியவர்கள்';

  @override
  String get homeCategoryVideo => 'வீடியோ ஹோஸ்ட்கள்';

  @override
  String get homeCategoryAudio => 'ஆடியோ ஹோஸ்ட்கள்';

  @override
  String get homeCategoryNearby => 'அருகில்';

  @override
  String get homeAllHosts => 'அனைத்து ஹோஸ்ட்களும்';

  @override
  String get homeQuickMatch => 'குயிக் மேட்ச்';

  @override
  String get homeNewHosts => 'புதிய ஹோஸ்ட்கள் ↑';

  @override
  String get homeNewHostsSemantics => 'புதிய ஹோஸ்ட்கள் ஆன்லைனில், மேலே உருட்டவும்';

  @override
  String get homeEmptyTitle => 'இப்போது ஹோஸ்ட்கள் யாரும் இல்லை.';

  @override
  String get homeEmptyBody => 'குயிக் மேட்சை முயன்று பாருங்கள்.';

  @override
  String get homeOfflineCached => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். சேமித்த ஹோஸ்ட்கள் காட்டப்படுகின்றன.';

  @override
  String get homeGuestPending => 'ஹோஸ்ட் சரிபார்ப்பு நடந்துகொண்டிருக்கிறது';

  @override
  String get homeLoadError => 'ஹோஸ்ட்களை ஏற்ற முடியவில்லை. மீண்டும் முயல கீழே இழுக்கவும்.';

  @override
  String get qmTitle => 'எப்படிப் பேச விரும்புகிறீர்கள்?';

  @override
  String get qmVoice => 'குரல்';

  @override
  String get qmVideo => 'வீடியோ';

  @override
  String qmFrom(int price) {
    return '$price முதல்';
  }

  @override
  String get qmPerMinute => '/நிமி';

  @override
  String get qmFewHosts => 'குறைவான ஹோஸ்ட்கள்\nஆன்லைனில்';

  @override
  String qmBalanceCovers(int minutes) {
    return 'உங்கள் இருப்பு சுமார் $minutes நிமிடங்களுக்குப் போதும்.';
  }

  @override
  String get qmBalanceLow => 'உங்களுக்குக் குறைந்தது 1 நிமிட இருப்பு தேவை.';

  @override
  String get qmMatchLanguages => 'முதலில் என் மொழிகளுடன் பொருத்து';

  @override
  String get qmStart => 'மேட்சிங்கைத் தொடங்கு';

  @override
  String get qmRecharge => 'தொடர ரீசார்ஜ் செய்யவும்';

  @override
  String get radarVideoMatch => 'வீடியோ மேட்ச்';

  @override
  String get radarVoiceMatch => 'குரல் மேட்ச்';

  @override
  String get radarSearching => 'கிடைக்கும் ஹோஸ்ட்டுடன் பொருத்துகிறோம்…';

  @override
  String get radarStillLooking => 'இன்னும் தேடுகிறோம்…';

  @override
  String get radarCancelling => 'ரத்துசெய்யப்படுகிறது…';

  @override
  String get radarWaiting => 'இணைப்புக்காகக் காத்திருக்கிறோம்…';

  @override
  String get radarUsually => 'இதற்கு வழக்கமாகச் சில வினாடிகள் ஆகும்.';

  @override
  String get radarStillBody => 'சற்றுப் பொறுங்கள், மேலும் ஹோஸ்ட்களைச் சரிபார்க்கிறோம்.';

  @override
  String get radarCancel => 'மேட்சை ரத்துசெய்';

  @override
  String get radarNoHostsTitle => 'இப்போது ஹோஸ்ட்கள் யாரும் இல்லை';

  @override
  String get radarNoHostsBody => 'சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get radarTryAgain => 'மீண்டும் முயல்க';

  @override
  String get radarBackHome => 'முகப்புக்குத் திரும்பு';

  @override
  String get pendingTitle => 'விண்ணப்பம் மதிப்பாய்வில் உள்ளது';

  @override
  String get pendingUsually => 'வீடியோ பரிசீலனைக்கு வழக்கமாக 1 முதல் 2 மணிநேரம் ஆகும்.';

  @override
  String get pendingTakingLonger => 'இதற்கு வழக்கத்தை விடச் சற்று அதிக நேரம் ஆகிறது. நாங்கள் இதைக் கவனித்து வருகிறோம்.';

  @override
  String get pendingNotify => 'முடிவு தயாரானதும் உங்கள் விண்ணப்ப நிலை இங்கே புதுப்பிக்கப்படும்.';

  @override
  String get pendingExploreGuest => 'விருந்தினர் பயனராக ஆப்பைப் பாருங்கள்';

  @override
  String get pendingBanner => 'ஹோஸ்ட் சரிபார்ப்பு நடந்துகொண்டிருக்கிறது';

  @override
  String get resultHostMode => 'ஹோஸ்ட் பயன்முறை';

  @override
  String get resultVerified => 'சரிபார்ப்பு வெற்றியடைந்தது';

  @override
  String get resultWelcome => 'உங்கள் வீடியோ அங்கீகரிக்கப்பட்டது. ஹோஸ்டிங்கைத் தொடங்க இறுதி அமைப்பை முடிக்கவும்.';

  @override
  String get resultLaunchDashboard => 'ஹோஸ்ட் டாஷ்போர்டைத் திற';

  @override
  String get resultContinueSetup => 'அமைப்பைத் தொடரவும்';

  @override
  String get resultRejectedTitle => 'உங்கள் வீடியோவைச் சரிபார்க்க முடியவில்லை';

  @override
  String get resultReapply => 'மீண்டும் பதிவு செய்';

  @override
  String get resultPermanentBody =>
      'இனி புதிய வீடியோவைச் சமர்ப்பிக்க முடியாது. இது தவறு என நினைத்தால் ஆதரவைத் தொடர்புகொள்ளுங்கள்.';

  @override
  String get resultContactSupport => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get resultReasonPoorLighting =>
      'வெளிச்சம் மிகக் குறைவாக இருந்தது. அதிக வெளிச்சமுள்ள இடத்தில் மீண்டும் முயலவும்.';

  @override
  String get resultReasonScriptMismatch => 'நீங்கள் சொன்னது ஸ்கிரிப்ட்டுடன் பொருந்தவில்லை. மீண்டும் முயலவும்.';

  @override
  String get resultReasonLivenessFailed =>
      'நேரடிப் பதிவு என்பதை உறுதிப்படுத்த முடியவில்லை. கொடுக்கப்பட்ட உரையைப் பின்பற்றி நீங்களே புதிய வீடியோவைப் பதிவு செய்யுங்கள்.';

  @override
  String get resultReasonFaceNotVisible =>
      'பதிவு முழுவதும் உங்கள் முழு முகமும் தெளிவாகத் தெரியும்படி பார்த்துக்கொள்ளுங்கள்.';

  @override
  String get resultReasonSuspectedMinor =>
      'நீங்கள் எங்கள் வயது வரம்பைப் பூர்த்தி செய்கிறீர்கள் என்பதை உறுதிப்படுத்த முடியவில்லை.';

  @override
  String get resultReasonDuplicateAccount => 'இது ஏற்கனவே உள்ள கணக்கு போலத் தெரிகிறது.';

  @override
  String get tutorialTitle => 'ஹோஸ்ட் வழிகாட்டுதல்கள்';

  @override
  String get tutorialHeading => 'தொடங்கும் முன்';

  @override
  String get tutorialTermsUpdated => 'எங்கள் ஹோஸ்ட் விதிமுறைகள் புதுப்பிக்கப்பட்டுள்ளன';

  @override
  String tutorialAccept(String terms) {
    return '$terms ஐ ஏற்கிறேன்';
  }

  @override
  String get tutorialTermsLink => 'ஹோஸ்ட் விதிமுறைகள் & நிபந்தனைகள்';

  @override
  String get tutorialLockedHint => 'தொடர வழிகாட்டுதல்களை முடிக்கவும்';

  @override
  String tutorialVideoHint(int percent) {
    return 'தொடரக் குறைந்தது $percent% பார்க்கவும்';
  }

  @override
  String tutorialVideoDone(int percent) {
    return '$percent% பார்த்துவிட்டீர்கள். இப்போது தொடரலாம்.';
  }

  @override
  String get tutorialPlayVideo => 'பயிற்சி வீடியோவை இயக்கு';

  @override
  String get tutorialProceed => 'டாஷ்போர்டுக்குச் செல்';

  @override
  String get tutorialTryAgain => 'மீண்டும் முயல்க';

  @override
  String get ringVideoCall => 'வீடியோ அழைப்பு';

  @override
  String get ringVoiceCall => 'குரல் அழைப்பு';

  @override
  String ringCalling(String name) {
    return '$name ஐ அழைக்கிறது…';
  }

  @override
  String get ringCallingNoName => 'அழைக்கிறது…';

  @override
  String get ringConnecting => 'இணைக்கிறது…';

  @override
  String ringBusyTitle(String name) {
    return '$name வேறொரு அழைப்பில் உள்ளார்';
  }

  @override
  String get ringBusyBody => 'சில நிமிடங்களில் மீண்டும் முயலவும்.';

  @override
  String ringRate(int rate) {
    return '$rate/நிமி, அழைப்பை எடுத்ததிலிருந்து கட்டணம்.';
  }

  @override
  String get ringUnavailableTitle => 'ஹோஸ்ட் கிடைக்கவில்லை';

  @override
  String get ringNotCharged => 'உங்களிடம் கட்டணம் வசூலிக்கப்படவில்லை.';

  @override
  String get ringDroppedTitle => 'உங்கள் இணைப்பு துண்டிக்கப்பட்டது';

  @override
  String get ringDroppedBody => 'உங்களிடம் கட்டணம் வசூலிக்கப்படவில்லை. உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get ringOfflineTitle => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்';

  @override
  String ringOfflineBody(String name) {
    return '$name ஐ அழைக்க இணையத்துடன் இணையுங்கள்.';
  }

  @override
  String get ringOfflineBodyNoName => 'இந்த அழைப்பைச் செய்ய இணையத்துடன் இணையுங்கள்.';

  @override
  String get ringBackToProfile => 'சுயவிவரத்திற்குத் திரும்பு';

  @override
  String get callMute => 'முடக்கு';

  @override
  String get callCancel => 'அழைப்பை ரத்துசெய்';

  @override
  String get callSpeaker => 'ஸ்பீக்கர்';

  @override
  String get callVerified => 'சரிபார்க்கப்பட்டது';

  @override
  String callRatingLabel(String rating, int count) {
    return '$count மதிப்புரைகளில் $rating மதிப்பீடு';
  }

  @override
  String callPhotoOf(String name) {
    return '$name இன் புகைப்படம்';
  }

  @override
  String get incomingVideoCall => 'உள்வரும் வீடியோ அழைப்பு…';

  @override
  String get incomingVoiceCall => 'உள்வரும் குரல் அழைப்பு…';

  @override
  String incomingRecharged(int amount) {
    final intl.NumberFormat amountNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String amountString = amountNumberFormat.format(amount);

    return '$amountString+ ரீசார்ஜ் செய்தவர்';
  }

  @override
  String incomingSecondsLeft(int seconds) {
    return 'பதிலளிக்க $seconds வி உள்ளது';
  }

  @override
  String get incomingAutoDeclined => 'தானாக நிராகரிக்கப்பட்டது';

  @override
  String get incomingMissedBody => 'இந்த அழைப்பைத் தவறவிட்டீர்கள். அவர்கள் மீண்டும் அழைத்தால் தெரிவிப்போம்.';

  @override
  String get incomingBackToDashboard => 'டாஷ்போர்டுக்குத் திரும்பு';

  @override
  String get incomingAccepting => 'ஏற்கப்படுகிறது…';

  @override
  String get incomingActionFailed => 'ஏதோ தவறு நடந்தது. மீண்டும் முயலவும்.';

  @override
  String get callMessage => 'செய்தி';

  @override
  String get callDecline => 'நிராகரி';

  @override
  String get callAccept => 'ஏற்கவும்';

  @override
  String get moderationTitle => 'சாத்தியமான கொள்கை மீறல் கண்டறியப்பட்டது';

  @override
  String get moderationWarningBody =>
      'அழைப்புகளில் மரியாதையாக இருக்கவும். இது தொடர்ந்தால், அழைப்பு முடிவடையும், உங்கள் கணக்கு கட்டுப்படுத்தப்படலாம்.';

  @override
  String get moderationOwnCameraBody =>
      'உங்கள் கேமராவில் சிக்கல் கண்டறியப்பட்டது. கேமராவில் என்ன தெரிகிறது என்பதைச் சரிபார்க்கவும்.';

  @override
  String get moderationUnderstand => 'புரிந்துகொண்டேன்';

  @override
  String get moderationTerminatedTitle => 'கொள்கை மீறல் காரணமாக இந்த அழைப்பு முடிக்கப்பட்டது.';

  @override
  String get moderationTerminatedBody => 'இது தவறு என்று நினைத்தால், ஆதரவைத் தொடர்புகொள்ளவும்.';

  @override
  String get moderationOk => 'சரி';

  @override
  String dashGreeting(String name) {
    return 'வணக்கம், $name';
  }

  @override
  String get dashMenu => 'மெனுவைத் திற';

  @override
  String get dashOfflineTitle => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்';

  @override
  String get dashOnlineTitle => 'நீங்கள் ஆன்லைனில் உள்ளீர்கள்';

  @override
  String get dashOnCallTitle => 'அழைப்பில்';

  @override
  String get dashOfflineCaption => 'நீங்கள் கிடைப்பதைக் காட்ட ஆன்லைனுக்கு மாறவும்.';

  @override
  String get dashOnlineCaption => 'நீங்கள் கிடைப்பதை மற்ற பயனர்கள் பார்க்கலாம்.';

  @override
  String get dashOnCallCaption => 'நீங்கள் இப்போது அழைப்பில் உள்ளீர்கள்.';

  @override
  String get dashMasterSwitch => 'ஆன்லைன்';

  @override
  String get dashVoiceMode => 'குரல் பயன்முறை';

  @override
  String get dashVideoMode => 'வீடியோ பயன்முறை';

  @override
  String get dashChatMode => 'அரட்டைப் பயன்முறை';

  @override
  String get dashChannelsHint => 'ஆன்லைனுக்கு வரக் குறைந்தது குரல் அல்லது வீடியோவை இயக்கவும்.';

  @override
  String get dashToday => 'இன்று';

  @override
  String get dashDiamondsEarned => 'சம்பாதித்த டைமண்ட்கள்';

  @override
  String get dashCallsCompleted => 'முடிந்த அழைப்புகள்';

  @override
  String get dashTalkTime => 'பேசிய நேரம்';

  @override
  String get dashMissedCalls => 'தவறிய அழைப்புகள்';

  @override
  String get dashHealthTitle => 'இணைப்பு நிலை';

  @override
  String get dashHealthSubtitle => 'உங்கள் சாதனங்கள் தயாராக உள்ளன';

  @override
  String get dashHealthSubtitleIssue => 'அழைப்புகளை ஏற்கக் கீழே உள்ளவற்றைச் சரிசெய்யவும்';

  @override
  String get dashHealthAllReady => 'எல்லாம் தயார்';

  @override
  String get dashHealthAttention => 'கவனம் தேவை';

  @override
  String get dashNetwork => 'நெட்வொர்க்';

  @override
  String get dashMicrophone => 'மைக்ரோஃபோன்';

  @override
  String get dashCamera => 'கேமரா';

  @override
  String get dashHealthGood => 'நன்று';

  @override
  String get dashHealthReady => 'தயார்';

  @override
  String get dashHealthNoConnection => 'இணைப்பு இல்லை';

  @override
  String get dashHealthOff => 'முடக்கம்';

  @override
  String get dashLinkCallHistory => 'அழைப்பு வரலாறு';

  @override
  String get dashLinkEarnings => 'வருமானம்';

  @override
  String get dashLinkProfile => 'சுயவிவரம்';

  @override
  String dashAutoOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count அழைப்புகளைத் தவறவிட்டதால் நீங்கள் ஆஃப்லைனுக்கு மாற்றப்பட்டீர்கள்.',
      one: '$count அழைப்பைத் தவறவிட்டதால் நீங்கள் ஆஃப்லைனுக்கு மாற்றப்பட்டீர்கள்.',
    );
    return '$_temp0';
  }

  @override
  String get dashLoadError => 'உங்கள் டாஷ்போர்டை ஏற்ற முடியவில்லை. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get dashErrorTitle => 'ஏதோ ஏற்றப்படவில்லை';

  @override
  String get dashErrorBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get dashRetry => 'மீண்டும் முயல்க';

  @override
  String get dashSaveError => 'அந்த மாற்றத்தைச் சேமிக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get dashBeforeTitle => 'ஆன்லைனுக்கு வரும் முன்';

  @override
  String get dashBeforeBody => 'அழைப்புகளைப் பெறத் தொடங்க இவற்றைச் சரிசெய்யவும்.';

  @override
  String get dashPermissionsLabel => 'அனுமதிகள்';

  @override
  String get dashPermissionsDetail => 'கேமரா, மைக்ரோஃபோன், அறிவிப்புகள்';

  @override
  String get dashLanguagesLabel => 'மொழிகள்';

  @override
  String get dashLanguagesDetailEmpty => 'நீங்கள் பேசும் மொழிகளைத் தேர்ந்தெடுக்கவும்';

  @override
  String get dashTermsLabel => 'விதிமுறைகள் ஏற்கப்பட்டன';

  @override
  String get dashTermsDetail => 'சமீபத்திய ஹோஸ்ட் விதிமுறைகளை ஏற்கவும்';

  @override
  String get dashDone => 'முடிந்தது';

  @override
  String get dashFix => 'சரிசெய்';

  @override
  String dashFixSemantics(String item) {
    return '$item ஐச் சரிசெய்';
  }

  @override
  String get dashClose => 'மூடு';

  @override
  String get callHistoryTitle => 'அழைப்பு வரலாறு';

  @override
  String get callHistoryDates => 'தேதிகளைத் தேர்ந்தெடு';

  @override
  String get callHistoryFilterAll => 'அனைத்தும்';

  @override
  String get callHistoryFilterAnswered => 'பதிலளித்தவை';

  @override
  String get callHistoryFilterMissed => 'தவறியவை';

  @override
  String get callHistoryFilterRejected => 'நிராகரித்தவை';

  @override
  String get callHistoryToday => 'இன்று';

  @override
  String get callHistoryYesterday => 'நேற்று';

  @override
  String get callHistoryLoadingMore => 'மேலும் அழைப்புகள் ஏற்றப்படுகின்றன…';

  @override
  String get callHistoryOfflineCached =>
      'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். கடைசியாகச் சேமித்த அழைப்புகள் காட்டப்படுகின்றன.';

  @override
  String get callHistoryEmptyTitle => 'இன்னும் அழைப்புகள் இல்லை.';

  @override
  String get callHistoryEmptyBody => 'அழைப்புகளைப் பெறத் தொடங்க ஆன்லைனுக்கு வாருங்கள்.';

  @override
  String get callHistoryEmptyLink => 'டாஷ்போர்டுக்குச் செல்';

  @override
  String get callHistoryEmptyFilteredTitle => 'இந்த வடிப்பான்களுக்குப் பொருந்தும் அழைப்புகள் இல்லை.';

  @override
  String get callHistoryResetFilters => 'வடிப்பான்களை மீட்டமை';

  @override
  String get callHistoryErrorTitle => 'உங்கள் அழைப்புகளை ஏற்ற முடியவில்லை';

  @override
  String get callHistoryErrorBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get callHistoryRetry => 'மீண்டும் முயல்க';

  @override
  String get callHistoryQuick7 => '7 நாட்கள்';

  @override
  String get callHistoryQuick30 => '30 நாட்கள்';

  @override
  String get callHistoryFrom => 'முதல்';

  @override
  String get callHistoryTo => 'வரை';

  @override
  String get callHistoryApply => 'பயன்படுத்து';

  @override
  String get callHistoryReset => 'மீட்டமை';

  @override
  String get callHistoryDay => 'நாள்';

  @override
  String get callHistoryMonth => 'மாதம்';

  @override
  String get callHistoryYear => 'ஆண்டு';

  @override
  String get callHistoryPickerDone => 'முடிந்தது';

  @override
  String get callHistoryDetailDate => 'தேதி';

  @override
  String get callHistoryDetailDuration => 'கால அளவு';

  @override
  String get callHistoryDetailType => 'அழைப்பு வகை';

  @override
  String get callHistoryDetailStatus => 'நிலை';

  @override
  String get callHistoryTypeVideo => 'வீடியோ';

  @override
  String get callHistoryTypeVoice => 'குரல்';

  @override
  String get callHistoryVideoCall => 'வீடியோ அழைப்பு';

  @override
  String get callHistoryVoiceCall => 'குரல் அழைப்பு';

  @override
  String get callHistoryGross => 'மொத்தம்';

  @override
  String callHistoryCommission(int percent) {
    return 'கமிஷன் ($percent%)';
  }

  @override
  String callHistoryCommissionValue(String amount) {
    return '−$amount';
  }

  @override
  String get callHistoryNet => 'நிகரம்';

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
    return '$minutes நிமி $seconds வி';
  }

  @override
  String callHistoryDurationHm(int hours, int minutes) {
    return '$hours மணி $minutes நிமி';
  }

  @override
  String get inCallMute => 'முடக்கு';

  @override
  String get inCallUnmute => 'மைக்கை இயக்கு';

  @override
  String get inCallMuted => 'முடக்கப்பட்டது';

  @override
  String get inCallEndCall => 'அழைப்பை முடி';

  @override
  String inCallRate(int rate) {
    return '-$rate/நிமி';
  }

  @override
  String get inCallReconnecting => 'மீண்டும் இணைக்கப்படுகிறது…';

  @override
  String get inCallLoading => 'அழைப்பைத் திறக்கிறது';

  @override
  String get inCallLoadFailedTitle => 'அழைப்பைத் திறக்க முடியவில்லை';

  @override
  String get inCallLoadFailedBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get inCallRetry => 'மீண்டும் முயல்க';

  @override
  String get inCallLeave => 'வெளியேறு';

  @override
  String get videoCallStopVideo => 'வீடியோவை நிறுத்து';

  @override
  String get videoCallStartVideo => 'வீடியோவைத் தொடங்கு';

  @override
  String get videoCallChat => 'அரட்டை';

  @override
  String get videoCallFlip => 'திருப்பு';

  @override
  String get videoCallSafety => 'பாதுகாப்பு';

  @override
  String get videoCallSelfPreview => 'உங்கள் கேமரா';

  @override
  String videoCallRemoteCameraOff(String name) {
    return '$name கேமராவை அணைத்தார்';
  }

  @override
  String get videoCallWeakTitle => 'உங்கள் இணைப்பு பலவீனமாக உள்ளது. ஆடியோ மட்டும் பயன்முறைக்கு மாறவா?';

  @override
  String get videoCallSwitchAudio => 'ஆடியோவுக்கு மாறு';

  @override
  String get videoCallKeepVideo => 'வீடியோவைத் தொடர்';

  @override
  String videoCallFaceHiddenTitle(String name) {
    return '$name இன் முகம் தெரியவில்லை';
  }

  @override
  String videoCallFaceHiddenBody(String name) {
    return '$name மீண்டும் தெரியும் வரை வீடியோ மங்கலாக இருக்கும்.';
  }

  @override
  String videoCallOwnFaceHidden(String name) {
    return 'உங்கள் முகம் தெரியவில்லை. நீங்கள் மீண்டும் தெரியும் வரை $name மங்கலான வீடியோவைப் பார்ப்பார்.';
  }

  @override
  String videoCallScreenRecording(String name) {
    return 'திரைப் பதிவு இயக்கத்தில் உள்ளது. $name இன் தனியுரிமையை மதிக்கவும்.';
  }

  @override
  String get videoCallShieldTitle => 'பாதுகாப்பாக இருங்கள்';

  @override
  String get videoCallReportBlock => 'புகாரளி அல்லது தடு';

  @override
  String get videoCallSafetyTips => 'பாதுகாப்புக் குறிப்புகள்';

  @override
  String videoCallChatTitle(String name) {
    return '$name உடன் அரட்டை';
  }

  @override
  String get videoCallChatHint => 'செய்தியைத் தட்டச்சு செய்யவும்';

  @override
  String get videoCallChatSend => 'அனுப்பு';

  @override
  String get videoCallChatClose => 'மூடு';

  @override
  String get videoCallChatError => 'அரட்டையை ஏற்ற முடியவில்லை.';

  @override
  String get videoCallChatRetry => 'மீண்டும் முயல்க';

  @override
  String get videoCallChatSendFailed => 'செய்தி அனுப்பப்படவில்லை. மீண்டும் முயலவும்.';

  @override
  String get voiceCallBluetooth => 'ப்ளூடூத் ஹெட்செட்';

  @override
  String voiceCallHostMuted(String name) {
    return '$name தனது மைக்கை முடக்கினார்';
  }

  @override
  String get lowBalanceBannerRunningLow => 'டைமண்ட்கள் குறைந்து வருகின்றன.';

  @override
  String get lowBalanceBannerAdd => 'சேர்';

  @override
  String lowBalanceBannerEndsIn(String time) {
    return 'டைமண்ட்களைச் சேர்க்காவிட்டால் உங்கள் அழைப்பு $time இல் முடிவடையும்.';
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
  String get paymentSuccessTitle => 'பணம் செலுத்தப்பட்டது';

  @override
  String paymentAmountAdded(String amount) {
    return '+$amount சேர்க்கப்பட்டது';
  }

  @override
  String paymentBonusDiamonds(String bonus) {
    return '$bonus போனஸ் டைமண்ட்கள் அடங்கும்';
  }

  @override
  String get paymentNewBalanceLabel => 'புதிய இருப்பு';

  @override
  String get paymentOrderIdLabel => 'ஆர்டர் ID';

  @override
  String get paymentContinue => 'தொடர்க';

  @override
  String get paymentViewReceipt => 'ரசீதைப் பார்';

  @override
  String get paymentPendingTitle => 'பணம் செலுத்தல் செயலாக்கத்தில்…';

  @override
  String get paymentPendingBody => 'உங்கள் வங்கியின் உறுதிப்படுத்தலுக்காகக் காத்திருக்கிறோம்.';

  @override
  String get paymentCheckStatus => 'நிலையைச் சரிபார்';

  @override
  String get paymentBackToApp => 'ஆப்புக்குத் திரும்பு';

  @override
  String get paymentFailedTitle => 'அந்தப் பணம் செலுத்தல் நடக்கவில்லை.';

  @override
  String get paymentReasonDeclined => 'உங்கள் கார்டு அல்லது கணக்கு பணம் செலுத்தலை நிராகரித்தது.';

  @override
  String get paymentReasonFunds => 'கணக்கில் போதுமான பணம் இல்லை.';

  @override
  String get paymentReasonStore => 'ஸ்டோரில் சிக்கல் ஏற்பட்டது. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get paymentReasonTimeout => 'பணம் செலுத்தலை உறுதிசெய்ய அதிக நேரம் ஆனது.';

  @override
  String get paymentFailureNote =>
      'ஏதேனும் பணம் எடுக்கப்பட்டிருந்தால், அது 5 முதல் 7 வேலை நாட்களில் தானாகத் திரும்பி வரும்.';

  @override
  String get paymentTryAgain => 'மீண்டும் முயல்க';

  @override
  String get paymentChooseAnotherBundle => 'வேறு தொகுப்பைத் தேர்ந்தெடு';

  @override
  String get paymentContactSupport => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get paymentCompactFailedTitle => 'பணம் செலுத்த முடியவில்லை';

  @override
  String get paymentCompactDeclinedBody => 'உங்கள் கார்டு நிராகரிக்கப்பட்டது.';

  @override
  String paymentCompactSuccessBody(String balance) {
    return 'புதிய இருப்பு $balance. தொடர்ந்து பேசுங்கள்!';
  }

  @override
  String get paymentCompactPendingBody => 'உங்கள் வங்கியின் உறுதிப்படுத்தலுக்காகக் காத்திருக்கிறோம்.';

  @override
  String get paymentCompactContinueCall => 'அழைப்பைத் தொடர்';

  @override
  String get paymentCompactBackToCall => 'அழைப்புக்குத் திரும்பு';

  @override
  String get paymentLoading => 'உங்கள் பணம் செலுத்தலைச் சரிபார்க்கிறோம்…';

  @override
  String get paymentLoadErrorTitle => 'இந்தப் பணம் செலுத்தலைச் சரிபார்க்க முடியவில்லை.';

  @override
  String get paymentLoadErrorBody => 'உங்கள் டைமண்ட்கள் பாதுகாப்பாக உள்ளன. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get endedCallEnded => 'அழைப்பு முடிந்தது';

  @override
  String get endedDuration => 'கால அளவு';

  @override
  String get endedSpent => 'செலவு';

  @override
  String get endedGrossEarned => 'மொத்த வருமானம்';

  @override
  String endedCommission(int percent) {
    return 'கமிஷன் ($percent%)';
  }

  @override
  String get endedNetCredited => 'நிகர வரவு';

  @override
  String get endedHowWasCall => 'உங்கள் அழைப்பு எப்படி இருந்தது?';

  @override
  String get endedTagFriendly => 'நட்பானவர்';

  @override
  String get endedTagGreatVoice => 'அருமையான குரல்';

  @override
  String get endedTagPolite => 'பணிவானவர்';

  @override
  String get endedCommentPlaceholder => 'கருத்தைச் சேர் (விருப்பத்தேர்வு)';

  @override
  String get endedAddFriend => 'நண்பராகச் சேர்';

  @override
  String get endedAddedFriend => 'நண்பராகச் சேர்க்கப்பட்டார்';

  @override
  String get endedAddToFavorites => 'பிடித்தவற்றில் சேர்';

  @override
  String get endedInFavorites => 'பிடித்தவற்றில் உள்ளது';

  @override
  String get endedWantToReport => 'ஏதாவது புகாரளிக்க வேண்டுமா?';

  @override
  String get endedReport => 'புகாரளி';

  @override
  String get endedSubmit => 'சமர்ப்பி';

  @override
  String get endedSkip => 'தவிர்';

  @override
  String get endedDone => 'முடிந்தது';

  @override
  String get endedOfflineBanner => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get endedErrorBanner => 'உங்கள் மதிப்பீட்டை அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get endedClose => 'மூடு';

  @override
  String get endedRetry => 'மீண்டும் முயல்க';

  @override
  String get endedLoading => 'உங்கள் அழைப்புச் சுருக்கம் ஏற்றப்படுகிறது…';

  @override
  String get endedLoadErrorTitle => 'இந்த அழைப்பை ஏற்ற முடியவில்லை.';

  @override
  String get endedLoadErrorBody => 'மீண்டும் முயலவும் அல்லது ஆப்புக்குத் திரும்பவும்.';

  @override
  String endedStarLabel(int stars) {
    String _temp0 = intl.Intl.pluralLogic(
      stars,
      locale: localeName,
      other: '$stars நட்சத்திரங்கள்',
      one: '1 நட்சத்திரம்',
    );
    return '$_temp0';
  }

  @override
  String get storeTabTitle => 'வாலட்';

  @override
  String get storePushedTitle => 'ரீசார்ஜ்';

  @override
  String get storeBalanceLabel => 'உங்கள் இருப்பு';

  @override
  String get storeHistory => 'வரலாறு';

  @override
  String get storeChooseBundle => 'தொகுப்பைத் தேர்ந்தெடுக்கவும்';

  @override
  String get storeStarter => 'ஸ்டார்ட்டர்';

  @override
  String storeBonusPercent(int percent) {
    return '+$percent% போனஸ்';
  }

  @override
  String get storeVip => 'VIP';

  @override
  String get storeSecurityNotice => 'கட்டணங்கள் Razorpay மூலம் பாதுகாப்பாகச் செயலாக்கப்படுகின்றன.';

  @override
  String get storeNegativeBalance =>
      'பணத்திருப்பம் காரணமாக உங்கள் இருப்பு பூஜ்ஜியத்திற்குக் கீழ் உள்ளது. தொடர டைமண்ட்களைச் சேர்க்கவும்.';

  @override
  String get storeOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get storeFailedTitle => 'விலைகளை ஏற்ற முடியவில்லை.';

  @override
  String get storeFailedBody => 'மீண்டும் முயலவும்.';

  @override
  String get storeRetry => 'மீண்டும் முயல்க';

  @override
  String get storeProcessing => 'செயலாக்கப்படுகிறது…';

  @override
  String get storePurchaseFailed => 'வாங்குதல் நிறைவடையவில்லை. மீண்டும் முயலவும்.';

  @override
  String storeBundleLabel(String diamonds, String price) {
    return '$price க்கு $diamonds டைமண்ட்கள்';
  }

  @override
  String get storeLoading => 'விலைகள் ஏற்றப்படுகின்றன…';

  @override
  String get txTitle => 'பரிவர்த்தனை வரலாறு';

  @override
  String get txExport => 'என் ரசீதுகளை மின்னஞ்சலில் அனுப்பு';

  @override
  String get txExported => 'ரசீதுகள் உங்கள் மின்னஞ்சலுக்கு அனுப்பப்பட்டன';

  @override
  String get txExportFailed => 'உங்கள் ரசீதுகளை அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get txTabAll => 'அனைத்தும்';

  @override
  String get txTabPurchases => 'வாங்குதல்கள்';

  @override
  String get txFilterAllTypes => 'அனைத்து வகைகளும்';

  @override
  String get txFilterRecharges => 'ரீசார்ஜ்கள்';

  @override
  String get txFilterCalls => 'அழைப்புகள்';

  @override
  String get txFilterChat => 'அரட்டை';

  @override
  String get txFilterAll => 'அனைத்தும்';

  @override
  String get txStatusSuccess => 'வெற்றி';

  @override
  String get txStatusPending => 'நிலுவையில்';

  @override
  String get txStatusFailed => 'தோல்வி';

  @override
  String get txRecharge => 'ரீசார்ஜ்';

  @override
  String txCallWith(String name) {
    return '$name உடன் அழைப்பு';
  }

  @override
  String txChatWith(String name) {
    return '$name உடன் அரட்டை';
  }

  @override
  String txMinutes(String duration) {
    return '$duration நிமி';
  }

  @override
  String txMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count செய்திகள்', one: '1 செய்தி');
    return '$_temp0';
  }

  @override
  String get txDiamonds => 'டைமண்ட்கள்';

  @override
  String get txEmptyTitle => 'இன்னும் பரிவர்த்தனைகள் இல்லை.';

  @override
  String get txEmptyBody => 'ரீசார்ஜ்கள், அழைப்புகள், அரட்டைகள் இங்கே தோன்றும்.';

  @override
  String get txErrorTitle => 'உங்கள் வரலாற்றை ஏற்ற முடியவில்லை.';

  @override
  String get txErrorBody => 'சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get txRetry => 'மீண்டும் முயல்க';

  @override
  String get txLoading => 'உங்கள் பரிவர்த்தனைகள் ஏற்றப்படுகின்றன…';

  @override
  String get txLoadingMore => 'மேலும் ஏற்றப்படுகிறது…';

  @override
  String get txClose => 'மூடு';

  @override
  String get txReceipt => 'ரசீது';

  @override
  String get txPaymentPending => 'பணம் செலுத்தல் நிலுவையில்';

  @override
  String get txCallDetails => 'அழைப்பு விவரங்கள்';

  @override
  String get txBundle => 'தொகுப்பு';

  @override
  String txBundleBonus(String diamonds, String bonus) {
    return '$diamonds + $bonus போனஸ்';
  }

  @override
  String get txAmountPaid => 'செலுத்திய தொகை';

  @override
  String get txPaymentMethod => 'பணம் செலுத்தும் முறை';

  @override
  String get txStatus => 'நிலை';

  @override
  String get txOrderId => 'ஆர்டர் ID';

  @override
  String get txInvoice => 'விலைப்பட்டியல்';

  @override
  String get txDownloadPdf => 'PDF பதிவிறக்கு';

  @override
  String get txPaymentIssue => 'பணம் செலுத்துவதில் சிக்கலா?';

  @override
  String get txCheckStatus => 'நிலையைச் சரிபார்';

  @override
  String get txHost => 'ஹோஸ்ட்';

  @override
  String get txType => 'வகை';

  @override
  String get txVideoCall => 'வீடியோ அழைப்பு';

  @override
  String get txVoiceCall => 'குரல் அழைப்பு';

  @override
  String get txDuration => 'கால அளவு';

  @override
  String get txRate => 'கட்டணம்';

  @override
  String txRateValue(String rate) {
    return '$rate / நிமி';
  }

  @override
  String get txCharged => 'வசூலிக்கப்பட்டது';

  @override
  String get txChargeNote => 'கட்டணம் பற்றிப் புகாரளிக்கும் வசதி விரைவில் வரும்.';

  @override
  String txRowLabel(String title, String amount, String time) {
    return '$title, $amount டைமண்ட்கள், $time';
  }

  @override
  String get lowBalanceRunningLow => 'டைமண்ட்கள் குறைந்து வருகின்றன.';

  @override
  String get lowBalanceAdd => 'சேர்';

  @override
  String lowBalanceGrace(String time) {
    return 'இருப்பு 0. டைமண்ட்களைச் சேர்க்காவிட்டால் உங்கள் அழைப்பு $time இல் முடிவடையும்.';
  }

  @override
  String get lowBalanceTitle => 'தொடர்ந்து பேச டைமண்ட்களைச் சேர்க்கவும்';

  @override
  String lowBalanceMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'உங்களுக்குச் சுமார் $minutes நிமிடங்கள் உள்ளன.',
      one: 'உங்களுக்குச் சுமார் 1 நிமிடம் உள்ளது.',
      zero: 'உங்களுக்கு ஒரு நிமிடத்திற்கும் குறைவாக உள்ளது.',
    );
    return '$_temp0';
  }

  @override
  String get lowBalanceFailed => 'அந்தப் பணம் செலுத்தல் நடக்கவில்லை. மீண்டும் முயலவும்.';

  @override
  String get lowBalanceSeeAll => 'அனைத்துத் தொகுப்புகளையும் பார்';

  @override
  String lowBalanceAdded(String diamonds) {
    return '+$diamonds டைமண்ட்கள் சேர்க்கப்பட்டன';
  }

  @override
  String get inCallSafety => 'பாதுகாப்பு';

  @override
  String get inCallStopVideo => 'வீடியோவை நிறுத்து';

  @override
  String get inCallStartVideo => 'வீடியோவைத் தொடங்கு';

  @override
  String get inCallChat => 'அரட்டை';

  @override
  String get inCallFlip => 'திருப்பு';

  @override
  String get inCallSpeaker => 'ஸ்பீக்கர்';

  @override
  String inCallRemoteCameraOff(String name) {
    return '$name கேமராவை அணைத்தார்';
  }

  @override
  String get inCallWeakTitle => 'உங்கள் இணைப்பு பலவீனமாக உள்ளது. வீடியோ சிறிது நேரம் உறையலாம்.';

  @override
  String get inCallWeakOk => 'சரி';

  @override
  String inCallRecording(String name) {
    return 'திரைப் பதிவு இயக்கத்தில் உள்ளது. $name இன் தனியுரிமையை மதிக்கவும்.';
  }

  @override
  String inCallOwnFaceHidden(String name) {
    return 'உங்கள் முகம் தெரியவில்லை. நீங்கள் மீண்டும் தெரியும் வரை $name மங்கலான வீடியோவைப் பார்ப்பார்.';
  }

  @override
  String inCallFaceHiddenTitle(String name) {
    return '$name இன் முகம் தெரியவில்லை';
  }

  @override
  String inCallFaceHiddenBody(String name) {
    return '$name மீண்டும் தெரியும் வரை வீடியோ மங்கலாக இருக்கும்.';
  }

  @override
  String get inCallStaySafe => 'பாதுகாப்பாக இருங்கள்';

  @override
  String get inCallReportBlock => 'புகாரளி அல்லது தடு';

  @override
  String get inCallSafetyTips => 'பாதுகாப்புக் குறிப்புகள்';

  @override
  String inCallChatWith(String name) {
    return '$name உடன் அரட்டை';
  }

  @override
  String get inCallTypeMessage => 'செய்தியைத் தட்டச்சு செய்யவும்';

  @override
  String get inCallSend => 'அனுப்பு';

  @override
  String get inCallClose => 'மூடு';

  @override
  String inCallHostMuted(String name) {
    return '$name தனது மைக்கை முடக்கினார்';
  }

  @override
  String get inCallBluetooth => 'ப்ளூடூத் ஹெட்செட்';

  @override
  String get inCallBrand => 'Dilki';

  @override
  String get inCallEnding => 'அழைப்பு முடிக்கப்படுகிறது…';

  @override
  String inCallGrace(String time) {
    return 'டைமண்ட்களைச் சேர்க்காவிட்டால் உங்கள் அழைப்பு $time இல் முடிவடையும்.';
  }

  @override
  String get hostProfileTitle => 'என் சுயவிவரம்';

  @override
  String get hostProfileSave => 'சேமி';

  @override
  String get hostProfileSaved => 'சேமிக்கப்பட்டது';

  @override
  String get hostProfileSaveError => 'உங்கள் மாற்றங்களைச் சேமிக்க முடியவில்லை. சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get hostProfileGreeting => 'வாழ்த்து';

  @override
  String get hostProfileGreetingHint => 'அழைப்பவர்களுக்கு வணக்கம் சொல்லுங்கள்';

  @override
  String get hostProfileLimit => 'இதுவே வரம்பு';

  @override
  String get hostProfileLanguages => 'மொழிகள்';

  @override
  String get hostProfileEdit => 'திருத்து';

  @override
  String get hostProfileAddCover => 'அட்டைப் புகைப்படம் சேர்';

  @override
  String get hostProfileChange => 'மாற்று';

  @override
  String hostProfileUploading(int percent) {
    return 'பதிவேற்றுகிறது… $percent%';
  }

  @override
  String get hostProfileUnderReview => 'மதிப்பாய்வில்';

  @override
  String get hostProfileCoverRejected => 'இந்தப் புகைப்படத்தைப் பயன்படுத்த முடியாது.';

  @override
  String get hostProfileCoverRejectedHint => 'வேறொன்றை முயலவும்.';

  @override
  String get hostProfileAccountSettings => 'கணக்கு அமைப்புகள்';

  @override
  String get hostProfileSwitchUser => 'பயனர் காட்சிக்கு மாறு';

  @override
  String get hostProfileUnsavedTitle => 'உங்கள் மாற்றங்களைச் சேமிக்கவா?';

  @override
  String get hostProfileUnsavedBody => 'உங்கள் சுயவிவரத்தைத் திருத்தியுள்ளீர்கள். வெளியேறும் முன் சேமிக்கவா?';

  @override
  String get hostProfileDiscard => 'நிராகரி';

  @override
  String get hostProfileLoadError => 'உங்கள் சுயவிவரத்தை ஏற்ற முடியவில்லை.';

  @override
  String get hostProfileRetry => 'மீண்டும் முயல்க';

  @override
  String get blockedTitle => 'தடுக்கப்பட்ட பயனர்கள்';

  @override
  String blockedSince(String date) {
    return '$date அன்று தடுக்கப்பட்டது';
  }

  @override
  String get blockedUnblock => 'தடையை நீக்கு';

  @override
  String blockedUnblockLabel(String name) {
    return '$name இன் தடையை நீக்கு';
  }

  @override
  String get blockedNote =>
      'தடுக்கப்பட்டவர்கள் உங்களை அழைக்கவோ செய்தி அனுப்பவோ முடியாது, அவர்களை ஆப்பில் நீங்கள் பார்க்க மாட்டீர்கள்.';

  @override
  String get blockedEmptyTitle => 'நீங்கள் யாரையும் தடுக்கவில்லை.';

  @override
  String get blockedEmptyBody => 'நீங்கள் தடுப்பவர்கள் இங்கே தோன்றுவார்கள்.';

  @override
  String get blockedErrorTitle => 'இந்தப் பட்டியலை ஏற்ற முடியவில்லை.';

  @override
  String get blockedErrorBody => 'சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get blockedOfflineTitle => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்.';

  @override
  String get blockedOfflineBody => 'நீங்கள் யாரைத் தடுத்துள்ளீர்கள் என்பதைப் பார்க்க இணையத்துடன் இணையுங்கள்.';

  @override
  String get blockedRetry => 'மீண்டும் முயல்க';

  @override
  String get blockedLoading => 'தடுக்கப்பட்ட பயனர்கள் ஏற்றப்படுகிறார்கள்';

  @override
  String blockedConfirmTitle(String name) {
    return '$name இன் தடையை நீக்கவா?';
  }

  @override
  String get blockedConfirmBody =>
      'அவர்கள் மீண்டும் உங்கள் சுயவிவரத்தைப் பார்க்கவும், உங்களை அழைக்கவும், செய்தி அனுப்பவும் முடியும்.';

  @override
  String get blockedCancel => 'ரத்துசெய்';

  @override
  String blockedDone(String name) {
    return '$name இன் தடை நீக்கப்பட்டது';
  }

  @override
  String blockedFailed(String name) {
    return '$name இன் தடையை நீக்க முடியவில்லை. மீண்டும் முயலவும்.';
  }

  @override
  String blockedFailedOffline(String name) {
    return 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். $name இன் தடையை நீக்க இணையுங்கள்.';
  }

  @override
  String get safetyTitle => 'பாதுகாப்பு மையம்';

  @override
  String get safetyHeroTitle => 'உங்கள் பாதுகாப்பே முதன்மை';

  @override
  String get safetyHeroBody => 'குறிப்புகள், கருவிகள், ஏதாவது தவறு நடந்தால் உதவி.';

  @override
  String get safetyTipsLabel => 'பாதுகாப்புக் குறிப்புகள்';

  @override
  String get safetyTipPrivateTitle => 'தனிப்பட்ட விவரங்களை ரகசியமாக வையுங்கள்';

  @override
  String get safetyTipPrivateBody => 'உங்கள் தொலைபேசி எண், முகவரி, OTP அல்லது வங்கி விவரங்களை ஒருபோதும் பகிர வேண்டாம்.';

  @override
  String get safetyTipMoneyTitle => 'ஒருபோதும் பணம் அனுப்ப வேண்டாம்';

  @override
  String get safetyTipMoneyBody =>
      'Dilki ஊழியர்களும் ஹோஸ்ட்களும் உங்களிடம் ஒருபோதும் பணமோ பரிசு அட்டையோ கேட்க மாட்டார்கள்.';

  @override
  String get safetyTipStayTitle => 'Dilki இலேயே இருங்கள்';

  @override
  String get safetyTipStayBody => 'வேறு ஆப்களுக்குச் செல்ல வேண்டாம். இங்கே மட்டுமே உங்களைப் பாதுகாக்க முடியும்.';

  @override
  String get safetyTipScamsTitle => 'மோசடிகளைக் கண்டறியுங்கள்';

  @override
  String get safetyTipScamsBody =>
      'இணைப்புகள், அவசரக் கோரிக்கைகள், நம்ப முடியாத அளவுக்கு நல்ல சலுகைகள் குறித்து கவனமாக இருங்கள்.';

  @override
  String get safetyProtectLabel => 'நாங்கள் உங்களை எப்படிப் பாதுகாக்கிறோம்';

  @override
  String get safetyProtectVerifiedTitle => 'சரிபார்க்கப்பட்ட ஹோஸ்ட்கள்';

  @override
  String get safetyProtectVerifiedBody =>
      'ஒவ்வொரு ஹோஸ்ட்டும் அழைப்புகளை ஏற்கும் முன் வீடியோ சரிபார்ப்பில் தேர்ச்சி பெறுகிறார்.';

  @override
  String get safetyProtectContactTitle => 'தொடர்பு விவரங்கள் மறைக்கப்படும்';

  @override
  String get safetyProtectContactBody => 'அரட்டையில் உள்ள தொலைபேசி எண்களும் மின்னஞ்சல்களும் தானாக மறைக்கப்படும்.';

  @override
  String get safetyProtectModeratedTitle => 'அழைப்புகள் கண்காணிக்கப்படுகின்றன';

  @override
  String get safetyProtectModeratedBody => 'எங்கள் விதிகளை மீறும் அழைப்புகளை மங்கலாக்கி முடிக்கிறோம்.';

  @override
  String get safetyReportLabel => 'புகாரளி மற்றும் தடு';

  @override
  String get safetyHowToReport => 'ஒருவரைப் பற்றி எப்படிப் புகாரளிப்பது';

  @override
  String get safetyBlockedUsers => 'தடுக்கப்பட்ட பயனர்கள்';

  @override
  String get safetyGuidelines => 'சமூக வழிகாட்டுதல்கள்';

  @override
  String safetyEmergencyLabel(String region) {
    return 'அவசர உதவி ($region)';
  }

  @override
  String safetyCallHelpline(String label, String number) {
    return '$label ஐ அழை, $number';
  }

  @override
  String get safetyAdultsOnly => 'Dilki 18+ வயதுவந்தோருக்கு மட்டுமே.';

  @override
  String get safetyHelplinesLoading => 'உதவி எண்கள் ஏற்றப்படுகின்றன';

  @override
  String get safetyHelplinesError => 'உதவி எண்களை ஏற்ற முடியவில்லை.';

  @override
  String get safetyHelplinesOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உதவி எண்களை ஏற்ற இணையுங்கள்.';

  @override
  String get safetyRetry => 'மீண்டும் முயல்க';

  @override
  String get safetyReportEmergency => 'அவசரநிலையைப் புகாரளி';

  @override
  String get safetyDangerTitle => 'நீங்கள் இப்போது ஆபத்தில் உள்ளீர்களா?';

  @override
  String safetyDangerBody(String number) {
    return 'முதலில் $number ஐ அழையுங்கள். பிறகு என்ன நடந்தது என்று எங்களிடம் சொல்லுங்கள், எங்கள் பாதுகாப்புக் குழு உடனே நடவடிக்கை எடுக்கும்.';
  }

  @override
  String get safetyDangerBodyNoNumber =>
      'முதலில் உங்கள் உள்ளூர் அவசர எண்ணை அழையுங்கள். பிறகு என்ன நடந்தது என்று எங்களிடம் சொல்லுங்கள், எங்கள் பாதுகாப்புக் குழு உடனே நடவடிக்கை எடுக்கும்.';

  @override
  String safetyCallNumber(String number) {
    return '$number ஐ அழை';
  }

  @override
  String get safetyReportToDilki => 'Dilki இடம் புகாரளி';

  @override
  String get safetyCancel => 'ரத்துசெய்';

  @override
  String get safetyEmergencyLabelPlain => 'அவசர உதவி';

  @override
  String safetyAdultsOnlyWithNote(String note) {
    return 'Dilki 18+ வயதுவந்தோருக்கு மட்டுமே. $note';
  }

  @override
  String get notifPrefsTitle => 'அறிவிப்புகள்';

  @override
  String get notifPrefsOsOff => 'இந்தத் தொலைபேசியில் Dilki அறிவிப்புகள் முடக்கப்பட்டுள்ளன.';

  @override
  String get notifPrefsOpenSettings => 'அமைப்புகளைத் திற';

  @override
  String get notifPrefsOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். இப்போது மாற்றங்களைச் சேமிக்க முடியாது.';

  @override
  String get notifPrefsGroupFavourites => 'பிடித்த ஹோஸ்ட்கள்';

  @override
  String get notifPrefsGroupHost => 'ஹோஸ்ட் விழிப்பூட்டல்கள்';

  @override
  String get notifPrefsGroupOther => 'மற்றவை';

  @override
  String get notifPrefsPresence => 'ஆன்லைன் விழிப்பூட்டல்கள்';

  @override
  String get notifPrefsPresenceSub => 'பிடித்த ஹோஸ்ட் ஆன்லைனுக்கு வரும்போது';

  @override
  String get notifPrefsIncomingCalls => 'உள்வரும் அழைப்புகள்';

  @override
  String get notifPrefsChatMessages => 'அரட்டைச் செய்திகள்';

  @override
  String get notifPrefsChatRequests => 'அரட்டைக் கோரிக்கைகள்';

  @override
  String get notifPrefsPayoutsKyc => 'பணப்பரிமாற்றம் & KYC';

  @override
  String get notifPrefsOffers => 'சலுகைகள் & விளம்பரங்கள்';

  @override
  String get notifPrefsPayments => 'பணம் செலுத்தல் & வாலட்';

  @override
  String get notifPrefsAccountSafety => 'கணக்கு & பாதுகாப்பு';

  @override
  String get notifPrefsLockOnline => 'நீங்கள் ஆன்லைனில் இருக்கும்போது முடக்க முடியாது';

  @override
  String get notifPrefsLockSecurity => 'உங்கள் பாதுகாப்புக்காக எப்போதும் இயக்கத்தில்';

  @override
  String get notifPrefsLocked => 'பூட்டப்பட்டது';

  @override
  String get notifPrefsSaving => 'சேமிக்கப்படுகிறது';

  @override
  String get notifPrefsFreqAll => 'அனைத்து விழிப்பூட்டல்களும்';

  @override
  String get notifPrefsFreqDaily => 'நாளுக்கு அதிகபட்சம் 1';

  @override
  String get notifPrefsQuietSection => 'அமைதி நேரம்';

  @override
  String get notifPrefsQuietRow => 'அமைதி நேரம்';

  @override
  String notifPrefsQuietOn(String from, String to) {
    return '$from – $to · ஆன்லைன் விழிப்பூட்டல்கள், விளம்பரங்கள்';
  }

  @override
  String get notifPrefsQuietOff => 'முடக்கம்';

  @override
  String get notifPrefsQuietTitle => 'அமைதி நேரம்';

  @override
  String get notifPrefsQuietBody => 'இந்த நேரங்களில் ஆன்லைன் அல்லது விளம்பர விழிப்பூட்டல்கள் வராது.';

  @override
  String get notifPrefsQuietFrom => 'முதல்';

  @override
  String get notifPrefsQuietTo => 'வரை';

  @override
  String get notifPrefsQuietPick => 'தேர்ந்தெடு';

  @override
  String get notifPrefsQuietSave => 'சேமி';

  @override
  String get notifPrefsQuietTurnOff => 'அமைதி நேரத்தை அணை';

  @override
  String get notifPrefsQuietSameTime => 'வேறு முடிவு நேரத்தைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get notifPrefsQuietDone => 'முடிந்தது';

  @override
  String get notifPrefsQuietHour => 'மணி';

  @override
  String get notifPrefsQuietMinute => 'நிமிடம்';

  @override
  String get notifPrefsSaveFailed => 'சேமிக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get notifPrefsLoading => 'அறிவிப்பு அமைப்புகள் ஏற்றப்படுகின்றன';

  @override
  String get notifPrefsErrorTitle => 'உங்கள் அமைப்புகளை ஏற்ற முடியவில்லை.';

  @override
  String get notifPrefsErrorBody => 'சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get notifPrefsOfflineTitle => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்.';

  @override
  String get notifPrefsOfflineBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get notifPrefsRetry => 'மீண்டும் முயல்க';

  @override
  String get aboutTitle => 'Dilki பற்றி';

  @override
  String get aboutAppName => 'Dilki';

  @override
  String aboutVersion(String version) {
    return 'பதிப்பு $version';
  }

  @override
  String aboutVersionBuild(String version, String build) {
    return 'பதிப்பு $version (பில்ட் $build)';
  }

  @override
  String get aboutCheckUpdate => 'புதுப்பிப்பைச் சரிபார்';

  @override
  String get aboutChecking => 'புதுப்பிப்புகளைச் சரிபார்க்கிறது';

  @override
  String aboutUpdateAvailable(String version) {
    return 'புதுப்பிப்பு உள்ளது · $version';
  }

  @override
  String get aboutLatest => 'நீங்கள் சமீபத்திய பதிப்பில் உள்ளீர்கள்';

  @override
  String get aboutCheckFailed => 'புதுப்பிப்புகளைச் சரிபார்க்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get aboutSectionLegal => 'சட்டத் தகவல்';

  @override
  String get aboutSectionMore => 'மேலும்';

  @override
  String get aboutSectionCompany => 'நிறுவனம்';

  @override
  String get aboutLicences => 'திறந்த மூல உரிமங்கள்';

  @override
  String get aboutRate => 'Dilki ஐ மதிப்பிடு';

  @override
  String get aboutCopyDiagnostic => 'கண்டறிதல் ID ஐ நகலெடு';

  @override
  String get aboutDiagnosticCopied => 'கண்டறிதல் ID நகலெடுக்கப்பட்டது';

  @override
  String get aboutDiagnosticFailed => 'கண்டறிதல் ID ஐ நகலெடுக்க முடியவில்லை.';

  @override
  String get aboutCompany => 'நிறுவனம்';

  @override
  String get aboutGrievance => 'குறைதீர்ப்பு அதிகாரி';

  @override
  String get aboutSupport => 'ஆதரவு';

  @override
  String get aboutLoading => 'ஆப் தகவல் ஏற்றப்படுகிறது';

  @override
  String get aboutErrorTitle => 'இந்தப் பக்கத்தை ஏற்ற முடியவில்லை.';

  @override
  String get aboutErrorBody => 'சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get aboutOfflineTitle => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்.';

  @override
  String get aboutOfflineBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get aboutRetry => 'மீண்டும் முயல்க';

  @override
  String get helpTitle => 'உதவி & ஆதரவு';

  @override
  String get helpSearchHint => 'உதவிக் கட்டுரைகளைத் தேடு';

  @override
  String get helpBrowse => 'தலைப்பு வாரியாகப் பார்';

  @override
  String get helpTopQuestions => 'முக்கியக் கேள்விகள்';

  @override
  String helpResults(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '\"$query\" க்கு $count முடிவுகள்',
      one: '\"$query\" க்கு 1 முடிவு',
    );
    return '$_temp0';
  }

  @override
  String get helpNoResultsTitle => 'கட்டுரைகள் எதுவும் கிடைக்கவில்லை.';

  @override
  String get helpNoResultsBody => 'வேறு சொற்களை முயலவும், அல்லது ஆதரவைத் தொடர்புகொள்ளவும்.';

  @override
  String get helpWasHelpful => 'இது உதவியாக இருந்ததா?';

  @override
  String get helpYes => 'ஆம்';

  @override
  String get helpNo => 'இல்லை';

  @override
  String get helpThanks => 'உங்கள் கருத்துக்கு நன்றி';

  @override
  String get helpContact => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get helpOfflineCached => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். சேமித்த கட்டுரைகள் காட்டப்படுகின்றன.';

  @override
  String get helpLoading => 'உதவிக் கட்டுரைகள் ஏற்றப்படுகின்றன';

  @override
  String get helpErrorTitle => 'உதவிக் கட்டுரைகளை ஏற்ற முடியவில்லை.';

  @override
  String get helpErrorBody => 'சிறிது நேரத்தில் மீண்டும் முயலவும்.';

  @override
  String get helpOfflineTitle => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்.';

  @override
  String get helpOfflineBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get helpRetry => 'மீண்டும் முயல்க';

  @override
  String get hostWalletTitle => 'வருமானம்';

  @override
  String get hostWalletAvailable => 'திரும்பப் பெறக் கிடைப்பது';

  @override
  String hostWalletEstimate(String amount) {
    return '≈ $amount மதிப்பீடு';
  }

  @override
  String hostWalletAvailableLabel(String amount) {
    return 'திரும்பப் பெறக் கிடைப்பது: $amount டைமண்ட்கள்';
  }

  @override
  String get hostWalletKycVerified => 'KYC சரிபார்க்கப்பட்டது';

  @override
  String get hostWalletKycPending => 'KYC நிலுவையில்';

  @override
  String get hostWalletKycActionNeeded => 'KYC நடவடிக்கை தேவை';

  @override
  String get hostWalletLifetime => 'மொத்த வருமானம்';

  @override
  String get hostWalletCommission => 'கமிஷன்';

  @override
  String hostWalletPercent(int percent) {
    return '$percent%';
  }

  @override
  String get hostWalletCommissionInfo => 'வருமானம் எப்படிச் செயல்படுகிறது';

  @override
  String get hostWalletPending => 'நிலுவையில் உள்ள பணப்பரிமாற்றங்கள்';

  @override
  String get hostWalletHistory => 'திரும்பப் பெறுதல் வரலாறு';

  @override
  String get hostWalletMethod => 'பணம் பெறும் முறை';

  @override
  String get hostWalletMethodAdd => 'சேர்';

  @override
  String hostWalletMethodMasked(String type, String last4) {
    return '$type ••• $last4';
  }

  @override
  String get hostWalletTypeUpi => 'UPI';

  @override
  String get hostWalletTypeBank => 'வங்கி';

  @override
  String get hostWalletTypePaypal => 'PayPal';

  @override
  String get hostWalletTypeLocalWallet => 'வாலட்';

  @override
  String get hostWalletKycRow => 'KYC நிலை';

  @override
  String get hostWalletKycValueVerified => 'சரிபார்க்கப்பட்டது';

  @override
  String get hostWalletKycValuePending => 'நிலுவையில்';

  @override
  String get hostWalletKycValueActionNeeded => 'நடவடிக்கை தேவை';

  @override
  String get hostWalletCashOut => 'பணம் எடுக்கக் கோரு';

  @override
  String get hostWalletAddMethod => 'பணம் பெறும் முறையைச் சேர்';

  @override
  String get hostWalletKycNote => 'பணம் எடுக்க KYC-ஐ முடிக்கவும்.';

  @override
  String hostWalletMinimumNote(String amount) {
    return 'குறைந்தபட்சம் $amount டைமண்ட்கள் இருந்தால்தான் பணம் எடுக்க முடியும்.';
  }

  @override
  String get hostWalletOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get hostWalletLoading => 'உங்கள் வருமானம் ஏற்றப்படுகிறது';

  @override
  String get hostWalletFailedTitle => 'உங்கள் வருமானத்தை ஏற்ற முடியவில்லை.';

  @override
  String get hostWalletFailedBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get hostWalletRetry => 'மீண்டும் முயல்க';

  @override
  String get hostWalletSheetTitle => 'வருமானம் எப்படிச் செயல்படுகிறது';

  @override
  String hostWalletSheetBody(int keep, int fee) {
    return 'அழைப்பவர்கள் செலவிடுவதில் $keep% உங்களுக்குக் கிடைக்கும். ஆப், பணம் செலுத்தல்கள் மற்றும் பாதுகாப்பை நடத்த Dilki $fee% எடுத்துக்கொள்கிறது.';
  }

  @override
  String get hostWalletSheetSpends => 'அழைப்பவர் செலவிடுவது';

  @override
  String hostWalletSheetCommission(int percent) {
    return 'கமிஷன் ($percent%)';
  }

  @override
  String get hostWalletSheetEarn => 'உங்கள் வருமானம்';

  @override
  String hostWalletSheetMinus(String amount) {
    return '−$amount';
  }

  @override
  String get payoutSetupTitle => 'பணம் பெறும் முறை';

  @override
  String get payoutSetupQuestion => 'உங்கள் பணத்தை எங்கே அனுப்ப வேண்டும்?';

  @override
  String get payoutSetupUpi => 'UPI';

  @override
  String get payoutSetupUpiDescription => 'எந்த UPI ID-க்கும் உடனடியாக';

  @override
  String get payoutSetupBank => 'வங்கிப் பரிமாற்றம்';

  @override
  String get payoutSetupBankDescription => 'IFSC + கணக்கு எண்';

  @override
  String get payoutSetupPaypal => 'PayPal';

  @override
  String get payoutSetupPaypalDescription => 'இந்தியாவுக்கு வெளியே உள்ள ஹோஸ்ட்களுக்கு';

  @override
  String get payoutSetupLocalWallet => 'லோக்கல் வாலட்';

  @override
  String get payoutSetupLocalWalletDescription => 'Paytm, PhonePe மற்றும் பிற';

  @override
  String get payoutSetupContinue => 'தொடர்க';

  @override
  String get payoutSetupUnavailable => 'இந்தப் பணம் பெறும் முறை இன்னும் கிடைக்கவில்லை.';

  @override
  String payoutSetupCooldown(String changed, String after) {
    return '$changed அன்று உங்கள் பணம் பெறும் விவரங்களை மாற்றினீர்கள். $after முதல் மீண்டும் பணம் எடுக்கலாம்.';
  }

  @override
  String get payoutSetupCooldownToast =>
      'சமீபத்தில் உங்கள் பணம் பெறும் விவரங்களை மாற்றினீர்கள். பிறகு மீண்டும் முயலவும்.';

  @override
  String get payoutSetupUpiTitle => 'UPI விவரங்கள்';

  @override
  String get payoutSetupBankTitle => 'வங்கிப் பரிமாற்ற விவரங்கள்';

  @override
  String get payoutSetupNameLabel => 'கணக்கு வைத்திருப்பவரின் பெயர்';

  @override
  String get payoutSetupUpiLabel => 'UPI ID';

  @override
  String get payoutSetupUpiHint => 'name@bank';

  @override
  String get payoutSetupAccountLabel => 'கணக்கு எண்';

  @override
  String payoutSetupAccountMasked(String last4) {
    return '$last4 இல் முடியும் கணக்கு எண்';
  }

  @override
  String get payoutSetupIfscLabel => 'IFSC குறியீடு';

  @override
  String get payoutSetupPanLabel => 'PAN';

  @override
  String get payoutSetupNameError => 'உங்கள் கணக்கில் உள்ள பெயரை உள்ளிடவும்.';

  @override
  String get payoutSetupUpiError => 'name@bank போன்ற UPI ID-ஐ உள்ளிடவும்.';

  @override
  String get payoutSetupAccountError => '9 முதல் 18 இலக்கங்கள் கொண்ட சரியான கணக்கு எண்ணை உள்ளிடவும்.';

  @override
  String get payoutSetupIfscError => 'HDFC0001234 போன்ற 11 எழுத்துகள் கொண்ட சரியான IFSC-ஐ உள்ளிடவும்.';

  @override
  String get payoutSetupPanError => 'ABCDE1234F போன்ற 10 எழுத்துகள் கொண்ட சரியான PAN-ஐ உள்ளிடவும்.';

  @override
  String get payoutSetupNote =>
      'உங்கள் விவரங்கள் என்க்ரிப்ட் செய்யப்பட்டுள்ளன. பெயர் உங்கள் PAN உடன் பொருந்துகிறதா என்று சரிபார்க்கிறோம்.';

  @override
  String get payoutSetupSubmit => 'சமர்ப்பி';

  @override
  String get payoutSetupSaveFailed => 'உங்கள் பணம் பெறும் முறையைச் சேமிக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get payoutSetupOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get payoutSetupLoading => 'உங்கள் பணம் பெறும் முறை ஏற்றப்படுகிறது';

  @override
  String get payoutSetupFailedTitle => 'உங்கள் பணம் பெறும் முறையை ஏற்ற முடியவில்லை.';

  @override
  String get payoutSetupFailedBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get payoutSetupRetry => 'மீண்டும் முயல்க';

  @override
  String get kycTitle => 'KYC நிலை';

  @override
  String get kycStepIdentity => 'அடையாளம்';

  @override
  String get kycStepPayout => 'வங்கி / UPI';

  @override
  String get kycStepReview => 'மதிப்பாய்வு';

  @override
  String kycStepState(String step, int number, String state) {
    return '$step, படி $number / 3, $state';
  }

  @override
  String get kycStepTodo => 'தொடங்கப்படவில்லை';

  @override
  String get kycStepCurrent => 'நடைபெறுகிறது';

  @override
  String get kycStepDone => 'முடிந்தது';

  @override
  String get kycStepFailed => 'தோல்வி';

  @override
  String get kycPillNotStarted => 'தொடங்கவில்லை';

  @override
  String get kycPillInReview => 'மதிப்பாய்வில்';

  @override
  String get kycPillVerified => 'சரிபார்க்கப்பட்டது';

  @override
  String get kycPillRejected => 'நிராகரிக்கப்பட்டது';

  @override
  String get kycNotStartedTitle => 'பணம் பெற சரிபார்க்கவும்';

  @override
  String get kycNotStartedBody =>
      'உங்கள் பான் மற்றும் பணப்பரிமாற்ற விவரங்களைச் சேர்த்து, சரிபார்ப்புக்காக அடையாள ஆவணத்தைப் பதிவேற்றவும்.';

  @override
  String get kycInReviewTitle => 'உங்கள் விவரங்களைச் சரிபார்க்கிறோம்';

  @override
  String get kycInReviewBody => 'எங்கள் ஆய்வுக் குழு உங்கள் விவரங்களைச் சரிபார்க்கிறது.';

  @override
  String get kycVerifiedTitle => 'கேஒய்சி சரிபார்க்கப்பட்டது';

  @override
  String get kycVerifiedBody => 'உங்கள் அடையாள விவரங்கள் அங்கீகரிக்கப்பட்டன.';

  @override
  String get kycManualTitle => 'எங்கள் குழு இதை மதிப்பாய்வு செய்யும்';

  @override
  String get kycManualBody =>
      'அடையாள ஆவணம் மற்றும் பண விவரங்களை ஒருவர் மதிப்பாய்வு செய்ய வேண்டும். தானியங்கி வங்கி அல்லது PAN சரிபார்ப்புக்கான உறுதி இல்லை.';

  @override
  String get kycRejectedNameTitle => 'பெயர்கள் பொருந்தவில்லை';

  @override
  String get kycRejectedNameBody => 'உங்கள் வங்கிக் கணக்கில் உள்ள பெயர் உங்கள் PAN இல் உள்ள பெயருடன் பொருந்த வேண்டும்.';

  @override
  String get kycRejectedPanTitle => 'உங்கள் PAN-ஐச் சரிபார்க்க முடியவில்லை';

  @override
  String get kycRejectedPanBody => 'PAN தவறானது அல்லது செயலில் இல்லை. அதைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get kycRejectedBankTitle => 'உங்கள் கணக்கைச் சரிபார்க்க முடியவில்லை';

  @override
  String get kycRejectedBankBody =>
      'உங்கள் கணக்கிற்கு அனுப்பிய சோதனை வைப்புத் தொகை தோல்வியடைந்தது. கணக்கு எண் மற்றும் IFSC-ஐச் சரிபார்க்கவும்.';

  @override
  String get kycRejectedDocumentTitle => 'உங்கள் ஆவணத்தைப் புதுப்பிக்கவும்';

  @override
  String get kycRejectedDocumentBody => 'ஆவணப் படம் தெளிவாக இல்லை. தெளிவான, முழுமையான படத்தைப் பதிவேற்றவும்.';

  @override
  String get kycRejectedAgeTitle => 'உங்களுக்கு 18 வயது அல்லது அதற்கு மேல் இருக்க வேண்டும்';

  @override
  String get kycRejectedAgeBody =>
      'ஹோஸ்ட்கள் வயது வந்தவர்களாக இருக்க வேண்டும். இது தவறு என்றால் ஆதரவைத் தொடர்புகொள்ளவும்.';

  @override
  String get kycDetails => 'உங்கள் விவரங்கள்';

  @override
  String get kycDetailPan => 'PAN';

  @override
  String get kycDetailName => 'பெயர்';

  @override
  String get kycDetailPayout => 'பணப்பரிமாற்றம்';

  @override
  String get kycTimeline => 'காலவரிசை';

  @override
  String get kycEventSubmitted => 'விவரங்கள் சமர்ப்பிக்கப்பட்டன';

  @override
  String get kycEventPanVerified => 'PAN சரிபார்க்கப்பட்டது';

  @override
  String get kycEventBankCheck => 'வங்கிச் சரிபார்ப்பு';

  @override
  String get kycEventApproved => 'அங்கீகரிக்கப்பட்டது';

  @override
  String get kycEventInReview => 'மதிப்பாய்வில்';

  @override
  String get kycEventNow => 'இப்போது';

  @override
  String get kycComplete => 'KYC ஐ முடி';

  @override
  String get kycReupload => 'விவரங்களை மீண்டும் பதிவேற்று';

  @override
  String get kycCashOut => 'பணம் எடுக்கக் கோரு';

  @override
  String get kycContactSupport => 'ஆதரவைத் தொடர்புகொள்';

  @override
  String get kycActionFailed => 'தொடர முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get kycDocumentUnavailable =>
      'கேமராவைத் திறக்க முடியவில்லை. அமைப்புகளில் கேமரா அனுமதியை வழங்கி, மீண்டும் முயலவும்.';

  @override
  String get kycOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get kycLoading => 'உங்கள் KYC நிலை ஏற்றப்படுகிறது';

  @override
  String get kycFailedTitle => 'உங்கள் KYC நிலையை ஏற்ற முடியவில்லை.';

  @override
  String get kycFailedBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get kycRetry => 'மீண்டும் முயல்க';

  @override
  String get withdrawTitle => 'பணம் எடு';

  @override
  String get withdrawAmountLabel => 'ரூபாயில் தொகை';

  @override
  String withdrawAvailable(String amount) {
    return '$amount உள்ளது';
  }

  @override
  String get withdrawAmountHint => '0';

  @override
  String get withdrawAmountField => 'டைமண்ட்களில் தொகை';

  @override
  String get withdrawMax => 'அதிகபட்சம்';

  @override
  String get withdrawMaxLabel => 'கிடைக்கும் அனைத்தையும் திரும்பப் பெறு';

  @override
  String withdrawBelowMinimum(String amount) {
    return 'குறைந்தபட்சப் பணமெடுப்பு $amount.';
  }

  @override
  String withdrawAboveAvailable(String amount) {
    return 'தொகை கிடைக்கும் வருமானம் $amountஐ மீறுகிறது.';
  }

  @override
  String get withdrawPayoutEstimate => 'திரும்பப் பெறும் தொகை';

  @override
  String get withdrawFee => 'தளக் கட்டணம்';

  @override
  String withdrawFeeValue(String amount) {
    return '−$amount';
  }

  @override
  String get withdrawYouReceive => 'நீங்கள் பெறுவது';

  @override
  String get withdrawSentTo => 'அனுப்பப்படும் இடம்';

  @override
  String withdrawDestUpi(String account) {
    return 'UPI $account';
  }

  @override
  String withdrawDestBank(String account) {
    return 'வங்கி $account';
  }

  @override
  String get withdrawArrival => 'பணப்பரிமாற்றங்கள் வழக்கமாக 3 முதல் 5 வேலை நாட்களில் வந்துசேரும்.';

  @override
  String get withdrawConfirm => 'திரும்பப் பெறுதலை உறுதிசெய்';

  @override
  String get withdrawQuoteFailed => 'மதிப்பீட்டைப் பெற முடியவில்லை.';

  @override
  String get withdrawTryAgain => 'மீண்டும் முயல்க';

  @override
  String get withdrawCheckingQuote => 'மதிப்பீடு பெறப்படுகிறது';

  @override
  String get withdrawBlockedTitle => 'திரும்பப் பெற KYC ஐ முடிக்கவும்';

  @override
  String get withdrawBlockedBody =>
      'உங்கள் அடையாளமும் பணப்பரிமாற்ற விவரங்களும் சரிபார்க்கப்பட்டதும் திரும்பப் பெறலாம்.';

  @override
  String get withdrawGoToKyc => 'KYC நிலைக்குச் செல்';

  @override
  String get withdrawBackToWallet => 'வாலட்டுக்குத் திரும்பு';

  @override
  String get withdrawRequestedTitle => 'திரும்பப் பெறக் கோரப்பட்டது';

  @override
  String withdrawRequestedBody(String amount, String destination) {
    return '$amount ஐ $destination க்கு அனுப்புவோம். வழக்கமாக 3 முதல் 5 வேலை நாட்களில் வந்துசேரும்.';
  }

  @override
  String get withdrawViewWithdrawal => 'திரும்பப் பெறுதலைப் பார்';

  @override
  String get withdrawLoading => 'பணம் எடுக்கும் பக்கம் ஏற்றப்படுகிறது';

  @override
  String get withdrawErrorTitle => 'பணம் எடுக்கும் பக்கத்தை ஏற்ற முடியவில்லை';

  @override
  String get withdrawErrorBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get withdrawOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். பணம் எடுக்கக் கோர இணையுங்கள்.';

  @override
  String get withdrawSubmitFailed => 'திரும்பப் பெறக் கோர முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get reauthTitle => 'இது நீங்கள்தான் என உறுதிசெய்யவும்';

  @override
  String reauthSentTo(int length, String destination) {
    return '$destination க்கு நாங்கள் அனுப்பிய $length இலக்கக் குறியீட்டை உள்ளிடவும்.';
  }

  @override
  String get reauthCodeField => 'சரிபார்ப்புக் குறியீடு';

  @override
  String reauthResendIn(String time) {
    return '$time இல் குறியீட்டை மீண்டும் அனுப்பலாம்';
  }

  @override
  String get reauthResend => 'குறியீட்டை மீண்டும் அனுப்பு';

  @override
  String get reauthConfirm => 'உறுதிசெய்';

  @override
  String get reauthClose => 'மூடு';

  @override
  String reauthWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இன்னும் $count முயற்சிகள் மீதமுள்ளன.',
      one: 'இன்னும் 1 முயற்சி மீதமுள்ளது.',
    );
    return 'அந்தக் குறியீடு தவறு. $_temp0';
  }

  @override
  String get reauthWrongNoCount => 'அந்தக் குறியீடு தவறு. மீண்டும் முயலவும்.';

  @override
  String get reauthExpired => 'இந்தக் குறியீடு காலாவதியாகிவிட்டது. புதியதைக் கோரவும்.';

  @override
  String get reauthLocked => 'பல முறை முயன்றுவிட்டீர்கள். பிறகு மீண்டும் முயலவும்.';

  @override
  String get reauthNetwork => 'Dilki ஐ அணுக முடியவில்லை. உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get reauthFailed => 'ஏதோ தவறு நடந்தது. மீண்டும் முயலவும்.';

  @override
  String get reauthSending => 'குறியீடு அனுப்பப்படுகிறது…';

  @override
  String get reauthSendFailed => 'குறியீட்டை அனுப்ப முடியவில்லை.';

  @override
  String get reauthTryAgain => 'மீண்டும் முயல்க';

  @override
  String get reauthBiometricTitle => 'கைரேகை மூலம் உறுதிசெய்யவும்';

  @override
  String get reauthBiometricLabel => 'கைரேகை சென்சாரைத் தொடவும்';

  @override
  String get reauthUseCode => 'குறியீட்டைப் பயன்படுத்து';

  @override
  String get wdHistoryTitle => 'திரும்பப் பெறுதல்கள்';

  @override
  String wdHistoryAmount(String amount) {
    return '$amount';
  }

  @override
  String get wdHistoryPending => 'நிலுவையில்';

  @override
  String get wdHistoryProcessing => 'செயலாக்கத்தில்';

  @override
  String get wdHistoryCompleted => 'முடிந்தது';

  @override
  String get wdHistoryFailed => 'தோல்வி';

  @override
  String wdHistoryRowLabel(String amount, String date, String status) {
    return '$amount, $date, $status';
  }

  @override
  String get wdHistoryEmptyTitle => 'இன்னும் திரும்பப் பெறுதல்கள் இல்லை.';

  @override
  String get wdHistoryEmptyBody => 'நீங்கள் கோரும் பணம் எடுப்புகள் இங்கே தோன்றும்.';

  @override
  String get wdHistoryErrorTitle => 'திரும்பப் பெறுதல்களை ஏற்ற முடியவில்லை';

  @override
  String get wdHistoryErrorBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get wdHistoryOfflineTitle => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள்';

  @override
  String get wdHistoryOfflineBody => 'உங்கள் திரும்பப் பெறுதல்களைப் பார்க்க இணையுங்கள்.';

  @override
  String get wdHistoryOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். இந்தப் பட்டியல் பழையதாக இருக்கலாம்.';

  @override
  String get wdHistoryRetry => 'மீண்டும் முயல்க';

  @override
  String get wdHistoryLoading => 'திரும்பப் பெறுதல்கள் ஏற்றப்படுகின்றன';

  @override
  String get wdHistoryLoadingMore => 'மேலும் பணம் எடுப்புகள் ஏற்றப்படுகின்றன';

  @override
  String get wdHistoryDetailsTitle => 'திரும்பப் பெறுதல் விவரங்கள்';

  @override
  String get wdHistoryAmountLabel => 'தொகை';

  @override
  String get wdHistoryReceived => 'நீங்கள் பெற்றது';

  @override
  String get wdHistoryPayout => 'பணப்பரிமாற்றம்';

  @override
  String get wdHistorySentTo => 'அனுப்பப்பட்ட இடம்';

  @override
  String get wdHistoryReference => 'குறிப்பு ID';

  @override
  String wdHistoryRefunded(String reason, String amount) {
    return '$reason உங்கள் $amount டைமண்ட்கள் மீண்டும் உங்கள் வாலட்டில் சேர்க்கப்பட்டன.';
  }

  @override
  String get wdHistoryDownloadReceipt => 'ரசீதைப் பதிவிறக்கு';

  @override
  String get wdHistoryClose => 'மூடு';

  @override
  String get chatConvOnline => 'ஆன்லைன்';

  @override
  String get chatConvVoiceCall => 'குரல் அழைப்பு';

  @override
  String get chatConvVideoCall => 'வீடியோ அழைப்பு';

  @override
  String get chatConvMore => 'மேலும் விருப்பங்கள்';

  @override
  String chatConvOpenProfile(String name) {
    return '$name இன் சுயவிவரத்தைத் திற';
  }

  @override
  String chatConvQuotaLeft(int left, int limit) {
    return 'இன்று $limit இல் $left இலவசச் செய்திகள் மீதமுள்ளன';
  }

  @override
  String chatConvQuotaUsed(int price) {
    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'இன்றைய இலவசச் செய்திகள் தீர்ந்துவிட்டன. இனி ஒவ்வொரு செய்திக்கும் $price டைமண்ட்கள்.',
      one: 'இன்றைய இலவசச் செய்திகள் தீர்ந்துவிட்டன. இனி ஒவ்வொரு செய்திக்கும் 1 டைமண்ட்.',
    );
    return '$_temp0';
  }

  @override
  String get chatConvHostNotAccepting => 'இந்த ஹோஸ்ட் செய்திகளை ஏற்கவில்லை';

  @override
  String get chatConvOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். மீண்டும் இணைந்ததும் செய்திகள் அனுப்பப்படும்.';

  @override
  String get chatConvToday => 'இன்று';

  @override
  String get chatConvYesterday => 'நேற்று';

  @override
  String chatConvTyping(String name) {
    return '$name தட்டச்சு செய்கிறார்';
  }

  @override
  String get chatConvStatusSending => 'அனுப்பப்படுகிறது';

  @override
  String get chatConvStatusSent => 'அனுப்பப்பட்டது';

  @override
  String get chatConvStatusDelivered => 'சென்றடைந்தது';

  @override
  String get chatConvStatusRead => 'படிக்கப்பட்டது';

  @override
  String get chatConvStatusFailed => 'தோல்வி · மீண்டும் முயல தட்டவும்';

  @override
  String chatConvRetryLabel(String text) {
    return 'செய்தி அனுப்பப்படவில்லை: $text. மீண்டும் முயல இருமுறை தட்டவும்';
  }

  @override
  String get chatConvHint => 'செய்தியைத் தட்டச்சு செய்யவும்';

  @override
  String get chatConvMessageField => 'செய்தி';

  @override
  String get chatConvSend => 'அனுப்பு';

  @override
  String chatConvEmptyTitle(String name) {
    return '$name க்கு வணக்கம் சொல்லுங்கள்';
  }

  @override
  String get chatConvEmptyBody => 'நட்பான ஒன்றுடன் தொடங்குங்கள்.';

  @override
  String chatConvPendingNote(String name) {
    return 'செய்தி அனுப்பப்பட்டது. $name க்காகக் காத்திருக்கிறது.';
  }

  @override
  String chatConvPendingComposer(String name) {
    return '$name ஏற்கும் வரை காத்திருக்கிறது';
  }

  @override
  String get chatConvBlockedNote => 'இவரை நீங்கள் தடுத்துள்ளீர்கள்.';

  @override
  String get chatConvUnblock => 'தடையை நீக்கு';

  @override
  String get chatConvLowBalance => 'தொடர்ந்து அரட்டையடிக்க டைமண்ட்களைச் சேர்க்கவும்';

  @override
  String get chatConvRecharge => 'ரீசார்ஜ்';

  @override
  String get chatConvViewProfile => 'சுயவிவரத்தைப் பார்';

  @override
  String get chatConvMute => 'முடக்கு';

  @override
  String get chatConvUnmute => 'முடக்கத்தை நீக்கு';

  @override
  String get chatConvReport => 'புகாரளி';

  @override
  String get chatConvBlock => 'தடு';

  @override
  String get chatConvClear => 'அரட்டையை அழி';

  @override
  String get chatConvMuteTitle => 'அறிவிப்புகளை முடக்கு';

  @override
  String get chatConvMuteHour => '1 மணிநேரம்';

  @override
  String get chatConvMuteEightHours => '8 மணிநேரம்';

  @override
  String get chatConvMuteWeek => '1 வாரம்';

  @override
  String get chatConvMuteAlways => 'எப்போதும்';

  @override
  String get chatConvMuted => 'அறிவிப்புகள் முடக்கப்பட்டன';

  @override
  String chatConvBlockTitle(String name) {
    return '$name ஐத் தடுக்கவா?';
  }

  @override
  String get chatConvBlockBody => 'அவரால் உங்களுக்குச் செய்தி அனுப்பவோ உங்களை அழைக்கவோ முடியாது.';

  @override
  String get chatConvBlockBodyHost => 'அவரால் உங்களுக்குச் செய்தி அனுப்பவோ உங்களை அழைக்கவோ முடியாது.';

  @override
  String get chatConvCancel => 'ரத்துசெய்';

  @override
  String get chatConvClearTitle => 'இந்த அரட்டையை அழிக்கவா?';

  @override
  String get chatConvClearBody => 'இந்தத் தொலைபேசியிலிருந்து மட்டுமே செய்திகள் நீக்கப்படும்.';

  @override
  String get chatConvActionFailed => 'அது வேலை செய்யவில்லை. மீண்டும் முயலவும்.';

  @override
  String get chatConvErrorTitle => 'இந்த அரட்டையை ஏற்ற முடியவில்லை';

  @override
  String get chatConvErrorBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get chatConvRetry => 'மீண்டும் முயல்க';

  @override
  String get chatConvLoading => 'செய்திகள் ஏற்றப்படுகின்றன';

  @override
  String get settingsTitle => 'சுயவிவரம்';

  @override
  String get settingsHostTitle => 'கணக்கு அமைப்புகள்';

  @override
  String get settingsLoading => 'உங்கள் சுயவிவரம் ஏற்றப்படுகிறது';

  @override
  String get settingsLoadError => 'உங்கள் சுயவிவரத்தை ஏற்ற முடியவில்லை.';

  @override
  String get settingsRetry => 'மீண்டும் முயல்க';

  @override
  String settingsUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get settingsCopyId => 'ID ஐ நகலெடு';

  @override
  String get settingsIdCopied => 'ID நகலெடுக்கப்பட்டது';

  @override
  String get settingsEdit => 'திருத்து';

  @override
  String get settingsSectionAccount => 'கணக்கு';

  @override
  String get settingsSectionActivity => 'செயல்பாடு';

  @override
  String get settingsSectionHelp => 'உதவி';

  @override
  String get settingsSectionAbout => 'பற்றி';

  @override
  String get settingsEditProfile => 'சுயவிவரத்தைத் திருத்து';

  @override
  String get settingsNotifications => 'அறிவிப்பு விருப்பங்கள்';

  @override
  String get settingsLanguage => 'மொழி';

  @override
  String get settingsTheme => 'தீம்';

  @override
  String get settingsThemeSystem => 'சிஸ்டம்';

  @override
  String get settingsThemeLight => 'லைட்';

  @override
  String get settingsThemeDark => 'டார்க்';

  @override
  String get settingsPurchaseHistory => 'வாங்கிய வரலாறு';

  @override
  String get settingsBlocked => 'தடுக்கப்பட்ட பயனர்கள்';

  @override
  String get settingsHelp => 'உதவி & ஆதரவு';

  @override
  String get settingsSafety => 'பாதுகாப்பு மையம்';

  @override
  String get settingsAbout => 'Dilki பற்றி';

  @override
  String get settingsTerms => 'சேவை விதிமுறைகள்';

  @override
  String get settingsPrivacy => 'தனியுரிமைக் கொள்கை';

  @override
  String get settingsLogOut => 'வெளியேறு';

  @override
  String get settingsDelete => 'கணக்கை நீக்கு';

  @override
  String settingsVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get settingsLogOutTitle => 'Dilki இலிருந்து வெளியேறவா?';

  @override
  String get settingsLogOutBody => 'உங்கள் தொலைபேசி எண்ணுடன் மீண்டும் உள்நுழையலாம்.';

  @override
  String get settingsCancel => 'ரத்துசெய்';

  @override
  String get editProfileTitle => 'சுயவிவரத்தைத் திருத்து';

  @override
  String get editProfileChangePhoto => 'புகைப்படத்தை மாற்று';

  @override
  String get editProfileNicknameInvalid => '3 முதல் 20 எழுத்துகள், எண்கள் அல்லது அடிக்கோடுகளைப் பயன்படுத்தவும்.';

  @override
  String editProfileDobValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('dd / MM / yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get editProfileGender => 'பாலினம்';

  @override
  String get editProfileLockedNote => 'பிறந்த தேதியையும் பாலினத்தையும் மாற்ற முடியாது.';

  @override
  String get editProfileDobLocked => 'பிறந்த தேதியை மாற்ற முடியாது';

  @override
  String get editProfileGenderLocked => 'பாலினத்தை மாற்ற முடியாது';

  @override
  String get editProfileSave => 'சேமி';

  @override
  String get editProfileSaved => 'சுயவிவரம் புதுப்பிக்கப்பட்டது';

  @override
  String get editProfileSaveFailed => 'உங்கள் மாற்றங்களைச் சேமிக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get editProfilePhotoFailed => 'அந்தப் புகைப்படத்தைப் பதிவேற்ற முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get editProfileLoadError => 'உங்கள் சுயவிவரத்தை ஏற்ற முடியவில்லை.';

  @override
  String get editProfileRetry => 'மீண்டும் முயல்க';

  @override
  String get editProfileGoBack => 'திரும்பிச் செல்';

  @override
  String get editProfileUnsavedTitle => 'உங்கள் மாற்றங்களை நிராகரிக்கவா?';

  @override
  String get editProfileUnsavedBody => 'உங்கள் சுயவிவரத்தைத் திருத்தியுள்ளீர்கள். வெளியேறும் முன் சேமிக்கவா?';

  @override
  String get editProfileDiscard => 'நிராகரி';

  @override
  String get editProfileKeepEditing => 'தொடர்ந்து திருத்து';

  @override
  String get deletionTitle => 'கணக்கை நீக்கு';

  @override
  String get deletionHeading => 'உங்கள் கணக்கை நீக்குங்கள்';

  @override
  String get deletionIntro =>
      'உங்கள் கணக்கு உடனே மறைக்கப்படும். மீண்டும் உள்நுழைந்து உங்கள் முடிவை மாற்ற 14 நாட்கள் உள்ளன.';

  @override
  String get deletionEarningsUnpaid =>
      'கணக்கை நீக்கிய பின்னரும் நிலுவை ஹோஸ்ட் வருமானம் வழங்கப்பட வேண்டியதாக இருக்கும். பணம் வழங்க நிதிப் பதிவுகள் பாதுகாக்கப்படும்.';

  @override
  String deletionFinancialReference(String reference) {
    return 'பணம் பெற இந்தக் கணக்கு குறிப்பைச் சேமிக்கவும்: $reference';
  }

  @override
  String get deletionRestoreLimitWarning =>
      'பன்னிரண்டு மாதங்களில் அனுமதிக்கப்பட்ட மூன்று மீட்டமைப்புகளையும் பயன்படுத்திவிட்டீர்கள். நீக்கக் கோரிய பிறகு இந்தக் கணக்கை மீட்டமைக்க முடியாது.';

  @override
  String get deletionNoRestoreAcknowledge =>
      'நீக்கக் கோரிய பிறகு இந்தக் கணக்கை மீட்டமைக்க முடியாது என்பதைப் புரிந்துகொள்கிறேன்.';

  @override
  String get restoreErasurePending => 'நிரந்தர நீக்கம் நிலுவையில் உள்ளது';

  @override
  String get leaderboardUnavailableTitle => 'முன்னணிப் பட்டியல் இன்னும் கிடைக்கவில்லை';

  @override
  String get leaderboardUnavailableBody =>
      'உங்கள் கணக்கிற்கு வருமான முன்னணிப் பட்டியல் செயல்படுத்தப்படும்போது தரவரிசைகள் தோன்றும்.';

  @override
  String chatPaidPendingProgress(int delivered, int messages, int blocks) {
    return 'நிலுவைக் கட்டணக் குழுக்கள்: $blocks · சென்ற செய்திகள்: $delivered/$messages';
  }

  @override
  String deletionPayoutPending(String amount) {
    return 'உங்களுக்கு $amount திரும்பப் பெறுதல் நிலுவையில் உள்ளது. நீக்கும் முன் அது முடியும் வரை காத்திருக்கவும்.';
  }

  @override
  String get deletionPayoutPendingNoAmount =>
      'உங்களுக்கு ஒரு திரும்பப் பெறுதல் நிலுவையில் உள்ளது. நீக்கும் முன் அது முடியும் வரை காத்திருக்கவும்.';

  @override
  String get deletionDiamondsTitle => 'டைமண்ட்கள் இழக்கப்படும்';

  @override
  String deletionDiamondsBody(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'உங்கள் $countString டைமண்ட்கள் இருப்பு இழக்கப்படும். இதைத் திரும்பப் பெற முடியாது.';
  }

  @override
  String get deletionChatsTitle => 'அரட்டைகள் மற்றும் வரலாறு';

  @override
  String get deletionChatsBody =>
      'உங்கள் அரட்டைகள், பிடித்தவை மற்றும் அழைப்பு வரலாறு 14 நாட்களுக்குப் பிறகு நீக்கப்படும்.';

  @override
  String get deletionRecordsTitle => 'சில பதிவுகள் வைத்திருக்கப்படும்';

  @override
  String get deletionRecordsBody =>
      'சட்டப்படி தேவையான பணம் செலுத்தல் மற்றும் சட்டப் பதிவுகள், உங்கள் தனிப்பட்ட விவரங்கள் இல்லாமல் வைக்கப்படும்.';

  @override
  String get deletionUnderstand =>
      'என் டைமண்ட்கள் இழக்கப்படும் என்பதையும், 14 நாட்களுக்குப் பிறகு இதைத் திரும்பப் பெற முடியாது என்பதையும் புரிந்துகொள்கிறேன்.';

  @override
  String get deletionDelete => 'கணக்கை நிரந்தரமாக நீக்கு';

  @override
  String get deletionKeep => 'என் கணக்கை வைத்துக்கொள்';

  @override
  String get deletionOtpTitle => 'நீக்குவதை உறுதிசெய்';

  @override
  String deletionOtpBody(int length, String phone) {
    return '$phone எண்ணுக்கு நாங்கள் அனுப்பிய $length இலக்கக் குறியீட்டை உள்ளிடவும்.';
  }

  @override
  String get deletionOtpButton => 'கணக்கை நீக்கு';

  @override
  String get deletionOtpFailed => 'குறியீட்டைச் சரிபார்க்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get deletionSendFailed => 'குறியீட்டை அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get deletionDoneTitle => 'உங்கள் கணக்கு நீக்கத்திற்குத் திட்டமிடப்பட்டுள்ளது';

  @override
  String deletionDoneBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'இது $dateString அன்று நீக்கப்படும். அதை மீட்டெடுக்க அதற்கு முன் உள்நுழையவும்.';
  }

  @override
  String get deletionOk => 'சரி';

  @override
  String get deletionLoadError => 'உங்கள் கணக்கு விவரங்களை ஏற்ற முடியவில்லை.';

  @override
  String get deletionRetry => 'மீண்டும் முயல்க';

  @override
  String get deletionGoBack => 'திரும்பிச் செல்';

  @override
  String get deletionClose => 'மூடு';

  @override
  String get chatListTitle => 'செய்திகள்';

  @override
  String get chatListSearchHint => 'செய்திகளைத் தேடு';

  @override
  String get chatListTabChats => 'அரட்டைகள்';

  @override
  String get chatListTabRequests => 'கோரிக்கைகள்';

  @override
  String get chatListTabNotices => 'சிஸ்டம் அறிவிப்புகள்';

  @override
  String get chatListOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get chatListChatOff => 'அரட்டை முடக்கப்பட்டுள்ளது. செய்திகளைப் பெற உங்கள் டாஷ்போர்டில் இருந்து அதை இயக்கவும்.';

  @override
  String get chatListTurnOn => 'இயக்கு';

  @override
  String get chatListTurnOnFailed => 'அரட்டையை இயக்க முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get chatListTyping => 'தட்டச்சு செய்கிறார்…';

  @override
  String get chatListYesterday => 'நேற்று';

  @override
  String chatListUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count படிக்காத செய்திகள்',
      one: '1 படிக்காத செய்தி',
    );
    return '$_temp0';
  }

  @override
  String get chatListMute => 'முடக்கு';

  @override
  String get chatListUnmute => 'முடக்கத்தை நீக்கு';

  @override
  String get chatListDelete => 'நீக்கு';

  @override
  String get chatListDeleteTitle => 'இந்த அரட்டையை நீக்கவா?';

  @override
  String get chatListDeleteBody =>
      'இந்த உரையாடல் உங்கள் பட்டியலிலிருந்து அகற்றப்படும். 5 வினாடிகளுக்குள் மீட்டெடுக்கலாம்.';

  @override
  String get chatListRemoved => 'உரையாடல் அகற்றப்பட்டது';

  @override
  String get chatListUndo => 'மீட்டெடு';

  @override
  String get chatListCancel => 'ரத்துசெய்';

  @override
  String get chatListActionFailed => 'அது வேலை செய்யவில்லை. மீண்டும் முயலவும்.';

  @override
  String get chatListLoading => 'உரையாடல்கள் ஏற்றப்படுகின்றன';

  @override
  String get chatListLoadingMore => 'மேலும் ஏற்றப்படுகிறது';

  @override
  String get chatListEmptyTitle => 'இதுவரை உரையாடல்கள் இல்லை.';

  @override
  String get chatListEmptyBody => 'பேச யாரையாவது கண்டறியுங்கள்.';

  @override
  String get chatListHostEmptyBody => 'நீங்கள் பேசும் நபர்களின் செய்திகள் இங்கே காட்டப்படும்.';

  @override
  String get chatListExplore => 'ஹோஸ்ட்களைப் பாருங்கள்';

  @override
  String get chatListNoResultsTitle => 'முடிவுகள் இல்லை';

  @override
  String get chatListNoResultsBody => 'வேறு பெயர் அல்லது சொல்லை முயலவும்.';

  @override
  String get chatListNoticesEmptyTitle => 'புதிதாக எதுவும் இல்லை.';

  @override
  String get chatListNoticesEmptyBody => 'உங்கள் கணக்கு மற்றும் வாலட் பற்றிய புதுப்பிப்புகள் இங்கே காட்டப்படும்.';

  @override
  String get chatListRequestsEmptyTitle => 'புதிய கோரிக்கைகள் இல்லை.';

  @override
  String get chatListRequestsEmptyBody => 'நீங்கள் இதுவரை பேசாத நபர்களின் புதிய செய்திகள் இங்கே காட்டப்படும்.';

  @override
  String get chatListErrorTitle => 'உங்கள் செய்திகளை ஏற்ற முடியவில்லை';

  @override
  String get chatListErrorBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get chatListRetry => 'மீண்டும் முயல்க';

  @override
  String chatListRecharged(String amount) {
    return '$amount+ ரீசார்ஜ் செய்தவர்';
  }

  @override
  String get chatListNewUser => 'புதிய பயனர்';

  @override
  String get chatListAccept => 'ஏற்கவும்';

  @override
  String get chatListDecline => 'நிராகரி';

  @override
  String chatListAcceptLabel(String name) {
    return '$name இன் கோரிக்கையை ஏற்கவும்';
  }

  @override
  String chatListDeclineLabel(String name) {
    return '$name இன் கோரிக்கையை நிராகரி';
  }

  @override
  String chatListRequestsExpire(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'கோரிக்கைகள் $days நாட்களுக்குப் பிறகு காலாவதியாகும்',
      one: 'கோரிக்கைகள் 1 நாளுக்குப் பிறகு காலாவதியாகும்',
    );
    return '$_temp0';
  }

  @override
  String reportTitle(String name) {
    return '$name பற்றிப் புகாரளி';
  }

  @override
  String get reportClose => 'மூடு';

  @override
  String get reportLoading => 'ஏற்றப்படுகிறது';

  @override
  String get reportPrivacy => 'உங்கள் புகார் தனிப்பட்டது. அது நீங்கள்தான் என்று அவர்களுக்குத் தெரியாது.';

  @override
  String get reportReasonNudity => 'நிர்வாணம் அல்லது பொருத்தமற்ற உள்ளடக்கம்';

  @override
  String get reportReasonHarassment => 'துன்புறுத்தல் அல்லது அவமதிப்பு';

  @override
  String get reportReasonUnderage => '18 வயதுக்குக் குறைவானவர் என்ற சந்தேகம்';

  @override
  String get reportReasonFraud => 'மோசடி அல்லது ஏமாற்று';

  @override
  String get reportReasonImpersonation => 'வேறொருவர் போல் நடித்தல்';

  @override
  String get reportScreenshot => 'ஸ்கிரீன்ஷாட் (விருப்பத்தேர்வு)';

  @override
  String get reportAddScreenshot => 'ஸ்கிரீன்ஷாட்டைச் சேர்';

  @override
  String get reportRemoveScreenshot => 'ஸ்கிரீன்ஷாட்டை நீக்கு';

  @override
  String get reportScreenshotUploading => 'ஸ்கிரீன்ஷாட் பதிவேற்றப்படுகிறது';

  @override
  String get reportScreenshotFailed => 'ஸ்கிரீன்ஷாட் பதிவேறவில்லை. மீண்டும் முயலவும் அல்லது அதை நீக்கவும்.';

  @override
  String get reportScreenshotRejected => 'இந்தப் படத்தை இணைக்க முடியாது. வேறொன்றை முயலவும்.';

  @override
  String get reportCommentHint => 'என்ன நடந்தது என்று சொல்லுங்கள் (விருப்பத்தேர்வு)';

  @override
  String get reportAlsoBlocks => 'புகாரளித்தால் இவரும் தடுக்கப்படுவார்.';

  @override
  String get reportSubmit => 'புகாரளித்துத் தடு';

  @override
  String get reportSendFailed => 'உங்கள் புகாரை அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get reportOffline => 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get reportTargetFailed => 'இந்தப் புகாரை ஏற்ற முடியவில்லை.';

  @override
  String get reportRetry => 'மீண்டும் முயல்க';

  @override
  String get reportDoneTitle => 'எங்களுக்குத் தெரிவித்ததற்கு நன்றி';

  @override
  String reportDoneBody(String name) {
    return '$name தடுக்கப்பட்டார். எங்கள் பாதுகாப்புக் குழு உங்கள் புகாரை மதிப்பாய்வு செய்யும்.';
  }

  @override
  String get reportDoneBodyNoName =>
      'இவர் தடுக்கப்பட்டார். எங்கள் பாதுகாப்புக் குழு உங்கள் புகாரை மதிப்பாய்வு செய்யும்.';

  @override
  String reportCaseId(String id) {
    return 'புகார் ID: $id';
  }

  @override
  String get reportDone => 'முடிந்தது';

  @override
  String get reportMissingTitle => 'புகாரளிக்க எதுவும் இல்லை';

  @override
  String get reportMissingBody =>
      'யாரைப் பற்றிப் புகாரளிப்பது என்று இந்த இணைப்பில் இல்லை. அவரது சுயவிவரம், அழைப்பு அல்லது அரட்டையிலிருந்து புகாரளிக்கவும்.';

  @override
  String get reportGoBack => 'பின்செல்';

  @override
  String blockConfirmTitle(String name) {
    return '$name ஐத் தடுக்கவா?';
  }

  @override
  String get blockConfirmBody =>
      'அவர்களால் உங்களைக் கண்டறியவோ, அழைக்கவோ, செய்தி அனுப்பவோ முடியாது. பின்னர் தடுக்கப்பட்ட பயனர்களில் தடையை நீக்கலாம்.';

  @override
  String get blockConfirm => 'தடு';

  @override
  String get blockCancel => 'ரத்துசெய்';

  @override
  String blockFailed(String name) {
    return '$name ஐத் தடுக்க முடியவில்லை. மீண்டும் முயலவும்.';
  }

  @override
  String blockFailedOffline(String name) {
    return 'நீங்கள் ஆஃப்லைனில் உள்ளீர்கள். $name ஐத் தடுக்க இணையுங்கள்.';
  }

  @override
  String blockDone(String name) {
    return '$name தடுக்கப்பட்டார்';
  }

  @override
  String get reportScreenshotUnavailable =>
      'ஸ்கிரீன்ஷாட்களை இன்னும் சேர்க்க முடியாது. என்ன நடந்தது என்பதைக் கீழே எழுதுங்கள்.';

  @override
  String get chatConvMissingTitle => 'அரட்டை கிடைக்கவில்லை';

  @override
  String get chatConvMissingBody =>
      'இந்த இணைப்பு அரட்டையைத் திறக்காது. செய்திகள் அல்லது அவரது சுயவிவரத்திலிருந்து திறக்கவும்.';

  @override
  String get chatConvGoBack => 'பின்செல்';

  @override
  String get chatListNoConversation => 'இவருடன் உங்களுக்கு இன்னும் அரட்டை இல்லை.';

  @override
  String withdrawDestOther(String type, String account) {
    return '$type $account';
  }

  @override
  String get chatConvUnmuted => 'அறிவிப்புகள் இயக்கப்பட்டன';

  @override
  String get kycDocumentRetake =>
      'அந்தப் புகைப்படம் ஏற்கப்படவில்லை. நல்ல வெளிச்சத்தில், கார்டு முழுவதும் தெரியும்படி மீண்டும் எடுக்கவும்.';

  @override
  String get videoRequest => 'வீடியோ கோரு';

  @override
  String videoRequestWait(int seconds) {
    return '$seconds வினாடியில் வீடியோ';
  }

  @override
  String videoAskTitle(String name) {
    return 'வீடியோவுக்கு மாற $name இடம் கேட்கிறோம்…';
  }

  @override
  String videoRate(int rate) {
    return 'வீடியோ: $rate/நிமி';
  }

  @override
  String videoAskBilling(String name) {
    return '$name ஏற்கும் வரை குரல் அழைப்புக் கட்டணமே செலுத்துவீர்கள்.';
  }

  @override
  String get videoAskCancel => 'கோரிக்கையை ரத்துசெய்';

  @override
  String videoOfferTitle(String name) {
    return '$name வீடியோவுக்கு மாற விரும்புகிறார்';
  }

  @override
  String videoOfferEarn(int net) {
    return 'நிமிடத்துக்குச் சுமார் $net சம்பாதிப்பீர்கள்';
  }

  @override
  String get videoOfferAccept => 'ஏற்கவும்';

  @override
  String get videoOfferDecline => 'நிராகரி';

  @override
  String get videoOfferCameraBody => 'வீடியோவுக்கு மாற, அமைப்புகளில் கேமராவை அனுமதிக்கவும்.';

  @override
  String get videoOfferOpenSettings => 'அமைப்புகளைத் திற';

  @override
  String videoSecondsLeft(int seconds) {
    return '$seconds வினாடிகள் உள்ளன';
  }

  @override
  String get videoDeclinedToast => 'ஹோஸ்ட் குரல் அழைப்பை மட்டுமே விரும்புகிறார்';

  @override
  String videoTimedOutToast(String name) {
    return '$name பதிலளிக்கவில்லை. ஒரு நிமிடத்தில் மீண்டும் கேட்கலாம்.';
  }

  @override
  String get videoStartedToast => 'இப்போது நீங்கள் வீடியோவில் உள்ளீர்கள்';

  @override
  String get videoCooldownToast => 'மீண்டும் கேட்கும் முன் ஒரு நிமிடம் காத்திருக்கவும்.';

  @override
  String get videoLimitToast => 'ஒரு அழைப்பில் 3 முறை வீடியோ கேட்கலாம்.';

  @override
  String videoWithdrawnToast(String name) {
    return '$name வீடியோ கோரிக்கையை ரத்துசெய்தார்';
  }

  @override
  String get videoFailedToast => 'அனுப்ப முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String homeCardSemantics(String name, String status, String languages, String rating) {
    return '$name, $status, $languages, மதிப்பீடு $rating';
  }

  @override
  String homeCardSemanticsWithState(String name, String status, String state, String languages, String rating) {
    return '$name, $status, $state இலிருந்து, $languages, மதிப்பீடு $rating';
  }

  @override
  String homeCardVoiceCall(String name) {
    return '$name க்குக் குரல் அழைப்பு';
  }

  @override
  String homeCardVideoCall(String name) {
    return '$name க்கு வீடியோ அழைப்பு';
  }

  @override
  String homeCardMessage(String name) {
    return '$name க்குச் செய்தி அனுப்பு';
  }

  @override
  String homeCardRate(int rate) {
    return '$rate/நிமி';
  }

  @override
  String get homeCardVoice => 'குரல்';

  @override
  String get homeCardVideo => 'வீடியோ';

  @override
  String get offerEyebrowFirst => 'முதல் ரீசார்ஜ்';

  @override
  String get offerHeadlineFirst => 'வரவேற்புச் சலுகை';

  @override
  String get offerTitleFirst => 'முதல் ரீசார்ஜ் வரவேற்புச் சலுகை';

  @override
  String get offerEyebrowPromo => 'குறுகிய காலம்';

  @override
  String get offerHeadlinePromo => 'தள்ளுபடிச் சலுகை';

  @override
  String get offerTitlePromo => 'குறுகிய காலத் தள்ளுபடிச் சலுகை';

  @override
  String get offerExpiresIn => 'முடிவடைய';

  @override
  String offerExpiresSemantics(String time) {
    return '$time இல் முடிவடைகிறது';
  }

  @override
  String offerDiamondsSemantics(String diamonds) {
    return '$diamonds டைமண்ட்கள்';
  }

  @override
  String offerBonus(String diamonds) {
    return '+$diamonds போனஸ் டைமண்ட்கள்';
  }

  @override
  String offerPriceSemantics(String price) {
    return 'விலை $price';
  }

  @override
  String offerDiscountSemantics(String price, String was) {
    return 'இப்போது $price, முன்பு $was';
  }

  @override
  String offerDiscountTag(int percent) {
    return '-$percent%';
  }

  @override
  String get offerBuyNow => 'இப்போது வாங்கு';

  @override
  String get offerFootnote => 'ஒருமுறை மட்டுமான சலுகை. Google Play அல்லது App Store மூலம் செலுத்தப்படும்.';

  @override
  String get offerClose => 'சலுகையை மூடு';

  @override
  String offerBalanceSemantics(String balance) {
    return 'டைமண்ட் இருப்பு $balance';
  }

  @override
  String get spinEyebrow => 'சுழற்றி வெல்லுங்கள்';

  @override
  String get spinTitle => 'ரீசார்ஜில் தள்ளுபடி';

  @override
  String spinSegment(int percent) {
    return '$percent% தள்ளுபடி';
  }

  @override
  String spinWheelSemantics(String prizes) {
    return 'பரிசுச் சக்கரம்: $prizes. சுழற்று';
  }

  @override
  String get spinButton => 'சுழற்று';

  @override
  String get spinSpinning => 'சுழல்கிறது…';

  @override
  String spinLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'இன்று $count முறை சுழற்றலாம்',
      one: 'இன்று 1 முறை சுழற்றலாம்',
    );
    return '$_temp0';
  }

  @override
  String get spinNoneLeft => 'இன்று சுழற்ற வாய்ப்புகள் இல்லை. நாளை மீண்டும் வாருங்கள்.';

  @override
  String get spinFailed => 'சுழற்ற முடியவில்லை. உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get spinLoadError => 'சக்கரத்தை ஏற்ற முடியவில்லை.';

  @override
  String get spinRetry => 'மீண்டும் முயல்க';

  @override
  String get spinClose => 'மூடு';

  @override
  String get spinCongratsTitle => 'வாழ்த்துகள்!';

  @override
  String get spinCongratsBody => 'உங்கள் அடுத்த ரீசார்ஜில் தள்ளுபடி வென்றுள்ளீர்கள்';

  @override
  String spinCongratsUntil(String date) {
    return '$date க்குள் பயன்படுத்தவும்';
  }

  @override
  String get spinCongratsNext => 'உங்கள் அடுத்த ரீசார்ஜில் பயன்படுத்தப்படும்';

  @override
  String get spinCongratsRecharge => 'இப்போது ரீசார்ஜ் செய்';

  @override
  String get spinCongratsLater => 'பிறகு';

  @override
  String get leaderboardTitle => 'லீடர்போர்டு';

  @override
  String get leaderboardSubtitle => 'தீர்வான சேவை வருமானத்தின் அடிப்படையில் தரவரிசை.';

  @override
  String get leaderboardPlace1 => '1வது இடம்';

  @override
  String get leaderboardPlace2 => '2வது இடம்';

  @override
  String get leaderboardPlace3 => '3வது இடம்';

  @override
  String leaderboardPodiumSemantics(String place, String name, String diamonds) {
    return '$place, $name, $diamonds டைமண்ட்கள்';
  }

  @override
  String leaderboardRowSemantics(int rank, String name, String diamonds) {
    return 'தரவரிசை $rank, $name, $diamonds டைமண்ட்கள்';
  }

  @override
  String leaderboardRank(int rank) {
    return '#$rank';
  }

  @override
  String get leaderboardYou => 'நீங்கள்';

  @override
  String leaderboardNudge(String diamonds, int rank) {
    return '#$rank ஐ அடைய இன்னும் $diamonds சம்பாதியுங்கள்';
  }

  @override
  String get leaderboardUnranked => 'பட்டியலில் இடம்பெற இன்று டைமண்ட்கள் சம்பாதியுங்கள்.';

  @override
  String leaderboardYouSemantics(int rank, String diamonds) {
    return 'நீங்கள், தரவரிசை $rank, இன்று $diamonds டைமண்ட்கள்';
  }

  @override
  String leaderboardYouUnrankedSemantics(String diamonds) {
    return 'நீங்கள், இன்னும் தரவரிசை இல்லை, இன்று $diamonds டைமண்ட்கள்';
  }

  @override
  String get leaderboardLoading => 'லீடர்போர்டு ஏற்றப்படுகிறது';

  @override
  String get leaderboardEmptyTitle => 'இன்னும் தீர்வான வருமானம் இல்லை';

  @override
  String get leaderboardEmptyBody => 'தீர்வான சேவை வருமானம் இங்கே தோன்றும்.';

  @override
  String get leaderboardErrorTitle => 'லீடர்போர்டை ஏற்ற முடியவில்லை';

  @override
  String get leaderboardErrorBody => 'உங்கள் இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get leaderboardRetry => 'மீண்டும் முயல்க';

  @override
  String get verifyPositionCorrect => 'எடுத்துக்காட்டு: சரியான நிலை';

  @override
  String get verifyPositionIncorrect => 'எடுத்துக்காட்டு: உங்கள் முகத்தை வழிகாட்டிக்குள் வைக்கவும்';

  @override
  String get verifyPositionSkip => 'தவிர்';

  @override
  String get verifyPositionReplay => 'வழிகாட்டியை மீண்டும் பார்';

  @override
  String get verifyScriptPending => 'அமைப்பு முடிந்ததும் உங்கள் உரை இங்கே தோன்றும்.';

  @override
  String get verifyVideoReviewTitle => 'உங்கள் சரிபார்ப்பு\nவீடியோவைப் பாருங்கள்';

  @override
  String get verifyVideoSendingTitle => 'உங்கள் சரிபார்ப்பு\nவீடியோ சமர்ப்பிக்கப்படுகிறது';

  @override
  String get verifyVideoReviewHint => 'சமர்ப்பிக்கும் முன் உங்கள் வீடியோவைச் சரிபார்க்கவும்.';

  @override
  String get verifyVideoPause => 'வீடியோவை இடைநிறுத்து';

  @override
  String get verifyVideoPlaybackError => 'இந்த வீடியோவை இயக்க முடியவில்லை.';

  @override
  String get verifyVideoPreparingPlayback => 'இயக்கத் தயாராகிறது…';

  @override
  String get verifyCameraUnavailable =>
      'உங்கள் கேமராவைத் தொடங்க முடியவில்லை. அது கிடைக்கிறதா என்று சரிபார்த்து மீண்டும் முயற்சிக்கவும்.';

  @override
  String get verifyCameraRetry => 'கேமராவை மீண்டும் முயற்சி செய்';

  @override
  String get verifyVideoPreparing => 'வீடியோ தயாராகிறது…';

  @override
  String get verifyVideoFinalizing => 'நிறைவடைகிறது… 100%';

  @override
  String get verifyVideoPreparationFailed => 'இந்த வீடியோவைத் தயாரிக்க முடியவில்லை. மீண்டும் பதிவு செய்யவும்.';

  @override
  String get verifyVideoSubmitFailed => 'உங்கள் வீடியோவைச் சமர்ப்பிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get resultPermanentTitle => 'இந்த விண்ணப்பம் அங்கீகரிக்கப்படவில்லை';

  @override
  String get resultReasonLabel => 'நிராகரிக்கப்பட்டதற்கான காரணம்';

  @override
  String get resultReasonPoorLightingTitle => 'வெளிச்சம் குறைவு';

  @override
  String get resultReasonScriptMismatchTitle => 'கொடுக்கப்பட்ட உரையுடன் பொருந்தவில்லை';

  @override
  String get resultReasonLivenessFailedTitle => 'நேரடிப் பதிவு உறுதியாகவில்லை';

  @override
  String get resultReasonFaceNotVisibleTitle => 'முகம் தெளிவாகத் தெரியவில்லை';

  @override
  String get resultReasonSuspectedMinorTitle => 'விண்ணப்பதாரர் 18 வயதுக்குக் குறைவாக இருக்கலாம்';

  @override
  String get resultReasonDuplicateAccountTitle => 'நகல் கணக்கு';

  @override
  String get resultRetryUnavailable => 'இப்போது பதிவு செய்ய முடியாது. பின்னர் மீண்டும் பாருங்கள்.';

  @override
  String resultRetryAfter(String time) {
    return '$timeக்குப் பிறகு மீண்டும் பதிவு செய்யலாம்.';
  }

  @override
  String get dashConnectingTitle => 'ஆன்லைனுக்கு மாறுகிறது…';

  @override
  String get dashDisconnectingTitle => 'ஆஃப்லைனுக்கு மாறுகிறது…';

  @override
  String get dashElsewhereTitle => 'வேறு சாதனத்தில் ஆன்லைன்';

  @override
  String get dashElsewhereBody =>
      'நீங்கள் வேறு சாதனத்தில் ஆன்லைனில் உள்ளீர்கள். அங்கே ஆஃப்லைனுக்கு மாறவும் அல்லது இணைப்பு காலாவதியாகும் வரை காத்திருக்கவும்.';

  @override
  String get dashReconnectingTitle => 'இணைப்பு சரிபார்க்கப்படுகிறது';

  @override
  String get dashReconnectingBody => 'கிடைக்கும் நிலையை உறுதிப்படுத்த முடியவில்லை. மீண்டும் இணைக்கிறது…';

  @override
  String get dashActivityUnavailable => 'அழைப்பு வசதி கிடைக்கும்போது செயல்பாடு இங்கே தோன்றும்.';

  @override
  String get dashEarningsUnavailable => 'வருமானம் இன்னும் கிடைக்கவில்லை. வருமான இருப்பு இன்னும் கணக்கிடப்படவில்லை.';

  @override
  String get dashStatsError => 'செயல்பாட்டை ஏற்ற முடியவில்லை. மீண்டும் முயலவும்.';

  @override
  String get dashNoActivity => 'இன்னும் செயல்பாடு இல்லை.';

  @override
  String get dashProfilePreview => 'முன்னோட்டம்';

  @override
  String get dashChannelsPreviewHint =>
      'உங்கள் சேனல் விருப்பங்கள் சேமிக்கப்பட்டன. அழைப்புகளும் அரட்டையும் இன்னும் கிடைக்கவில்லை.';

  @override
  String get dashReviewRequirements => 'தேவைகளைப் பார்க்கவும்';

  @override
  String get dashWelcomeBack => 'மீண்டும் வருக 👋';

  @override
  String get dashHostAvailability => 'ஹோஸ்ட் கிடைக்கும் நிலை';

  @override
  String get dashGoOnline => 'ஆன்லைனில் செல்லவும்';

  @override
  String get dashGoOffline => 'ஆஃப்லைனில் செல்லவும்';

  @override
  String get dashCallPreferences => 'அழைப்பு விருப்பங்கள்';

  @override
  String get dashCallPreferencesBody => 'அழைப்புகளை எப்படிப் பெற விரும்புகிறீர்கள் என்பதைத் தேர்வு செய்யவும்.';

  @override
  String get dashVoiceCalls => 'குரல் அழைப்புகள்';

  @override
  String get dashVoiceCallsBody => 'பயனர்களிடமிருந்து குரல் அழைப்புகளைப் பெறுங்கள்';

  @override
  String get dashVideoCalls => 'வீடியோ அழைப்புகள்';

  @override
  String get dashVideoCallsBody => 'பயனர்களிடமிருந்து வீடியோ அழைப்புகளைப் பெறுங்கள்';

  @override
  String get dashMetricUnavailable => '—';

  @override
  String get dashMetricsUnavailableBody => 'செயல்பாடும் வருமானமும் இன்னும் கிடைக்கவில்லை.';

  @override
  String get profilePersonalDetails => 'தனிப்பட்ட விவரங்கள்';

  @override
  String get profilePhoneLabel => 'தொலைபேசி எண்';

  @override
  String get profileWalletTitle => 'உங்கள் வாலெட்';

  @override
  String get profileDiamondBalance => 'டைமண்ட் இருப்பு';

  @override
  String get profileUserAccount => 'தனிப்பட்ட சுயவிவரம்';

  @override
  String get profileHostAccount => 'ஹோஸ்ட் சுயவிவரம்';

  @override
  String profileId(String id) {
    return 'ஐடி: $id';
  }

  @override
  String get profileValueUnavailable => 'இன்னும் கிடைக்கவில்லை';

  @override
  String get profileCoverTitle => 'அட்டைப்படம்';

  @override
  String get profileIntroAudioTitle => 'அறிமுக ஆடியோ';

  @override
  String get profileIntroRecord => 'அறிமுகத்தைப் பதிவு செய்';

  @override
  String get profileDuration => 'கால அளவு';

  @override
  String get profileCallRatesTitle => 'அழைப்புக் கட்டணங்கள்';

  @override
  String get profileRateUnit => 'டைமண்ட்கள் / நிமிடம்';

  @override
  String get profileRateLimits => 'அனுமதிக்கப்பட்ட வரம்பு';

  @override
  String get profileEditingUnavailable => 'சுயவிவரத் திருத்தம் இன்னும் கிடைக்கவில்லை.';

  @override
  String get profileAudioLimit => 'அதிகபட்ச கால அளவு';

  @override
  String get profileMediaReview => 'மதிப்பாய்வு நிலை';

  @override
  String get profileAudioUpload => 'ஆடியோவைப் பதிவேற்று';

  @override
  String get callNonBillable => 'சோதனை அழைப்பு · கட்டணம் இல்லை';

  @override
  String get callConnectingAudio => 'ஆடியோ இணைக்கப்படுகிறது…';

  @override
  String get callAudioResult => 'ஆடியோ அழைப்பு';

  @override
  String get callEndReasonTitle => 'முடிவு';

  @override
  String get callEndHungUp => 'அழைப்பு முடிந்தது';

  @override
  String get callEndCancelled => 'அழைத்தவர் ரத்து செய்தார்';

  @override
  String get callEndDeclined => 'ஹோஸ்ட் நிராகரித்தார்';

  @override
  String get callEndNoAnswer => 'பதில் இல்லை';

  @override
  String get callEndUnavailable => 'ஹோஸ்ட் கிடைக்கவில்லை';

  @override
  String get callEndDropped => 'இணைப்பு துண்டிக்கப்பட்டது';

  @override
  String get callEndOther => 'அழைப்பு முடிந்தது';

  @override
  String get callControlAudio => 'ஆடியோ';

  @override
  String get callControlEnd => 'முடி';

  @override
  String get callControlAnswer => 'பதிலளி';

  @override
  String get callAgain => 'மீண்டும் அழை';

  @override
  String get callKeepVoice => 'குரலைத் தொடரவும்';

  @override
  String get callAcceptVideo => 'வீடியோவை ஏற்கவும்';

  @override
  String get callVoiceContinues => 'குரல் அழைப்பு தொடரும்';

  @override
  String get callVideoUnavailableTitle => 'வீடியோ அழைப்பு விரைவில் வருகிறது';

  @override
  String get callVideoUnavailableBody => 'இந்தக் குரல் அழைப்பை நீங்கள் தொடரலாம்.';

  @override
  String get callControlEmojis => 'எமோஜி';

  @override
  String get callMinimize => 'அழைப்பைச் சிறிதாக்கு';

  @override
  String get callFloatingSoon =>
      'மிதக்கும் அழைப்புகள் விரைவில் வருகின்றன. அழைப்பைத் தொடர Dilki-ஐத் திறந்தே வைத்திருங்கள்.';

  @override
  String get callChatSoon => 'அரட்டை விரைவில் வருகிறது. உங்கள் அழைப்பு தொடர்கிறது.';

  @override
  String get callReactionsSoon => 'எதிர்வினைகள் விரைவில் வருகின்றன. உங்கள் அழைப்பு தொடர்கிறது.';

  @override
  String get callPreviewOnly => 'விரைவில்';

  @override
  String get callShowControls => 'அழைப்புக் கட்டுப்பாடுகளைக் காட்டு';

  @override
  String get callHideControls => 'அழைப்புக் கட்டுப்பாடுகளை மறை';

  @override
  String get callSwapVideo => 'வீடியோ முன்னோட்டங்களை மாற்று';

  @override
  String get callReactionLove => '❤️';

  @override
  String get callReactionLoveLabel => 'அன்பு';

  @override
  String get callReactionSmile => '😊';

  @override
  String get callReactionSmileLabel => 'புன்னகை';

  @override
  String get callReactionLaugh => '😂';

  @override
  String get callReactionLaughLabel => 'சிரிப்பு';

  @override
  String get callReactionClap => '👏';

  @override
  String get callReactionClapLabel => 'கைத்தட்டல்';

  @override
  String get callReactionWave => '👋';

  @override
  String get callReactionWaveLabel => 'கையசைப்பு';

  @override
  String get callReactionCelebrate => '🎉';

  @override
  String get callReactionCelebrateLabel => 'கொண்டாட்டம்';

  @override
  String dashAvailableUntil(String time) {
    return '$time (IST) வரை கிடைக்கும்.';
  }

  @override
  String get dashBackgroundUnavailable =>
      'பின்னணி அழைப்புகளுக்கு அறிவிப்புகளும் பதிவுசெய்யப்பட்ட சாதனமும் தேவை. பதிவு முடியும் வரை Dilki திறந்திருக்கட்டும்.';

  @override
  String get dashAvailabilityExpired =>
      'உங்கள் கிடைக்கும் நேரம் முடிந்தது. புதிய 30 நிமிட அமர்வுக்கு ஆன்லைன் செல்லவும் என்பதைத் தட்டவும்.';

  @override
  String get callHistoryCompleted => 'முடிந்தது';

  @override
  String get callHistoryUnanswered => 'பதிலளிக்கவில்லை';

  @override
  String get callHistoryDeclined => 'நிராகரிக்கப்பட்டது';

  @override
  String get callHistoryCancelled => 'ரத்துசெய்யப்பட்டது';

  @override
  String get callHistoryFailed => 'தோல்வி';

  @override
  String get callHistoryInterrupted => 'தடைப்பட்டது';

  @override
  String get callHistoryUnavailable => 'கிடைக்கவில்லை';

  @override
  String get callEndBlocked => 'உங்களில் ஒருவர் மற்றவரைத் தடுத்ததால் இந்த அழைப்பு முடிந்தது.';

  @override
  String get callInteractionBlocked => 'இந்தக் கணக்கை நீங்கள் தொடர்புகொள்ள முடியாது.';

  @override
  String hostsProfileRetryAfter(String time) {
    return '$time காத்திருந்து, இந்தச் சுயவிவரத்தை மீண்டும் திறக்கவும்.';
  }

  @override
  String get failureOfflineBody => 'இணையத்துடன் இணைந்த பிறகு மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureConnectionBody => 'Dilki-ஐ தொடர்புகொள்ள முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureTimeoutBody => 'கோரிக்கைக்கு அதிக நேரம் ஆகிவிட்டது. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureServerBody =>
      'Dilki இந்தக் கோரிக்கையை நிறைவேற்ற முடியவில்லை. சிறிது நேரத்தில் மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureUnavailableBody =>
      'இந்த உள்ளடக்கம் இப்போது கிடைக்கவில்லை. திரும்பிச் சென்று வேறு ஒன்றைத் தேர்ந்தெடுக்கலாம்.';

  @override
  String get failureForbiddenBody => 'இந்த உள்ளடக்கம் அல்லது செயலுக்கு உங்கள் கணக்கில் அனுமதி இல்லை.';

  @override
  String get failureSessionBody => 'உங்கள் அமர்வு முடிந்துவிட்டது. மீண்டும் உள்நுழையவும்.';

  @override
  String failureRateLimitBody(String time) {
    return '$time காத்திருந்து மீண்டும் முயற்சிக்கவும்.';
  }

  @override
  String get failureRateLimitUnknownBody => 'மீண்டும் முயற்சிக்கும் முன் சிறிது நேரம் காத்திருக்கவும்.';

  @override
  String get failureUnexpectedBody => 'இதைச் சரியாக ஏற்ற முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureSecureBody => 'பாதுகாப்பான இணைப்பை ஏற்படுத்த முடியவில்லை. பிறகு மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureValidationBody =>
      'சில விவரங்களை ஏற்க முடியவில்லை. மீண்டும் முயற்சிக்கும் முன் அவற்றைச் சரிபார்க்கவும்.';

  @override
  String failureRetryIn(String time) {
    return '$time கழித்து மீண்டும் முயற்சிக்கவும்';
  }

  @override
  String get homeLoadFailedTitle => 'ஹோஸ்ட்களை ஏற்ற முடியவில்லை';

  @override
  String get homeRefreshFailedTitle => 'ஹோஸ்ட் தகவலைப் புதுப்பிக்க முடியவில்லை';

  @override
  String get hostsProfileLoadFailedTitle => 'சுயவிவரத்தை ஏற்ற முடியவில்லை';

  @override
  String get hostsProfileRefreshFailedTitle => 'சுயவிவரத்தைப் புதுப்பிக்க முடியவில்லை';

  @override
  String get hostsFiltersLoadFailedTitle => 'வடிகட்டிகளை ஏற்ற முடியவில்லை';

  @override
  String get verificationStatusUnavailableTitle => 'சரிபார்ப்பு நிலை கிடைக்கவில்லை';

  @override
  String get editProfilePhotoRejected => 'இந்தப் படத்தை ஏற்க முடியவில்லை. வேறு படத்தைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get editProfilePhotoTooLarge => 'இந்தப் படம் மிகவும் பெரியது. சிறிய படத்தைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get editProfilePhotoPermission =>
      'படங்களுக்கான அனுமதி முடக்கப்பட்டுள்ளது. அமைப்புகளில் அனுமதி அளித்து மீண்டும் முயற்சிக்கவும்.';

  @override
  String get editProfilePhotoReadFailed =>
      'இந்தப் படத்தைத் திறக்க முடியவில்லை. வேறு படத்தைத் தேர்ந்தெடுக்கவும் அல்லது புதிய படம் எடுக்கவும்.';

  @override
  String get verificationUploadFailedTitle => 'வீடியோ சமர்ப்பிக்கப்படவில்லை';

  @override
  String get editProfilePhotoProcessing =>
      'இந்தப் படம் இன்னும் சரிபார்க்கப்படுகிறது. சிறிது நேரத்தில் மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureStorageBody => 'சேமித்த செயலித் தரவை அணுக முடியவில்லை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get failureConfigurationBody => 'தற்போதைய அமைப்புகளுடன் Dilki இணைக்க முடியவில்லை. உதவியைத் தொடர்புகொள்ளவும்.';

  @override
  String get editProfileSaveFailedTitle => 'மாற்றங்கள் சேமிக்கப்படவில்லை';

  @override
  String get editProfilePhotoFailedTitle => 'படம் புதுப்பிக்கப்படவில்லை';

  @override
  String get restoreLoadFailedTitle => 'கணக்கு விவரங்களை ஏற்ற முடியவில்லை';

  @override
  String get restoreActionFailedTitle => 'கணக்கை மீட்டமைக்க முடியவில்லை';

  @override
  String get chatNoticesLoadFailedTitle => 'அறிவிப்புகளை ஏற்ற முடியவில்லை';

  @override
  String get chatRequestsLoadFailedTitle => 'செய்திக் கோரிக்கைகளை ஏற்ற முடியவில்லை';

  @override
  String get qmSetupFailedTitle => 'க்விக் மேட்சை ஏற்ற முடியவில்லை';

  @override
  String get qmLanguagePreferenceBody =>
      'முதலில் நான் தேர்ந்தெடுத்த மொழிகளில் ஹோஸ்ட்களைத் தேடவும். யாரும் கிடைக்காவிட்டால் வேறு கிடைக்கும் ஹோஸ்டுடன் இணைக்கவும்.';

  @override
  String get qmAlreadyInCall => 'நீங்கள் ஏற்கனவே ஒரு அழைப்பில் உள்ளீர்கள்.';

  @override
  String get qmUnavailable => 'இந்தக் கணக்கிற்கு க்விக் மேட்ச் இன்னும் கிடைக்கவில்லை.';

  @override
  String get qmMicrophoneRequired => 'அழைப்பைத் தொடங்க மைக்ரோஃபோன் அனுமதியை வழங்கவும்.';

  @override
  String get qmCameraRequired => 'வீடியோ அழைப்பைத் தொடங்க கேமரா மற்றும் மைக்ரோஃபோன் அனுமதியை வழங்கவும்.';

  @override
  String get qmLanguageFallback => 'வேறு கிடைக்கும் ஹோஸ்டுடன் இணைக்கப்படுகிறது';

  @override
  String get qmAnyLanguageBody => 'மொழியைப் பொருட்படுத்தாமல் கிடைக்கும் எந்த ஹோஸ்டையும் கண்டறியவும்.';

  @override
  String get chatFreeTest => 'சோதனை அரட்டை இலவசம். வைரங்கள் கழிக்கப்படாது.';

  @override
  String get chatAcceptRequests => 'புதிய செய்திக் கோரிக்கைகளை ஏற்கவும்';

  @override
  String get chatAcceptRequestsBody => 'கோரிக்கைகளை நிறுத்தினாலும் ஏற்கனவே உள்ள உரையாடல்கள் தொடரும்.';

  @override
  String get chatOfflineDelivery => 'செய்திகள் சேமிக்கப்பட்டன. தொகுப்பாளர் திரும்பியதும் படிக்கலாம்.';

  @override
  String get chatPushMessage => 'உங்களுக்கு புதிய செய்தி வந்துள்ளது';

  @override
  String get chatPushRequest => 'உங்களுக்கு புதிய செய்திக் கோரிக்கை வந்துள்ளது';

  @override
  String get paymentCongratulations => 'வாழ்த்துகள்!';

  @override
  String get paymentCelebrationBody => 'உங்கள் வைரங்கள் பயன்படுத்தத் தயாராக உள்ளன.';

  @override
  String get paymentCelebrationAction => 'தொடரலாம்';

  @override
  String get paymentInitiatedTitle => 'பணம் செலுத்துதல் தொடங்கியது';

  @override
  String get paymentInitiatedBody => 'உங்கள் கட்டணக் கோரிக்கை பெறப்பட்டது.';

  @override
  String get paymentBankTitle => 'வங்கியின் உறுதிப்படுத்தல்';

  @override
  String get paymentBankBody => 'வங்கியின் உறுதிப்படுத்தலுக்காகக் காத்திருக்கிறோம்.';

  @override
  String get paymentCreditTitle => 'வைரங்கள் சேர்க்கப்படும்';

  @override
  String get paymentCreditBody => 'உங்கள் வைரங்கள் வாலெட்டில் தோன்றும்.';

  @override
  String get storeAddDiamonds => 'வைரங்களைச் சேர்க்கவும்';

  @override
  String get storeDiamonds => 'வைரங்கள்';

  @override
  String get storeRecommended => 'பரிந்துரை';

  @override
  String storeDiamondValue(String price) {
    return '1 வைரம் = $price';
  }

  @override
  String get storePopular => 'பிரபலமானது';

  @override
  String get storeMoreBundles => 'மேலும் தொகுப்புகள்';

  @override
  String get storeLearnMoreDiamonds => 'வைரங்களைப் பற்றி மேலும் அறிக';

  @override
  String get storeDiamondInfoTitle => 'வைரங்களைப் பற்றி';

  @override
  String get storeDiamondInfoBody =>
      'குரல் அழைப்புகள், வீடியோ அழைப்புகள் மற்றும் கட்டணச் செய்திகளுக்கு வைரங்களைப் பயன்படுத்துங்கள். கட்டணம் வெற்றியடைந்த பிறகு பணப்பை இருப்பு புதுப்பிக்கப்படும்.';

  @override
  String get storeInfoClose => 'மூடு';

  @override
  String get storeDiamondRounding =>
      'வாலெட் இருப்பும் தொகுப்பின் மொத்த வைரங்களும் காட்சிக்காக அருகிலுள்ள முழு வைரமாக மாற்றிக் காட்டப்படும். 0.5 அல்லது அதற்கு மேற்பட்ட பின்னம் மேல்நோக்கி மாற்றப்படும்; எடுத்துக்காட்டாக, 20.67 வைரங்கள் 21 எனத் தோன்றும். உங்கள் துல்லியமான பின்ன இருப்பு பாதுகாக்கப்பட்டு, வரவுகளுக்கும் பயன்பாட்டுக் கட்டணங்களுக்கும் பயன்படுத்தப்படும். காட்சிக்காக மாற்றுவதால் வைரங்கள் சேர்க்கப்படவோ குறைக்கப்படவோ மாட்டாது.';

  @override
  String get hostEarningsLast7 => 'கடந்த 7 நாட்கள்';

  @override
  String get hostEarningsLast30 => 'கடந்த 30 நாட்கள்';

  @override
  String get hostEarningsLast90 => 'கடந்த 90 நாட்கள்';

  @override
  String get hostEarningsLastYear => 'கடந்த ஓராண்டு';

  @override
  String get hostEarningsFilterTitle => 'வருவாயை வடிகட்டு';

  @override
  String get hostEarningsPeriodTotal => 'இந்தக் காலத்தில் வரவு';

  @override
  String get hostEarningsVoice => 'குரல் அழைப்புகள்';

  @override
  String get hostEarningsVideo => 'வீடியோ அழைப்புகள்';

  @override
  String get hostEarningsMessages => 'செய்திகள்';

  @override
  String hostEarningsMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count கட்டணச் செய்திகள்',
      one: '1 கட்டணச் செய்தி',
    );
    return '$_temp0';
  }

  @override
  String get hostEarningsActivity => 'வருவாய் விவரம்';

  @override
  String get hostEarningsTimeNote =>
      'தேதிகள் இந்திய நேரப்படி உள்ளன. அழைப்பு நேரம் இந்தக் காலத்தில் வரவு வைக்கப்பட்ட கட்டண நேரத்தைக் குறிக்கிறது.';

  @override
  String get hostEarningsEmptyTitle => 'இந்தக் காலத்தில் வருவாய் இல்லை';

  @override
  String get hostEarningsEmptyBody =>
      'அழைப்பு மற்றும் செய்தி வரவுகள் இங்கே தோன்றும். வேறு காலத்தையும் தேர்ந்தெடுக்கலாம்.';

  @override
  String get hostEarningsRefreshFailed => 'வருவாயைப் புதுப்பிக்க முடியவில்லை. முன்பு ஏற்றப்பட்ட தகவல் காட்டப்படுகிறது.';

  @override
  String get hostEarningsLoadMore => 'மேலும் வருவாயைக் காட்டு';

  @override
  String get hostEarningVoiceCall => 'குரல் அழைப்பு';

  @override
  String get hostEarningVideoCall => 'வீடியோ அழைப்பு';

  @override
  String get hostEarningMixedCall => 'குரல் + வீடியோ அழைப்பு';

  @override
  String get hostEarningMessage => 'கட்டணச் செய்தி';

  @override
  String get hostEarningsAdjustment => 'வாலெட் சரிசெய்தல்';

  @override
  String hostEarningsFrom(String name) {
    return '$name இடமிருந்து';
  }

  @override
  String get hostEarningsUnknownMember => 'ஒரு உறுப்பினர்';

  @override
  String hostEarningsCreditedAt(String date) {
    return '$date IST அன்று வரவு';
  }

  @override
  String hostEarningsDuration(String duration) {
    return 'கட்டண அழைப்பு நேரம்: $duration';
  }

  @override
  String hostEarningsModeSplit(String voice, String video) {
    return 'குரல் $voice · வீடியோ $video';
  }

  @override
  String get hostEarningsDurationLabel => 'கட்டண அழைப்பு நேரம்';

  @override
  String get hostEarningsLifetimeInfo =>
      'நீங்கள் சேர்ந்ததிலிருந்து அழைப்புகள் மற்றும் செய்திகளுக்காகப் பெற்ற மொத்த வரவு. தேர்ந்தெடுத்த காலத்திற்கு வெளியே உள்ள வரவுகளும் அடங்கும். இது கிடைக்கும் இருப்பு அல்ல.';

  @override
  String get storeCheckoutBusy =>
      'உங்கள் பல கட்டணங்கள் ஏற்கனவே செயல்பாட்டில் உள்ளன. மீண்டும் முயல்வதற்கு முன் பரிவர்த்தனை வரலாற்றைப் பார்க்கவும்.';

  @override
  String get storeRechargeLimit => 'தற்போதைய ரீசார்ஜ் வரம்பை அடைந்துவிட்டீர்கள். பின்னர் மீண்டும் முயலவும்.';

  @override
  String get storePlanChanged => 'இந்தத் திட்டம் மாறிவிட்டது. விலைகளைப் புதுப்பித்துள்ளோம்; மீண்டும் தேர்வு செய்யவும்.';

  @override
  String get storePaymentUnavailable => 'தற்போது கட்டண வசதி கிடைக்கவில்லை. பின்னர் மீண்டும் முயலவும்.';

  @override
  String get storePurchaseOffline =>
      'கட்டண சேவையுடன் இணைக்க முடியவில்லை. இணைய இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.';

  @override
  String get paymentCheckoutIncompleteBody =>
      'கட்டணம் முடிவதற்கு முன் செக்அவுட் மூடப்பட்டது அல்லது நேரம் முடிந்தது. மீண்டும் முயலலாம். பணம் பிடித்திருந்தால், உறுதிப்படுத்தலைச் சரிபார்த்து வாலெட்டில் வரவு வைப்போம்.';

  @override
  String get paymentCompactCheckoutIncompleteBody => 'பணம் செலுத்தப்படவில்லை. மீண்டும் முயற்சிக்கலாம்.';

  @override
  String get paymentNotCompletedTitle => 'பணம் செலுத்துவது\nமுடிவடையவில்லை';

  @override
  String get paymentRecoveryTitle => 'பணம் உறுதிப்படுத்தல்';

  @override
  String get paymentRecoveryBody => 'உறுதிசெய்யப்பட்ட தொகை உங்கள் வாலட்டில் தானாகச் சேரும்.';

  @override
  String get paymentWalletSafeTitle => 'உங்கள் வாலட் பாதுகாப்பானது';

  @override
  String get paymentWalletSafeBody => 'பணம் உறுதியான பிறகே டைமண்டுகள் சேரும்.';

  @override
  String get storeCheckoutRateLimited =>
      'பணம் செலுத்தும் சேவை பிஸியாக உள்ளது. ஒரு நிமிடம் கழித்து முயலவும். பணம் பிடிக்கப்பட்டிருந்தால் முதலில் வாங்கிய வரலாற்றைப் பார்க்கவும்.';

  @override
  String get promoReminderEyebrow => 'உங்கள் வாலட்';

  @override
  String get promoReminderHeadline => 'உரையாடலைத் தொடருங்கள்';

  @override
  String get promoReminderTitle => 'டைமண்டுகளைச் சேர்க்கவும்';

  @override
  String promoTerms(String maximum, String minimum) {
    return '$maximum வரை தள்ளுபடி · குறைந்தபட்ச ரீசார்ஜ் $minimum';
  }

  @override
  String get promoSpinOdds => 'தினமும் ஒரு இலவச சுழற்சி. ஒவ்வொரு பிரிவுக்கும் சம வாய்ப்பு.';

  @override
  String get promoQuoteTitle => 'ரீசார்ஜைச் சரிபார்க்கவும்';

  @override
  String promoQuoteSavings(String amount) {
    return 'உங்கள் சேமிப்பு $amount';
  }

  @override
  String promoPay(String amount) {
    return '$amount செலுத்தவும்';
  }

  @override
  String get promoResume => 'தள்ளுபடி ரீசார்ஜைத் தொடரவும்';

  @override
  String get receiptExportTitle => 'வாங்கிய ரசீதுகளை மின்னஞ்சலில் அனுப்புங்கள்';

  @override
  String get receiptEmailLabel => 'மின்னஞ்சல் முகவரி';

  @override
  String get receiptCodeLabel => 'சரிபார்ப்புக் குறியீடு';

  @override
  String get receiptSendCode => 'குறியீட்டை அனுப்பு';

  @override
  String get receiptVerifyAndQueue => 'சரிபார்த்து ஏற்றுமதியை வரிசையில் சேர்';

  @override
  String get receiptCheckStatus => 'நிலையைச் சரிபார்';

  @override
  String get receiptQueued => 'ரசீது ஏற்றுமதி வரிசையில் உள்ளது. அதன் நிலையை இங்கே பாருங்கள்.';

  @override
  String get receiptAccepted => 'மின்னஞ்சல் சேவை உங்கள் ஏற்றுமதியை ஏற்றுக்கொண்டது. இன்பாக்ஸில் கிடைக்க நேரம் ஆகலாம்.';

  @override
  String get receiptCaptured => 'இந்த உள்ளூர் சோதனையில் ஏற்றுமதி பதிவானது. மின்னஞ்சல் எதுவும் அனுப்பப்படவில்லை.';

  @override
  String get receiptEmpty => 'இந்தக் காலத்தில் வெற்றிகரமான கொள்முதல்கள் எதுவும் கிடைக்கவில்லை.';

  @override
  String get receiptFailed => 'இந்த ஏற்றுமதி அனுப்பப்படவில்லை. மீண்டும் முயலும்முன் அதன் நிலையைப் பாருங்கள்.';

  @override
  String get receiptReview =>
      'சென்றடைந்ததை உறுதிசெய்ய முடியவில்லை. மற்றொரு ஏற்றுமதிக்கு முன் உதவிக் குழுவைத் தொடர்புகொள்ளுங்கள்.';

  @override
  String get receiptCodeSent => 'சரிபார்ப்புக் குறியீடு அனுப்பப்பட்டது. அது 10 நிமிடங்களில் காலாவதியாகும்.';

  @override
  String get receiptRetry => 'மீண்டும் முயலுங்கள்';

  @override
  String get receiptClose => 'மூடு';

  @override
  String get safetyIndiaRegion => 'இந்தியா';

  @override
  String get safetyBundledEmergency => 'காவல், தீயணைப்பு மற்றும் மருத்துவ அவசர சேவை';

  @override
  String get safetyBundledNote =>
      'இந்தியாவிற்காக ஆய்வுசெய்யப்பட்ட அவசர உதவி விவரம். அவசர சேவைகளைத் தொடர்புகொள்ள அழைப்பானைப் பயன்படுத்துங்கள்.';

  @override
  String get receiptNewExport => 'புதிய ஏற்றுமதி';

  @override
  String get receiptRecoverPending =>
      'ஏற்றுமதியின் முடிவு தெரியவில்லை. அதே கோரிக்கையின் நிலையை மீட்டெடுக்க மீண்டும் முயலுங்கள்.';

  @override
  String get payoutTestNotice =>
      'சோதனை முறை: உண்மையான பணம் செலுத்தப்படாது. கற்பனையான அடையாளம் மற்றும் வங்கி விவரங்களை மட்டும் பயன்படுத்தவும்.';

  @override
  String get payoutWithdrawalRule =>
      'குறைந்தபட்சம் ₹100. ஏற்ற பிறகு 24 மணிநேரத்திற்கு ஒருமுறை பணமெடுக்கலாம். சரிபார்க்கப்பட்ட KYC மற்றும் OTP தேவை.';

  @override
  String payoutNextWithdrawal(String time) {
    return 'அடுத்த பணமெடுப்பு: $time';
  }

  @override
  String get payoutFundsHeld => 'வழங்குநர் முடிவைச் சரிபார்க்கும் வரை தொகை ஒதுக்கப்பட்டுள்ளது.';

  @override
  String get payoutFundsReturned => 'தொகை விடுவிக்கப்பட்டது அல்லது உங்கள் வருமானத்திற்குத் திருப்பப்பட்டது.';

  @override
  String get payoutStatusReview => 'மதிப்பாய்வில் உள்ளது';

  @override
  String get payoutStatusCancelled => 'ரத்து செய்யப்பட்டது';

  @override
  String get payoutStatusReversed => 'திருப்பப்பட்டது';

  @override
  String get payoutCurrencySymbol => '₹';

  @override
  String payoutMaximum(String amount) {
    return 'ஒரு சோதனைப் பணமெடுப்பிற்கு அதிகபட்சம் $amount.';
  }

  @override
  String get payoutKycRejectedTitle => 'உங்கள் விவரங்களைப் புதுப்பிக்கவும்';

  @override
  String get payoutKycRejectedBody =>
      'உங்கள் விவரங்களில் மாற்றங்கள் தேவை. சரிபார்த்துத் திருத்தி மீண்டும் சமர்ப்பிக்கவும்.';

  @override
  String get withdrawTds => 'டிடிஎஸ்';

  @override
  String get withdrawGst => 'ஜிஎஸ்டி';

  @override
  String get withdrawTaxReviewPending =>
      'வரி கொள்கை ஆய்வில் உள்ளதால் டிடிஎஸ் மற்றும் ஜிஎஸ்டி பிடித்தங்கள் முடக்கப்பட்டுள்ளன.';

  @override
  String get hostEarningsAvailable => 'திரும்பப் பெறக் கிடைக்கும் தொகை';

  @override
  String get hostEarningsToday => 'இன்றைய வருவாய்';

  @override
  String get hostEarningsVerifyToWithdraw => 'பணம் பெற உங்கள் அடையாளத்தைச் சரிபார்க்கவும்';

  @override
  String get hostEarningsIdentity => 'அடையாளச் சரிபார்ப்பு';

  @override
  String get hostEarningsRequired => 'தேவை';

  @override
  String get hostEarningsAccount => 'பணம் பெறும் கணக்கு';

  @override
  String get hostEarningsAddAccount => 'கணக்கைச் சேர்';

  @override
  String get hostEarningsWithdraw => 'பணம் பெறு';

  @override
  String hostEarningsWithdrawalRule(String amount) {
    return 'குறைந்தபட்சம் $amount · 24 மணிநேரத்திற்கு ஒருமுறை';
  }

  @override
  String get hostEarningsEmptyToday => 'இன்று வருவாய் இல்லை';

  @override
  String get hostEarningsEmptyShort => 'உங்கள் அழைப்பு மற்றும் செய்தி வருவாய் இங்கே தோன்றும்.';

  @override
  String get hostEarningsViewKyc => 'KYC நிலையைப் பார்';

  @override
  String get hostEarningsWithdrawUnavailable => 'தற்போது பணம் பெற இயலாது.';

  @override
  String hostEarningsPaidCount(int count) {
    return 'கட்டணம்: $count';
  }

  @override
  String get kycBackToEarnings => 'வருவாய்க்குத் திரும்பு';

  @override
  String get kycReuploadDocument => 'ஆவணத்தை மீண்டும் பதிவேற்று';

  @override
  String get kycActionRequired => 'நடவடிக்கை தேவை';

  @override
  String get kycReviewerNote => 'ஆய்வாளரின் குறிப்பு';

  @override
  String get kycReviewInProgress => 'ஆய்வு நடைபெறுகிறது';

  @override
  String get kycVerificationComplete => 'சரிபார்ப்பு முடிந்தது';

  @override
  String get kycChangesRequested => 'மாற்றங்கள் கோரப்பட்டன';

  @override
  String get callBalanceWarningTitle => 'அழைப்பு நேரம் முடியப் போகிறது';

  @override
  String callBalanceWarningMinutes(int minutes, int seconds) {
    return 'உங்கள் அழைப்பு $minutes நிமிடம் $seconds வினாடிகளில் முடியும். தொடர்ந்து பேச இப்போதே வைரங்களைச் சேர்க்கவும்.';
  }

  @override
  String callBalanceWarningSeconds(int seconds) {
    return 'உங்கள் அழைப்பு $seconds வினாடிகளில் முடியும். தொடர்ந்து பேச இப்போதே வைரங்களைச் சேர்க்கவும்.';
  }

  @override
  String get callBalanceAddNow => 'இப்போதே வைரங்களைச் சேர்க்கவும்';
}
