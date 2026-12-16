// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Telugu (`te`).
class AppLocalizationsTe extends AppLocalizations {
  AppLocalizationsTe([String locale = 'te']) : super(locale);

  @override
  String get leaderboardHeroTitle => 'అత్యధికంగా సంపాదించినవారు';

  @override
  String get leaderboardDaily => 'రోజువారీ';

  @override
  String get leaderboardWeekly => 'వారంవారీ';

  @override
  String get leaderboardMonthly => 'నెలవారీ';

  @override
  String get leaderboardVisibility => 'లీడర్‌బోర్డులో నన్ను చూపించు';

  @override
  String leaderboardUpdated(String time) {
    return 'నవీకరణ $time IST · ప్రతి 5 నిమిషాలకు';
  }

  @override
  String get leaderboardActionFailed => 'నవీకరించలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get leaderboardShowMore => 'మరిన్ని హోస్ట్‌లు';

  @override
  String get leaderboardHidden => 'లీడర్‌బోర్డు నుండి దాచబడింది';

  @override
  String leaderboardNext(String amount) {
    return 'ముందుకు వెళ్లడానికి $amount';
  }

  @override
  String leaderboardPodiumEarnings(String place, String name, String amount) {
    return '$place, $name, సంపాదన $amount';
  }

  @override
  String leaderboardRowEarnings(int rank, String name, String amount) {
    return 'ర్యాంక్ $rank, $name, సంపాదన $amount';
  }

  @override
  String leaderboardOwnEarnings(int rank, String amount) {
    return 'మీరు, ర్యాంక్ $rank, సంపాదన $amount';
  }

  @override
  String leaderboardOwnUnranked(String amount) {
    return 'మీరు, ఇంకా ర్యాంక్ లేదు, సంపాదన $amount';
  }

  @override
  String get offerPlayfulLineOne => 'ఇంకొంచెం.';

  @override
  String get offerPlayfulLineTwo => 'మరింత సరదా.';

  @override
  String get offerPlayfulSubtitle => 'మీ ప్రత్యేక డైమండ్ ఆఫర్ వచ్చేసింది!';

  @override
  String get offerPlayfulReminderSubtitle => 'మీ తదుపరి సంభాషణ ఇక్కడే మొదలవుతుంది!';

  @override
  String offerTreasureSavings(String amount, String percent) {
    return '$amount ఆదా · $percent% తగ్గింపు';
  }

  @override
  String get offerTreasureSecure => 'Razorpay ద్వారా సురక్షిత చెల్లింపు';

  @override
  String get offerClaim => 'ఈ ఆఫర్ పొందండి';

  @override
  String get offerLimitedRibbon => 'పరిమిత సమయ ఆఫర్';

  @override
  String get offerStandardRibbon => 'డైమండ్ ఆఫర్';

  @override
  String get offerSpecialRibbon => 'ప్రత్యేక\nఆఫర్';

  @override
  String get offerPackageRibbon => 'డైమండ్\nప్యాక్';

  @override
  String offerTopUpTitle(String wallet) {
    return 'మీ $wallet టాప్ అప్ చేయండి';
  }

  @override
  String get purchaseBadge => 'డైమండ్ ప్యాకేజ్';

  @override
  String purchaseTitle(String name) {
    return '$name ప్యాకేజ్';
  }

  @override
  String get purchaseDefaultTitle => 'డైమండ్ ప్యాకేజ్';

  @override
  String get purchaseSubtitle => 'మరిన్ని డైమండ్‌లు, మరింత ఆనందం!';

  @override
  String get purchaseOneTime => 'ఒకసారి కొనుగోలు';

  @override
  String get purchaseBenefitsTitle => 'మీకు ఏమి లభిస్తుంది';

  @override
  String get purchaseBenefitsEquivalentUsage => 'సమాన వినియోగ ఎంపికలు';

  @override
  String get purchaseVoice => 'వాయిస్ కాల్స్';

  @override
  String get purchaseVideo => 'వీడియో కాల్స్';

  @override
  String get purchaseChat => 'చాట్ సందేశాలు';

  @override
  String purchaseMinutes(int minutes) {
    return '$minutes నిమిషాలు';
  }

  @override
  String purchaseMinutesSeconds(int minutes, int seconds) {
    return '$minutes నిమిషాలు $seconds సెకన్లు';
  }

  @override
  String purchaseSeconds(int seconds) {
    return '$seconds సెకన్లు';
  }

  @override
  String purchaseMinuteRate(String diamonds) {
    return '$diamonds డైమండ్‌లు/నిమిషం';
  }

  @override
  String purchaseChatRate(String diamonds, int messages) {
    return '$diamonds డైమండ్ / $messages సందేశాలు';
  }

  @override
  String get purchaseUsageDisclaimer => 'చూపిన వినియోగం ఒక అంచనా. మీ డైమండ్‌లను మూడు సేవల్లోనూ ఉపయోగించవచ్చు.';

  @override
  String purchaseContinue(String price) {
    return '$price చెల్లించండి';
  }

  @override
  String get purchaseSecurePrefix => 'సురక్షిత చెల్లింపు సేవ';

  @override
  String get purchasePaymentBrand => 'Razorpay';

  @override
  String get purchaseUnavailable => 'ప్రస్తుతం వినియోగ అంచనాలు అందుబాటులో లేవు.';

  @override
  String storeLegacyBalance(String amount) {
    return 'పాత బ్యాలెన్స్: $amount డైమండ్‌లు';
  }

  @override
  String storeNewBalance(String amount) {
    return 'కొత్త బ్యాలెన్స్: $amount డైమండ్‌లు';
  }

  @override
  String get storeWholeDiamondPolicy =>
      'కొత్త ప్యాకేజీలు మరియు ఛార్జీలు పూర్తి డైమండ్‌లను ఉపయోగిస్తాయి. పాత బ్యాలెన్స్‌కు అసలు సేవా రేట్లు మరియు ఖచ్చితమైన భిన్నాలు అలాగే ఉంటాయి.';

  @override
  String chatPaidBlockPrice(int diamonds, int messages) {
    return 'ఉచిత పరిమితి తర్వాత: డెలివరీ అయిన ప్రతి $messages సందేశాలకు $diamonds డైమండ్';
  }

  @override
  String chatPaidBlockProgress(int delivered, int messages) {
    return 'ఈ చెల్లింపు బ్లాక్‌లో డెలివరీ అయినవి: $delivered/$messages';
  }

  @override
  String get hostEarningsApproved => 'ఆమోదించిన ఆదాయం';

  @override
  String get hostEarningsPending => 'పెండింగ్‌లో ఉన్న ఆదాయం';

  @override
  String chatPaidMessagePrice(String price) {
    return 'ఉచిత పరిమితి తర్వాత ప్రతి సందేశానికి $price';
  }

  @override
  String get incomingIsCalling => 'మీకు కాల్ చేస్తున్నారు';

  @override
  String get incomingTapToAnswer => 'సమాధానం ఇవ్వడానికి నొక్కండి';

  @override
  String get incomingOneTap => 'కనెక్ట్ కావడానికి ఒకసారి నొక్కండి';

  @override
  String get callFloatingUnavailable =>
      'ఫ్లోటింగ్ వీక్షణ అందుబాటులో లేదు. Dilki తెరిచి ఉంచండి లేదా కొనసాగుతున్న కాల్ నోటిఫికేషన్ ద్వారా ఆడియో కొనసాగించండి.';

  @override
  String get inCallBackgroundUnavailable =>
      'ఈ కాల్ కొనసాగించడానికి Dilki తెరిచి ఉంచండి. బ్యాక్‌గ్రౌండ్ కాలింగ్ అందుబాటులో లేదు.';

  @override
  String get languageNativeName => 'తెలుగు';

  @override
  String get languageEnglishName => 'Telugu';

  @override
  String get brandName => 'Dilki';

  @override
  String get splashHeadline => 'మిమ్మల్ని అర్థం చేసుకునే వారితో మాట్లాడండి.';

  @override
  String get splashDescription => 'మీకు స్నేహితుడు కావాలనుకున్నప్పుడల్లా, నిజమైన వ్యక్తులతో నిజమైన సంభాషణలు.';

  @override
  String get getStarted => 'ప్రారంభించండి';

  @override
  String get changeLanguage => 'భాష మార్చండి';

  @override
  String legalAgreement(String terms, String privacy) {
    return 'కొనసాగడం ద్వారా, మీరు మా $terms మరియు $privacy కి అంగీకరిస్తున్నారు';
  }

  @override
  String get termsLink => 'నిబంధనలు';

  @override
  String get privacyLink => 'గోప్యతా విధానం';

  @override
  String get languageSheetTitle => 'మీ భాషను ఎంచుకోండి';

  @override
  String get back => 'వెనుకకు';

  @override
  String stepOf(int step, int total) {
    return 'దశ $step / $total';
  }

  @override
  String get offlineBanner => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get genericError => 'ఇప్పుడు కనెక్ట్ కాలేకపోయాం. కాసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get phoneTitle => 'మిమ్మల్ని ఎలా సంప్రదించాలి?';

  @override
  String get phoneDescription => 'ఇది మీరేనని నిర్ధారించడానికి ఒక కోడ్ పంపుతాం.';

  @override
  String get phoneHint => '98765 43210';

  @override
  String get phoneEntryHint => 'ఫోన్ నంబర్ నమోదు చేయండి';

  @override
  String get phoneGetOtp => 'OTP పొందండి';

  @override
  String phoneCountryCode(String dialCode) {
    return 'దేశ కోడ్ $dialCode';
  }

  @override
  String get phoneFieldLabel => 'ఫోన్ నంబర్';

  @override
  String get phonePrivacy => 'మీ నంబర్‌ను సైన్ ఇన్ కోసం మాత్రమే వాడతాం.';

  @override
  String get sendCode => 'వెరిఫికేషన్ కోడ్ పంపండి';

  @override
  String get phoneInvalid => 'ఈ నంబర్ సరిగ్గా కనిపించడం లేదు. చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String phoneRateLimited(String time) {
    return 'చాలా ప్రయత్నాలు. $time తర్వాత మళ్లీ ప్రయత్నించండి';
  }

  @override
  String get phoneSendFailed => 'ఇప్పుడు కోడ్ పంపలేకపోయాం. కాసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get phoneBlocked => 'ఈ నంబర్‌ను వాడలేరు. దయచేసి సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get otpTitle => 'OTP నమోదు చేయండి';

  @override
  String otpSentTo(String phone) {
    return 'కోడ్ $phone కి పంపబడింది';
  }

  @override
  String get changeNumber => 'నంబర్ మార్చండి';

  @override
  String get otpFieldLabel => 'వెరిఫికేషన్ కోడ్';

  @override
  String otpResendIn(String time) {
    return '$time తర్వాత కోడ్ మళ్లీ పంపవచ్చు';
  }

  @override
  String get otpResend => 'కోడ్ మళ్లీ పంపండి';

  @override
  String get otpResending => 'కొత్త కోడ్ పంపుతున్నాం…';

  @override
  String get otpCodeSent => 'కోడ్ మళ్లీ పంపబడింది';

  @override
  String get verify => 'ధృవీకరించండి';

  @override
  String get otpWrong => 'ఈ కోడ్ సరైనది కాదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String otpLocked(String time) {
    return 'చాలా ప్రయత్నాలు. $time తర్వాత మళ్లీ ప్రయత్నించండి';
  }

  @override
  String get otpExpired => 'ఈ కోడ్ గడువు ముగిసింది. కొత్తది అడగండి.';

  @override
  String get genderTitle => 'మీ లింగాన్ని ఎంచుకోండి';

  @override
  String get genderDescription => 'దీన్ని తర్వాత మార్చలేరు, జాగ్రత్తగా ఎంచుకోండి.';

  @override
  String get genderFemale => 'స్త్రీ';

  @override
  String get genderFemaleDescription => 'నేను స్త్రీని';

  @override
  String get genderMale => 'పురుషుడు';

  @override
  String get genderMaleDescription => 'నేను పురుషుడిని';

  @override
  String get genderPermanence => 'నిర్ధారించిన తర్వాత లింగాన్ని మార్చలేరు. జాగ్రత్తగా ఎంచుకోండి.';

  @override
  String get genderLocked => 'మీ లింగం లాక్ చేయబడింది.';

  @override
  String get genderContinue => 'కొనసాగించండి';

  @override
  String get genderConfirmFemale => 'స్త్రీ అని నిర్ధారించాలా?';

  @override
  String get genderConfirmMale => 'పురుషుడు అని నిర్ధారించాలా?';

  @override
  String get genderConfirmBody => 'ఇది శాశ్వతం.';

  @override
  String get genderConfirm => 'నిర్ధారించండి';

  @override
  String get genderGoBack => 'వెనుకకు వెళ్లండి';

  @override
  String get roleTitle => 'మీరు Dilki ను ఎలా ఉపయోగించాలనుకుంటున్నారు?';

  @override
  String get roleDescription => 'దీన్ని తర్వాత మార్చవచ్చు.';

  @override
  String get roleUser => 'యూజర్‌గా చూడండి';

  @override
  String get roleUserDescription => 'హోస్ట్‌లతో మాట్లాడి సంభాషణలను ఆస్వాదించండి.';

  @override
  String get roleHost => 'హోస్ట్ అయి సంపాదించండి';

  @override
  String get roleHostDescription => 'వెరిఫై అయి మీ సంభాషణల ద్వారా సంపాదించండి.';

  @override
  String get roleContinue => 'కొనసాగించండి';

  @override
  String get permissionsTitle => 'మిమ్మల్ని సిద్ధం చేద్దాం';

  @override
  String get permissionsDescription => 'కాల్స్ మరియు అప్‌డేట్‌లు పని చేయడానికి మూడు అనుమతులు అడుగుతాం.';

  @override
  String get permissionsCamera => 'కెమెరా';

  @override
  String get permissionsCameraDescription => 'వీడియో కాల్స్‌లో మీరు, హోస్ట్ ఒకరినొకరు చూసుకోవడానికి.';

  @override
  String get permissionsMicrophone => 'మైక్రోఫోన్';

  @override
  String get permissionsMicrophoneDescription => 'వాయిస్ మరియు వీడియో కాల్స్‌లో మాట్లాడటానికి.';

  @override
  String get permissionsNotifications => 'నోటిఫికేషన్‌లు';

  @override
  String get permissionsNotificationsDescription => 'వచ్చే కాల్స్, మెసేజ్‌లు మిస్ కాకుండా.';

  @override
  String get permissionsGrant => 'అనుమతులు ఇవ్వండి';

  @override
  String get permissionsNotNow => 'ఇప్పుడు కాదు';

  @override
  String get permissionsCameraOffTitle => 'కెమెరా అనుమతి ఆఫ్‌లో ఉంది';

  @override
  String get permissionsCameraOffBody => 'వీడియో వాడటానికి సెట్టింగ్స్‌లో దీన్ని ఆన్ చేయండి.';

  @override
  String get permissionsMicrophoneOffTitle => 'మైక్రోఫోన్ అనుమతి ఆఫ్‌లో ఉంది';

  @override
  String get permissionsMicrophoneOffBody => 'కాల్స్‌లో మాట్లాడటానికి సెట్టింగ్స్‌లో దీన్ని ఆన్ చేయండి.';

  @override
  String get permissionsNotificationsOffTitle => 'నోటిఫికేషన్‌లు ఆఫ్‌లో ఉన్నాయి';

  @override
  String get permissionsNotificationsOffBody => 'కాల్స్ మిస్ కాకుండా సెట్టింగ్స్‌లో వీటిని ఆన్ చేయండి.';

  @override
  String get permissionsOpenSettings => 'సెట్టింగ్స్ తెరవండి';

  @override
  String get restoreTitle => 'మీ ఖాతా తొలగింపుకు షెడ్యూల్ చేయబడింది';

  @override
  String restoreDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count రోజులు మిగిలి ఉన్నాయి',
      one: 'చివరి రోజు',
    );
    return '$_temp0';
  }

  @override
  String restoreDeletionDate(String date) {
    return 'మీ ఖాతా $date న శాశ్వతంగా తొలగించబడుతుంది.';
  }

  @override
  String get restoreDiamondBalance => 'డైమండ్ బ్యాలెన్స్';

  @override
  String get restoreHostStatus => 'హోస్ట్ స్థితి';

  @override
  String get restoreApprovedHost => 'ఆమోదించబడిన హోస్ట్';

  @override
  String get restoreNotHost => 'హోస్ట్ కాదు';

  @override
  String get restorePendingWithdrawals => 'పెండింగ్ విత్‌డ్రాలు';

  @override
  String get restoreNoPendingWithdrawals => 'ఏమీ లేవు';

  @override
  String get restoreWarning =>
      'మీ ప్రొఫైల్ మరియు యాప్ యాక్సెస్ తీసివేయబడతాయి. ఆర్థిక రికార్డులు, చెల్లించాల్సిన ఆదాయం భద్రపరిచిన ఖాతా రిఫరెన్స్‌తో అనుసంధానమై ఉంటాయి.';

  @override
  String get restoreButton => 'నా ఖాతాను పునరుద్ధరించండి';

  @override
  String get restoreContinueDeletion => 'తొలగింపు కొనసాగించండి';

  @override
  String get restoreContactSupport => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get restoreAdminOnly => 'ఈ తొలగింపును అడ్మిన్ మాత్రమే రద్దు చేయగలరు. సహాయం కోసం సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get restoreLimitReached => 'మీరు పునరుద్ధరణ పరిమితిని చేరుకున్నారు. సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get cameraLookTitle => 'కెమెరా వైపు చూడండి';

  @override
  String get cameraFaceCircleBody => 'మీ ముఖాన్ని వృత్తం లోపల ఉంచండి.';

  @override
  String get cameraShutter => 'ఫోటో తీయండి';

  @override
  String get cameraOffTitle => 'కెమెరా అనుమతి ఆఫ్‌లో ఉంది';

  @override
  String get cameraOffBody => 'కెమెరా వాడటానికి సెట్టింగ్స్‌లో దీన్ని ఆన్ చేయండి.';

  @override
  String get cameraOpenSettings => 'సెట్టింగ్స్ తెరవండి';

  @override
  String get cameraNotNow => 'ఇప్పుడు కాదు';

  @override
  String get underageTitle => 'ఈ యాప్ వాడటానికి మీ వయసు 18 లేదా అంతకంటే ఎక్కువ ఉండాలి';

  @override
  String get underageBody =>
      'Dilki పెద్దలకు మాత్రమే. ఇది పొరపాటు అని మీకు అనిపిస్తే, సపోర్ట్‌ను సంప్రదించండి, మేము పరిశీలిస్తాం.';

  @override
  String get underageReadPolicy => 'మా విధానం చదవండి';

  @override
  String get underageContactSupport => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get underageLogOut => 'లాగ్ అవుట్';

  @override
  String restrictedSuspendedTitle(String date) {
    return 'ఖాతా $date వరకు సస్పెండ్ చేయబడింది';
  }

  @override
  String get restrictedBannedTitle => 'ఖాతా శాశ్వతంగా నిషేధించబడింది';

  @override
  String restrictedTimeLeftDays(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days రోజులు', one: '1 రోజు');
    String _temp1 = intl.Intl.pluralLogic(hours, locale: localeName, other: ' $hours గంటలు', one: ' 1 గంట', zero: '');
    return '$_temp0$_temp1 మిగిలి ఉంది';
  }

  @override
  String restrictedTimeLeftHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hours గంటలు మిగిలి ఉన్నాయి',
      one: '1 గంట మిగిలి ఉంది',
    );
    return '$_temp0';
  }

  @override
  String restrictedTimeLeftMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes నిమిషాలు మిగిలి ఉన్నాయి',
      one: '1 నిమిషం మిగిలి ఉంది',
    );
    return '$_temp0';
  }

  @override
  String get restrictedReasonLabel => 'కారణం';

  @override
  String get restrictedReferenceLabel => 'రిఫరెన్స్ ID';

  @override
  String get restrictedDateLabel => 'తేదీ';

  @override
  String get restrictedReasonInappropriateContent => 'అనుచిత కంటెంట్';

  @override
  String get restrictedReasonHarassment => 'వేధింపు లేదా దూషణ';

  @override
  String get restrictedReasonFraud => 'మోసం లేదా స్కామ్';

  @override
  String get restrictedReasonImpersonation => 'వేరొకరిలా నటించడం';

  @override
  String get restrictedSuspendedInfo =>
      'అప్పటివరకు మీరు కాల్ చేయలేరు, కాల్ తీసుకోలేరు, మెసేజ్ పంపలేరు. మీ డైమండ్‌లు వాలెట్‌లోనే ఉంటాయి.';

  @override
  String get restrictedSuspendedHostInfo =>
      'అప్పటివరకు మీరు ఆన్‌లైన్‌కి రాలేరు. సమీక్ష పూర్తయ్యే వరకు మీ పెండింగ్ సంపాదన నిలిపివేయబడింది.';

  @override
  String get restrictedBannedInfo => 'మీరు ఇకపై Dilki వాడలేరు. ఇది పొరపాటు అని అనిపిస్తే సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get restrictedContactSupport => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get restrictedGuidelines => 'కమ్యూనిటీ మార్గదర్శకాలు';

  @override
  String get restrictedLogOut => 'లాగ్ అవుట్';

  @override
  String get restrictedRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get strikeTagWarning => 'హెచ్చరిక';

  @override
  String strikeTagStrike(int number, int limit) {
    return 'స్ట్రైక్ $number / $limit';
  }

  @override
  String get strikeTagFinal => 'చివరి హెచ్చరిక';

  @override
  String get strikeTitle => 'ఇటీవలి ఒక కాల్‌లో సమస్య కనిపించింది';

  @override
  String get strikeViolationLabel => 'ఉల్లంఘన';

  @override
  String get strikeCallLabel => 'కాల్ సమయం';

  @override
  String get strikeExpiresLabel => 'గడువు';

  @override
  String get strikeViolationInappropriateContent => 'అనుచిత కంటెంట్';

  @override
  String get strikeViolationHarassment => 'వేధింపు లేదా దూషణ';

  @override
  String get strikeViolationFraud => 'మోసం లేదా స్కామ్';

  @override
  String get strikeViolationImpersonation => 'వేరొకరిలా నటించడం';

  @override
  String get strikeConsequenceNone => 'ఇది ఒక హెచ్చరిక. మీ ఖాతాపై ఎలాంటి చర్య తీసుకోలేదు.';

  @override
  String strikeConsequenceSearch(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days రోజులు సెర్చ్‌లో మీ ప్రొఫైల్ తక్కువగా కనిపిస్తుంది.',
      one: '1 రోజు సెర్చ్‌లో మీ ప్రొఫైల్ తక్కువగా కనిపిస్తుంది.',
    );
    return '$_temp0';
  }

  @override
  String strikeConsequenceVisibility(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days రోజులు మీ ప్రొఫైల్ తక్కువగా కనిపిస్తుంది.',
      one: '1 రోజు మీ ప్రొఫైల్ తక్కువగా కనిపిస్తుంది.',
    );
    return '$_temp0';
  }

  @override
  String get strikeConsequenceSuspension => 'ఇంకో స్ట్రైక్ వస్తే మీ ఖాతా సస్పెండ్ అవుతుంది.';

  @override
  String get strikeAcknowledge => 'అర్థమైంది';

  @override
  String get strikeGuidelines => 'కమ్యూనిటీ మార్గదర్శకాలు';

  @override
  String get strikeAppeal => 'అంగీకరించరా? అప్పీల్ చేయండి';

  @override
  String get strikeRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get strikeLoading => 'లోడ్ అవుతోంది';

  @override
  String get strikeThumbnailLabel => 'ఫ్లాగ్ చేసిన కంటెంట్ మసక ప్రివ్యూ';

  @override
  String get underageHeading => 'ఈ యాప్ వాడటానికి మీ వయసు 18 లేదా అంతకంటే ఎక్కువ ఉండాలి';

  @override
  String get underageMessage =>
      'Dilki పెద్దలకు మాత్రమే. ఇది పొరపాటు అని మీకు అనిపిస్తే, సపోర్ట్‌ను సంప్రదించండి, మేము పరిశీలిస్తాం.';

  @override
  String get systemNoInternetTitle => 'ఇంటర్నెట్ కనెక్షన్ లేదు';

  @override
  String get systemNoInternetBody => 'మీ Wi-Fi లేదా మొబైల్ డేటాను చూసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get systemRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get systemOpenSettings => 'సెట్టింగ్స్ తెరవండి';

  @override
  String get systemServerErrorTitle => 'ఏదో తప్పు జరిగింది';

  @override
  String get systemServerErrorBody => 'దయచేసి కాసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String systemErrorCode(String code) {
    return 'ఎర్రర్ కోడ్: $code';
  }

  @override
  String get systemCopyErrorCode => 'ఎర్రర్ కోడ్ కాపీ చేయండి';

  @override
  String systemMaintenanceBackBy(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat('h:mm a', localeName);
    final String timeString = timeDateFormat.format(time);

    return '$timeString కల్లా తిరిగి వస్తాం.';
  }

  @override
  String get systemMaintenanceAutoRetry => 'మేము ఆటోమేటిక్‌గా మళ్లీ ప్రయత్నిస్తాం.';

  @override
  String systemMaintenanceRetryEvery(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'ప్రతి $seconds సెకన్లకు మళ్లీ ప్రయత్నిస్తున్నాం',
      one: 'ప్రతి సెకనుకు మళ్లీ ప్రయత్నిస్తున్నాం',
    );
    return '$_temp0';
  }

  @override
  String get systemForceUpdateTitle => 'అప్‌డేట్ తప్పనిసరి';

  @override
  String get systemForceUpdateBody =>
      'Dilki యొక్క ఈ వెర్షన్‌కు ఇకపై సపోర్ట్ లేదు. యాప్ వాడుతూ ఉండటానికి అప్‌డేట్ చేయండి.';

  @override
  String get systemUpdateNow => 'ఇప్పుడే అప్‌డేట్ చేయండి';

  @override
  String get systemRegionTitle => 'Dilki మీ దేశంలో అందుబాటులో లేదు';

  @override
  String get systemRegionBody => 'త్వరలో అక్కడికి వస్తామని ఆశిస్తున్నాం.';

  @override
  String get systemContactSupport => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get systemSoftUpdateTitle => 'కొత్త వెర్షన్ సిద్ధంగా ఉంది';

  @override
  String get systemSoftUpdateBody => 'తాజా సవరణలు, ఫీచర్ల కోసం అప్‌డేట్ చేయండి.';

  @override
  String get systemSoftUpdateUpdate => 'అప్‌డేట్';

  @override
  String get systemSoftUpdateNotNow => 'ఇప్పుడు కాదు';

  @override
  String get legalTitleTerms => 'సేవా నిబంధనలు';

  @override
  String get legalTitlePrivacy => 'గోప్యతా విధానం';

  @override
  String get legalTitleCommunityGuidelines => 'కమ్యూనిటీ మార్గదర్శకాలు';

  @override
  String get legalUpdatedTitle => 'అప్‌డేట్ చేసిన నిబంధనలు';

  @override
  String get legalAgreeUpdated => 'అప్‌డేట్ చేసిన సేవా నిబంధనలను చదివి అంగీకరిస్తున్నాను.';

  @override
  String get legalAcceptContinue => 'అంగీకరించి కొనసాగించండి';

  @override
  String legalVersionLine(String version, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM y', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'వెర్షన్ $version · $dateString నుండి అమలు';
  }

  @override
  String get legalOpenInBrowser => 'బ్రౌజర్‌లో తెరవండి';

  @override
  String get legalOfflineCached => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. సేవ్ చేసిన కాపీ చూపిస్తున్నాం.';

  @override
  String get legalLoadFailed => 'దీన్ని లోడ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get legalTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get legalTextSizeSymbol => 'A';

  @override
  String get legalTextSmaller => 'చిన్న టెక్స్ట్';

  @override
  String get legalTextLarger => 'పెద్ద టెక్స్ట్';

  @override
  String get profileTitle => 'మీ ప్రొఫైల్ సెటప్ చేయండి';

  @override
  String get profileSubtitle => 'మిమ్మల్ని ఇతరులు ఇలా చూస్తారు.';

  @override
  String get profileSubtitleHost => 'కాల్ చేసేవారు మిమ్మల్ని ఇలా చూస్తారు.';

  @override
  String get profileAddPhoto => 'ఫోటో జోడించండి';

  @override
  String get profileChangePhoto => 'ఫోటో మార్చండి';

  @override
  String get profilePhotoUploading => 'మీ ఫోటో అప్‌లోడ్ అవుతోంది';

  @override
  String get profilePhotoRejected => 'ఈ ఫోటోను వాడలేం. మరొకటి ప్రయత్నించండి.';

  @override
  String get profileNicknameLabel => 'నిక్‌నేమ్';

  @override
  String profileNicknameCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String get profileNicknameHint => 'మీ నిక్‌నేమ్';

  @override
  String get profileNicknameHelper => 'అక్షరాలు, అంకెలు, స్పేస్‌లు మరియు అండర్‌స్కోర్.';

  @override
  String get profileNicknameRejected => 'దయచేసి మీ నిక్‌నేమ్‌లో ఫోన్ నంబర్లు, అసభ్య పదాలు ఉపయోగించవద్దు.';

  @override
  String get profileDobLabel => 'పుట్టిన తేదీ';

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
    return 'వయసు $age';
  }

  @override
  String profileDobHelper(int age) {
    return 'మీ వయసు $age లేదా అంతకంటే ఎక్కువ ఉండాలి. దీన్ని తర్వాత మార్చలేరు.';
  }

  @override
  String get profileStateLabel => 'రాష్ట్రం';

  @override
  String get profileStateHint => 'మీ రాష్ట్రాన్ని ఎంచుకోండి';

  @override
  String get profileStateHelper => 'దీన్ని తర్వాత మార్చవచ్చు.';

  @override
  String get profileLanguagesLabel => 'మీరు మాట్లాడే భాషలు';

  @override
  String profileLanguagesCount(int count, int max) {
    return '$count / $max';
  }

  @override
  String profileLanguagesHelper(int min, int max) {
    return '$min నుండి $max ఎంచుకోండి';
  }

  @override
  String profileLanguagesLimit(int max) {
    return 'మీరు గరిష్టంగా $max ఎంచుకోవచ్చు';
  }

  @override
  String get profileReferralToggle => 'రెఫరల్ కోడ్ ఉందా?';

  @override
  String get profileReferralHint => 'కోడ్ నమోదు చేయండి';

  @override
  String get profileReferralInvalid => 'ఈ కోడ్ సరిగ్గా కనిపించడం లేదు. అయినా మీరు కొనసాగవచ్చు.';

  @override
  String get profileCompleteSetup => 'సెటప్ పూర్తి చేయండి';

  @override
  String get profileContinue => 'కొనసాగించండి';

  @override
  String get profilePhotoSheetTitle => 'ప్రొఫైల్ ఫోటో';

  @override
  String get profileTakePhoto => 'ఫోటో తీయండి';

  @override
  String get profileChoosePhoto => 'ఫోటో ఎంచుకోండి';

  @override
  String get profileChooseFromGallery => 'గ్యాలరీ నుండి ఎంచుకోండి';

  @override
  String get profileRemovePhoto => 'ఫోటో తీసివేయండి';

  @override
  String get profileChooseAvatar => 'అవతార్‌ను ఎంచుకోండి';

  @override
  String get profileDatePickerDone => 'పూర్తయింది';

  @override
  String get profileDatePickerDay => 'రోజు';

  @override
  String get profileDatePickerMonth => 'నెల';

  @override
  String get profileDatePickerYear => 'సంవత్సరం';

  @override
  String get profileStateSheetTitle => 'మీ రాష్ట్రాన్ని ఎంచుకోండి';

  @override
  String get profileStateSearchHint => 'రాష్ట్రాలు వెతకండి';

  @override
  String get profileClose => 'మూసివేయండి';

  @override
  String get profileCropHint => 'సర్దుబాటు చేయడానికి పించ్ చేసి లాగండి';

  @override
  String get profileCropArea => 'క్రాప్ చేయాల్సిన ఫోటో';

  @override
  String get profileUsePhoto => 'ఫోటో వాడండి';

  @override
  String get profileChooseAnother => 'మరొకటి ఎంచుకోండి';

  @override
  String get navExplore => 'అన్వేషించండి';

  @override
  String get navMessages => 'మెసేజ్‌లు';

  @override
  String get navWallet => 'వాలెట్';

  @override
  String get navProfile => 'ప్రొఫైల్';

  @override
  String get navDashboard => 'డాష్‌బోర్డ్';

  @override
  String get navLeaderboard => 'లీడర్‌బోర్డ్';

  @override
  String get navEarnings => 'సంపాదన';

  @override
  String get navBadgeOverflow => '99+';

  @override
  String navUnreadSemantics(String label, int count) {
    return '$label, $count చదవనివి';
  }

  @override
  String drawerUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get drawerCopyId => 'ID కాపీ చేయండి';

  @override
  String get drawerIdCopied => 'ID కాపీ అయింది';

  @override
  String get drawerEditProfile => 'ప్రొఫైల్ మార్చండి';

  @override
  String drawerAvailable(String amount) {
    return 'అందుబాటులో $amount';
  }

  @override
  String get drawerProfileSettings => 'ప్రొఫైల్ & సెట్టింగ్స్';

  @override
  String get drawerRecharge => 'డైమండ్‌లు రీఛార్జ్ చేయండి';

  @override
  String get drawerTransactions => 'లావాదేవీల చరిత్ర';

  @override
  String get drawerBlocked => 'బ్లాక్ చేసిన యూజర్లు';

  @override
  String get drawerNotifications => 'నోటిఫికేషన్‌లు';

  @override
  String get drawerLanguage => 'భాష';

  @override
  String get drawerSafety => 'భద్రతా కేంద్రం';

  @override
  String get drawerHelp => 'సహాయ కేంద్రం';

  @override
  String get drawerAbout => 'Dilki గురించి';

  @override
  String get drawerSwitchToHost => 'హోస్ట్ మోడ్‌కి మారండి';

  @override
  String get drawerSwitchToUser => 'యూజర్ వ్యూకి మారండి';

  @override
  String get drawerEarnings => 'సంపాదన';

  @override
  String get drawerCallHistory => 'కాల్ చరిత్ర';

  @override
  String get drawerLogOut => 'లాగ్ అవుట్';

  @override
  String drawerVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get drawerLogOutTitle => 'Dilki నుండి లాగ్ అవుట్ అవ్వాలా?';

  @override
  String get drawerLogOutBody => 'మీ ఫోన్ నంబర్‌తో మళ్లీ లాగ్ ఇన్ అవ్వవచ్చు.';

  @override
  String get drawerCancel => 'రద్దు చేయండి';

  @override
  String get drawerCloseMenu => 'మెనూ మూసివేయండి';

  @override
  String get drawerLoadError => 'మీ ప్రొఫైల్ లోడ్ కాలేదు. మళ్లీ ప్రయత్నించడానికి ట్యాప్ చేయండి.';

  @override
  String get hostsClose => 'మూసివేయండి';

  @override
  String get hostsCallMode => 'కాల్ మోడ్';

  @override
  String get hostsModeAll => 'అన్నీ';

  @override
  String get hostsModeVideo => 'వీడియో మాత్రమే';

  @override
  String get hostsModeVoice => 'వాయిస్ మాత్రమే';

  @override
  String get hostsLanguage => 'భాష';

  @override
  String get hostsShowAll => 'అన్నీ చూపించు';

  @override
  String get hostsAgeGroup => 'వయో వర్గం';

  @override
  String get hostsAgeGroupBadge => 'Q2';

  @override
  String get hostsApplyFilters => 'ఫిల్టర్‌లు వర్తింపజేయండి';

  @override
  String get hostsResetFilters => 'ఫిల్టర్‌లు రీసెట్ చేయండి';

  @override
  String get hostsFiltersError => 'ఫిల్టర్‌లు లోడ్ చేయలేకపోయాం. కాసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get hostsTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get hostsStatusOnline => 'ఆన్‌లైన్';

  @override
  String get hostsStatusBusy => 'బిజీ';

  @override
  String get hostsStatusOffline => 'ఆఫ్‌లైన్';

  @override
  String get hostsPlayIntro => 'ఇంట్రో ప్లే చేయండి';

  @override
  String hostsHostId(String id) {
    return 'హోస్ట్ ID: $id';
  }

  @override
  String hostsLanguagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count భాషలు', one: '1 భాష');
    return '$_temp0';
  }

  @override
  String hostsReviewsInBrackets(int count) {
    return '($count రివ్యూలు)';
  }

  @override
  String hostsTalkHours(int hours) {
    return '$hours గం.';
  }

  @override
  String get hostsTalkTime => 'మాట్లాడిన సమయం';

  @override
  String get hostsFollowersLabel => 'ఫాలోవర్స్';

  @override
  String get hostsReadMore => 'ఇంకా చదవండి';

  @override
  String get hostsVoice => 'వాయిస్';

  @override
  String get hostsVideo => 'వీడియో';

  @override
  String get hostsModeNotAvailable => 'ఇప్పుడు అందుబాటులో లేదు';

  @override
  String hostsRatePerMin(int rate) {
    return '$rate/నిమి';
  }

  @override
  String get hostsReviews => 'రివ్యూలు';

  @override
  String hostsReviewsTotal(int count) {
    return '$count రివ్యూలు';
  }

  @override
  String get hostsNoReviewsTitle => 'ఇంకా రివ్యూలు లేవు';

  @override
  String hostsNoReviewsBody(String name) {
    return '$name తో మాట్లాడే మొదటి వ్యక్తి మీరే అవ్వండి.';
  }

  @override
  String get hostsShowMore => 'ఇంకా చూపించు';

  @override
  String hostsDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count రోజుల క్రితం',
      one: '1 రోజు క్రితం',
    );
    return '$_temp0';
  }

  @override
  String hostsWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count వారాల క్రితం',
      one: '1 వారం క్రితం',
    );
    return '$_temp0';
  }

  @override
  String get hostsToday => 'ఈరోజు';

  @override
  String get hostsOfflineNow => 'హోస్ట్ ఇప్పుడు ఆఫ్‌లైన్‌లో ఉన్నారు';

  @override
  String hostsBusyNow(String name) {
    return '$name మరో కాల్‌లో ఉన్నారు';
  }

  @override
  String get hostsChatOff => 'ఈ హోస్ట్ మెసేజ్‌లు తీసుకోవడం లేదు';

  @override
  String get hostsRechargeToCall => 'కాల్ చేయడానికి రీఛార్జ్ చేయండి';

  @override
  String get hostsReport => 'రిపోర్ట్ చేయండి';

  @override
  String get hostsBlock => 'బ్లాక్ చేయండి';

  @override
  String get hostsProfileError => 'ఈ ప్రొఫైల్ లోడ్ చేయలేకపోయాం. కాసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get hostsBack => 'వెనుకకు';

  @override
  String get hostsFavorite => 'ఇష్టమైనది';

  @override
  String get hostsMore => 'మరిన్ని ఆప్షన్‌లు';

  @override
  String get hostsMessage => 'మెసేజ్';

  @override
  String get verifyMethodTitle => 'హోస్టింగ్ ప్రారంభించడానికి మీ గుర్తింపును ధృవీకరించండి';

  @override
  String get verifyMethodDescription => 'ప్రతి హోస్ట్ నిజమైనవారని నిర్ధారించడానికి ఒక చిన్న వీడియో సహాయపడుతుంది.';

  @override
  String get verifyMethodVideoTitle => 'వీడియో (ఫాస్ట్ ట్రాక్)';

  @override
  String get verifyMethodVideoDescription =>
      'ఒక చిన్న స్క్రిప్ట్‌ను గట్టిగా చదువుతున్న మీ 15 సెకన్ల వీడియో. 1 నుండి 2 గంటల్లో సమీక్ష.';

  @override
  String get verifyMethodPrivacyTitle => 'మీ గోప్యత ముఖ్యం';

  @override
  String get verifyMethodPrivacyBody =>
      'మీ వీడియోను మా సమీక్ష బృందం మాత్రమే చూస్తుంది. దాన్ని ఎప్పుడూ బహిరంగంగా చూపించం. మీ సమీక్ష పూర్తయిన 7 రోజుల తర్వాత అది స్వయంచాలకంగా తొలగించబడుతుంది.';

  @override
  String get verifyMethodProceed => 'ఎంచుకున్న పద్ధతితో కొనసాగించండి';

  @override
  String get verifyVideoTitle => 'మీ ధృవీకరణ వీడియోను\nరికార్డ్ చేయండి';

  @override
  String get verifyVideoSubtitle => 'మీ ముఖాన్ని వృత్తంలో ఉంచి స్పష్టంగా చదవండి.';

  @override
  String get verifyScriptLanguageTitle => 'మీ స్క్రిప్ట్ భాషను ఎంచుకోండి';

  @override
  String get verifyScriptLanguageBody => 'మీరు కెమెరా ముందు ఒక చిన్న స్క్రిప్ట్‌ను గట్టిగా చదువుతారు.';

  @override
  String get verifyScriptLanguageContinue => 'కొనసాగించండి';

  @override
  String verifyScriptLanguageChange(String language) {
    return 'స్క్రిప్ట్ భాష మార్చండి, ఇప్పుడు $language';
  }

  @override
  String get verifyScriptStepLight => 'మంచి వెలుతురు';

  @override
  String get verifyScriptStepLightHint => 'వెలుతురు వైపు కూర్చుని మీ ముఖాన్ని వృత్తంలో ఉంచండి.';

  @override
  String get verifyScriptStepRead => 'గట్టిగా చదవండి';

  @override
  String get verifyScriptStepReadHint => 'స్క్రిప్ట్‌లోని ప్రతి లైన్‌ను గట్టిగా, స్పష్టంగా చదవండి.';

  @override
  String verifyScriptStepTime(int seconds) {
    return '$seconds సెకన్లు';
  }

  @override
  String get verifyScriptStepTimeHint => 'రికార్డింగ్ దానంతట అదే ఆగిపోతుంది.';

  @override
  String get verifyScriptCardTitle => 'మీ స్క్రిప్ట్';

  @override
  String get verifyScriptNow => 'ఈ లైన్ ఇప్పుడు చదవండి';

  @override
  String verifyScriptCountdown(int seconds) {
    return '$seconds లో రికార్డింగ్ మొదలవుతుంది';
  }

  @override
  String get verifyMicOffTitle => 'మైక్రోఫోన్ ఆఫ్‌లో ఉంది';

  @override
  String get verifyMicOffBody => 'మీరు స్క్రిప్ట్ చదవడం మా బృందం వినడానికి సెట్టింగ్స్‌లో మైక్రోఫోన్ ఆన్ చేయండి.';

  @override
  String get verifyVideoPromptDone => 'అంతా పూర్తయింది. మీ వీడియో చూడండి.';

  @override
  String get verifyVideoPromptSending => 'మీ వీడియో పంపుతున్నాం…';

  @override
  String get verifyVideoCheckFace => 'ముఖం మధ్యలో ఉంది';

  @override
  String get verifyVideoCheckLight => 'మంచి వెలుతురు';

  @override
  String get verifyVideoCheckMic => 'మైక్ ఆన్';

  @override
  String get verifyVideoLowLight => 'మాకు ఇంకా మంచి వెలుతురు కావాలి.';

  @override
  String get verifyVideoOffCentre => 'మీ ముఖాన్ని వృత్తం మధ్యలో ఉంచండి.';

  @override
  String get verifyVideoFaceLost => 'మీ ముఖం కనిపించలేదు. మళ్లీ మొదలుపెడదాం.';

  @override
  String get verifyVideoDailyLimit => 'ఈ రోజు ప్రయత్నాలన్నీ అయిపోయాయి. రేపు మళ్లీ రండి.';

  @override
  String get verifyVideoUploadPaused => 'అప్‌లోడ్ ఆగింది. మీ కనెక్షన్ చెక్ చేయండి.';

  @override
  String get verifyVideoStart => 'ప్రారంభించండి';

  @override
  String get verifyVideoCancel => 'రద్దు చేయండి';

  @override
  String get verifyVideoSubmit => 'సమర్పించండి';

  @override
  String get verifyVideoRetake => 'మళ్లీ తీయండి';

  @override
  String get verifyVideoTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String verifyVideoUploading(int percent) {
    return 'అప్‌లోడ్ అవుతోంది… $percent%';
  }

  @override
  String get verifyVideoPlay => 'మీ వీడియో ప్లే చేయండి';

  @override
  String get verifyCameraOffTitle => 'కెమెరా ఆఫ్‌లో ఉంది';

  @override
  String get verifyCameraOffBody => 'మీ వీడియో రికార్డ్ చేయడానికి సెట్టింగ్‌లలో కెమెరాను ఆన్ చేయండి.';

  @override
  String get verifyOpenSettings => 'సెట్టింగ్‌లు తెరవండి';

  @override
  String get verifyNotNow => 'ఇప్పుడు వద్దు';

  @override
  String get verifyLanguagesTitle => 'మీరు ఏ భాషలు మాట్లాడగలరు?';

  @override
  String verifyLanguagesDescription(int max) {
    return 'గరిష్ఠంగా $max ఎంచుకోండి. కాల్ చేసేవారు దీని ద్వారా మిమ్మల్ని కనుగొంటారు.';
  }

  @override
  String get verifyLanguagesSearch => 'భాషలను వెతకండి';

  @override
  String verifyLanguagesCount(int count, int max) {
    return '$max లో $count ఎంచుకున్నారు';
  }

  @override
  String verifyLanguagesCountLimit(int count, int max) {
    return '$max లో $count ఎంచుకున్నారు · ఇదే గరిష్ఠం';
  }

  @override
  String get verifyLanguagesLoadFailed => 'భాషలను లోడ్ చేయలేకపోయాం. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get verifyLanguagesRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get verifyLanguagesNoResultTitle => 'ఆ భాష కనిపించలేదు';

  @override
  String get verifyLanguagesNoResultBody => 'స్పెల్లింగ్ చెక్ చేయండి లేదా వేరే పేరు ప్రయత్నించండి.';

  @override
  String get verifyLanguagesContinue => 'కొనసాగించండి';

  @override
  String get verifyLanguagesSave => 'సేవ్ చేయండి';

  @override
  String hostCardLanguagesMore(String languages, int count) {
    return '$languages +$count';
  }

  @override
  String hostCardSemantics(String name, String status, String languages, int rate) {
    return '$name, $status, $languages, నిమిషానికి $rate డైమండ్‌లు';
  }

  @override
  String diamondPillSemantics(String balance) {
    return 'డైమండ్ బ్యాలెన్స్ $balance. రీఛార్జ్ చేయండి';
  }

  @override
  String get homeMenu => 'మెనూ తెరవండి';

  @override
  String get homeFilters => 'ఫిల్టర్‌లు';

  @override
  String homeFiltersActive(int count) {
    return 'ఫిల్టర్‌లు, $count యాక్టివ్';
  }

  @override
  String get homeCategoryPopular => 'పాపులర్';

  @override
  String get homeCategoryNew => 'కొత్తవి';

  @override
  String get homeCategoryVideo => 'వీడియో హోస్ట్‌లు';

  @override
  String get homeCategoryAudio => 'ఆడియో హోస్ట్‌లు';

  @override
  String get homeCategoryNearby => 'సమీపంలో';

  @override
  String get homeAllHosts => 'అన్ని హోస్ట్‌లు';

  @override
  String get homeQuickMatch => 'క్విక్ మ్యాచ్';

  @override
  String get homeNewHosts => 'కొత్త హోస్ట్‌లు ↑';

  @override
  String get homeNewHostsSemantics => 'కొత్త హోస్ట్‌లు ఆన్‌లైన్‌లో ఉన్నారు, పైకి స్క్రోల్ చేయండి';

  @override
  String get homeEmptyTitle => 'ప్రస్తుతం హోస్ట్‌లు ఎవరూ అందుబాటులో లేరు.';

  @override
  String get homeEmptyBody => 'క్విక్ మ్యాచ్ ప్రయత్నించండి.';

  @override
  String get homeOfflineCached => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. సేవ్ చేసిన హోస్ట్‌లను చూపిస్తున్నాం.';

  @override
  String get homeGuestPending => 'హోస్ట్ ధృవీకరణ జరుగుతోంది';

  @override
  String get homeLoadError => 'హోస్ట్‌లను లోడ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించడానికి కిందికి లాగండి.';

  @override
  String get qmTitle => 'మీరు ఎలా మాట్లాడాలనుకుంటున్నారు?';

  @override
  String get qmVoice => 'వాయిస్';

  @override
  String get qmVideo => 'వీడియో';

  @override
  String qmFrom(int price) {
    return '$price నుండి';
  }

  @override
  String get qmPerMinute => '/నిమి';

  @override
  String get qmFewHosts => 'తక్కువ హోస్ట్‌లు\nఆన్‌లైన్‌లో';

  @override
  String qmBalanceCovers(int minutes) {
    return 'మీ బ్యాలెన్స్ సుమారు $minutes నిమిషాలు సరిపోతుంది.';
  }

  @override
  String get qmBalanceLow => 'మీకు కనీసం 1 నిమిషం బ్యాలెన్స్ అవసరం.';

  @override
  String get qmMatchLanguages => 'ముందుగా నా భాషలతో మ్యాచ్ చేయండి';

  @override
  String get qmStart => 'మ్యాచింగ్ ప్రారంభించండి';

  @override
  String get qmRecharge => 'కొనసాగించడానికి రీఛార్జ్ చేయండి';

  @override
  String get radarVideoMatch => 'వీడియో మ్యాచ్';

  @override
  String get radarVoiceMatch => 'వాయిస్ మ్యాచ్';

  @override
  String get radarSearching => 'అందుబాటులో ఉన్న హోస్ట్‌తో మ్యాచ్ చేస్తున్నాం…';

  @override
  String get radarStillLooking => 'ఇంకా వెతుకుతున్నాం…';

  @override
  String get radarCancelling => 'రద్దు చేస్తున్నాం…';

  @override
  String get radarWaiting => 'కనెక్షన్ కోసం వేచి ఉన్నాం…';

  @override
  String get radarUsually => 'దీనికి సాధారణంగా కొన్ని సెకన్లు పడుతుంది.';

  @override
  String get radarStillBody => 'కొంచెం ఆగండి, మరిన్ని హోస్ట్‌లను చూస్తున్నాం.';

  @override
  String get radarCancel => 'మ్యాచ్ రద్దు చేయండి';

  @override
  String get radarNoHostsTitle => 'ప్రస్తుతం హోస్ట్‌లు ఎవరూ అందుబాటులో లేరు';

  @override
  String get radarNoHostsBody => 'కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get radarTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get radarBackHome => 'హోమ్‌కి తిరిగి వెళ్లండి';

  @override
  String get pendingTitle => 'దరఖాస్తు సమీక్షలో ఉంది';

  @override
  String get pendingUsually => 'వీడియో సమీక్షకు సాధారణంగా 1 నుండి 2 గంటలు పడుతుంది.';

  @override
  String get pendingTakingLonger => 'దీనికి సాధారణం కంటే కొంచెం ఎక్కువ సమయం పడుతోంది. మేము దీనిపై పని చేస్తున్నాం.';

  @override
  String get pendingNotify => 'నిర్ణయం సిద్ధమైనప్పుడు మీ దరఖాస్తు స్థితి ఇక్కడ నవీకరించబడుతుంది.';

  @override
  String get pendingExploreGuest => 'అతిథి యూజర్‌గా యాప్‌ను చూడండి';

  @override
  String get pendingBanner => 'హోస్ట్ ధృవీకరణ జరుగుతోంది';

  @override
  String get resultHostMode => 'హోస్ట్ మోడ్';

  @override
  String get resultVerified => 'ధృవీకరణ విజయవంతమైంది';

  @override
  String get resultWelcome => 'మీ వీడియో ఆమోదించబడింది. హోస్టింగ్ ప్రారంభించడానికి చివరి సెటప్ పూర్తి చేయండి.';

  @override
  String get resultLaunchDashboard => 'హోస్ట్ డాష్‌బోర్డ్ తెరవండి';

  @override
  String get resultContinueSetup => 'సెటప్ కొనసాగించండి';

  @override
  String get resultRejectedTitle => 'మీ వీడియోను ధృవీకరించలేకపోయాం';

  @override
  String get resultReapply => 'మళ్లీ రికార్డ్ చేయండి';

  @override
  String get resultPermanentBody => 'ఇక కొత్త వీడియోను సమర్పించలేరు. ఇది పొరపాటు అని భావిస్తే సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get resultContactSupport => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get resultReasonPoorLighting => 'వెలుతురు చాలా తక్కువగా ఉంది. ఎక్కువ వెలుతురు ఉన్న చోట మళ్లీ ప్రయత్నించండి.';

  @override
  String get resultReasonScriptMismatch => 'మీరు చెప్పింది స్క్రిప్ట్‌తో సరిపోలలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get resultReasonLivenessFailed =>
      'ప్రత్యక్ష రికార్డింగ్ అని నిర్ధారించలేకపోయాం. స్క్రిప్ట్‌ను అనుసరిస్తూ మీరే కొత్త వీడియో రికార్డ్ చేయండి.';

  @override
  String get resultReasonFaceNotVisible => 'రికార్డింగ్ అంతటా మీ పూర్తి ముఖం స్పష్టంగా కనిపించేలా చూసుకోండి.';

  @override
  String get resultReasonSuspectedMinor => 'మీరు మా వయస్సు నిబంధనను పాటిస్తున్నారని నిర్ధారించలేకపోయాం.';

  @override
  String get resultReasonDuplicateAccount => 'ఇది ఇప్పటికే ఉన్న ఖాతాలా కనిపిస్తోంది.';

  @override
  String get tutorialTitle => 'హోస్ట్ మార్గదర్శకాలు';

  @override
  String get tutorialHeading => 'ప్రారంభించే ముందు';

  @override
  String get tutorialTermsUpdated => 'మా హోస్ట్ నిబంధనలు అప్‌డేట్ అయ్యాయి';

  @override
  String tutorialAccept(String terms) {
    return 'నేను $termsను అంగీకరిస్తున్నాను';
  }

  @override
  String get tutorialTermsLink => 'హోస్ట్ నిబంధనలు & షరతులు';

  @override
  String get tutorialLockedHint => 'కొనసాగించడానికి మార్గదర్శకాలను పూర్తి చేయండి';

  @override
  String tutorialVideoHint(int percent) {
    return 'కొనసాగించడానికి కనీసం $percent% చూడండి';
  }

  @override
  String tutorialVideoDone(int percent) {
    return '$percent% చూశారు. ఇప్పుడు కొనసాగించవచ్చు.';
  }

  @override
  String get tutorialPlayVideo => 'ట్యుటోరియల్ వీడియో ప్లే చేయండి';

  @override
  String get tutorialProceed => 'డాష్‌బోర్డ్‌కు వెళ్లండి';

  @override
  String get tutorialTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get ringVideoCall => 'వీడియో కాల్';

  @override
  String get ringVoiceCall => 'వాయిస్ కాల్';

  @override
  String ringCalling(String name) {
    return '$name కి కాల్ చేస్తున్నాం…';
  }

  @override
  String get ringCallingNoName => 'కాల్ చేస్తున్నాం…';

  @override
  String get ringConnecting => 'కనెక్ట్ అవుతోంది…';

  @override
  String ringBusyTitle(String name) {
    return '$name వేరే కాల్‌లో ఉన్నారు';
  }

  @override
  String get ringBusyBody => 'కొన్ని నిమిషాల తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String ringRate(int rate) {
    return '$rate/నిమి, కాల్ ఎత్తినప్పటి నుండి ఛార్జ్.';
  }

  @override
  String get ringUnavailableTitle => 'హోస్ట్ అందుబాటులో లేరు';

  @override
  String get ringNotCharged => 'మీకు ఛార్జ్ చేయలేదు.';

  @override
  String get ringDroppedTitle => 'మీ కనెక్షన్ తెగిపోయింది';

  @override
  String get ringDroppedBody => 'మీకు ఛార్జ్ చేయలేదు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get ringOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు';

  @override
  String ringOfflineBody(String name) {
    return '$name కి కాల్ చేయడానికి ఇంటర్నెట్‌కి కనెక్ట్ అవ్వండి.';
  }

  @override
  String get ringOfflineBodyNoName => 'ఈ కాల్ చేయడానికి ఇంటర్నెట్‌కి కనెక్ట్ అవ్వండి.';

  @override
  String get ringBackToProfile => 'ప్రొఫైల్‌కి తిరిగి వెళ్లండి';

  @override
  String get callMute => 'మ్యూట్';

  @override
  String get callCancel => 'కాల్ రద్దు చేయండి';

  @override
  String get callSpeaker => 'స్పీకర్';

  @override
  String get callVerified => 'ధృవీకరించబడింది';

  @override
  String callRatingLabel(String rating, int count) {
    return '$count రివ్యూల ఆధారంగా $rating రేటింగ్';
  }

  @override
  String callPhotoOf(String name) {
    return '$name ఫోటో';
  }

  @override
  String get incomingVideoCall => 'ఇన్‌కమింగ్ వీడియో కాల్…';

  @override
  String get incomingVoiceCall => 'ఇన్‌కమింగ్ వాయిస్ కాల్…';

  @override
  String incomingRecharged(int amount) {
    final intl.NumberFormat amountNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String amountString = amountNumberFormat.format(amount);

    return '$amountString+ రీఛార్జ్ చేశారు';
  }

  @override
  String incomingSecondsLeft(int seconds) {
    return 'సమాధానం ఇవ్వడానికి $seconds సె మిగిలి ఉంది';
  }

  @override
  String get incomingAutoDeclined => 'ఆటోమేటిక్‌గా తిరస్కరించబడింది';

  @override
  String get incomingMissedBody => 'మీరు ఈ కాల్ మిస్ అయ్యారు. వారు మళ్లీ కాల్ చేస్తే మీకు తెలియజేస్తాం.';

  @override
  String get incomingBackToDashboard => 'డాష్‌బోర్డ్‌కి తిరిగి వెళ్లండి';

  @override
  String get incomingAccepting => 'అంగీకరిస్తున్నాం…';

  @override
  String get incomingActionFailed => 'ఏదో తప్పు జరిగింది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get callMessage => 'మెసేజ్';

  @override
  String get callDecline => 'తిరస్కరించండి';

  @override
  String get callAccept => 'అంగీకరించండి';

  @override
  String get moderationTitle => 'నియమాల ఉల్లంఘన జరిగి ఉండవచ్చు';

  @override
  String get moderationWarningBody =>
      'దయచేసి కాల్‌లలో గౌరవంగా ఉండండి. ఇది కొనసాగితే, కాల్ ముగుస్తుంది మరియు మీ ఖాతాపై పరిమితులు విధించవచ్చు.';

  @override
  String get moderationOwnCameraBody => 'మీ కెమెరా ఫ్లాగ్ చేయబడింది. దయచేసి ఏమి కనిపిస్తోందో చెక్ చేయండి.';

  @override
  String get moderationUnderstand => 'నాకు అర్థమైంది';

  @override
  String get moderationTerminatedTitle => 'నియమాల ఉల్లంఘన కారణంగా ఈ కాల్ ముగించబడింది.';

  @override
  String get moderationTerminatedBody => 'ఇది పొరపాటు అని మీరు అనుకుంటే, సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get moderationOk => 'సరే';

  @override
  String dashGreeting(String name) {
    return 'హాయ్, $name';
  }

  @override
  String get dashMenu => 'మెనూ తెరవండి';

  @override
  String get dashOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు';

  @override
  String get dashOnlineTitle => 'మీరు ఆన్‌లైన్‌లో ఉన్నారు';

  @override
  String get dashOnCallTitle => 'కాల్‌లో ఉన్నారు';

  @override
  String get dashOfflineCaption => 'మీరు అందుబాటులో ఉన్నారని చూపడానికి ఆన్‌లైన్‌కి మారండి.';

  @override
  String get dashOnlineCaption => 'మీరు అందుబాటులో ఉన్నారని ఇతర వినియోగదారులు చూడగలరు.';

  @override
  String get dashOnCallCaption => 'మీరు ఇప్పుడు కాల్‌లో ఉన్నారు.';

  @override
  String get dashMasterSwitch => 'ఆన్‌లైన్';

  @override
  String get dashVoiceMode => 'వాయిస్ మోడ్';

  @override
  String get dashVideoMode => 'వీడియో మోడ్';

  @override
  String get dashChatMode => 'చాట్ మోడ్';

  @override
  String get dashChannelsHint => 'ఆన్‌లైన్‌కి రావడానికి కనీసం వాయిస్ లేదా వీడియో ఆన్ చేయండి.';

  @override
  String get dashToday => 'ఈరోజు';

  @override
  String get dashDiamondsEarned => 'సంపాదించిన డైమండ్‌లు';

  @override
  String get dashCallsCompleted => 'పూర్తయిన కాల్‌లు';

  @override
  String get dashTalkTime => 'మాట్లాడిన సమయం';

  @override
  String get dashMissedCalls => 'మిస్డ్ కాల్‌లు';

  @override
  String get dashHealthTitle => 'కనెక్షన్ స్థితి';

  @override
  String get dashHealthSubtitle => 'మీ పరికరాలు సిద్ధంగా ఉన్నాయి';

  @override
  String get dashHealthSubtitleIssue => 'కాల్‌లు తీసుకోవడానికి కింది వాటిని సరిచేయండి';

  @override
  String get dashHealthAllReady => 'అన్నీ సిద్ధంగా ఉన్నాయి';

  @override
  String get dashHealthAttention => 'శ్రద్ధ అవసరం';

  @override
  String get dashNetwork => 'నెట్‌వర్క్';

  @override
  String get dashMicrophone => 'మైక్రోఫోన్';

  @override
  String get dashCamera => 'కెమెరా';

  @override
  String get dashHealthGood => 'బాగుంది';

  @override
  String get dashHealthReady => 'సిద్ధం';

  @override
  String get dashHealthNoConnection => 'కనెక్షన్ లేదు';

  @override
  String get dashHealthOff => 'ఆఫ్';

  @override
  String get dashLinkCallHistory => 'కాల్ చరిత్ర';

  @override
  String get dashLinkEarnings => 'సంపాదన';

  @override
  String get dashLinkProfile => 'ప్రొఫైల్';

  @override
  String dashAutoOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count కాల్‌లు మిస్ అయిన తర్వాత మిమ్మల్ని ఆఫ్‌లైన్‌కి మార్చాం.',
      one: '$count కాల్ మిస్ అయిన తర్వాత మిమ్మల్ని ఆఫ్‌లైన్‌కి మార్చాం.',
    );
    return '$_temp0';
  }

  @override
  String get dashLoadError => 'మీ డాష్‌బోర్డ్‌ను లోడ్ చేయలేకపోయాం. కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get dashErrorTitle => 'ఏదో లోడ్ కాలేదు';

  @override
  String get dashErrorBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get dashRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get dashSaveError => 'ఆ మార్పును సేవ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get dashBeforeTitle => 'ఆన్‌లైన్‌కి వచ్చే ముందు';

  @override
  String get dashBeforeBody => 'కాల్‌లు అందుకోవడం ప్రారంభించడానికి వీటిని సరిచేయండి.';

  @override
  String get dashPermissionsLabel => 'అనుమతులు';

  @override
  String get dashPermissionsDetail => 'కెమెరా, మైక్రోఫోన్, నోటిఫికేషన్‌లు';

  @override
  String get dashLanguagesLabel => 'భాషలు';

  @override
  String get dashLanguagesDetailEmpty => 'మీరు మాట్లాడే భాషలను ఎంచుకోండి';

  @override
  String get dashTermsLabel => 'నిబంధనలు అంగీకరించారు';

  @override
  String get dashTermsDetail => 'తాజా హోస్ట్ నిబంధనలను అంగీకరించండి';

  @override
  String get dashDone => 'పూర్తయింది';

  @override
  String get dashFix => 'సరిచేయండి';

  @override
  String dashFixSemantics(String item) {
    return '$item సరిచేయండి';
  }

  @override
  String get dashClose => 'మూసివేయండి';

  @override
  String get callHistoryTitle => 'కాల్ చరిత్ర';

  @override
  String get callHistoryDates => 'తేదీలను ఎంచుకోండి';

  @override
  String get callHistoryFilterAll => 'అన్నీ';

  @override
  String get callHistoryFilterAnswered => 'సమాధానం ఇచ్చినవి';

  @override
  String get callHistoryFilterMissed => 'మిస్ అయినవి';

  @override
  String get callHistoryFilterRejected => 'తిరస్కరించినవి';

  @override
  String get callHistoryToday => 'ఈరోజు';

  @override
  String get callHistoryYesterday => 'నిన్న';

  @override
  String get callHistoryLoadingMore => 'మరిన్ని కాల్‌లు లోడ్ అవుతున్నాయి…';

  @override
  String get callHistoryOfflineCached => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. చివరిగా సేవ్ చేసిన కాల్‌లను చూపిస్తున్నాం.';

  @override
  String get callHistoryEmptyTitle => 'ఇంకా కాల్‌లు లేవు.';

  @override
  String get callHistoryEmptyBody => 'కాల్‌లు అందుకోవడం ప్రారంభించడానికి ఆన్‌లైన్‌కి రండి.';

  @override
  String get callHistoryEmptyLink => 'డాష్‌బోర్డ్‌కి వెళ్లండి';

  @override
  String get callHistoryEmptyFilteredTitle => 'ఈ ఫిల్టర్‌లకు ఏ కాల్‌లూ సరిపోలడం లేదు.';

  @override
  String get callHistoryResetFilters => 'ఫిల్టర్‌లను రీసెట్ చేయండి';

  @override
  String get callHistoryErrorTitle => 'మీ కాల్‌లను లోడ్ చేయలేకపోయాం';

  @override
  String get callHistoryErrorBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get callHistoryRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get callHistoryQuick7 => '7 రోజులు';

  @override
  String get callHistoryQuick30 => '30 రోజులు';

  @override
  String get callHistoryFrom => 'నుండి';

  @override
  String get callHistoryTo => 'వరకు';

  @override
  String get callHistoryApply => 'వర్తింపజేయండి';

  @override
  String get callHistoryReset => 'రీసెట్ చేయండి';

  @override
  String get callHistoryDay => 'రోజు';

  @override
  String get callHistoryMonth => 'నెల';

  @override
  String get callHistoryYear => 'సంవత్సరం';

  @override
  String get callHistoryPickerDone => 'పూర్తయింది';

  @override
  String get callHistoryDetailDate => 'తేదీ';

  @override
  String get callHistoryDetailDuration => 'వ్యవధి';

  @override
  String get callHistoryDetailType => 'కాల్ రకం';

  @override
  String get callHistoryDetailStatus => 'స్థితి';

  @override
  String get callHistoryTypeVideo => 'వీడియో';

  @override
  String get callHistoryTypeVoice => 'వాయిస్';

  @override
  String get callHistoryVideoCall => 'వీడియో కాల్';

  @override
  String get callHistoryVoiceCall => 'వాయిస్ కాల్';

  @override
  String get callHistoryGross => 'స్థూలం';

  @override
  String callHistoryCommission(int percent) {
    return 'కమీషన్ ($percent%)';
  }

  @override
  String callHistoryCommissionValue(String amount) {
    return '−$amount';
  }

  @override
  String get callHistoryNet => 'నికరం';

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
    return '$minutes ని $seconds సె';
  }

  @override
  String callHistoryDurationHm(int hours, int minutes) {
    return '$hours గం $minutes ని';
  }

  @override
  String get inCallMute => 'మ్యూట్';

  @override
  String get inCallUnmute => 'అన్‌మ్యూట్';

  @override
  String get inCallMuted => 'మ్యూట్ అయింది';

  @override
  String get inCallEndCall => 'కాల్ ముగించండి';

  @override
  String inCallRate(int rate) {
    return '-$rate/నిమి';
  }

  @override
  String get inCallReconnecting => 'మళ్లీ కనెక్ట్ అవుతోంది…';

  @override
  String get inCallLoading => 'కాల్ తెరుస్తున్నాం';

  @override
  String get inCallLoadFailedTitle => 'కాల్ తెరవలేకపోయాం';

  @override
  String get inCallLoadFailedBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get inCallRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get inCallLeave => 'బయటకు వెళ్లండి';

  @override
  String get videoCallStopVideo => 'వీడియో ఆపండి';

  @override
  String get videoCallStartVideo => 'వీడియో ప్రారంభించండి';

  @override
  String get videoCallChat => 'చాట్';

  @override
  String get videoCallFlip => 'తిప్పండి';

  @override
  String get videoCallSafety => 'భద్రత';

  @override
  String get videoCallSelfPreview => 'మీ కెమెరా';

  @override
  String videoCallRemoteCameraOff(String name) {
    return '$name కెమెరాను ఆఫ్ చేశారు';
  }

  @override
  String get videoCallWeakTitle => 'మీ కనెక్షన్ బలహీనంగా ఉంది. కేవలం ఆడియోకి మారాలా?';

  @override
  String get videoCallSwitchAudio => 'ఆడియోకి మారండి';

  @override
  String get videoCallKeepVideo => 'వీడియో కొనసాగించండి';

  @override
  String videoCallFaceHiddenTitle(String name) {
    return '$name ముఖం కనిపించడం లేదు';
  }

  @override
  String videoCallFaceHiddenBody(String name) {
    return '$name మళ్లీ కనిపించే వరకు వీడియో మసకగా ఉంటుంది.';
  }

  @override
  String videoCallOwnFaceHidden(String name) {
    return 'మీ ముఖం కనిపించడం లేదు. మీరు మళ్లీ కనిపించే వరకు $name కి మసకబారిన వీడియో కనిపిస్తుంది.';
  }

  @override
  String videoCallScreenRecording(String name) {
    return 'స్క్రీన్ రికార్డింగ్ ఆన్‌లో ఉంది. దయచేసి $name గోప్యతను గౌరవించండి.';
  }

  @override
  String get videoCallShieldTitle => 'సురక్షితంగా ఉండండి';

  @override
  String get videoCallReportBlock => 'రిపోర్ట్ లేదా బ్లాక్ చేయండి';

  @override
  String get videoCallSafetyTips => 'భద్రతా చిట్కాలు';

  @override
  String videoCallChatTitle(String name) {
    return '$name తో చాట్';
  }

  @override
  String get videoCallChatHint => 'మెసేజ్ టైప్ చేయండి';

  @override
  String get videoCallChatSend => 'పంపండి';

  @override
  String get videoCallChatClose => 'మూసివేయండి';

  @override
  String get videoCallChatError => 'చాట్ లోడ్ చేయలేకపోయాం.';

  @override
  String get videoCallChatRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get videoCallChatSendFailed => 'మెసేజ్ పంపలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get voiceCallBluetooth => 'బ్లూటూత్ హెడ్‌సెట్';

  @override
  String voiceCallHostMuted(String name) {
    return '$name తమ మైక్ మ్యూట్ చేశారు';
  }

  @override
  String get lowBalanceBannerRunningLow => 'డైమండ్‌లు తక్కువగా ఉన్నాయి.';

  @override
  String get lowBalanceBannerAdd => 'జోడించండి';

  @override
  String lowBalanceBannerEndsIn(String time) {
    return 'మీరు డైమండ్‌లు జోడించకపోతే మీ కాల్ $time లో ముగుస్తుంది.';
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
  String get paymentSuccessTitle => 'చెల్లింపు విజయవంతమైంది';

  @override
  String paymentAmountAdded(String amount) {
    return '+$amount జోడించబడ్డాయి';
  }

  @override
  String paymentBonusDiamonds(String bonus) {
    return '$bonus బోనస్ డైమండ్‌లు కలిపి';
  }

  @override
  String get paymentNewBalanceLabel => 'కొత్త బ్యాలెన్స్';

  @override
  String get paymentOrderIdLabel => 'ఆర్డర్ ID';

  @override
  String get paymentContinue => 'కొనసాగించండి';

  @override
  String get paymentViewReceipt => 'రసీదు చూడండి';

  @override
  String get paymentPendingTitle => 'చెల్లింపు ప్రాసెస్ అవుతోంది…';

  @override
  String get paymentPendingBody => 'మీ బ్యాంక్ నిర్ధారణ కోసం వేచి ఉన్నాం.';

  @override
  String get paymentCheckStatus => 'స్థితి చెక్ చేయండి';

  @override
  String get paymentBackToApp => 'యాప్‌కి తిరిగి వెళ్లండి';

  @override
  String get paymentFailedTitle => 'ఆ చెల్లింపు జరగలేదు.';

  @override
  String get paymentReasonDeclined => 'మీ కార్డ్ లేదా ఖాతా చెల్లింపును తిరస్కరించింది.';

  @override
  String get paymentReasonFunds => 'ఖాతాలో తగినంత డబ్బు లేదు.';

  @override
  String get paymentReasonStore => 'స్టోర్‌లో సమస్య వచ్చింది. కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get paymentReasonTimeout => 'చెల్లింపు నిర్ధారణకు చాలా సమయం పట్టింది.';

  @override
  String get paymentFailureNote => 'ఏదైనా డబ్బు కట్ అయి ఉంటే, అది 5 నుండి 7 పని దినాల్లో ఆటోమేటిక్‌గా తిరిగి వస్తుంది.';

  @override
  String get paymentTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get paymentChooseAnotherBundle => 'వేరే బండిల్ ఎంచుకోండి';

  @override
  String get paymentContactSupport => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get paymentCompactFailedTitle => 'చెల్లింపు జరగలేదు';

  @override
  String get paymentCompactDeclinedBody => 'మీ కార్డ్ తిరస్కరించబడింది.';

  @override
  String paymentCompactSuccessBody(String balance) {
    return 'కొత్త బ్యాలెన్స్ $balance. మాట్లాడుతూ ఉండండి!';
  }

  @override
  String get paymentCompactPendingBody => 'మీ బ్యాంక్ నిర్ధారణ కోసం వేచి ఉన్నాం.';

  @override
  String get paymentCompactContinueCall => 'కాల్ కొనసాగించండి';

  @override
  String get paymentCompactBackToCall => 'కాల్‌కి తిరిగి వెళ్లండి';

  @override
  String get paymentLoading => 'మీ చెల్లింపును చెక్ చేస్తున్నాం…';

  @override
  String get paymentLoadErrorTitle => 'ఈ చెల్లింపును చెక్ చేయలేకపోయాం.';

  @override
  String get paymentLoadErrorBody => 'మీ డైమండ్‌లు సురక్షితంగా ఉన్నాయి. కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get endedCallEnded => 'కాల్ ముగిసింది';

  @override
  String get endedDuration => 'వ్యవధి';

  @override
  String get endedSpent => 'ఖర్చు';

  @override
  String get endedGrossEarned => 'స్థూల సంపాదన';

  @override
  String endedCommission(int percent) {
    return 'కమీషన్ ($percent%)';
  }

  @override
  String get endedNetCredited => 'నికర జమ';

  @override
  String get endedHowWasCall => 'మీ కాల్ ఎలా ఉంది?';

  @override
  String get endedTagFriendly => 'స్నేహపూర్వకం';

  @override
  String get endedTagGreatVoice => 'అద్భుతమైన గొంతు';

  @override
  String get endedTagPolite => 'మర్యాదపూర్వకం';

  @override
  String get endedCommentPlaceholder => 'కామెంట్ జోడించండి (ఐచ్ఛికం)';

  @override
  String get endedAddFriend => 'ఫ్రెండ్‌గా జోడించండి';

  @override
  String get endedAddedFriend => 'స్నేహితుడిగా జోడించారు';

  @override
  String get endedAddToFavorites => 'ఇష్టమైనవాటికి జోడించండి';

  @override
  String get endedInFavorites => 'ఇష్టమైనవాటిలో ఉంది';

  @override
  String get endedWantToReport => 'ఏదైనా రిపోర్ట్ చేయాలనుకుంటున్నారా?';

  @override
  String get endedReport => 'రిపోర్ట్ చేయండి';

  @override
  String get endedSubmit => 'సమర్పించండి';

  @override
  String get endedSkip => 'దాటవేయండి';

  @override
  String get endedDone => 'పూర్తయింది';

  @override
  String get endedOfflineBanner => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get endedErrorBanner => 'మీ రేటింగ్ పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get endedClose => 'మూసివేయండి';

  @override
  String get endedRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get endedLoading => 'మీ కాల్ సారాంశం లోడ్ అవుతోంది…';

  @override
  String get endedLoadErrorTitle => 'ఈ కాల్‌ను లోడ్ చేయలేకపోయాం.';

  @override
  String get endedLoadErrorBody => 'మళ్లీ ప్రయత్నించండి లేదా యాప్‌కి తిరిగి వెళ్లండి.';

  @override
  String endedStarLabel(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '$stars స్టార్‌లు', one: '1 స్టార్');
    return '$_temp0';
  }

  @override
  String get storeTabTitle => 'వాలెట్';

  @override
  String get storePushedTitle => 'రీఛార్జ్';

  @override
  String get storeBalanceLabel => 'మీ బ్యాలెన్స్';

  @override
  String get storeHistory => 'చరిత్ర';

  @override
  String get storeChooseBundle => 'బండిల్ ఎంచుకోండి';

  @override
  String get storeStarter => 'స్టార్టర్';

  @override
  String storeBonusPercent(int percent) {
    return '+$percent% బోనస్';
  }

  @override
  String get storeVip => 'VIP';

  @override
  String get storeSecurityNotice => 'చెల్లింపులు Razorpay ద్వారా సురక్షితంగా ప్రాసెస్ చేయబడతాయి.';

  @override
  String get storeNegativeBalance =>
      'రీఫండ్ కారణంగా మీ బ్యాలెన్స్ సున్నా కంటే తక్కువగా ఉంది. కొనసాగించడానికి డైమండ్‌లు జోడించండి.';

  @override
  String get storeOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get storeFailedTitle => 'ధరలను లోడ్ చేయలేకపోయాం.';

  @override
  String get storeFailedBody => 'మళ్లీ ప్రయత్నించండి.';

  @override
  String get storeRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get storeProcessing => 'ప్రాసెస్ అవుతోంది…';

  @override
  String get storePurchaseFailed => 'ఆ కొనుగోలు జరగలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String storeBundleLabel(String diamonds, String price) {
    return '$price కి $diamonds డైమండ్‌లు';
  }

  @override
  String get storeLoading => 'ధరలు లోడ్ అవుతున్నాయి…';

  @override
  String get txTitle => 'లావాదేవీల చరిత్ర';

  @override
  String get txExport => 'నా రసీదులను ఈమెయిల్ చేయండి';

  @override
  String get txExported => 'రసీదులు మీ ఈమెయిల్‌కి పంపబడ్డాయి';

  @override
  String get txExportFailed => 'మీ రసీదులను పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get txTabAll => 'అన్నీ';

  @override
  String get txTabPurchases => 'కొనుగోళ్లు';

  @override
  String get txFilterAllTypes => 'అన్ని రకాలు';

  @override
  String get txFilterRecharges => 'రీఛార్జ్‌లు';

  @override
  String get txFilterCalls => 'కాల్‌లు';

  @override
  String get txFilterChat => 'చాట్';

  @override
  String get txFilterAll => 'అన్నీ';

  @override
  String get txStatusSuccess => 'విజయవంతం';

  @override
  String get txStatusPending => 'పెండింగ్';

  @override
  String get txStatusFailed => 'విఫలమైంది';

  @override
  String get txRecharge => 'రీఛార్జ్';

  @override
  String txCallWith(String name) {
    return '$name తో కాల్';
  }

  @override
  String txChatWith(String name) {
    return '$name తో చాట్';
  }

  @override
  String txMinutes(String duration) {
    return '$duration నిమి';
  }

  @override
  String txMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count మెసేజ్‌లు', one: '1 మెసేజ్');
    return '$_temp0';
  }

  @override
  String get txDiamonds => 'డైమండ్‌లు';

  @override
  String get txEmptyTitle => 'ఇంకా లావాదేవీలు లేవు.';

  @override
  String get txEmptyBody => 'రీఛార్జ్‌లు, కాల్‌లు మరియు చాట్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get txErrorTitle => 'మీ చరిత్రను లోడ్ చేయలేకపోయాం.';

  @override
  String get txErrorBody => 'కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get txRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get txLoading => 'మీ లావాదేవీలు లోడ్ అవుతున్నాయి…';

  @override
  String get txLoadingMore => 'మరిన్ని లోడ్ అవుతున్నాయి…';

  @override
  String get txClose => 'మూసివేయండి';

  @override
  String get txReceipt => 'రసీదు';

  @override
  String get txPaymentPending => 'చెల్లింపు పెండింగ్‌లో ఉంది';

  @override
  String get txCallDetails => 'కాల్ వివరాలు';

  @override
  String get txBundle => 'బండిల్';

  @override
  String txBundleBonus(String diamonds, String bonus) {
    return '$diamonds + $bonus బోనస్';
  }

  @override
  String get txAmountPaid => 'చెల్లించిన మొత్తం';

  @override
  String get txPaymentMethod => 'చెల్లింపు విధానం';

  @override
  String get txStatus => 'స్థితి';

  @override
  String get txOrderId => 'ఆర్డర్ ID';

  @override
  String get txInvoice => 'ఇన్‌వాయిస్';

  @override
  String get txDownloadPdf => 'PDF డౌన్‌లోడ్ చేయండి';

  @override
  String get txPaymentIssue => 'చెల్లింపులో సమస్యా?';

  @override
  String get txCheckStatus => 'స్థితి చెక్ చేయండి';

  @override
  String get txHost => 'హోస్ట్';

  @override
  String get txType => 'రకం';

  @override
  String get txVideoCall => 'వీడియో కాల్';

  @override
  String get txVoiceCall => 'వాయిస్ కాల్';

  @override
  String get txDuration => 'వ్యవధి';

  @override
  String get txRate => 'రేటు';

  @override
  String txRateValue(String rate) {
    return '$rate / నిమి';
  }

  @override
  String get txCharged => 'ఛార్జ్ చేసినది';

  @override
  String get txChargeNote => 'ఛార్జ్ రిపోర్ట్ తర్వాత వస్తుంది.';

  @override
  String txRowLabel(String title, String amount, String time) {
    return '$title, $amount డైమండ్‌లు, $time';
  }

  @override
  String get lowBalanceRunningLow => 'డైమండ్‌లు తక్కువగా ఉన్నాయి.';

  @override
  String get lowBalanceAdd => 'జోడించండి';

  @override
  String lowBalanceGrace(String time) {
    return 'బ్యాలెన్స్ 0. మీరు డైమండ్‌లు జోడించకపోతే మీ కాల్ $time లో ముగుస్తుంది.';
  }

  @override
  String get lowBalanceTitle => 'మాట్లాడుతూ ఉండటానికి డైమండ్‌లు జోడించండి';

  @override
  String lowBalanceMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'మీకు సుమారు $minutes నిమిషాలు మిగిలి ఉన్నాయి.',
      one: 'మీకు సుమారు 1 నిమిషం మిగిలి ఉంది.',
      zero: 'మీకు ఒక నిమిషం కంటే తక్కువ మిగిలి ఉంది.',
    );
    return '$_temp0';
  }

  @override
  String get lowBalanceFailed => 'ఆ చెల్లింపు జరగలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get lowBalanceSeeAll => 'అన్ని బండిల్‌లు చూడండి';

  @override
  String lowBalanceAdded(String diamonds) {
    return '+$diamonds డైమండ్‌లు జోడించబడ్డాయి';
  }

  @override
  String get inCallSafety => 'భద్రత';

  @override
  String get inCallStopVideo => 'వీడియో ఆపండి';

  @override
  String get inCallStartVideo => 'వీడియో ప్రారంభించండి';

  @override
  String get inCallChat => 'చాట్';

  @override
  String get inCallFlip => 'తిప్పండి';

  @override
  String get inCallSpeaker => 'స్పీకర్';

  @override
  String inCallRemoteCameraOff(String name) {
    return '$name కెమెరాను ఆఫ్ చేశారు';
  }

  @override
  String get inCallWeakTitle => 'మీ కనెక్షన్ బలహీనంగా ఉంది. వీడియో కొద్దిసేపు ఆగిపోవచ్చు.';

  @override
  String get inCallWeakOk => 'సరే';

  @override
  String inCallRecording(String name) {
    return 'స్క్రీన్ రికార్డింగ్ ఆన్‌లో ఉంది. దయచేసి $name గోప్యతను గౌరవించండి.';
  }

  @override
  String inCallOwnFaceHidden(String name) {
    return 'మీ ముఖం కనిపించడం లేదు. మీరు మళ్లీ కనిపించే వరకు $name కి మసకబారిన వీడియో కనిపిస్తుంది.';
  }

  @override
  String inCallFaceHiddenTitle(String name) {
    return '$name ముఖం కనిపించడం లేదు';
  }

  @override
  String inCallFaceHiddenBody(String name) {
    return '$name మళ్లీ కనిపించే వరకు వీడియో మసకగా ఉంటుంది.';
  }

  @override
  String get inCallStaySafe => 'సురక్షితంగా ఉండండి';

  @override
  String get inCallReportBlock => 'రిపోర్ట్ లేదా బ్లాక్ చేయండి';

  @override
  String get inCallSafetyTips => 'భద్రతా చిట్కాలు';

  @override
  String inCallChatWith(String name) {
    return '$name తో చాట్';
  }

  @override
  String get inCallTypeMessage => 'మెసేజ్ టైప్ చేయండి';

  @override
  String get inCallSend => 'పంపండి';

  @override
  String get inCallClose => 'మూసివేయండి';

  @override
  String inCallHostMuted(String name) {
    return '$name తమ మైక్ మ్యూట్ చేశారు';
  }

  @override
  String get inCallBluetooth => 'బ్లూటూత్ హెడ్‌సెట్';

  @override
  String get inCallBrand => 'Dilki';

  @override
  String get inCallEnding => 'కాల్ ముగిస్తున్నాం…';

  @override
  String inCallGrace(String time) {
    return 'మీరు డైమండ్‌లు జోడించకపోతే మీ కాల్ $time లో ముగుస్తుంది.';
  }

  @override
  String get hostProfileTitle => 'నా ప్రొఫైల్';

  @override
  String get hostProfileSave => 'సేవ్ చేయండి';

  @override
  String get hostProfileSaved => 'సేవ్ అయింది';

  @override
  String get hostProfileSaveError => 'మీ మార్పులను సేవ్ చేయలేకపోయాం. కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get hostProfileGreeting => 'పలకరింపు';

  @override
  String get hostProfileGreetingHint => 'కాల్ చేసేవారికి హలో చెప్పండి';

  @override
  String get hostProfileLimit => 'ఇదే పరిమితి';

  @override
  String get hostProfileLanguages => 'భాషలు';

  @override
  String get hostProfileEdit => 'మార్చండి';

  @override
  String get hostProfileAddCover => 'కవర్ ఫోటో జోడించండి';

  @override
  String get hostProfileChange => 'మార్చండి';

  @override
  String hostProfileUploading(int percent) {
    return 'అప్‌లోడ్ అవుతోంది… $percent%';
  }

  @override
  String get hostProfileUnderReview => 'సమీక్షలో ఉంది';

  @override
  String get hostProfileCoverRejected => 'ఈ ఫోటోను ఉపయోగించలేము.';

  @override
  String get hostProfileCoverRejectedHint => 'వేరేది ప్రయత్నించండి.';

  @override
  String get hostProfileAccountSettings => 'ఖాతా సెట్టింగ్‌లు';

  @override
  String get hostProfileSwitchUser => 'యూజర్ వ్యూకి మారండి';

  @override
  String get hostProfileUnsavedTitle => 'మీ మార్పులను సేవ్ చేయాలా?';

  @override
  String get hostProfileUnsavedBody => 'మీరు మీ ప్రొఫైల్‌ను మార్చారు. వెళ్లే ముందు సేవ్ చేయాలా?';

  @override
  String get hostProfileDiscard => 'విస్మరించండి';

  @override
  String get hostProfileLoadError => 'మీ ప్రొఫైల్‌ను లోడ్ చేయలేకపోయాం.';

  @override
  String get hostProfileRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get blockedTitle => 'బ్లాక్ చేసిన యూజర్‌లు';

  @override
  String blockedSince(String date) {
    return '$date న బ్లాక్ చేశారు';
  }

  @override
  String get blockedUnblock => 'అన్‌బ్లాక్ చేయండి';

  @override
  String blockedUnblockLabel(String name) {
    return '$name ని అన్‌బ్లాక్ చేయండి';
  }

  @override
  String get blockedNote => 'బ్లాక్ చేసినవారు మీకు కాల్ లేదా మెసేజ్ చేయలేరు, వారు మీకు యాప్‌లో కనిపించరు.';

  @override
  String get blockedEmptyTitle => 'మీరు ఎవరినీ బ్లాక్ చేయలేదు.';

  @override
  String get blockedEmptyBody => 'మీరు బ్లాక్ చేసినవారు ఇక్కడ కనిపిస్తారు.';

  @override
  String get blockedErrorTitle => 'ఈ జాబితాను లోడ్ చేయలేకపోయాం.';

  @override
  String get blockedErrorBody => 'కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get blockedOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు.';

  @override
  String get blockedOfflineBody => 'మీరు ఎవరిని బ్లాక్ చేశారో చూడటానికి ఇంటర్నెట్‌కి కనెక్ట్ అవ్వండి.';

  @override
  String get blockedRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get blockedLoading => 'బ్లాక్ చేసిన యూజర్‌ల జాబితా లోడ్ అవుతోంది';

  @override
  String blockedConfirmTitle(String name) {
    return '$name ని అన్‌బ్లాక్ చేయాలా?';
  }

  @override
  String get blockedConfirmBody => 'వారు మళ్లీ మీ ప్రొఫైల్ చూడగలరు, మీకు కాల్ మరియు మెసేజ్ చేయగలరు.';

  @override
  String get blockedCancel => 'రద్దు చేయండి';

  @override
  String blockedDone(String name) {
    return '$name అన్‌బ్లాక్ అయ్యారు';
  }

  @override
  String blockedFailed(String name) {
    return '$name ని అన్‌బ్లాక్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';
  }

  @override
  String blockedFailedOffline(String name) {
    return 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. $name ని అన్‌బ్లాక్ చేయడానికి కనెక్ట్ అవ్వండి.';
  }

  @override
  String get safetyTitle => 'భద్రతా కేంద్రం';

  @override
  String get safetyHeroTitle => 'మీ భద్రతే ముఖ్యం';

  @override
  String get safetyHeroBody => 'చిట్కాలు, సాధనాలు మరియు ఏదైనా తప్పు జరిగితే సహాయం.';

  @override
  String get safetyTipsLabel => 'భద్రతా చిట్కాలు';

  @override
  String get safetyTipPrivateTitle => 'వ్యక్తిగత వివరాలను గోప్యంగా ఉంచండి';

  @override
  String get safetyTipPrivateBody => 'మీ ఫోన్ నంబర్, చిరునామా, OTP లేదా బ్యాంక్ వివరాలను ఎప్పుడూ షేర్ చేయకండి.';

  @override
  String get safetyTipMoneyTitle => 'ఎప్పుడూ డబ్బు పంపకండి';

  @override
  String get safetyTipMoneyBody =>
      'Dilki సిబ్బంది మరియు హోస్ట్‌లు మిమ్మల్ని ఎప్పుడూ డబ్బు లేదా గిఫ్ట్ కార్డ్‌లు అడగరు.';

  @override
  String get safetyTipStayTitle => 'Dilki లోనే ఉండండి';

  @override
  String get safetyTipStayBody => 'వేరే యాప్‌లకు వెళ్లకండి. మేము మిమ్మల్ని ఇక్కడ మాత్రమే రక్షించగలం.';

  @override
  String get safetyTipScamsTitle => 'మోసాలను గుర్తించండి';

  @override
  String get safetyTipScamsBody => 'లింక్‌లు, అత్యవసర అభ్యర్థనలు లేదా నమ్మలేనంత మంచి ఆఫర్‌లతో జాగ్రత్తగా ఉండండి.';

  @override
  String get safetyProtectLabel => 'మేము మిమ్మల్ని ఎలా రక్షిస్తాం';

  @override
  String get safetyProtectVerifiedTitle => 'ధృవీకరించిన హోస్ట్‌లు';

  @override
  String get safetyProtectVerifiedBody => 'ప్రతి హోస్ట్ కాల్‌లు తీసుకునే ముందు వీడియో తనిఖీలో ఉత్తీర్ణులవుతారు.';

  @override
  String get safetyProtectContactTitle => 'సంప్రదింపు వివరాలు దాచబడతాయి';

  @override
  String get safetyProtectContactBody => 'చాట్‌లోని ఫోన్ నంబర్‌లు మరియు ఈమెయిల్‌లు ఆటోమేటిక్‌గా దాచబడతాయి.';

  @override
  String get safetyProtectModeratedTitle => 'కాల్‌లు పర్యవేక్షించబడతాయి';

  @override
  String get safetyProtectModeratedBody => 'మా నియమాలను ఉల్లంఘించే కాల్‌లను మసకబార్చి ముగిస్తాం.';

  @override
  String get safetyReportLabel => 'రిపోర్ట్ మరియు బ్లాక్';

  @override
  String get safetyHowToReport => 'ఎవరినైనా ఎలా రిపోర్ట్ చేయాలి';

  @override
  String get safetyBlockedUsers => 'బ్లాక్ చేసిన యూజర్‌లు';

  @override
  String get safetyGuidelines => 'కమ్యూనిటీ మార్గదర్శకాలు';

  @override
  String safetyEmergencyLabel(String region) {
    return 'అత్యవసర సహాయం ($region)';
  }

  @override
  String safetyCallHelpline(String label, String number) {
    return '$label కి కాల్ చేయండి, $number';
  }

  @override
  String get safetyAdultsOnly => 'Dilki 18+ పెద్దలకు మాత్రమే.';

  @override
  String get safetyHelplinesLoading => 'హెల్ప్‌లైన్‌లు లోడ్ అవుతున్నాయి';

  @override
  String get safetyHelplinesError => 'హెల్ప్‌లైన్‌లను లోడ్ చేయలేకపోయాం.';

  @override
  String get safetyHelplinesOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. హెల్ప్‌లైన్‌లను లోడ్ చేయడానికి కనెక్ట్ అవ్వండి.';

  @override
  String get safetyRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get safetyReportEmergency => 'అత్యవసర పరిస్థితిని రిపోర్ట్ చేయండి';

  @override
  String get safetyDangerTitle => 'మీరు ఇప్పుడు ప్రమాదంలో ఉన్నారా?';

  @override
  String safetyDangerBody(String number) {
    return 'ముందుగా $number కి కాల్ చేయండి. తర్వాత ఏమి జరిగిందో మాకు చెప్పండి, మా భద్రతా బృందం వెంటనే చర్య తీసుకుంటుంది.';
  }

  @override
  String get safetyDangerBodyNoNumber =>
      'ముందుగా మీ స్థానిక అత్యవసర నంబర్‌కి కాల్ చేయండి. తర్వాత ఏమి జరిగిందో మాకు చెప్పండి, మా భద్రతా బృందం వెంటనే చర్య తీసుకుంటుంది.';

  @override
  String safetyCallNumber(String number) {
    return '$number కి కాల్ చేయండి';
  }

  @override
  String get safetyReportToDilki => 'Dilki కి రిపోర్ట్ చేయండి';

  @override
  String get safetyCancel => 'రద్దు చేయండి';

  @override
  String get safetyEmergencyLabelPlain => 'అత్యవసర సహాయం';

  @override
  String safetyAdultsOnlyWithNote(String note) {
    return 'Dilki 18+ పెద్దలకు మాత్రమే. $note';
  }

  @override
  String get notifPrefsTitle => 'నోటిఫికేషన్‌లు';

  @override
  String get notifPrefsOsOff => 'ఈ ఫోన్‌లో Dilki నోటిఫికేషన్‌లు ఆఫ్‌లో ఉన్నాయి.';

  @override
  String get notifPrefsOpenSettings => 'సెట్టింగ్‌లు తెరవండి';

  @override
  String get notifPrefsOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఇప్పుడు మార్పులను సేవ్ చేయలేము.';

  @override
  String get notifPrefsGroupFavourites => 'ఇష్టమైన హోస్ట్‌లు';

  @override
  String get notifPrefsGroupHost => 'హోస్ట్ అలర్ట్‌లు';

  @override
  String get notifPrefsGroupOther => 'ఇతరాలు';

  @override
  String get notifPrefsPresence => 'ఆన్‌లైన్ అలర్ట్‌లు';

  @override
  String get notifPrefsPresenceSub => 'ఇష్టమైన హోస్ట్ ఆన్‌లైన్‌కి వచ్చినప్పుడు';

  @override
  String get notifPrefsIncomingCalls => 'ఇన్‌కమింగ్ కాల్‌లు';

  @override
  String get notifPrefsChatMessages => 'చాట్ మెసేజ్‌లు';

  @override
  String get notifPrefsChatRequests => 'చాట్ అభ్యర్థనలు';

  @override
  String get notifPrefsPayoutsKyc => 'చెల్లింపులు & KYC';

  @override
  String get notifPrefsOffers => 'ఆఫర్‌లు & ప్రమోషన్‌లు';

  @override
  String get notifPrefsPayments => 'చెల్లింపులు & వాలెట్';

  @override
  String get notifPrefsAccountSafety => 'ఖాతా & భద్రత';

  @override
  String get notifPrefsLockOnline => 'మీరు ఆన్‌లైన్‌లో ఉన్నప్పుడు ఆఫ్ చేయలేరు';

  @override
  String get notifPrefsLockSecurity => 'మీ భద్రత కోసం ఎల్లప్పుడూ ఆన్';

  @override
  String get notifPrefsLocked => 'లాక్ అయింది';

  @override
  String get notifPrefsSaving => 'సేవ్ అవుతోంది';

  @override
  String get notifPrefsFreqAll => 'అన్ని అలర్ట్‌లు';

  @override
  String get notifPrefsFreqDaily => 'రోజుకు గరిష్ఠంగా 1';

  @override
  String get notifPrefsQuietSection => 'నిశ్శబ్ద సమయం';

  @override
  String get notifPrefsQuietRow => 'నిశ్శబ్ద సమయం';

  @override
  String notifPrefsQuietOn(String from, String to) {
    return '$from – $to · ఆన్‌లైన్ అలర్ట్‌లు మరియు ప్రమోషన్‌లు';
  }

  @override
  String get notifPrefsQuietOff => 'ఆఫ్';

  @override
  String get notifPrefsQuietTitle => 'నిశ్శబ్ద సమయం';

  @override
  String get notifPrefsQuietBody => 'ఈ సమయంలో ఆన్‌లైన్ లేదా ప్రమోషన్ అలర్ట్‌లు రావు.';

  @override
  String get notifPrefsQuietFrom => 'నుండి';

  @override
  String get notifPrefsQuietTo => 'వరకు';

  @override
  String get notifPrefsQuietPick => 'ఎంచుకోండి';

  @override
  String get notifPrefsQuietSave => 'సేవ్ చేయండి';

  @override
  String get notifPrefsQuietTurnOff => 'నిశ్శబ్ద సమయం ఆఫ్ చేయండి';

  @override
  String get notifPrefsQuietSameTime => 'వేరే ముగింపు సమయం ఎంచుకోండి.';

  @override
  String get notifPrefsQuietDone => 'పూర్తయింది';

  @override
  String get notifPrefsQuietHour => 'గంట';

  @override
  String get notifPrefsQuietMinute => 'నిమిషం';

  @override
  String get notifPrefsSaveFailed => 'సేవ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get notifPrefsLoading => 'నోటిఫికేషన్ సెట్టింగ్‌లు లోడ్ అవుతున్నాయి';

  @override
  String get notifPrefsErrorTitle => 'మీ సెట్టింగ్‌లను లోడ్ చేయలేకపోయాం.';

  @override
  String get notifPrefsErrorBody => 'కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get notifPrefsOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు.';

  @override
  String get notifPrefsOfflineBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get notifPrefsRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get aboutTitle => 'Dilki గురించి';

  @override
  String get aboutAppName => 'Dilki';

  @override
  String aboutVersion(String version) {
    return 'వెర్షన్ $version';
  }

  @override
  String aboutVersionBuild(String version, String build) {
    return 'వెర్షన్ $version (బిల్డ్ $build)';
  }

  @override
  String get aboutCheckUpdate => 'అప్‌డేట్ కోసం చూడండి';

  @override
  String get aboutChecking => 'అప్‌డేట్‌ల కోసం చూస్తున్నాం';

  @override
  String aboutUpdateAvailable(String version) {
    return 'అప్‌డేట్ అందుబాటులో ఉంది · $version';
  }

  @override
  String get aboutLatest => 'మీరు తాజా వెర్షన్‌లో ఉన్నారు';

  @override
  String get aboutCheckFailed => 'అప్‌డేట్‌లను చూడలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get aboutSectionLegal => 'చట్టపరమైనవి';

  @override
  String get aboutSectionMore => 'మరిన్ని';

  @override
  String get aboutSectionCompany => 'కంపెనీ';

  @override
  String get aboutLicences => 'ఓపెన్-సోర్స్ లైసెన్స్‌లు';

  @override
  String get aboutRate => 'Dilki కి రేటింగ్ ఇవ్వండి';

  @override
  String get aboutCopyDiagnostic => 'డయాగ్నోస్టిక్ ID కాపీ చేయండి';

  @override
  String get aboutDiagnosticCopied => 'డయాగ్నోస్టిక్ ID కాపీ అయింది';

  @override
  String get aboutDiagnosticFailed => 'డయాగ్నోస్టిక్ ID కాపీ చేయలేకపోయాం.';

  @override
  String get aboutCompany => 'కంపెనీ';

  @override
  String get aboutGrievance => 'ఫిర్యాదుల అధికారి';

  @override
  String get aboutSupport => 'సపోర్ట్';

  @override
  String get aboutLoading => 'యాప్ సమాచారం లోడ్ అవుతోంది';

  @override
  String get aboutErrorTitle => 'ఈ పేజీని లోడ్ చేయలేకపోయాం.';

  @override
  String get aboutErrorBody => 'కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get aboutOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు.';

  @override
  String get aboutOfflineBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get aboutRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get helpTitle => 'సహాయం & సపోర్ట్';

  @override
  String get helpSearchHint => 'సహాయ కథనాలను వెతకండి';

  @override
  String get helpBrowse => 'అంశం ప్రకారం చూడండి';

  @override
  String get helpTopQuestions => 'ముఖ్య ప్రశ్నలు';

  @override
  String helpResults(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '\"$query\" కోసం $count ఫలితాలు',
      one: '\"$query\" కోసం 1 ఫలితం',
    );
    return '$_temp0';
  }

  @override
  String get helpNoResultsTitle => 'కథనాలు ఏవీ కనిపించలేదు.';

  @override
  String get helpNoResultsBody => 'వేరే పదాలు ప్రయత్నించండి, లేదా సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get helpWasHelpful => 'ఇది సహాయపడిందా?';

  @override
  String get helpYes => 'అవును';

  @override
  String get helpNo => 'లేదు';

  @override
  String get helpThanks => 'మీ అభిప్రాయానికి ధన్యవాదాలు';

  @override
  String get helpContact => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get helpOfflineCached => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. సేవ్ చేసిన కథనాలను చూపిస్తున్నాం.';

  @override
  String get helpLoading => 'సహాయ కథనాలు లోడ్ అవుతున్నాయి';

  @override
  String get helpErrorTitle => 'సహాయ కథనాలను లోడ్ చేయలేకపోయాం.';

  @override
  String get helpErrorBody => 'కొద్దిసేపట్లో మళ్లీ ప్రయత్నించండి.';

  @override
  String get helpOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు.';

  @override
  String get helpOfflineBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get helpRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get hostWalletTitle => 'సంపాదన';

  @override
  String get hostWalletAvailable => 'విత్‌డ్రా చేయడానికి అందుబాటులో ఉంది';

  @override
  String hostWalletEstimate(String amount) {
    return '≈ $amount అంచనా';
  }

  @override
  String hostWalletAvailableLabel(String amount) {
    return 'విత్‌డ్రా చేయడానికి అందుబాటులో ఉంది: $amount డైమండ్‌లు';
  }

  @override
  String get hostWalletKycVerified => 'KYC ధృవీకరించబడింది';

  @override
  String get hostWalletKycPending => 'KYC పెండింగ్';

  @override
  String get hostWalletKycActionNeeded => 'KYC చర్య అవసరం';

  @override
  String get hostWalletLifetime => 'మొత్తం సంపాదన';

  @override
  String get hostWalletCommission => 'కమీషన్';

  @override
  String hostWalletPercent(int percent) {
    return '$percent%';
  }

  @override
  String get hostWalletCommissionInfo => 'సంపాదన ఎలా పని చేస్తుంది';

  @override
  String get hostWalletPending => 'పెండింగ్ చెల్లింపులు';

  @override
  String get hostWalletHistory => 'విత్‌డ్రా చరిత్ర';

  @override
  String get hostWalletMethod => 'చెల్లింపు విధానం';

  @override
  String get hostWalletMethodAdd => 'జోడించండి';

  @override
  String hostWalletMethodMasked(String type, String last4) {
    return '$type ••• $last4';
  }

  @override
  String get hostWalletTypeUpi => 'UPI';

  @override
  String get hostWalletTypeBank => 'బ్యాంక్';

  @override
  String get hostWalletTypePaypal => 'PayPal';

  @override
  String get hostWalletTypeLocalWallet => 'వాలెట్';

  @override
  String get hostWalletKycRow => 'KYC స్థితి';

  @override
  String get hostWalletKycValueVerified => 'ధృవీకరించబడింది';

  @override
  String get hostWalletKycValuePending => 'పెండింగ్';

  @override
  String get hostWalletKycValueActionNeeded => 'చర్య అవసరం';

  @override
  String get hostWalletCashOut => 'క్యాష్ అవుట్ అభ్యర్థించండి';

  @override
  String get hostWalletAddMethod => 'చెల్లింపు విధానం జోడించండి';

  @override
  String get hostWalletKycNote => 'విత్‌డ్రా చేయడానికి KYC పూర్తి చేయండి.';

  @override
  String hostWalletMinimumNote(String amount) {
    return 'కనీస విత్‌డ్రా $amount డైమండ్‌లు.';
  }

  @override
  String get hostWalletOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get hostWalletLoading => 'మీ సంపాదన లోడ్ అవుతోంది';

  @override
  String get hostWalletFailedTitle => 'మీ సంపాదనను లోడ్ చేయలేకపోయాం.';

  @override
  String get hostWalletFailedBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get hostWalletRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get hostWalletSheetTitle => 'సంపాదన ఎలా పని చేస్తుంది';

  @override
  String hostWalletSheetBody(int keep, int fee) {
    return 'కాల్ చేసేవారు ఖర్చు చేసే దానిలో $keep% మీకు వస్తుంది. యాప్, చెల్లింపులు మరియు భద్రత నిర్వహణ కోసం Dilki $fee% తీసుకుంటుంది.';
  }

  @override
  String get hostWalletSheetSpends => 'కాలర్ ఖర్చు';

  @override
  String hostWalletSheetCommission(int percent) {
    return 'కమీషన్ ($percent%)';
  }

  @override
  String get hostWalletSheetEarn => 'మీ సంపాదన';

  @override
  String hostWalletSheetMinus(String amount) {
    return '−$amount';
  }

  @override
  String get payoutSetupTitle => 'చెల్లింపు విధానం';

  @override
  String get payoutSetupQuestion => 'మీ డబ్బును ఎక్కడికి పంపాలి?';

  @override
  String get payoutSetupUpi => 'UPI';

  @override
  String get payoutSetupUpiDescription => 'ఏ UPI ID కైనా వెంటనే';

  @override
  String get payoutSetupBank => 'బ్యాంక్ ట్రాన్స్‌ఫర్';

  @override
  String get payoutSetupBankDescription => 'IFSC + ఖాతా నంబర్';

  @override
  String get payoutSetupPaypal => 'PayPal';

  @override
  String get payoutSetupPaypalDescription => 'భారతదేశం బయట ఉన్న హోస్ట్‌ల కోసం';

  @override
  String get payoutSetupLocalWallet => 'లోకల్ వాలెట్';

  @override
  String get payoutSetupLocalWalletDescription => 'Paytm, PhonePe మరియు ఇతరాలు';

  @override
  String get payoutSetupContinue => 'కొనసాగించండి';

  @override
  String get payoutSetupUnavailable => 'ఈ చెల్లింపు విధానం ఇంకా అందుబాటులో లేదు.';

  @override
  String payoutSetupCooldown(String changed, String after) {
    return 'మీరు $changed న మీ చెల్లింపు వివరాలను మార్చారు. $after నుండి మళ్లీ విత్‌డ్రా చేయవచ్చు.';
  }

  @override
  String get payoutSetupCooldownToast => 'మీరు ఇటీవలే మీ చెల్లింపు వివరాలను మార్చారు. తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get payoutSetupUpiTitle => 'UPI వివరాలు';

  @override
  String get payoutSetupBankTitle => 'బ్యాంక్ ట్రాన్స్‌ఫర్ వివరాలు';

  @override
  String get payoutSetupNameLabel => 'ఖాతాదారుని పేరు';

  @override
  String get payoutSetupUpiLabel => 'UPI ID';

  @override
  String get payoutSetupUpiHint => 'name@bank';

  @override
  String get payoutSetupAccountLabel => 'ఖాతా నంబర్';

  @override
  String payoutSetupAccountMasked(String last4) {
    return '$last4 తో ముగిసే ఖాతా నంబర్';
  }

  @override
  String get payoutSetupIfscLabel => 'IFSC కోడ్';

  @override
  String get payoutSetupPanLabel => 'PAN';

  @override
  String get payoutSetupNameError => 'మీ ఖాతాలోని పేరును నమోదు చేయండి.';

  @override
  String get payoutSetupUpiError => 'name@bank లాంటి UPI ID ని నమోదు చేయండి.';

  @override
  String get payoutSetupAccountError => '9 నుండి 18 అంకెల సరైన ఖాతా నంబర్‌ను నమోదు చేయండి.';

  @override
  String get payoutSetupIfscError => 'HDFC0001234 లాంటి 11 అక్షరాల సరైన IFSC ని నమోదు చేయండి.';

  @override
  String get payoutSetupPanError => 'ABCDE1234F లాంటి 10 అక్షరాల సరైన PAN ని నమోదు చేయండి.';

  @override
  String get payoutSetupNote =>
      'మీ వివరాలు ఎన్‌క్రిప్ట్ చేయబడతాయి. పేరు మీ PAN తో సరిపోలుతుందో లేదో మేము చెక్ చేస్తాం.';

  @override
  String get payoutSetupSubmit => 'సమర్పించండి';

  @override
  String get payoutSetupSaveFailed => 'మీ చెల్లింపు విధానాన్ని సేవ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get payoutSetupOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get payoutSetupLoading => 'మీ చెల్లింపు విధానం లోడ్ అవుతోంది';

  @override
  String get payoutSetupFailedTitle => 'మీ చెల్లింపు విధానాన్ని లోడ్ చేయలేకపోయాం.';

  @override
  String get payoutSetupFailedBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get payoutSetupRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get kycTitle => 'KYC స్థితి';

  @override
  String get kycStepIdentity => 'గుర్తింపు';

  @override
  String get kycStepPayout => 'బ్యాంక్ / UPI';

  @override
  String get kycStepReview => 'సమీక్ష';

  @override
  String kycStepState(String step, int number, String state) {
    return '$step, 3 లో $numberవ దశ, $state';
  }

  @override
  String get kycStepTodo => 'ఇంకా ప్రారంభించలేదు';

  @override
  String get kycStepCurrent => 'జరుగుతోంది';

  @override
  String get kycStepDone => 'పూర్తయింది';

  @override
  String get kycStepFailed => 'విఫలమైంది';

  @override
  String get kycPillNotStarted => 'ప్రారంభించలేదు';

  @override
  String get kycPillInReview => 'సమీక్షలో ఉంది';

  @override
  String get kycPillVerified => 'ధృవీకరించబడింది';

  @override
  String get kycPillRejected => 'తిరస్కరించబడింది';

  @override
  String get kycNotStartedTitle => 'డబ్బు పొందడానికి ధృవీకరించండి';

  @override
  String get kycNotStartedBody =>
      'మీ పాన్ మరియు చెల్లింపు వివరాలను జోడించి, సమీక్ష కోసం గుర్తింపు పత్రాన్ని అప్‌లోడ్ చేయండి.';

  @override
  String get kycInReviewTitle => 'మీ వివరాలను తనిఖీ చేస్తున్నాము';

  @override
  String get kycInReviewBody => 'మా సమీక్ష బృందం మీ వివరాలను తనిఖీ చేస్తోంది.';

  @override
  String get kycVerifiedTitle => 'కేవైసీ ధృవీకరించబడింది';

  @override
  String get kycVerifiedBody => 'మీ గుర్తింపు వివరాలు ఆమోదించబడ్డాయి.';

  @override
  String get kycManualTitle => 'మా టీమ్ దీన్ని సమీక్షిస్తుంది';

  @override
  String get kycManualBody =>
      'గుర్తింపు పత్రం మరియు చెల్లింపు వివరాలను వ్యక్తి సమీక్షించాలి. స్వయంచాలక బ్యాంకు లేదా PAN ధృవీకరణకు హామీ లేదు.';

  @override
  String get kycRejectedNameTitle => 'పేర్లు సరిపోలడం లేదు';

  @override
  String get kycRejectedNameBody => 'మీ బ్యాంక్ ఖాతాలోని పేరు మీ PAN లోని పేరుతో సరిపోలాలి.';

  @override
  String get kycRejectedPanTitle => 'మీ PAN ని ధృవీకరించలేకపోయాం';

  @override
  String get kycRejectedPanBody => 'PAN చెల్లదు లేదా యాక్టివ్‌గా లేదు. దాన్ని చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get kycRejectedBankTitle => 'మీ ఖాతాను చెక్ చేయలేకపోయాం';

  @override
  String get kycRejectedBankBody => 'మీ ఖాతాకు పంపిన టెస్ట్ డిపాజిట్ విఫలమైంది. ఖాతా నంబర్ మరియు IFSC ని చెక్ చేయండి.';

  @override
  String get kycRejectedDocumentTitle => 'మీ పత్రాన్ని నవీకరించండి';

  @override
  String get kycRejectedDocumentBody => 'పత్రం ఫోటో స్పష్టంగా లేదు. స్పష్టమైన, పూర్తి చిత్రాన్ని అప్‌లోడ్ చేయండి.';

  @override
  String get kycRejectedAgeTitle => 'మీకు 18 ఏళ్లు లేదా అంతకంటే ఎక్కువ వయసు ఉండాలి';

  @override
  String get kycRejectedAgeBody => 'హోస్ట్‌లు పెద్దవాళ్లై ఉండాలి. ఇది పొరపాటు అయితే సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get kycDetails => 'మీ వివరాలు';

  @override
  String get kycDetailPan => 'PAN';

  @override
  String get kycDetailName => 'పేరు';

  @override
  String get kycDetailPayout => 'చెల్లింపు';

  @override
  String get kycTimeline => 'టైమ్‌లైన్';

  @override
  String get kycEventSubmitted => 'వివరాలు సమర్పించబడ్డాయి';

  @override
  String get kycEventPanVerified => 'PAN ధృవీకరించబడింది';

  @override
  String get kycEventBankCheck => 'బ్యాంక్ ధృవీకరణ';

  @override
  String get kycEventApproved => 'ఆమోదించబడింది';

  @override
  String get kycEventInReview => 'సమీక్షలో ఉంది';

  @override
  String get kycEventNow => 'ఇప్పుడు';

  @override
  String get kycComplete => 'KYC పూర్తి చేయండి';

  @override
  String get kycReupload => 'వివరాలు మళ్లీ అప్‌లోడ్ చేయండి';

  @override
  String get kycCashOut => 'క్యాష్ అవుట్ అభ్యర్థించండి';

  @override
  String get kycContactSupport => 'సపోర్ట్‌ను సంప్రదించండి';

  @override
  String get kycActionFailed => 'కొనసాగించలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get kycDocumentUnavailable =>
      'కెమెరాను తెరవలేకపోయాం. సెట్టింగ్‌లలో కెమెరా యాక్సెస్ అనుమతించి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get kycOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get kycLoading => 'మీ KYC స్థితి లోడ్ అవుతోంది';

  @override
  String get kycFailedTitle => 'మీ KYC స్థితిని లోడ్ చేయలేకపోయాం.';

  @override
  String get kycFailedBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get kycRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get withdrawTitle => 'క్యాష్ అవుట్';

  @override
  String get withdrawAmountLabel => 'రూపాయిలలో మొత్తం';

  @override
  String withdrawAvailable(String amount) {
    return '$amount అందుబాటులో ఉంది';
  }

  @override
  String get withdrawAmountHint => '0';

  @override
  String get withdrawAmountField => 'డైమండ్‌లలో మొత్తం';

  @override
  String get withdrawMax => 'గరిష్ఠం';

  @override
  String get withdrawMaxLabel => 'అందుబాటులో ఉన్నదంతా విత్‌డ్రా చేయండి';

  @override
  String withdrawBelowMinimum(String amount) {
    return 'కనీస ఉపసంహరణ $amount.';
  }

  @override
  String withdrawAboveAvailable(String amount) {
    return 'మొత్తం అందుబాటులోని సంపాదన $amount మించిపోయింది.';
  }

  @override
  String get withdrawPayoutEstimate => 'విత్‌డ్రా మొత్తం';

  @override
  String get withdrawFee => 'ప్లాట్‌ఫామ్ ఫీజు';

  @override
  String withdrawFeeValue(String amount) {
    return '−$amount';
  }

  @override
  String get withdrawYouReceive => 'మీకు వచ్చేది';

  @override
  String get withdrawSentTo => 'పంపే ఖాతా';

  @override
  String withdrawDestUpi(String account) {
    return 'UPI $account';
  }

  @override
  String withdrawDestBank(String account) {
    return 'బ్యాంక్ $account';
  }

  @override
  String get withdrawArrival => 'చెల్లింపులు సాధారణంగా 3 నుండి 5 పని దినాల్లో వస్తాయి.';

  @override
  String get withdrawConfirm => 'విత్‌డ్రా నిర్ధారించండి';

  @override
  String get withdrawQuoteFailed => 'అంచనాను పొందలేకపోయాం.';

  @override
  String get withdrawTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get withdrawCheckingQuote => 'అంచనాను పొందుతున్నాం';

  @override
  String get withdrawBlockedTitle => 'విత్‌డ్రా చేయడానికి KYC పూర్తి చేయండి';

  @override
  String get withdrawBlockedBody => 'మీ గుర్తింపు మరియు చెల్లింపు వివరాలు ధృవీకరించబడిన తర్వాత విత్‌డ్రా చేయవచ్చు.';

  @override
  String get withdrawGoToKyc => 'KYC స్థితికి వెళ్లండి';

  @override
  String get withdrawBackToWallet => 'వాలెట్‌కి తిరిగి వెళ్లండి';

  @override
  String get withdrawRequestedTitle => 'విత్‌డ్రా అభ్యర్థించబడింది';

  @override
  String withdrawRequestedBody(String amount, String destination) {
    return '$amount ను $destination కి పంపుతాం. సాధారణంగా 3 నుండి 5 పని దినాల్లో వస్తుంది.';
  }

  @override
  String get withdrawViewWithdrawal => 'విత్‌డ్రా చూడండి';

  @override
  String get withdrawLoading => 'క్యాష్ అవుట్ లోడ్ అవుతోంది';

  @override
  String get withdrawErrorTitle => 'క్యాష్ అవుట్ లోడ్ చేయలేకపోయాం';

  @override
  String get withdrawErrorBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get withdrawOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. క్యాష్ అవుట్ అభ్యర్థించడానికి కనెక్ట్ అవ్వండి.';

  @override
  String get withdrawSubmitFailed => 'విత్‌డ్రా అభ్యర్థించలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get reauthTitle => 'ఇది మీరేనని నిర్ధారించండి';

  @override
  String reauthSentTo(int length, String destination) {
    return '$destination కి పంపిన $length అంకెల కోడ్‌ను ఎంటర్ చేయండి.';
  }

  @override
  String get reauthCodeField => 'వెరిఫికేషన్ కోడ్';

  @override
  String reauthResendIn(String time) {
    return '$time తర్వాత కోడ్ మళ్లీ పంపవచ్చు';
  }

  @override
  String get reauthResend => 'కోడ్ మళ్లీ పంపండి';

  @override
  String get reauthConfirm => 'నిర్ధారించండి';

  @override
  String get reauthClose => 'మూసివేయండి';

  @override
  String reauthWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఇంకా $count ప్రయత్నాలు మిగిలి ఉన్నాయి.',
      one: 'ఇంకా 1 ప్రయత్నం మిగిలి ఉంది.',
    );
    return 'ఈ కోడ్ సరైనది కాదు. $_temp0';
  }

  @override
  String get reauthWrongNoCount => 'ఈ కోడ్ సరైనది కాదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get reauthExpired => 'ఈ కోడ్ గడువు ముగిసింది. కొత్త కోడ్ అభ్యర్థించండి.';

  @override
  String get reauthLocked => 'చాలా ఎక్కువ ప్రయత్నాలు చేశారు. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get reauthNetwork => 'Dilki ని చేరుకోలేకపోయాం. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get reauthFailed => 'ఏదో పొరపాటు జరిగింది. మళ్లీ ప్రయత్నించండి.';

  @override
  String get reauthSending => 'కోడ్ పంపుతున్నాం…';

  @override
  String get reauthSendFailed => 'కోడ్ పంపలేకపోయాం.';

  @override
  String get reauthTryAgain => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get reauthBiometricTitle => 'వేలిముద్రతో నిర్ధారించండి';

  @override
  String get reauthBiometricLabel => 'వేలిముద్ర సెన్సార్‌ను తాకండి';

  @override
  String get reauthUseCode => 'బదులుగా కోడ్ వాడండి';

  @override
  String get wdHistoryTitle => 'విత్‌డ్రాలు';

  @override
  String wdHistoryAmount(String amount) {
    return '$amount';
  }

  @override
  String get wdHistoryPending => 'పెండింగ్';

  @override
  String get wdHistoryProcessing => 'ప్రాసెస్ అవుతోంది';

  @override
  String get wdHistoryCompleted => 'పూర్తయింది';

  @override
  String get wdHistoryFailed => 'విఫలమైంది';

  @override
  String wdHistoryRowLabel(String amount, String date, String status) {
    return '$amount, $date, $status';
  }

  @override
  String get wdHistoryEmptyTitle => 'ఇంకా విత్‌డ్రాలు లేవు.';

  @override
  String get wdHistoryEmptyBody => 'మీరు అభ్యర్థించే క్యాష్ అవుట్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get wdHistoryErrorTitle => 'విత్‌డ్రాలను లోడ్ చేయలేకపోయాం';

  @override
  String get wdHistoryErrorBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get wdHistoryOfflineTitle => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు';

  @override
  String get wdHistoryOfflineBody => 'మీ విత్‌డ్రాలను చూడటానికి కనెక్ట్ అవ్వండి.';

  @override
  String get wdHistoryOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. ఈ జాబితా పాతది కావచ్చు.';

  @override
  String get wdHistoryRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get wdHistoryLoading => 'విత్‌డ్రాలు లోడ్ అవుతున్నాయి';

  @override
  String get wdHistoryLoadingMore => 'మరిన్ని విత్‌డ్రాలు లోడ్ అవుతున్నాయి';

  @override
  String get wdHistoryDetailsTitle => 'విత్‌డ్రా వివరాలు';

  @override
  String get wdHistoryAmountLabel => 'మొత్తం';

  @override
  String get wdHistoryReceived => 'మీకు అందింది';

  @override
  String get wdHistoryPayout => 'చెల్లింపు';

  @override
  String get wdHistorySentTo => 'పంపిన ఖాతా';

  @override
  String get wdHistoryReference => 'రిఫరెన్స్ ID';

  @override
  String wdHistoryRefunded(String reason, String amount) {
    return '$reason మీ $amount డైమండ్‌లు మళ్లీ మీ వాలెట్‌లోకి వచ్చాయి.';
  }

  @override
  String get wdHistoryDownloadReceipt => 'రసీదు డౌన్‌లోడ్ చేయండి';

  @override
  String get wdHistoryClose => 'మూసివేయండి';

  @override
  String get chatConvOnline => 'ఆన్‌లైన్';

  @override
  String get chatConvVoiceCall => 'వాయిస్ కాల్';

  @override
  String get chatConvVideoCall => 'వీడియో కాల్';

  @override
  String get chatConvMore => 'మరిన్ని ఆప్షన్‌లు';

  @override
  String chatConvOpenProfile(String name) {
    return '$name ప్రొఫైల్ తెరవండి';
  }

  @override
  String chatConvQuotaLeft(int left, int limit) {
    return 'ఈరోజు $limit లో $left ఉచిత మెసేజ్‌లు మిగిలి ఉన్నాయి';
  }

  @override
  String chatConvQuotaUsed(int price) {
    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'ఈరోజు ఉచిత మెసేజ్‌లు అయిపోయాయి. ఇప్పుడు ప్రతి మెసేజ్‌కు $price డైమండ్‌లు ఖర్చవుతాయి.',
      one: 'ఈరోజు ఉచిత మెసేజ్‌లు అయిపోయాయి. ఇప్పుడు ప్రతి మెసేజ్‌కు 1 డైమండ్ ఖర్చవుతుంది.',
    );
    return '$_temp0';
  }

  @override
  String get chatConvHostNotAccepting => 'ఈ హోస్ట్ మెసేజ్‌లు స్వీకరించడం లేదు';

  @override
  String get chatConvOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మళ్లీ కనెక్ట్ అయినప్పుడు మెసేజ్‌లు పంపబడతాయి.';

  @override
  String get chatConvToday => 'ఈరోజు';

  @override
  String get chatConvYesterday => 'నిన్న';

  @override
  String chatConvTyping(String name) {
    return '$name టైప్ చేస్తున్నారు';
  }

  @override
  String get chatConvStatusSending => 'పంపబడుతోంది';

  @override
  String get chatConvStatusSent => 'పంపబడింది';

  @override
  String get chatConvStatusDelivered => 'చేరింది';

  @override
  String get chatConvStatusRead => 'చదివారు';

  @override
  String get chatConvStatusFailed => 'విఫలమైంది · మళ్లీ ప్రయత్నించడానికి ట్యాప్ చేయండి';

  @override
  String chatConvRetryLabel(String text) {
    return 'మెసేజ్ పంపబడలేదు: $text. మళ్లీ ప్రయత్నించడానికి డబుల్ ట్యాప్ చేయండి';
  }

  @override
  String get chatConvHint => 'మెసేజ్ టైప్ చేయండి';

  @override
  String get chatConvMessageField => 'మెసేజ్';

  @override
  String get chatConvSend => 'పంపండి';

  @override
  String chatConvEmptyTitle(String name) {
    return '$name కి హాయ్ చెప్పండి';
  }

  @override
  String get chatConvEmptyBody => 'స్నేహపూర్వకంగా మొదలుపెట్టండి.';

  @override
  String chatConvPendingNote(String name) {
    return 'మెసేజ్ పంపబడింది. $name స్పందన కోసం వేచి ఉన్నాం.';
  }

  @override
  String chatConvPendingComposer(String name) {
    return '$name అంగీకరించే వరకు వేచి ఉన్నాం';
  }

  @override
  String get chatConvBlockedNote => 'మీరు ఈ వ్యక్తిని బ్లాక్ చేశారు.';

  @override
  String get chatConvUnblock => 'అన్‌బ్లాక్ చేయండి';

  @override
  String get chatConvLowBalance => 'చాట్ కొనసాగించడానికి డైమండ్‌లు జోడించండి';

  @override
  String get chatConvRecharge => 'రీఛార్జ్ చేయండి';

  @override
  String get chatConvViewProfile => 'ప్రొఫైల్ చూడండి';

  @override
  String get chatConvMute => 'మ్యూట్';

  @override
  String get chatConvUnmute => 'అన్‌మ్యూట్';

  @override
  String get chatConvReport => 'రిపోర్ట్ చేయండి';

  @override
  String get chatConvBlock => 'బ్లాక్ చేయండి';

  @override
  String get chatConvClear => 'చాట్ క్లియర్ చేయండి';

  @override
  String get chatConvMuteTitle => 'నోటిఫికేషన్‌లను మ్యూట్ చేయండి';

  @override
  String get chatConvMuteHour => '1 గంట';

  @override
  String get chatConvMuteEightHours => '8 గంటలు';

  @override
  String get chatConvMuteWeek => '1 వారం';

  @override
  String get chatConvMuteAlways => 'ఎల్లప్పుడూ';

  @override
  String get chatConvMuted => 'నోటిఫికేషన్‌లు మ్యూట్ అయ్యాయి';

  @override
  String chatConvBlockTitle(String name) {
    return '$name ని బ్లాక్ చేయాలా?';
  }

  @override
  String get chatConvBlockBody => 'ఆమె మీకు మెసేజ్ లేదా కాల్ చేయలేరు.';

  @override
  String get chatConvBlockBodyHost => 'అతను మీకు మెసేజ్ లేదా కాల్ చేయలేడు.';

  @override
  String get chatConvCancel => 'రద్దు చేయండి';

  @override
  String get chatConvClearTitle => 'ఈ చాట్‌ను క్లియర్ చేయాలా?';

  @override
  String get chatConvClearBody => 'మెసేజ్‌లు ఈ ఫోన్ నుండి మాత్రమే తీసివేయబడతాయి.';

  @override
  String get chatConvActionFailed => 'అది పని చేయలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get chatConvErrorTitle => 'ఈ చాట్‌ను లోడ్ చేయలేకపోయాం';

  @override
  String get chatConvErrorBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get chatConvRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get chatConvLoading => 'మెసేజ్‌లు లోడ్ అవుతున్నాయి';

  @override
  String get settingsTitle => 'ప్రొఫైల్';

  @override
  String get settingsHostTitle => 'ఖాతా సెట్టింగ్‌లు';

  @override
  String get settingsLoading => 'మీ ప్రొఫైల్ లోడ్ అవుతోంది';

  @override
  String get settingsLoadError => 'మీ ప్రొఫైల్‌ను లోడ్ చేయలేకపోయాం.';

  @override
  String get settingsRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String settingsUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get settingsCopyId => 'ID కాపీ చేయండి';

  @override
  String get settingsIdCopied => 'ID కాపీ అయింది';

  @override
  String get settingsEdit => 'మార్చండి';

  @override
  String get settingsSectionAccount => 'ఖాతా';

  @override
  String get settingsSectionActivity => 'యాక్టివిటీ';

  @override
  String get settingsSectionHelp => 'సహాయం';

  @override
  String get settingsSectionAbout => 'యాప్ గురించి';

  @override
  String get settingsEditProfile => 'ప్రొఫైల్ మార్చండి';

  @override
  String get settingsNotifications => 'నోటిఫికేషన్ ప్రాధాన్యతలు';

  @override
  String get settingsLanguage => 'భాష';

  @override
  String get settingsTheme => 'థీమ్';

  @override
  String get settingsThemeSystem => 'సిస్టమ్';

  @override
  String get settingsThemeLight => 'లైట్';

  @override
  String get settingsThemeDark => 'డార్క్';

  @override
  String get settingsPurchaseHistory => 'కొనుగోలు చరిత్ర';

  @override
  String get settingsBlocked => 'బ్లాక్ చేసిన యూజర్‌లు';

  @override
  String get settingsHelp => 'సహాయం & సపోర్ట్';

  @override
  String get settingsSafety => 'భద్రతా కేంద్రం';

  @override
  String get settingsAbout => 'Dilki గురించి';

  @override
  String get settingsTerms => 'సేవా నిబంధనలు';

  @override
  String get settingsPrivacy => 'గోప్యతా విధానం';

  @override
  String get settingsLogOut => 'లాగ్ అవుట్';

  @override
  String get settingsDelete => 'ఖాతాను తొలగించండి';

  @override
  String settingsVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get settingsLogOutTitle => 'Dilki నుండి లాగ్ అవుట్ అవ్వాలా?';

  @override
  String get settingsLogOutBody => 'మీ ఫోన్ నంబర్‌తో మళ్లీ లాగ్ ఇన్ అవ్వవచ్చు.';

  @override
  String get settingsCancel => 'రద్దు చేయండి';

  @override
  String get editProfileTitle => 'ప్రొఫైల్ మార్చండి';

  @override
  String get editProfileChangePhoto => 'ఫోటో మార్చండి';

  @override
  String get editProfileNicknameInvalid => '3 నుండి 20 అక్షరాలు, అంకెలు లేదా అండర్‌స్కోర్‌లు ఉపయోగించండి.';

  @override
  String editProfileDobValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('dd / MM / yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get editProfileGender => 'జెండర్';

  @override
  String get editProfileLockedNote => 'పుట్టిన తేదీ మరియు జెండర్‌ను మార్చలేరు.';

  @override
  String get editProfileDobLocked => 'పుట్టిన తేదీని మార్చలేరు';

  @override
  String get editProfileGenderLocked => 'జెండర్‌ను మార్చలేరు';

  @override
  String get editProfileSave => 'సేవ్ చేయండి';

  @override
  String get editProfileSaved => 'ప్రొఫైల్ అప్‌డేట్ అయింది';

  @override
  String get editProfileSaveFailed => 'మీ మార్పులను సేవ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get editProfilePhotoFailed => 'ఆ ఫోటోను అప్‌లోడ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get editProfileLoadError => 'మీ ప్రొఫైల్‌ను లోడ్ చేయలేకపోయాం.';

  @override
  String get editProfileRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get editProfileGoBack => 'వెనక్కి వెళ్లండి';

  @override
  String get editProfileUnsavedTitle => 'మీ మార్పులను విస్మరించాలా?';

  @override
  String get editProfileUnsavedBody => 'మీరు మీ ప్రొఫైల్‌ను మార్చారు. వెళ్లే ముందు సేవ్ చేయాలా?';

  @override
  String get editProfileDiscard => 'విస్మరించండి';

  @override
  String get editProfileKeepEditing => 'మార్చడం కొనసాగించండి';

  @override
  String get deletionTitle => 'ఖాతాను తొలగించండి';

  @override
  String get deletionHeading => 'మీ ఖాతాను తొలగించండి';

  @override
  String get deletionIntro =>
      'మీ ఖాతా వెంటనే దాచబడుతుంది. మళ్లీ లాగిన్ అయి మీ నిర్ణయాన్ని మార్చుకోవడానికి మీకు 14 రోజుల సమయం ఉంది.';

  @override
  String get deletionEarningsUnpaid =>
      'ఖాతాను తొలగించిన తర్వాత కూడా బకాయి హోస్ట్ ఆదాయం చెల్లించాల్సి ఉంటుంది. చెల్లింపు కోసం ఆర్థిక రికార్డులు భద్రపరచబడతాయి.';

  @override
  String deletionFinancialReference(String reference) {
    return 'చెల్లింపు కోసం ఈ ఖాతా సూచనను భద్రపరచండి: $reference';
  }

  @override
  String get deletionRestoreLimitWarning =>
      'పన్నెండు నెలల్లో అనుమతించిన మూడు పునరుద్ధరణలను ఉపయోగించారు. తొలగింపును కోరిన తర్వాత ఈ ఖాతాను పునరుద్ధరించలేరు.';

  @override
  String get deletionNoRestoreAcknowledge => 'తొలగింపును కోరిన తర్వాత ఈ ఖాతాను పునరుద్ధరించలేనని నాకు అర్థమైంది.';

  @override
  String get restoreErasurePending => 'శాశ్వత తొలగింపు పెండింగ్‌లో ఉంది';

  @override
  String get leaderboardUnavailableTitle => 'లీడర్‌బోర్డ్ ఇంకా అందుబాటులో లేదు';

  @override
  String get leaderboardUnavailableBody => 'మీ ఖాతాకు ఆదాయ లీడర్‌బోర్డ్ ప్రారంభించినప్పుడు ర్యాంకులు కనిపిస్తాయి.';

  @override
  String chatPaidPendingProgress(int delivered, int messages, int blocks) {
    return 'పెండింగ్ చెల్లింపు సమూహాలు: $blocks · చేరిన సందేశాలు: $delivered/$messages';
  }

  @override
  String deletionPayoutPending(String amount) {
    return 'మీకు $amount విత్‌డ్రా పెండింగ్‌లో ఉంది. తొలగించే ముందు అది పూర్తయ్యే వరకు వేచి ఉండండి.';
  }

  @override
  String get deletionPayoutPendingNoAmount =>
      'మీకు ఒక విత్‌డ్రా పెండింగ్‌లో ఉంది. తొలగించే ముందు అది పూర్తయ్యే వరకు వేచి ఉండండి.';

  @override
  String get deletionDiamondsTitle => 'డైమండ్‌లు పోతాయి';

  @override
  String deletionDiamondsBody(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'మీ బ్యాలెన్స్‌లోని $countString డైమండ్‌లు పోతాయి. వీటిని రీఫండ్ చేయడం కుదరదు.';
  }

  @override
  String get deletionChatsTitle => 'చాట్‌లు మరియు చరిత్ర';

  @override
  String get deletionChatsBody => 'మీ చాట్‌లు, ఇష్టమైనవి మరియు కాల్ చరిత్ర 14 రోజుల తర్వాత తొలగించబడతాయి.';

  @override
  String get deletionRecordsTitle => 'కొన్ని రికార్డులు ఉంచబడతాయి';

  @override
  String get deletionRecordsBody =>
      'చెల్లింపు మరియు చట్టపరమైన రికార్డులు చట్టం ప్రకారం, మీ వ్యక్తిగత వివరాలు లేకుండా ఉంచబడతాయి.';

  @override
  String get deletionUnderstand => 'నా డైమండ్‌లు పోతాయని, 14 రోజుల తర్వాత దీన్ని రద్దు చేయలేమని నాకు అర్థమైంది.';

  @override
  String get deletionDelete => 'ఖాతాను శాశ్వతంగా తొలగించండి';

  @override
  String get deletionKeep => 'నా ఖాతాను ఉంచండి';

  @override
  String get deletionOtpTitle => 'తొలగింపును నిర్ధారించండి';

  @override
  String deletionOtpBody(int length, String phone) {
    return '$phone కి మేము పంపిన $length అంకెల కోడ్‌ను ఎంటర్ చేయండి.';
  }

  @override
  String get deletionOtpButton => 'ఖాతాను తొలగించండి';

  @override
  String get deletionOtpFailed => 'కోడ్‌ను చెక్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get deletionSendFailed => 'కోడ్ పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get deletionDoneTitle => 'మీ ఖాతా తొలగింపుకు షెడ్యూల్ అయింది';

  @override
  String deletionDoneBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'ఇది $dateString న తొలగించబడుతుంది. దాన్ని తిరిగి పొందడానికి ఆలోపు లాగిన్ అవ్వండి.';
  }

  @override
  String get deletionOk => 'సరే';

  @override
  String get deletionLoadError => 'మీ ఖాతా వివరాలను లోడ్ చేయలేకపోయాం.';

  @override
  String get deletionRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get deletionGoBack => 'వెనక్కి వెళ్లండి';

  @override
  String get deletionClose => 'మూసివేయండి';

  @override
  String get chatListTitle => 'మెసేజ్‌లు';

  @override
  String get chatListSearchHint => 'మెసేజ్‌లను వెతకండి';

  @override
  String get chatListTabChats => 'చాట్‌లు';

  @override
  String get chatListTabRequests => 'అభ్యర్థనలు';

  @override
  String get chatListTabNotices => 'సిస్టమ్ నోటీసులు';

  @override
  String get chatListOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get chatListChatOff => 'చాట్ ఆఫ్‌లో ఉంది. మెసేజ్‌లు పొందడానికి మీ డాష్‌బోర్డ్ నుండి దాన్ని ఆన్ చేయండి.';

  @override
  String get chatListTurnOn => 'ఆన్ చేయండి';

  @override
  String get chatListTurnOnFailed => 'చాట్‌ను ఆన్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get chatListTyping => 'టైప్ చేస్తున్నారు…';

  @override
  String get chatListYesterday => 'నిన్న';

  @override
  String chatListUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count చదవని మెసేజ్‌లు',
      one: '1 చదవని మెసేజ్',
    );
    return '$_temp0';
  }

  @override
  String get chatListMute => 'మ్యూట్';

  @override
  String get chatListUnmute => 'అన్‌మ్యూట్';

  @override
  String get chatListDelete => 'తొలగించండి';

  @override
  String get chatListDeleteTitle => 'ఈ చాట్‌ను తొలగించాలా?';

  @override
  String get chatListDeleteBody => 'ఈ సంభాషణ మీ జాబితా నుండి తొలగించబడుతుంది. 5 సెకన్లలోపు రద్దు చేయవచ్చు.';

  @override
  String get chatListRemoved => 'సంభాషణ తొలగించబడింది';

  @override
  String get chatListUndo => 'రద్దు చేయి';

  @override
  String get chatListCancel => 'రద్దు చేయండి';

  @override
  String get chatListActionFailed => 'అది పని చేయలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get chatListLoading => 'సంభాషణలు లోడ్ అవుతున్నాయి';

  @override
  String get chatListLoadingMore => 'మరిన్ని లోడ్ అవుతున్నాయి';

  @override
  String get chatListEmptyTitle => 'ఇంకా సంభాషణలు లేవు.';

  @override
  String get chatListEmptyBody => 'మాట్లాడటానికి ఎవరినైనా వెతకండి.';

  @override
  String get chatListHostEmptyBody => 'మీరు మాట్లాడే వారి మెసేజ్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get chatListExplore => 'హోస్ట్‌లను చూడండి';

  @override
  String get chatListNoResultsTitle => 'ఫలితాలు లేవు';

  @override
  String get chatListNoResultsBody => 'వేరే పేరు లేదా పదం ప్రయత్నించండి.';

  @override
  String get chatListNoticesEmptyTitle => 'కొత్తగా ఏమీ లేదు.';

  @override
  String get chatListNoticesEmptyBody => 'మీ ఖాతా మరియు వాలెట్ గురించిన అప్‌డేట్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get chatListRequestsEmptyTitle => 'కొత్త అభ్యర్థనలు లేవు.';

  @override
  String get chatListRequestsEmptyBody => 'మీరు ఇంకా మాట్లాడని వారి నుండి వచ్చే కొత్త మెసేజ్‌లు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get chatListErrorTitle => 'మీ మెసేజ్‌లను లోడ్ చేయలేకపోయాం';

  @override
  String get chatListErrorBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get chatListRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String chatListRecharged(String amount) {
    return '$amount+ రీఛార్జ్ చేశారు';
  }

  @override
  String get chatListNewUser => 'కొత్త యూజర్';

  @override
  String get chatListAccept => 'అంగీకరించండి';

  @override
  String get chatListDecline => 'తిరస్కరించండి';

  @override
  String chatListAcceptLabel(String name) {
    return '$name నుండి వచ్చిన అభ్యర్థనను అంగీకరించండి';
  }

  @override
  String chatListDeclineLabel(String name) {
    return '$name నుండి వచ్చిన అభ్యర్థనను తిరస్కరించండి';
  }

  @override
  String chatListRequestsExpire(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'అభ్యర్థనల గడువు $days రోజుల తర్వాత ముగుస్తుంది',
      one: 'అభ్యర్థనల గడువు 1 రోజు తర్వాత ముగుస్తుంది',
    );
    return '$_temp0';
  }

  @override
  String reportTitle(String name) {
    return '$name ని రిపోర్ట్ చేయండి';
  }

  @override
  String get reportClose => 'మూసివేయండి';

  @override
  String get reportLoading => 'లోడ్ అవుతోంది';

  @override
  String get reportPrivacy => 'మీ రిపోర్ట్ గోప్యంగా ఉంటుంది. అది మీరేనని వారికి తెలియదు.';

  @override
  String get reportReasonNudity => 'నగ్నత్వం లేదా అనుచితమైన కంటెంట్';

  @override
  String get reportReasonHarassment => 'వేధింపు లేదా దూషణ';

  @override
  String get reportReasonUnderage => 'మైనర్ అని అనుమానం';

  @override
  String get reportReasonFraud => 'మోసం లేదా స్కామ్';

  @override
  String get reportReasonImpersonation => 'వేరొకరిలా నటించడం';

  @override
  String get reportScreenshot => 'స్క్రీన్‌షాట్ (ఐచ్ఛికం)';

  @override
  String get reportAddScreenshot => 'స్క్రీన్‌షాట్ జోడించండి';

  @override
  String get reportRemoveScreenshot => 'స్క్రీన్‌షాట్ తీసివేయండి';

  @override
  String get reportScreenshotUploading => 'స్క్రీన్‌షాట్ అప్‌లోడ్ అవుతోంది';

  @override
  String get reportScreenshotFailed => 'స్క్రీన్‌షాట్ అప్‌లోడ్ కాలేదు. మళ్లీ ప్రయత్నించండి లేదా దాన్ని తీసివేయండి.';

  @override
  String get reportScreenshotRejected => 'ఈ ఫోటోను జోడించలేము. వేరేది ప్రయత్నించండి.';

  @override
  String get reportCommentHint => 'ఏమి జరిగిందో మాకు చెప్పండి (ఐచ్ఛికం)';

  @override
  String get reportAlsoBlocks => 'రిపోర్ట్ చేస్తే ఈ వ్యక్తి బ్లాక్ కూడా అవుతారు.';

  @override
  String get reportSubmit => 'రిపోర్ట్ చేసి బ్లాక్ చేయండి';

  @override
  String get reportSendFailed => 'మీ రిపోర్ట్‌ను పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get reportOffline => 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get reportTargetFailed => 'ఈ రిపోర్ట్‌ను లోడ్ చేయలేకపోయాం.';

  @override
  String get reportRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get reportDoneTitle => 'మాకు తెలియజేసినందుకు ధన్యవాదాలు';

  @override
  String reportDoneBody(String name) {
    return '$name బ్లాక్ అయ్యారు. మా భద్రతా బృందం మీ రిపోర్ట్‌ను సమీక్షిస్తుంది.';
  }

  @override
  String get reportDoneBodyNoName => 'ఈ వ్యక్తి బ్లాక్ అయ్యారు. మా భద్రతా బృందం మీ రిపోర్ట్‌ను సమీక్షిస్తుంది.';

  @override
  String reportCaseId(String id) {
    return 'కేస్ ID: $id';
  }

  @override
  String get reportDone => 'పూర్తయింది';

  @override
  String get reportMissingTitle => 'రిపోర్ట్ చేయడానికి ఏమీ లేదు';

  @override
  String get reportMissingBody =>
      'ఈ లింక్‌లో ఎవరిని రిపోర్ట్ చేయాలో లేదు. వారి ప్రొఫైల్, కాల్ లేదా చాట్ నుండి రిపోర్ట్ తెరవండి.';

  @override
  String get reportGoBack => 'వెనక్కి వెళ్లండి';

  @override
  String blockConfirmTitle(String name) {
    return '$name ని బ్లాక్ చేయాలా?';
  }

  @override
  String get blockConfirmBody =>
      'వారు మిమ్మల్ని కనుగొనలేరు, కాల్ లేదా మెసేజ్ చేయలేరు. తర్వాత బ్లాక్ చేసిన యూజర్లలో అన్‌బ్లాక్ చేయవచ్చు.';

  @override
  String get blockConfirm => 'బ్లాక్ చేయండి';

  @override
  String get blockCancel => 'రద్దు చేయండి';

  @override
  String blockFailed(String name) {
    return '$name ని బ్లాక్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';
  }

  @override
  String blockFailedOffline(String name) {
    return 'మీరు ఆఫ్‌లైన్‌లో ఉన్నారు. $name ని బ్లాక్ చేయడానికి కనెక్ట్ అవ్వండి.';
  }

  @override
  String blockDone(String name) {
    return '$name బ్లాక్ అయ్యారు';
  }

  @override
  String get reportScreenshotUnavailable => 'స్క్రీన్‌షాట్‌లు ఇంకా జోడించలేరు. ఏం జరిగిందో కింద రాయండి.';

  @override
  String get chatConvMissingTitle => 'చాట్ అందుబాటులో లేదు';

  @override
  String get chatConvMissingBody => 'ఈ లింక్ చాట్‌ను తెరవదు. మెసేజ్‌లు లేదా ఆ వ్యక్తి ప్రొఫైల్ నుండి తెరవండి.';

  @override
  String get chatConvGoBack => 'వెనక్కి వెళ్లండి';

  @override
  String get chatListNoConversation => 'ఈ వ్యక్తితో మీకు ఇంకా చాట్ లేదు.';

  @override
  String withdrawDestOther(String type, String account) {
    return '$type $account';
  }

  @override
  String get chatConvUnmuted => 'నోటిఫికేషన్‌లు ఆన్ అయ్యాయి';

  @override
  String get kycDocumentRetake => 'ఆ ఫోటో అంగీకరించబడలేదు. మంచి వెలుతురులో, కార్డ్ మొత్తం కనిపించేలా మళ్లీ తీయండి.';

  @override
  String get videoRequest => 'వీడియో అడగండి';

  @override
  String videoRequestWait(int seconds) {
    return '$seconds సె. లో వీడియో';
  }

  @override
  String videoAskTitle(String name) {
    return 'వీడియోకి మారమని $name ని అడుగుతున్నాం…';
  }

  @override
  String videoRate(int rate) {
    return 'వీడియో: $rate/నిమి';
  }

  @override
  String videoAskBilling(String name) {
    return '$name అంగీకరించే వరకు మీరు వాయిస్ రేటే చెల్లిస్తారు.';
  }

  @override
  String get videoAskCancel => 'అభ్యర్థన రద్దు చేయండి';

  @override
  String videoOfferTitle(String name) {
    return '$name వీడియోకి మారాలనుకుంటున్నారు';
  }

  @override
  String videoOfferEarn(int net) {
    return 'మీకు సుమారు $net/నిమి వస్తుంది';
  }

  @override
  String get videoOfferAccept => 'అంగీకరించండి';

  @override
  String get videoOfferDecline => 'తిరస్కరించండి';

  @override
  String get videoOfferCameraBody => 'వీడియోకి మారడానికి సెట్టింగ్‌లలో కెమెరాను అనుమతించండి.';

  @override
  String get videoOfferOpenSettings => 'సెట్టింగ్‌లు తెరవండి';

  @override
  String videoSecondsLeft(int seconds) {
    return '$seconds సెకన్లు మిగిలి ఉన్నాయి';
  }

  @override
  String get videoDeclinedToast => 'హోస్ట్ వాయిస్ మాత్రమే కోరుకుంటున్నారు';

  @override
  String videoTimedOutToast(String name) {
    return '$name స్పందించలేదు. ఒక నిమిషం తర్వాత మళ్లీ అడగవచ్చు.';
  }

  @override
  String get videoStartedToast => 'మీరు ఇప్పుడు వీడియోలో ఉన్నారు';

  @override
  String get videoCooldownToast => 'మళ్లీ అడిగే ముందు ఒక నిమిషం ఆగండి.';

  @override
  String get videoLimitToast => 'ఒక కాల్‌లో వీడియో కోసం 3 సార్లు మాత్రమే అడగవచ్చు.';

  @override
  String videoWithdrawnToast(String name) {
    return '$name వీడియో అభ్యర్థనను రద్దు చేశారు';
  }

  @override
  String get videoFailedToast => 'పంపలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String homeCardSemantics(String name, String status, String languages, String rating) {
    return '$name, $status, $languages, రేటింగ్ $rating';
  }

  @override
  String homeCardSemanticsWithState(String name, String status, String state, String languages, String rating) {
    return '$name, $status, $state నుండి, $languages, రేటింగ్ $rating';
  }

  @override
  String homeCardVoiceCall(String name) {
    return '$name కి వాయిస్ కాల్ చేయండి';
  }

  @override
  String homeCardVideoCall(String name) {
    return '$name కి వీడియో కాల్ చేయండి';
  }

  @override
  String homeCardMessage(String name) {
    return '$name కి మెసేజ్ చేయండి';
  }

  @override
  String homeCardRate(int rate) {
    return '$rate/నిమి';
  }

  @override
  String get homeCardVoice => 'వాయిస్';

  @override
  String get homeCardVideo => 'వీడియో';

  @override
  String get offerEyebrowFirst => 'మొదటి రీఛార్జ్';

  @override
  String get offerHeadlineFirst => 'స్వాగత ఆఫర్';

  @override
  String get offerTitleFirst => 'మొదటి రీఛార్జ్ స్వాగత ఆఫర్';

  @override
  String get offerEyebrowPromo => 'పరిమిత సమయం';

  @override
  String get offerHeadlinePromo => 'డిస్కౌంట్ ఆఫర్';

  @override
  String get offerTitlePromo => 'పరిమిత సమయ డిస్కౌంట్ ఆఫర్';

  @override
  String get offerExpiresIn => 'ముగియడానికి';

  @override
  String offerExpiresSemantics(String time) {
    return '$time లో ముగుస్తుంది';
  }

  @override
  String offerDiamondsSemantics(String diamonds) {
    return '$diamonds డైమండ్‌లు';
  }

  @override
  String offerBonus(String diamonds) {
    return '+$diamonds బోనస్ డైమండ్‌లు';
  }

  @override
  String offerPriceSemantics(String price) {
    return 'ధర $price';
  }

  @override
  String offerDiscountSemantics(String price, String was) {
    return 'ఇప్పుడు $price, అసలు ధర $was';
  }

  @override
  String offerDiscountTag(int percent) {
    return '-$percent%';
  }

  @override
  String get offerBuyNow => 'ఇప్పుడే కొనండి';

  @override
  String get offerFootnote => 'ఒక్కసారి మాత్రమే ఆఫర్. Google Play లేదా App Store ద్వారా చెల్లింపు.';

  @override
  String get offerClose => 'ఆఫర్ మూసివేయండి';

  @override
  String offerBalanceSemantics(String balance) {
    return 'డైమండ్ బ్యాలెన్స్ $balance';
  }

  @override
  String get spinEyebrow => 'స్పిన్ చేసి గెలవండి';

  @override
  String get spinTitle => 'రీఛార్జ్‌పై డిస్కౌంట్';

  @override
  String spinSegment(int percent) {
    return '$percent% తగ్గింపు';
  }

  @override
  String spinWheelSemantics(String prizes) {
    return 'బహుమతి చక్రం: $prizes. స్పిన్ చేయండి';
  }

  @override
  String get spinButton => 'స్పిన్';

  @override
  String get spinSpinning => 'తిరుగుతోంది…';

  @override
  String spinLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ఈరోజు $count స్పిన్‌లు మిగిలి ఉన్నాయి',
      one: 'ఈరోజు 1 స్పిన్ మిగిలి ఉంది',
    );
    return '$_temp0';
  }

  @override
  String get spinNoneLeft => 'ఈరోజు స్పిన్‌లు అయిపోయాయి. రేపు మళ్లీ రండి.';

  @override
  String get spinFailed => 'స్పిన్ చేయలేకపోయాం. మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get spinLoadError => 'చక్రాన్ని లోడ్ చేయలేకపోయాం.';

  @override
  String get spinRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get spinClose => 'మూసివేయండి';

  @override
  String get spinCongratsTitle => 'అభినందనలు!';

  @override
  String get spinCongratsBody => 'మీ తదుపరి రీఛార్జ్‌పై మీరు డిస్కౌంట్ గెలుచుకున్నారు';

  @override
  String spinCongratsUntil(String date) {
    return '$date లోపు ఉపయోగించండి';
  }

  @override
  String get spinCongratsNext => 'మీ తదుపరి రీఛార్జ్‌కి వర్తిస్తుంది';

  @override
  String get spinCongratsRecharge => 'ఇప్పుడే రీఛార్జ్ చేయండి';

  @override
  String get spinCongratsLater => 'తర్వాత';

  @override
  String get leaderboardTitle => 'లీడర్‌బోర్డ్';

  @override
  String get leaderboardSubtitle => 'స్థిరపడిన సేవా సంపాదన ఆధారంగా ర్యాంక్.';

  @override
  String get leaderboardPlace1 => '1వ స్థానం';

  @override
  String get leaderboardPlace2 => '2వ స్థానం';

  @override
  String get leaderboardPlace3 => '3వ స్థానం';

  @override
  String leaderboardPodiumSemantics(String place, String name, String diamonds) {
    return '$place, $name, $diamonds డైమండ్‌లు';
  }

  @override
  String leaderboardRowSemantics(int rank, String name, String diamonds) {
    return 'ర్యాంక్ $rank, $name, $diamonds డైమండ్‌లు';
  }

  @override
  String leaderboardRank(int rank) {
    return '#$rank';
  }

  @override
  String get leaderboardYou => 'మీరు';

  @override
  String leaderboardNudge(String diamonds, int rank) {
    return '#$rank కి చేరడానికి ఇంకా $diamonds సంపాదించండి';
  }

  @override
  String get leaderboardUnranked => 'బోర్డులో చేరడానికి ఈరోజు డైమండ్‌లు సంపాదించండి.';

  @override
  String leaderboardYouSemantics(int rank, String diamonds) {
    return 'మీరు, ర్యాంక్ $rank, ఈరోజు $diamonds డైమండ్‌లు';
  }

  @override
  String leaderboardYouUnrankedSemantics(String diamonds) {
    return 'మీరు, ఇంకా ర్యాంక్ లేదు, ఈరోజు $diamonds డైమండ్‌లు';
  }

  @override
  String get leaderboardLoading => 'లీడర్‌బోర్డ్ లోడ్ అవుతోంది';

  @override
  String get leaderboardEmptyTitle => 'ఇంకా స్థిరపడిన సంపాదన లేదు';

  @override
  String get leaderboardEmptyBody => 'స్థిరపడిన సేవా సంపాదన ఇక్కడ కనిపిస్తుంది.';

  @override
  String get leaderboardErrorTitle => 'లీడర్‌బోర్డ్‌ను లోడ్ చేయలేకపోయాం';

  @override
  String get leaderboardErrorBody => 'మీ కనెక్షన్ చెక్ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get leaderboardRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get verifyPositionCorrect => 'ఉదాహరణ: సరైన స్థానం';

  @override
  String get verifyPositionIncorrect => 'ఉదాహరణ: మీ ముఖాన్ని గైడ్ లోపల ఉంచండి';

  @override
  String get verifyPositionSkip => 'దాటవేయి';

  @override
  String get verifyPositionReplay => 'గైడ్ మళ్లీ చూడండి';

  @override
  String get verifyScriptPending => 'సెటప్ పూర్తయిన తర్వాత మీ స్క్రిప్ట్ ఇక్కడ కనిపిస్తుంది.';

  @override
  String get verifyVideoReviewTitle => 'మీ ధృవీకరణ\nవీడియోను చూడండి';

  @override
  String get verifyVideoSendingTitle => 'మీ ధృవీకరణ\nవీడియో సమర్పించబడుతోంది';

  @override
  String get verifyVideoReviewHint => 'సమర్పించే ముందు మీ వీడియోను తనిఖీ చేయండి.';

  @override
  String get verifyVideoPause => 'వీడియోను పాజ్ చేయండి';

  @override
  String get verifyVideoPlaybackError => 'ఈ వీడియోను ప్లే చేయలేకపోయాం.';

  @override
  String get verifyVideoPreparingPlayback => 'ప్లే చేయడానికి సిద్ధమవుతోంది…';

  @override
  String get verifyCameraUnavailable =>
      'మీ కెమెరా ప్రారంభం కాలేదు. అది అందుబాటులో ఉందో తనిఖీ చేసి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get verifyCameraRetry => 'కెమెరాను మళ్లీ ప్రయత్నించండి';

  @override
  String get verifyVideoPreparing => 'వీడియో సిద్ధమవుతోంది…';

  @override
  String get verifyVideoFinalizing => 'పూర్తవుతోంది… 100%';

  @override
  String get verifyVideoPreparationFailed => 'ఈ వీడియోను సిద్ధం చేయలేకపోయాం. దయచేసి మళ్లీ రికార్డ్ చేయండి.';

  @override
  String get verifyVideoSubmitFailed => 'మీ వీడియోను సమర్పించలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get resultPermanentTitle => 'ఈ దరఖాస్తు ఆమోదించబడలేదు';

  @override
  String get resultReasonLabel => 'తిరస్కరణకు కారణం';

  @override
  String get resultReasonPoorLightingTitle => 'వెలుతురు తక్కువగా ఉంది';

  @override
  String get resultReasonScriptMismatchTitle => 'ఇచ్చిన స్క్రిప్ట్‌తో సరిపోలలేదు';

  @override
  String get resultReasonLivenessFailedTitle => 'ప్రత్యక్ష రికార్డింగ్ నిర్ధారణ కాలేదు';

  @override
  String get resultReasonFaceNotVisibleTitle => 'ముఖం స్పష్టంగా కనిపించడం లేదు';

  @override
  String get resultReasonSuspectedMinorTitle => 'దరఖాస్తుదారు వయస్సు 18 కంటే తక్కువగా ఉండవచ్చు';

  @override
  String get resultReasonDuplicateAccountTitle => 'నకిలీ ఖాతా';

  @override
  String get resultRetryUnavailable => 'ప్రస్తుతం రికార్డింగ్ అందుబాటులో లేదు. దయచేసి తర్వాత మళ్లీ చూడండి.';

  @override
  String resultRetryAfter(String time) {
    return 'మీరు $time తర్వాత మళ్లీ రికార్డ్ చేయవచ్చు.';
  }

  @override
  String get dashConnectingTitle => 'ఆన్‌లైన్‌కి మారుతోంది…';

  @override
  String get dashDisconnectingTitle => 'ఆఫ్‌లైన్‌కి మారుతోంది…';

  @override
  String get dashElsewhereTitle => 'మరో పరికరంలో ఆన్‌లైన్';

  @override
  String get dashElsewhereBody =>
      'మీరు మరో పరికరంలో ఆన్‌లైన్‌లో ఉన్నారు. అక్కడ ఆఫ్‌లైన్‌కి మారండి లేదా కనెక్షన్ గడువు ముగిసే వరకు వేచి ఉండండి.';

  @override
  String get dashReconnectingTitle => 'కనెక్షన్ తనిఖీ చేస్తోంది';

  @override
  String get dashReconnectingBody => 'అందుబాటును నిర్ధారించలేకపోయాం. మళ్లీ కనెక్ట్ అవుతోంది…';

  @override
  String get dashActivityUnavailable => 'కాలింగ్ అందుబాటులోకి వచ్చినప్పుడు కార్యకలాపాలు ఇక్కడ కనిపిస్తాయి.';

  @override
  String get dashEarningsUnavailable => 'ఆదాయం ఇంకా అందుబాటులో లేదు. ఆదాయ నిల్వ ఇంకా లెక్కించలేదు.';

  @override
  String get dashStatsError => 'కార్యకలాపాలను లోడ్ చేయలేకపోయాం. మళ్లీ ప్రయత్నించండి.';

  @override
  String get dashNoActivity => 'ఇంకా కార్యకలాపాలు లేవు.';

  @override
  String get dashProfilePreview => 'ప్రివ్యూ';

  @override
  String get dashChannelsPreviewHint => 'మీ ఛానల్ ప్రాధాన్యతలు సేవ్ అయ్యాయి. కాల్స్, చాట్ ఇంకా అందుబాటులో లేవు.';

  @override
  String get dashReviewRequirements => 'అవసరాలను చూడండి';

  @override
  String get dashWelcomeBack => 'తిరిగి స్వాగతం 👋';

  @override
  String get dashHostAvailability => 'హోస్ట్ అందుబాటు';

  @override
  String get dashGoOnline => 'ఆన్‌లైన్‌కు వెళ్లండి';

  @override
  String get dashGoOffline => 'ఆఫ్‌లైన్‌కు వెళ్లండి';

  @override
  String get dashCallPreferences => 'కాల్ ప్రాధాన్యతలు';

  @override
  String get dashCallPreferencesBody => 'కాల్స్ ఎలా స్వీకరించాలో ఎంచుకోండి.';

  @override
  String get dashVoiceCalls => 'వాయిస్ కాల్స్';

  @override
  String get dashVoiceCallsBody => 'వినియోగదారుల నుంచి వాయిస్ కాల్స్ స్వీకరించండి';

  @override
  String get dashVideoCalls => 'వీడియో కాల్స్';

  @override
  String get dashVideoCallsBody => 'వినియోగదారుల నుంచి వీడియో కాల్స్ స్వీకరించండి';

  @override
  String get dashMetricUnavailable => '—';

  @override
  String get dashMetricsUnavailableBody => 'కార్యకలాపాలు, ఆదాయాలు ఇంకా అందుబాటులో లేవు.';

  @override
  String get profilePersonalDetails => 'వ్యక్తిగత వివరాలు';

  @override
  String get profilePhoneLabel => 'ఫోన్ నంబర్';

  @override
  String get profileWalletTitle => 'మీ వాలెట్';

  @override
  String get profileDiamondBalance => 'డైమండ్ బ్యాలెన్స్';

  @override
  String get profileUserAccount => 'వ్యక్తిగత ప్రొఫైల్';

  @override
  String get profileHostAccount => 'హోస్ట్ ప్రొఫైల్';

  @override
  String profileId(String id) {
    return 'ఐడి: $id';
  }

  @override
  String get profileValueUnavailable => 'ఇంకా అందుబాటులో లేదు';

  @override
  String get profileCoverTitle => 'కవర్ ఫోటో';

  @override
  String get profileIntroAudioTitle => 'పరిచయ ఆడియో';

  @override
  String get profileIntroRecord => 'పరిచయాన్ని రికార్డ్ చేయండి';

  @override
  String get profileDuration => 'వ్యవధి';

  @override
  String get profileCallRatesTitle => 'కాల్ రేట్లు';

  @override
  String get profileRateUnit => 'డైమండ్లు / నిమిషం';

  @override
  String get profileRateLimits => 'అనుమతించిన పరిధి';

  @override
  String get profileEditingUnavailable => 'ప్రొఫైల్ సవరణ ఇంకా అందుబాటులో లేదు.';

  @override
  String get profileAudioLimit => 'గరిష్ట వ్యవధి';

  @override
  String get profileMediaReview => 'సమీక్ష స్థితి';

  @override
  String get profileAudioUpload => 'ఆడియో అప్‌లోడ్ చేయండి';

  @override
  String get callNonBillable => 'పరీక్ష కాల్ · రుసుము లేదు';

  @override
  String get callConnectingAudio => 'ఆడియో కనెక్ట్ అవుతోంది…';

  @override
  String get callAudioResult => 'ఆడియో కాల్';

  @override
  String get callEndReasonTitle => 'ఫలితం';

  @override
  String get callEndHungUp => 'కాల్ పూర్తయింది';

  @override
  String get callEndCancelled => 'కాల్ చేసినవారు రద్దు చేశారు';

  @override
  String get callEndDeclined => 'హోస్ట్ తిరస్కరించారు';

  @override
  String get callEndNoAnswer => 'సమాధానం లేదు';

  @override
  String get callEndUnavailable => 'హోస్ట్ అందుబాటులో లేరు';

  @override
  String get callEndDropped => 'కనెక్షన్ పోయింది';

  @override
  String get callEndOther => 'కాల్ ముగిసింది';

  @override
  String get callControlAudio => 'ఆడియో';

  @override
  String get callControlEnd => 'ముగించు';

  @override
  String get callControlAnswer => 'స్పందించు';

  @override
  String get callAgain => 'మళ్లీ కాల్ చేయి';

  @override
  String get callKeepVoice => 'వాయిస్ కొనసాగించు';

  @override
  String get callAcceptVideo => 'వీడియో అంగీకరించు';

  @override
  String get callVoiceContinues => 'వాయిస్ కాల్ కొనసాగుతుంది';

  @override
  String get callVideoUnavailableTitle => 'వీడియో కాలింగ్ త్వరలో వస్తుంది';

  @override
  String get callVideoUnavailableBody => 'మీరు ఈ వాయిస్ కాల్‌ను కొనసాగించవచ్చు.';

  @override
  String get callControlEmojis => 'ఎమోజీలు';

  @override
  String get callMinimize => 'కాల్ చిన్నదిగా చేయి';

  @override
  String get callFloatingSoon => 'ఫ్లోటింగ్ కాల్స్ త్వరలో వస్తాయి. కాల్ కొనసాగించడానికి Dilki తెరిచి ఉంచండి.';

  @override
  String get callChatSoon => 'చాట్ త్వరలో వస్తుంది. మీ కాల్ కొనసాగుతుంది.';

  @override
  String get callReactionsSoon => 'ప్రతిస్పందనలు త్వరలో వస్తాయి. మీ కాల్ కొనసాగుతుంది.';

  @override
  String get callPreviewOnly => 'త్వరలో';

  @override
  String get callShowControls => 'కాల్ నియంత్రణలను చూపించు';

  @override
  String get callHideControls => 'కాల్ నియంత్రణలను దాచు';

  @override
  String get callSwapVideo => 'వీడియో ప్రివ్యూలను మార్చు';

  @override
  String get callReactionLove => '❤️';

  @override
  String get callReactionLoveLabel => 'ప్రేమ';

  @override
  String get callReactionSmile => '😊';

  @override
  String get callReactionSmileLabel => 'చిరునవ్వు';

  @override
  String get callReactionLaugh => '😂';

  @override
  String get callReactionLaughLabel => 'నవ్వు';

  @override
  String get callReactionClap => '👏';

  @override
  String get callReactionClapLabel => 'చప్పట్లు';

  @override
  String get callReactionWave => '👋';

  @override
  String get callReactionWaveLabel => 'చేయి ఊపు';

  @override
  String get callReactionCelebrate => '🎉';

  @override
  String get callReactionCelebrateLabel => 'వేడుక';

  @override
  String dashAvailableUntil(String time) {
    return '$time (IST) వరకు అందుబాటులో ఉంటారు.';
  }

  @override
  String get dashBackgroundUnavailable =>
      'బ్యాక్‌గ్రౌండ్ కాల్‌లకు నోటిఫికేషన్‌లు మరియు నమోదైన పరికరం అవసరం. నమోదు అయ్యే వరకు Dilki తెరిచి ఉంచండి.';

  @override
  String get dashAvailabilityExpired =>
      'మీ అందుబాటు సమయం ముగిసింది. కొత్త 30 నిమిషాల సెషన్ కోసం ఆన్‌లైన్‌కు వెళ్లండి నొక్కండి.';

  @override
  String get callHistoryCompleted => 'పూర్తయింది';

  @override
  String get callHistoryUnanswered => 'జవాబు ఇవ్వలేదు';

  @override
  String get callHistoryDeclined => 'తిరస్కరించబడింది';

  @override
  String get callHistoryCancelled => 'రద్దయింది';

  @override
  String get callHistoryFailed => 'విఫలమైంది';

  @override
  String get callHistoryInterrupted => 'అంతరాయం కలిగింది';

  @override
  String get callHistoryUnavailable => 'అందుబాటులో లేదు';

  @override
  String get callEndBlocked => 'మీలో ఒకరు మరొకరిని బ్లాక్ చేయడంతో ఈ కాల్ ముగిసింది.';

  @override
  String get callInteractionBlocked => 'మీరు ఈ ఖాతాను సంప్రదించలేరు.';

  @override
  String hostsProfileRetryAfter(String time) {
    return 'దయచేసి $time వేచి ఉండి, ఈ ప్రొఫైల్‌ను మళ్లీ తెరవండి.';
  }

  @override
  String get failureOfflineBody => 'ఇంటర్నెట్‌కు కనెక్ట్ అయి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureConnectionBody => 'Dilkiని చేరుకోలేకపోయాం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureTimeoutBody => 'అభ్యర్థనకు ఎక్కువ సమయం పట్టింది. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureServerBody => 'Dilki ఈ అభ్యర్థనను పూర్తి చేయలేకపోయింది. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureUnavailableBody => 'ఈ కంటెంట్ ఇప్పుడు అందుబాటులో లేదు. వెనక్కి వెళ్లి మరొకదాన్ని ఎంచుకోవచ్చు.';

  @override
  String get failureForbiddenBody => 'ఈ కంటెంట్ లేదా చర్యకు మీ ఖాతాకు అనుమతి లేదు.';

  @override
  String get failureSessionBody => 'మీ సెషన్ గడువు ముగిసింది. దయచేసి మళ్లీ సైన్ ఇన్ చేయండి.';

  @override
  String failureRateLimitBody(String time) {
    return 'దయచేసి $time వేచి ఉండి, మళ్లీ ప్రయత్నించండి.';
  }

  @override
  String get failureRateLimitUnknownBody => 'మళ్లీ ప్రయత్నించే ముందు కొద్దిసేపు వేచి ఉండండి.';

  @override
  String get failureUnexpectedBody => 'దీన్ని సరిగ్గా లోడ్ చేయలేకపోయాం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureSecureBody => 'సురక్షిత కనెక్షన్‌ను ఏర్పాటు చేయలేకపోయాం. దయచేసి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureValidationBody => 'కొన్ని వివరాలను అంగీకరించలేకపోయాం. మళ్లీ ప్రయత్నించే ముందు వాటిని తనిఖీ చేయండి.';

  @override
  String failureRetryIn(String time) {
    return '$time తర్వాత మళ్లీ ప్రయత్నించండి';
  }

  @override
  String get homeLoadFailedTitle => 'హోస్ట్‌లను లోడ్ చేయలేకపోయాం';

  @override
  String get homeRefreshFailedTitle => 'హోస్ట్‌ల సమాచారాన్ని రిఫ్రెష్ చేయలేకపోయాం';

  @override
  String get hostsProfileLoadFailedTitle => 'ప్రొఫైల్‌ను లోడ్ చేయలేకపోయాం';

  @override
  String get hostsProfileRefreshFailedTitle => 'ప్రొఫైల్‌ను రిఫ్రెష్ చేయలేకపోయాం';

  @override
  String get hostsFiltersLoadFailedTitle => 'ఫిల్టర్‌లను లోడ్ చేయలేకపోయాం';

  @override
  String get verificationStatusUnavailableTitle => 'వెరిఫికేషన్ స్థితి అందుబాటులో లేదు';

  @override
  String get editProfilePhotoRejected => 'ఈ ఫోటోను అంగీకరించలేకపోయాం. మరొక ఫోటోను ఎంచుకోండి.';

  @override
  String get editProfilePhotoTooLarge => 'ఈ ఫోటో చాలా పెద్దది. చిన్న ఫోటోను ఎంచుకోండి.';

  @override
  String get editProfilePhotoPermission =>
      'ఫోటో యాక్సెస్ ఆఫ్‌లో ఉంది. సెట్టింగ్‌లలో అనుమతి ఇచ్చి, మళ్లీ ప్రయత్నించండి.';

  @override
  String get editProfilePhotoReadFailed => 'ఈ ఫోటోను తెరవలేకపోయాం. మరొక ఫోటోను ఎంచుకోండి లేదా కొత్తది తీయండి.';

  @override
  String get verificationUploadFailedTitle => 'వీడియో సమర్పించబడలేదు';

  @override
  String get editProfilePhotoProcessing => 'ఈ ఫోటోను ఇంకా తనిఖీ చేస్తున్నారు. కాసేపటి తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureStorageBody => 'సేవ్ చేసిన యాప్ డేటాను యాక్సెస్ చేయలేకపోయాం. దయచేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get failureConfigurationBody =>
      'ప్రస్తుత సెట్టింగ్‌లతో Dilki కనెక్ట్ కాలేకపోతోంది. దయచేసి సపోర్ట్‌ను సంప్రదించండి.';

  @override
  String get editProfileSaveFailedTitle => 'మార్పులు సేవ్ కాలేదు';

  @override
  String get editProfilePhotoFailedTitle => 'ఫోటో అప్‌డేట్ కాలేదు';

  @override
  String get restoreLoadFailedTitle => 'ఖాతా వివరాలను లోడ్ చేయలేకపోయాం';

  @override
  String get restoreActionFailedTitle => 'ఖాతాను పునరుద్ధరించలేకపోయాం';

  @override
  String get chatNoticesLoadFailedTitle => 'నోటీసులను లోడ్ చేయలేకపోయాం';

  @override
  String get chatRequestsLoadFailedTitle => 'సందేశ అభ్యర్థనలను లోడ్ చేయలేకపోయాం';

  @override
  String get qmSetupFailedTitle => 'క్విక్ మ్యాచ్ లోడ్ కాలేదు';

  @override
  String get qmLanguagePreferenceBody =>
      'ముందుగా నేను ఎంచుకున్న భాషల్లో హోస్ట్‌లను వెతకండి. ఎవరూ అందుబాటులో లేకుంటే మరొక అందుబాటులో ఉన్న హోస్ట్‌తో కనెక్ట్ చేయండి.';

  @override
  String get qmAlreadyInCall => 'మీరు ఇప్పటికే ఒక కాల్‌లో ఉన్నారు.';

  @override
  String get qmUnavailable => 'ఈ ఖాతాకు క్విక్ మ్యాచ్ ఇంకా అందుబాటులో లేదు.';

  @override
  String get qmMicrophoneRequired => 'కాల్ ప్రారంభించడానికి మైక్రోఫోన్ అనుమతి ఇవ్వండి.';

  @override
  String get qmCameraRequired => 'వీడియో కాల్ ప్రారంభించడానికి కెమెరా మరియు మైక్రోఫోన్ అనుమతి ఇవ్వండి.';

  @override
  String get qmLanguageFallback => 'మరొక అందుబాటులో ఉన్న హోస్ట్‌తో కనెక్ట్ అవుతోంది';

  @override
  String get qmAnyLanguageBody => 'భాషతో సంబంధం లేకుండా అందుబాటులో ఉన్న హోస్ట్‌ను కనుగొనండి.';

  @override
  String get chatFreeTest => 'పరీక్ష చాట్ ఉచితం. డైమండ్లు తగ్గవు.';

  @override
  String get chatAcceptRequests => 'కొత్త సందేశ అభ్యర్థనలను అనుమతించండి';

  @override
  String get chatAcceptRequestsBody => 'అభ్యర్థనలు ఆపినా ప్రస్తుత సంభాషణలు కొనసాగుతాయి.';

  @override
  String get chatOfflineDelivery => 'సందేశాలు భద్రపడ్డాయి. హోస్ట్ తిరిగి వచ్చినప్పుడు చదవగలరు.';

  @override
  String get chatPushMessage => 'మీకు కొత్త సందేశం వచ్చింది';

  @override
  String get chatPushRequest => 'మీకు కొత్త సందేశ అభ్యర్థన వచ్చింది';

  @override
  String get paymentCongratulations => 'అభినందనలు!';

  @override
  String get paymentCelebrationBody => 'మీ డైమండ్లు ఉపయోగించడానికి సిద్ధంగా ఉన్నాయి.';

  @override
  String get paymentCelebrationAction => 'కొనసాగిద్దాం';

  @override
  String get paymentInitiatedTitle => 'చెల్లింపు ప్రారంభమైంది';

  @override
  String get paymentInitiatedBody => 'మీ చెల్లింపు అభ్యర్థన అందింది.';

  @override
  String get paymentBankTitle => 'బ్యాంక్ నిర్ధారణ';

  @override
  String get paymentBankBody => 'బ్యాంక్ నిర్ధారణ కోసం వేచి ఉన్నాం.';

  @override
  String get paymentCreditTitle => 'డైమండ్లు జమ అవుతాయి';

  @override
  String get paymentCreditBody => 'మీ డైమండ్లు వాలెట్‌లో కనిపిస్తాయి.';

  @override
  String get storeAddDiamonds => 'డైమండ్లు జోడించండి';

  @override
  String get storeDiamonds => 'డైమండ్లు';

  @override
  String get storeRecommended => 'సిఫార్సు';

  @override
  String storeDiamondValue(String price) {
    return '1 డైమండ్ = $price';
  }

  @override
  String get storePopular => 'ప్రసిద్ధి';

  @override
  String get storeMoreBundles => 'మరిన్ని బండిల్స్';

  @override
  String get storeLearnMoreDiamonds => 'వజ్రాల గురించి మరింత తెలుసుకోండి';

  @override
  String get storeDiamondInfoTitle => 'వజ్రాల గురించి';

  @override
  String get storeDiamondInfoBody =>
      'వాయిస్ కాల్స్, వీడియో కాల్స్ మరియు చెల్లింపు సందేశాల కోసం వజ్రాలను ఉపయోగించండి. చెల్లింపు విజయవంతమైన తర్వాత వాలెట్ బ్యాలెన్స్ అప్‌డేట్ అవుతుంది.';

  @override
  String get storeInfoClose => 'మూసివేయి';

  @override
  String get storeDiamondRounding =>
      'వాలెట్ బ్యాలెన్స్ మరియు బండిల్ మొత్తం వజ్రాలను చూపించడానికి దగ్గరలోని పూర్తి వజ్రానికి రౌండ్ చేస్తాము. 0.5 లేదా అంతకంటే ఎక్కువ భిన్నం పైకి రౌండ్ అవుతుంది; ఉదాహరణకు, 20.67 వజ్రాలు 21గా కనిపిస్తాయి. మీ ఖచ్చితమైన భిన్న బ్యాలెన్స్ నిల్వ ఉంటుంది మరియు క్రెడిట్లు, వినియోగ ఛార్జీలకు అదే ఉపయోగిస్తాము. చూపించడానికి రౌండ్ చేయడం వల్ల వజ్రాలు చేరవు లేదా తగ్గవు.';

  @override
  String get hostEarningsLast7 => 'గత 7 రోజులు';

  @override
  String get hostEarningsLast30 => 'గత 30 రోజులు';

  @override
  String get hostEarningsLast90 => 'గత 90 రోజులు';

  @override
  String get hostEarningsLastYear => 'గత ఏడాది';

  @override
  String get hostEarningsFilterTitle => 'ఆదాయాన్ని ఫిల్టర్ చేయండి';

  @override
  String get hostEarningsPeriodTotal => 'ఈ కాలంలో జమ';

  @override
  String get hostEarningsVoice => 'వాయిస్ కాల్స్';

  @override
  String get hostEarningsVideo => 'వీడియో కాల్స్';

  @override
  String get hostEarningsMessages => 'సందేశాలు';

  @override
  String hostEarningsMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count చెల్లింపు సందేశాలు',
      one: '1 చెల్లింపు సందేశం',
    );
    return '$_temp0';
  }

  @override
  String get hostEarningsActivity => 'ఆదాయ వివరాలు';

  @override
  String get hostEarningsTimeNote =>
      'తేదీలు భారత కాలమానం ప్రకారం ఉంటాయి. కాల్ వ్యవధి ఈ కాలంలో జమ అయిన చెల్లింపు సమయాన్ని చూపిస్తుంది.';

  @override
  String get hostEarningsEmptyTitle => 'ఈ కాలంలో ఆదాయం లేదు';

  @override
  String get hostEarningsEmptyBody => 'కాల్ మరియు సందేశాల ఆదాయం ఇక్కడ కనిపిస్తుంది. మరో కాలాన్ని కూడా ఎంచుకోవచ్చు.';

  @override
  String get hostEarningsRefreshFailed => 'ఆదాయాన్ని రిఫ్రెష్ చేయలేకపోయాం. గతంలో లోడ్ చేసిన వివరాలు చూపిస్తున్నాం.';

  @override
  String get hostEarningsLoadMore => 'మరింత ఆదాయాన్ని చూపించు';

  @override
  String get hostEarningVoiceCall => 'వాయిస్ కాల్';

  @override
  String get hostEarningVideoCall => 'వీడియో కాల్';

  @override
  String get hostEarningMixedCall => 'వాయిస్ + వీడియో కాల్';

  @override
  String get hostEarningMessage => 'చెల్లింపు సందేశం';

  @override
  String get hostEarningsAdjustment => 'వాలెట్ సర్దుబాటు';

  @override
  String hostEarningsFrom(String name) {
    return '$name నుండి';
  }

  @override
  String get hostEarningsUnknownMember => 'ఒక సభ్యుడు';

  @override
  String hostEarningsCreditedAt(String date) {
    return '$date IST న జమ';
  }

  @override
  String hostEarningsDuration(String duration) {
    return 'చెల్లింపు కాల్ వ్యవధి: $duration';
  }

  @override
  String hostEarningsModeSplit(String voice, String video) {
    return 'వాయిస్ $voice · వీడియో $video';
  }

  @override
  String get hostEarningsDurationLabel => 'చెల్లింపు కాల్ వ్యవధి';

  @override
  String get hostEarningsLifetimeInfo =>
      'మీరు చేరినప్పటి నుండి కాల్‌లు మరియు సందేశాల ద్వారా పొందిన మొత్తం క్రెడిట్‌లు. ఎంచుకున్న కాలానికి వెలుపలి క్రెడిట్‌లు కూడా ఉంటాయి. ఇది అందుబాటులో ఉన్న బ్యాలెన్స్ కాదు.';

  @override
  String get storeCheckoutBusy =>
      'మీ పలు చెల్లింపులు ఇప్పటికే జరుగుతున్నాయి. మళ్లీ ప్రయత్నించే ముందు లావాదేవీల చరిత్రను చూడండి.';

  @override
  String get storeRechargeLimit => 'ప్రస్తుతానికి రీఛార్జ్ పరిమితిని చేరుకున్నారు. తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get storePlanChanged => 'ఈ ప్లాన్ మారింది. ధరలను నవీకరించాము; దయచేసి మళ్లీ ఎంచుకోండి.';

  @override
  String get storePaymentUnavailable => 'ప్రస్తుతం చెల్లింపులు అందుబాటులో లేవు. తర్వాత మళ్లీ ప్రయత్నించండి.';

  @override
  String get storePurchaseOffline =>
      'చెల్లింపుల సేవకు కనెక్ట్ కాలేకపోయాము. మీ కనెక్షన్‌ను తనిఖీ చేసి మళ్లీ ప్రయత్నించండి.';

  @override
  String get paymentCheckoutIncompleteBody =>
      'చెల్లింపు పూర్తయ్యే ముందు చెక్అవుట్ మూసివేయబడింది లేదా గడువు ముగిసింది. మళ్లీ ప్రయత్నించవచ్చు. డబ్బు కట్ అయితే, నిర్ధారణను తనిఖీ చేసి వాలెట్‌లో జమ చేస్తాము.';

  @override
  String get paymentCompactCheckoutIncompleteBody => 'చెల్లింపు పూర్తి కాలేదు. మళ్లీ ప్రయత్నించండి.';

  @override
  String get paymentNotCompletedTitle => 'చెల్లింపు\nపూర్తి కాలేదు';

  @override
  String get paymentRecoveryTitle => 'చెల్లింపు నిర్ధారణ';

  @override
  String get paymentRecoveryBody => 'నిర్ధారించిన చెల్లింపు మీ వాలెట్‌కు స్వయంచాలకంగా జమ అవుతుంది.';

  @override
  String get paymentWalletSafeTitle => 'మీ వాలెట్ సురక్షితం';

  @override
  String get paymentWalletSafeBody => 'చెల్లింపు నిర్ధారణ తర్వాతే డైమండ్లు చేరుతాయి.';

  @override
  String get storeCheckoutRateLimited =>
      'చెక్‌అవుట్ బిజీగా ఉంది. ఒక నిమిషం తర్వాత మళ్లీ ప్రయత్నించండి. డబ్బు కట్ అయితే ముందుగా కొనుగోలు చరిత్రను చూడండి.';

  @override
  String get promoReminderEyebrow => 'మీ వాలెట్';

  @override
  String get promoReminderHeadline => 'సంభాషణను కొనసాగించండి';

  @override
  String get promoReminderTitle => 'డైమండ్లు జోడించండి';

  @override
  String promoTerms(String maximum, String minimum) {
    return '$maximum వరకు తగ్గింపు · కనీస రీఛార్జ్ $minimum';
  }

  @override
  String get promoSpinOdds => 'రోజుకు ఒక ఉచిత స్పిన్. ప్రతి భాగానికి సమాన అవకాశం.';

  @override
  String get promoQuoteTitle => 'మీ రీఛార్జ్‌ను సమీక్షించండి';

  @override
  String promoQuoteSavings(String amount) {
    return 'మీ ఆదా $amount';
  }

  @override
  String promoPay(String amount) {
    return '$amount చెల్లించండి';
  }

  @override
  String get promoResume => 'తగ్గింపు రీఛార్జ్ కొనసాగించండి';

  @override
  String get receiptExportTitle => 'కొనుగోలు రసీదులను ఇమెయిల్ చేయండి';

  @override
  String get receiptEmailLabel => 'ఇమెయిల్ చిరునామా';

  @override
  String get receiptCodeLabel => 'ధృవీకరణ కోడ్';

  @override
  String get receiptSendCode => 'కోడ్ పంపండి';

  @override
  String get receiptVerifyAndQueue => 'ధృవీకరించి ఎగుమతిని క్యూలో చేర్చండి';

  @override
  String get receiptCheckStatus => 'స్థితిని తనిఖీ చేయండి';

  @override
  String get receiptQueued => 'రసీదు ఎగుమతి క్యూలో ఉంది. దాని స్థితిని ఇక్కడ చూడండి.';

  @override
  String get receiptAccepted => 'ఇమెయిల్ సేవ మీ ఎగుమతిని అంగీకరించింది. ఇన్‌బాక్స్‌కు చేరడానికి సమయం పట్టవచ్చు.';

  @override
  String get receiptCaptured => 'ఈ స్థానిక పరీక్షలో ఎగుమతి నమోదైంది. ఇమెయిల్ ఏదీ పంపబడలేదు.';

  @override
  String get receiptEmpty => 'ఈ కాలంలో విజయవంతమైన కొనుగోళ్లు ఏవీ కనుగొనబడలేదు.';

  @override
  String get receiptFailed => 'ఈ ఎగుమతి పంపబడలేదు. మళ్లీ ప్రయత్నించే ముందు దాని స్థితిని చూడండి.';

  @override
  String get receiptReview => 'చేరవేతను నిర్ధారించలేకపోయాము. మరో ఎగుమతికి ముందు సహాయ బృందాన్ని సంప్రదించండి.';

  @override
  String get receiptCodeSent => 'ధృవీకరణ కోడ్ పంపబడింది. ఇది 10 నిమిషాల్లో గడువు ముగుస్తుంది.';

  @override
  String get receiptRetry => 'మళ్లీ ప్రయత్నించండి';

  @override
  String get receiptClose => 'మూసివేయండి';

  @override
  String get safetyIndiaRegion => 'భారతదేశం';

  @override
  String get safetyBundledEmergency => 'పోలీసు, అగ్నిమాపక మరియు వైద్య అత్యవసర సేవలు';

  @override
  String get safetyBundledNote =>
      'భారతదేశం కోసం సమీక్షించిన అత్యవసర వనరు. అత్యవసర సేవలను సంప్రదించడానికి డయలర్‌ను ఉపయోగించండి.';

  @override
  String get receiptNewExport => 'కొత్త ఎగుమతి';

  @override
  String get receiptRecoverPending => 'ఎగుమతి ఫలితం తెలియదు. అదే అభ్యర్థన స్థితిని పొందడానికి మళ్లీ ప్రయత్నించండి.';

  @override
  String get payoutTestNotice =>
      'పరీక్ష మోడ్: నిజమైన డబ్బు చెల్లించబడదు. కల్పిత గుర్తింపు మరియు బ్యాంకు వివరాలను మాత్రమే వాడండి.';

  @override
  String get payoutWithdrawalRule =>
      'కనీసం ₹100. అంగీకారం తర్వాత ప్రతి 24 గంటలకు ఒక ఉపసంహరణ. ధృవీకరించిన KYC మరియు OTP అవసరం.';

  @override
  String payoutNextWithdrawal(String time) {
    return 'తదుపరి ఉపసంహరణ: $time';
  }

  @override
  String get payoutFundsHeld => 'ప్రదాత ఫలితాన్ని తనిఖీ చేసే వరకు నిధులు రిజర్వ్‌లో ఉంటాయి.';

  @override
  String get payoutFundsReturned => 'నిధులు విడుదలయ్యాయి లేదా మీ సంపాదనకు తిరిగివచ్చాయి.';

  @override
  String get payoutStatusReview => 'సమీక్షలో ఉంది';

  @override
  String get payoutStatusCancelled => 'రద్దయింది';

  @override
  String get payoutStatusReversed => 'తిరిగివచ్చింది';

  @override
  String get payoutCurrencySymbol => '₹';

  @override
  String payoutMaximum(String amount) {
    return 'ప్రతి పరీక్ష ఉపసంహరణకు గరిష్ఠంగా $amount.';
  }

  @override
  String get payoutKycRejectedTitle => 'మీ వివరాలను నవీకరించండి';

  @override
  String get payoutKycRejectedBody => 'మీ వివరాలలో మార్పులు అవసరం. వివరాలను తనిఖీ చేసి, సరిచేసి మళ్లీ సమర్పించండి.';

  @override
  String get withdrawTds => 'టీడీఎస్';

  @override
  String get withdrawGst => 'జీఎస్‌టీ';

  @override
  String get withdrawTaxReviewPending => 'పన్ను విధానం సమీక్షలో ఉన్నందున టీడీఎస్, జీఎస్‌టీ కోతలు నిలిపివేయబడ్డాయి.';

  @override
  String get hostEarningsAvailable => 'విత్‌డ్రాకు అందుబాటులో';

  @override
  String get hostEarningsToday => 'నేటి ఆదాయం';

  @override
  String get hostEarningsVerifyToWithdraw => 'విత్‌డ్రా కోసం మీ గుర్తింపును ధృవీకరించండి';

  @override
  String get hostEarningsIdentity => 'గుర్తింపు ధృవీకరణ';

  @override
  String get hostEarningsRequired => 'అవసరం';

  @override
  String get hostEarningsAccount => 'చెల్లింపు ఖాతా';

  @override
  String get hostEarningsAddAccount => 'ఖాతాను జోడించండి';

  @override
  String get hostEarningsWithdraw => 'విత్‌డ్రా చేయండి';

  @override
  String hostEarningsWithdrawalRule(String amount) {
    return 'కనీసం $amount · ప్రతి 24 గంటలకు ఒకసారి';
  }

  @override
  String get hostEarningsEmptyToday => 'ఈ రోజు ఆదాయం లేదు';

  @override
  String get hostEarningsEmptyShort => 'మీ కాల్, సందేశాల ఆదాయం ఇక్కడ కనిపిస్తుంది.';

  @override
  String get hostEarningsViewKyc => 'KYC స్థితిని చూడండి';

  @override
  String get hostEarningsWithdrawUnavailable => 'ప్రస్తుతం విత్‌డ్రాలు అందుబాటులో లేవు.';

  @override
  String hostEarningsPaidCount(int count) {
    return 'చెల్లించినవి: $count';
  }

  @override
  String get kycBackToEarnings => 'ఆదాయానికి తిరిగి వెళ్ళండి';

  @override
  String get kycReuploadDocument => 'పత్రాన్ని మళ్లీ అప్‌లోడ్ చేయండి';

  @override
  String get kycActionRequired => 'చర్య అవసరం';

  @override
  String get kycReviewerNote => 'సమీక్షకుని గమనిక';

  @override
  String get kycReviewInProgress => 'సమీక్ష జరుగుతోంది';

  @override
  String get kycVerificationComplete => 'ధృవీకరణ పూర్తయింది';

  @override
  String get kycChangesRequested => 'మార్పులు కోరబడ్డాయి';

  @override
  String get callBalanceWarningTitle => 'కాల్ సమయం ముగియబోతోంది';

  @override
  String callBalanceWarningMinutes(int minutes, int seconds) {
    return 'మీ కాల్ $minutes నిమిషాల $seconds సెకన్లలో ముగుస్తుంది. మాట్లాడటం కొనసాగించడానికి ఇప్పుడే డైమండ్లు జోడించండి.';
  }

  @override
  String callBalanceWarningSeconds(int seconds) {
    return 'మీ కాల్ $seconds సెకన్లలో ముగుస్తుంది. మాట్లాడటం కొనసాగించడానికి ఇప్పుడే డైమండ్లు జోడించండి.';
  }

  @override
  String get callBalanceAddNow => 'ఇప్పుడే డైమండ్లు జోడించండి';
}
