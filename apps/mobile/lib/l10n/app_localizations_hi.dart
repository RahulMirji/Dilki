// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get leaderboardHeroTitle => 'शीर्ष कमाई करने वाले';

  @override
  String get leaderboardDaily => 'दैनिक';

  @override
  String get leaderboardWeekly => 'साप्ताहिक';

  @override
  String get leaderboardMonthly => 'मासिक';

  @override
  String get leaderboardVisibility => 'मुझे लीडरबोर्ड पर दिखाएँ';

  @override
  String leaderboardUpdated(String time) {
    return 'अपडेट $time IST · हर 5 मिनट में नया';
  }

  @override
  String get leaderboardActionFailed => 'अपडेट नहीं हुआ। फिर कोशिश करें।';

  @override
  String get leaderboardShowMore => 'और होस्ट दिखाएँ';

  @override
  String get leaderboardHidden => 'लीडरबोर्ड से छिपा हुआ';

  @override
  String leaderboardNext(String amount) {
    return 'आगे बढ़ने के लिए $amount';
  }

  @override
  String leaderboardPodiumEarnings(String place, String name, String amount) {
    return '$place, $name, कमाई $amount';
  }

  @override
  String leaderboardRowEarnings(int rank, String name, String amount) {
    return 'रैंक $rank, $name, कमाई $amount';
  }

  @override
  String leaderboardOwnEarnings(int rank, String amount) {
    return 'आप, रैंक $rank, कमाई $amount';
  }

  @override
  String leaderboardOwnUnranked(String amount) {
    return 'आप, अभी रैंक नहीं, कमाई $amount';
  }

  @override
  String get offerPlayfulLineOne => 'थोड़ा और।';

  @override
  String get offerPlayfulLineTwo => 'बहुत सारा मज़ा।';

  @override
  String get offerPlayfulSubtitle => 'आपके लिए खास डायमंड ऑफ़र!';

  @override
  String get offerPlayfulReminderSubtitle => 'आपकी अगली बातचीत यहीं से शुरू होती है!';

  @override
  String offerTreasureSavings(String amount, String percent) {
    return '$amount बचाएँ · $percent% छूट';
  }

  @override
  String get offerTreasureSecure => 'Razorpay से सुरक्षित भुगतान';

  @override
  String get offerClaim => 'यह ऑफ़र लें';

  @override
  String get offerLimitedRibbon => 'सीमित समय का ऑफ़र';

  @override
  String get offerStandardRibbon => 'डायमंड ऑफ़र';

  @override
  String get offerSpecialRibbon => 'खास\nऑफ़र';

  @override
  String get offerPackageRibbon => 'डायमंड\nपैक';

  @override
  String offerTopUpTitle(String wallet) {
    return 'अपना $wallet टॉप अप करें';
  }

  @override
  String get purchaseBadge => 'डायमंड पैकेज';

  @override
  String purchaseTitle(String name) {
    return '$name पैकेज';
  }

  @override
  String get purchaseDefaultTitle => 'डायमंड पैकेज';

  @override
  String get purchaseSubtitle => 'ज़्यादा डायमंड लें, ज़्यादा आनंद लें!';

  @override
  String get purchaseOneTime => 'एक बार की खरीद';

  @override
  String get purchaseBenefitsTitle => 'आपको क्या मिलेगा';

  @override
  String get purchaseBenefitsEquivalentUsage => 'बराबर उपयोग विकल्प';

  @override
  String get purchaseVoice => 'वॉइस कॉल';

  @override
  String get purchaseVideo => 'वीडियो कॉल';

  @override
  String get purchaseChat => 'चैट संदेश';

  @override
  String purchaseMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String purchaseMinutesSeconds(int minutes, int seconds) {
    return '$minutes मिनट $seconds सेकंड';
  }

  @override
  String purchaseSeconds(int seconds) {
    return '$seconds सेकंड';
  }

  @override
  String purchaseMinuteRate(String diamonds) {
    return '$diamonds डायमंड/मिनट';
  }

  @override
  String purchaseChatRate(String diamonds, int messages) {
    return '$diamonds डायमंड / $messages संदेश';
  }

  @override
  String get purchaseUsageDisclaimer => 'यह उपयोग का अनुमान है। आपके डायमंड तीनों सेवाओं में इस्तेमाल किए जा सकते हैं।';

  @override
  String purchaseContinue(String price) {
    return '$price भुगतान करें';
  }

  @override
  String get purchaseSecurePrefix => 'सुरक्षित भुगतान सेवा';

  @override
  String get purchasePaymentBrand => 'Razorpay';

  @override
  String get purchaseUnavailable => 'अभी उपयोग का अनुमान उपलब्ध नहीं है।';

  @override
  String storeLegacyBalance(String amount) {
    return 'पुराना बैलेंस: $amount डायमंड';
  }

  @override
  String storeNewBalance(String amount) {
    return 'नया बैलेंस: $amount डायमंड';
  }

  @override
  String get storeWholeDiamondPolicy =>
      'नए पैकेज और शुल्क में पूरे डायमंड इस्तेमाल होते हैं। पुराने बैलेंस की मूल सेवा दरें और सटीक अंश सुरक्षित रहते हैं।';

  @override
  String chatPaidBlockPrice(int diamonds, int messages) {
    return 'मुफ़्त सीमा के बाद: हर $messages डिलीवर हुए संदेशों पर $diamonds डायमंड';
  }

  @override
  String chatPaidBlockProgress(int delivered, int messages) {
    return 'इस भुगतान ब्लॉक में डिलीवर हुए: $delivered/$messages';
  }

  @override
  String get hostEarningsApproved => 'स्वीकृत कमाई';

  @override
  String get hostEarningsPending => 'लंबित कमाई';

  @override
  String chatPaidMessagePrice(String price) {
    return 'मुफ़्त सीमा के बाद प्रति संदेश $price';
  }

  @override
  String get incomingIsCalling => 'आपको कॉल कर रहे हैं';

  @override
  String get incomingTapToAnswer => 'जवाब देने के लिए टैप करें';

  @override
  String get incomingOneTap => 'जुड़ने के लिए एक टैप';

  @override
  String get callFloatingUnavailable =>
      'फ्लोटिंग व्यू उपलब्ध नहीं है। Dilki खुला रखें या जारी कॉल की सूचना से ऑडियो जारी रखें।';

  @override
  String get inCallBackgroundUnavailable => 'कॉल जारी रखने के लिए Dilki खुला रखें। बैकग्राउंड कॉलिंग उपलब्ध नहीं है।';

  @override
  String get languageNativeName => 'हिन्दी';

  @override
  String get languageEnglishName => 'Hindi';

  @override
  String get brandName => 'Dilki';

  @override
  String get splashHeadline => 'किसी ऐसे से बात करें जो आपको समझे।';

  @override
  String get splashDescription => 'असली लोगों से असली बातें, जब भी आपको एक दोस्त की ज़रूरत हो।';

  @override
  String get getStarted => 'शुरू करें';

  @override
  String get changeLanguage => 'भाषा बदलें';

  @override
  String legalAgreement(String terms, String privacy) {
    return 'आगे बढ़कर, आप हमारी $terms और $privacy से सहमत होते हैं';
  }

  @override
  String get termsLink => 'शर्तों';

  @override
  String get privacyLink => 'गोपनीयता नीति';

  @override
  String get languageSheetTitle => 'अपनी भाषा चुनें';

  @override
  String get back => 'वापस';

  @override
  String stepOf(int step, int total) {
    return '$total में से चरण $step';
  }

  @override
  String get offlineBanner => 'आप ऑफ़लाइन हैं। अपना कनेक्शन देखें और फिर कोशिश करें।';

  @override
  String get genericError => 'अभी कनेक्ट नहीं हो पाया। थोड़ी देर में फिर कोशिश करें।';

  @override
  String get phoneTitle => 'हम आप तक कैसे पहुँचें?';

  @override
  String get phoneDescription => 'पुष्टि के लिए हम आपको एक कोड भेजेंगे।';

  @override
  String get phoneHint => '98765 43210';

  @override
  String get phoneEntryHint => 'फ़ोन नंबर डालें';

  @override
  String get phoneGetOtp => 'OTP पाएँ';

  @override
  String phoneCountryCode(String dialCode) {
    return 'देश कोड $dialCode';
  }

  @override
  String get phoneFieldLabel => 'फ़ोन नंबर';

  @override
  String get phonePrivacy => 'हम आपका नंबर सिर्फ़ साइन इन के लिए इस्तेमाल करते हैं।';

  @override
  String get sendCode => 'वेरिफ़िकेशन कोड भेजें';

  @override
  String get phoneInvalid => 'यह नंबर सही नहीं लग रहा। जाँचें और फिर कोशिश करें।';

  @override
  String phoneRateLimited(String time) {
    return 'बहुत ज़्यादा कोशिशें। $time में फिर कोशिश करें';
  }

  @override
  String get phoneSendFailed => 'अभी कोड नहीं भेज पाए। थोड़ी देर में फिर कोशिश करें।';

  @override
  String get phoneBlocked => 'यह नंबर इस्तेमाल नहीं किया जा सकता। कृपया सपोर्ट से संपर्क करें।';

  @override
  String get otpTitle => 'OTP डालें';

  @override
  String otpSentTo(String phone) {
    return 'कोड $phone पर भेजा गया';
  }

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String get otpFieldLabel => 'वेरिफ़िकेशन कोड';

  @override
  String otpResendIn(String time) {
    return '$time में कोड फिर भेजें';
  }

  @override
  String get otpResend => 'कोड फिर भेजें';

  @override
  String get otpResending => 'नया कोड भेज रहे हैं…';

  @override
  String get otpCodeSent => 'कोड फिर भेजा गया';

  @override
  String get verify => 'पुष्टि करें';

  @override
  String get otpWrong => 'यह कोड सही नहीं है। फिर कोशिश करें।';

  @override
  String otpLocked(String time) {
    return 'बहुत ज़्यादा कोशिशें। $time में फिर कोशिश करें';
  }

  @override
  String get otpExpired => 'इस कोड की समय-सीमा खत्म हो गई। नया कोड माँगें।';

  @override
  String get genderTitle => 'अपना लिंग चुनें';

  @override
  String get genderDescription => 'इसे बाद में बदला नहीं जा सकता, इसलिए ध्यान से चुनें।';

  @override
  String get genderFemale => 'महिला';

  @override
  String get genderFemaleDescription => 'मैं एक महिला हूँ';

  @override
  String get genderMale => 'पुरुष';

  @override
  String get genderMaleDescription => 'मैं एक पुरुष हूँ';

  @override
  String get genderPermanence => 'पुष्टि के बाद लिंग बदला नहीं जा सकता। ध्यान से चुनें।';

  @override
  String get genderLocked => 'आपका लिंग लॉक है।';

  @override
  String get genderContinue => 'आगे बढ़ें';

  @override
  String get genderConfirmFemale => 'महिला चुनने की पुष्टि करें?';

  @override
  String get genderConfirmMale => 'पुरुष की पुष्टि करें?';

  @override
  String get genderConfirmBody => 'यह स्थायी है।';

  @override
  String get genderConfirm => 'पुष्टि करें';

  @override
  String get genderGoBack => 'वापस जाएँ';

  @override
  String get roleTitle => 'आप Dilki का इस्तेमाल कैसे करना चाहेंगे?';

  @override
  String get roleDescription => 'आप इसे बाद में बदल सकते हैं।';

  @override
  String get roleUser => 'यूज़र के रूप में देखें';

  @override
  String get roleUserDescription => 'होस्ट से बात करें और बातचीत का आनंद लें।';

  @override
  String get roleHost => 'होस्ट बनें और कमाएँ';

  @override
  String get roleHostDescription => 'वेरिफ़ाई हों और अपनी बातचीत से कमाएँ।';

  @override
  String get roleContinue => 'आगे बढ़ें';

  @override
  String get permissionsTitle => 'चलिए आपको तैयार करते हैं';

  @override
  String get permissionsDescription => 'कॉल और अपडेट के लिए हम तीन अनुमतियाँ माँगेंगे।';

  @override
  String get permissionsCamera => 'कैमरा';

  @override
  String get permissionsCameraDescription => 'ताकि वीडियो कॉल पर आप और होस्ट एक-दूसरे को देख सकें।';

  @override
  String get permissionsMicrophone => 'माइक्रोफ़ोन';

  @override
  String get permissionsMicrophoneDescription => 'ताकि आप वॉइस और वीडियो कॉल पर बात कर सकें।';

  @override
  String get permissionsNotifications => 'नोटिफ़िकेशन';

  @override
  String get permissionsNotificationsDescription => 'ताकि आने वाली कॉल और मैसेज छूटें नहीं।';

  @override
  String get permissionsGrant => 'अनुमति दें';

  @override
  String get permissionsNotNow => 'अभी नहीं';

  @override
  String get permissionsCameraOffTitle => 'कैमरा की अनुमति बंद है';

  @override
  String get permissionsCameraOffBody => 'वीडियो के लिए इसे सेटिंग्स में चालू करें।';

  @override
  String get permissionsMicrophoneOffTitle => 'माइक्रोफ़ोन की अनुमति बंद है';

  @override
  String get permissionsMicrophoneOffBody => 'कॉल पर बात करने के लिए इसे सेटिंग्स में चालू करें।';

  @override
  String get permissionsNotificationsOffTitle => 'नोटिफ़िकेशन बंद हैं';

  @override
  String get permissionsNotificationsOffBody => 'कॉल न छूटें, इसलिए इन्हें सेटिंग्स में चालू करें।';

  @override
  String get permissionsOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get restoreTitle => 'आपका अकाउंट डिलीट होने वाला है';

  @override
  String restoreDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count दिन बाकी', one: 'आखिरी दिन');
    return '$_temp0';
  }

  @override
  String restoreDeletionDate(String date) {
    return 'आपका अकाउंट $date को हमेशा के लिए डिलीट हो जाएगा।';
  }

  @override
  String get restoreDiamondBalance => 'डायमंड बैलेंस';

  @override
  String get restoreHostStatus => 'होस्ट स्थिति';

  @override
  String get restoreApprovedHost => 'स्वीकृत होस्ट';

  @override
  String get restoreNotHost => 'होस्ट नहीं';

  @override
  String get restorePendingWithdrawals => 'बाकी निकासी';

  @override
  String get restoreNoPendingWithdrawals => 'कोई नहीं';

  @override
  String get restoreWarning =>
      'आपकी प्रोफ़ाइल और ऐप की पहुँच हटा दी जाएगी। वित्तीय रिकॉर्ड और बकाया कमाई आपके सुरक्षित रखे गए खाता संदर्भ से जुड़े रहेंगे।';

  @override
  String get restoreButton => 'मेरा अकाउंट वापस लाएँ';

  @override
  String get restoreContinueDeletion => 'डिलीट करना जारी रखें';

  @override
  String get restoreContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get restoreAdminOnly => 'केवल एडमिन ही इस डिलीशन को रद्द कर सकते हैं। मदद के लिए सपोर्ट से संपर्क करें।';

  @override
  String get restoreLimitReached => 'आप रिस्टोर की सीमा तक पहुँच गए हैं। सपोर्ट से संपर्क करें।';

  @override
  String get cameraLookTitle => 'कैमरे की ओर देखें';

  @override
  String get cameraFaceCircleBody => 'अपना चेहरा गोले के अंदर रखें।';

  @override
  String get cameraShutter => 'फ़ोटो लें';

  @override
  String get cameraOffTitle => 'कैमरा की अनुमति बंद है';

  @override
  String get cameraOffBody => 'कैमरे का उपयोग करने के लिए इसे सेटिंग्स में चालू करें।';

  @override
  String get cameraOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get cameraNotNow => 'अभी नहीं';

  @override
  String get underageTitle => 'इस ऐप का उपयोग करने के लिए आपकी उम्र 18 वर्ष या उससे अधिक होनी चाहिए';

  @override
  String get underageBody =>
      'Dilki केवल वयस्कों के लिए है। अगर आपको लगता है कि यह गलती है, तो सपोर्ट से संपर्क करें, हम इसे देखेंगे।';

  @override
  String get underageReadPolicy => 'हमारी नीति पढ़ें';

  @override
  String get underageContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get underageLogOut => 'लॉग आउट';

  @override
  String restrictedSuspendedTitle(String date) {
    return 'अकाउंट $date तक निलंबित';
  }

  @override
  String get restrictedBannedTitle => 'अकाउंट पर स्थायी प्रतिबंध';

  @override
  String restrictedTimeLeftDays(int days, int hours) {
    String _temp0 = intl.Intl.pluralLogic(days, locale: localeName, other: '$days दिन', one: '1 दिन');
    String _temp1 = intl.Intl.pluralLogic(hours, locale: localeName, other: ' $hours घंटे', one: ' 1 घंटा', zero: '');
    return '$_temp0$_temp1 बाकी';
  }

  @override
  String restrictedTimeLeftHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(hours, locale: localeName, other: '$hours घंटे बाकी', one: '1 घंटा बाकी');
    return '$_temp0';
  }

  @override
  String restrictedTimeLeftMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(minutes, locale: localeName, other: '$minutes मिनट बाकी', one: '1 मिनट बाकी');
    return '$_temp0';
  }

  @override
  String get restrictedReasonLabel => 'कारण';

  @override
  String get restrictedReferenceLabel => 'रेफ़रेंस ID';

  @override
  String get restrictedDateLabel => 'तारीख';

  @override
  String get restrictedReasonInappropriateContent => 'अनुचित सामग्री';

  @override
  String get restrictedReasonHarassment => 'उत्पीड़न या दुर्व्यवहार';

  @override
  String get restrictedReasonFraud => 'धोखाधड़ी या ठगी';

  @override
  String get restrictedReasonImpersonation => 'किसी और का रूप धरना';

  @override
  String get restrictedSuspendedInfo =>
      'तब तक आप कॉल नहीं कर सकते, कॉल नहीं ले सकते और मैसेज नहीं भेज सकते। आपके डायमंड वॉलेट में रहेंगे।';

  @override
  String get restrictedSuspendedHostInfo =>
      'तब तक आप ऑनलाइन नहीं जा सकते। जाँच पूरी होने तक आपकी बाकी कमाई रोकी गई है।';

  @override
  String get restrictedBannedInfo =>
      'अब आप Dilki का इस्तेमाल नहीं कर सकते। अगर आपको लगता है कि यह गलती है, तो सपोर्ट से संपर्क करें।';

  @override
  String get restrictedContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get restrictedGuidelines => 'कम्युनिटी दिशानिर्देश';

  @override
  String get restrictedLogOut => 'लॉग आउट';

  @override
  String get restrictedRetry => 'फिर कोशिश करें';

  @override
  String get strikeTagWarning => 'चेतावनी';

  @override
  String strikeTagStrike(int number, int limit) {
    return 'स्ट्राइक $number / $limit';
  }

  @override
  String get strikeTagFinal => 'आखिरी चेतावनी';

  @override
  String get strikeTitle => 'हाल की एक कॉल में हमें एक समस्या मिली';

  @override
  String get strikeViolationLabel => 'उल्लंघन';

  @override
  String get strikeCallLabel => 'कॉल का समय';

  @override
  String get strikeExpiresLabel => 'खत्म होने की तारीख';

  @override
  String get strikeViolationInappropriateContent => 'अनुचित सामग्री';

  @override
  String get strikeViolationHarassment => 'उत्पीड़न या दुर्व्यवहार';

  @override
  String get strikeViolationFraud => 'धोखाधड़ी या ठगी';

  @override
  String get strikeViolationImpersonation => 'किसी और का रूप धरना';

  @override
  String get strikeConsequenceNone => 'यह एक चेतावनी है। आपके अकाउंट पर कोई कार्रवाई नहीं की गई है।';

  @override
  String strikeConsequenceSearch(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days दिन तक सर्च में आपकी प्रोफ़ाइल कम दिखेगी।',
      one: '1 दिन तक सर्च में आपकी प्रोफ़ाइल कम दिखेगी।',
    );
    return '$_temp0';
  }

  @override
  String strikeConsequenceVisibility(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days दिन तक आपकी प्रोफ़ाइल कम दिखेगी।',
      one: '1 दिन तक आपकी प्रोफ़ाइल कम दिखेगी।',
    );
    return '$_temp0';
  }

  @override
  String get strikeConsequenceSuspension => 'एक और स्ट्राइक पर आपका अकाउंट निलंबित हो जाएगा।';

  @override
  String get strikeAcknowledge => 'मैं समझ गया/गई';

  @override
  String get strikeGuidelines => 'कम्युनिटी दिशानिर्देश';

  @override
  String get strikeAppeal => 'असहमत हैं? अपील करें';

  @override
  String get strikeRetry => 'फिर कोशिश करें';

  @override
  String get strikeLoading => 'लोड हो रहा है';

  @override
  String get strikeThumbnailLabel => 'फ़्लैग की गई सामग्री का धुंधला प्रीव्यू';

  @override
  String get underageHeading => 'इस ऐप का उपयोग करने\nके लिए आपकी उम्र 18\nवर्ष या उससे अधिक\nहोनी चाहिए';

  @override
  String get underageMessage =>
      'Dilki केवल वयस्कों के लिए है। अगर आपको लगता है\nकि यह गलती है, तो सपोर्ट से संपर्क करें, हम इसे\nदेखेंगे।';

  @override
  String get systemNoInternetTitle => 'इंटरनेट कनेक्शन नहीं है';

  @override
  String get systemNoInternetBody => 'अपना वाई-फ़ाई या मोबाइल डेटा देखें और फिर कोशिश करें।';

  @override
  String get systemRetry => 'फिर कोशिश करें';

  @override
  String get systemOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get systemServerErrorTitle => 'कुछ गड़बड़ हो गई';

  @override
  String get systemServerErrorBody => 'कृपया थोड़ी देर में फिर कोशिश करें।';

  @override
  String systemErrorCode(String code) {
    return 'एरर कोड: $code';
  }

  @override
  String get systemCopyErrorCode => 'एरर कोड कॉपी करें';

  @override
  String systemMaintenanceBackBy(DateTime time) {
    final intl.DateFormat timeDateFormat = intl.DateFormat('h:mm a', localeName);
    final String timeString = timeDateFormat.format(time);

    return 'हम $timeString तक वापस आ जाएँगे।';
  }

  @override
  String get systemMaintenanceAutoRetry => 'हम अपने आप फिर कोशिश करेंगे।';

  @override
  String systemMaintenanceRetryEvery(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'हर $seconds सेकंड में फिर कोशिश हो रही है',
      one: 'हर सेकंड फिर कोशिश हो रही है',
    );
    return '$_temp0';
  }

  @override
  String get systemForceUpdateTitle => 'अपडेट ज़रूरी है';

  @override
  String get systemForceUpdateBody =>
      'Dilki का यह वर्ज़न अब सपोर्टेड नहीं है। ऐप इस्तेमाल करते रहने के लिए अपडेट करें।';

  @override
  String get systemUpdateNow => 'अभी अपडेट करें';

  @override
  String get systemRegionTitle => 'Dilki आपके देश में उपलब्ध नहीं है';

  @override
  String get systemRegionBody => 'उम्मीद है हम जल्द वहाँ होंगे।';

  @override
  String get systemContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get systemSoftUpdateTitle => 'नया वर्ज़न तैयार है';

  @override
  String get systemSoftUpdateBody => 'नए सुधार और फ़ीचर के लिए अपडेट करें।';

  @override
  String get systemSoftUpdateUpdate => 'अपडेट करें';

  @override
  String get systemSoftUpdateNotNow => 'अभी नहीं';

  @override
  String get legalTitleTerms => 'सेवा की शर्तें';

  @override
  String get legalTitlePrivacy => 'गोपनीयता नीति';

  @override
  String get legalTitleCommunityGuidelines => 'कम्युनिटी दिशानिर्देश';

  @override
  String get legalUpdatedTitle => 'अपडेट की गई शर्तें';

  @override
  String get legalAgreeUpdated => 'मैंने अपडेट की गई सेवा की शर्तें पढ़ ली हैं और उनसे सहमत हूँ।';

  @override
  String get legalAcceptContinue => 'स्वीकार करें और आगे बढ़ें';

  @override
  String legalVersionLine(String version, DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM y', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'वर्ज़न $version · $dateString से लागू';
  }

  @override
  String get legalOpenInBrowser => 'ब्राउज़र में खोलें';

  @override
  String get legalOfflineCached => 'आप ऑफ़लाइन हैं। सेव की गई कॉपी दिखाई जा रही है।';

  @override
  String get legalLoadFailed => 'यह लोड नहीं हो पाया। फिर कोशिश करें।';

  @override
  String get legalTryAgain => 'फिर कोशिश करें';

  @override
  String get legalTextSizeSymbol => 'A';

  @override
  String get legalTextSmaller => 'छोटा टेक्स्ट';

  @override
  String get legalTextLarger => 'बड़ा टेक्स्ट';

  @override
  String get profileTitle => 'अपनी प्रोफ़ाइल बनाएँ';

  @override
  String get profileSubtitle => 'लोग आपको ऐसे ही देखेंगे।';

  @override
  String get profileSubtitleHost => 'कॉल करने वाले आपको ऐसे ही देखेंगे।';

  @override
  String get profileAddPhoto => 'फ़ोटो जोड़ें';

  @override
  String get profileChangePhoto => 'फ़ोटो बदलें';

  @override
  String get profilePhotoUploading => 'आपकी फ़ोटो अपलोड हो रही है';

  @override
  String get profilePhotoRejected => 'यह फ़ोटो इस्तेमाल नहीं की जा सकती। कोई दूसरी आज़माएँ।';

  @override
  String get profileNicknameLabel => 'निकनेम';

  @override
  String profileNicknameCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String get profileNicknameHint => 'आपका निकनेम';

  @override
  String get profileNicknameHelper => 'अक्षर, अंक, स्पेस और अंडरस्कोर।';

  @override
  String get profileNicknameRejected => 'कृपया अपने निकनेम में फ़ोन नंबर और अपशब्द न डालें।';

  @override
  String get profileDobLabel => 'जन्म तिथि';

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
    return 'उम्र $age';
  }

  @override
  String profileDobHelper(int age) {
    return 'आपकी उम्र $age या उससे ज़्यादा होनी चाहिए। इसे बाद में बदला नहीं जा सकता।';
  }

  @override
  String get profileStateLabel => 'राज्य';

  @override
  String get profileStateHint => 'अपना राज्य चुनें';

  @override
  String get profileStateHelper => 'आप इसे बाद में बदल सकते हैं।';

  @override
  String get profileLanguagesLabel => 'आप कौन सी भाषाएँ बोलते हैं';

  @override
  String profileLanguagesCount(int count, int max) {
    return '$count / $max';
  }

  @override
  String profileLanguagesHelper(int min, int max) {
    return '$min से $max चुनें';
  }

  @override
  String profileLanguagesLimit(int max) {
    return 'आप ज़्यादा से ज़्यादा $max चुन सकते हैं';
  }

  @override
  String get profileReferralToggle => 'रेफ़रल कोड है?';

  @override
  String get profileReferralHint => 'कोड डालें';

  @override
  String get profileReferralInvalid => 'यह कोड सही नहीं लग रहा। फिर भी आप आगे बढ़ सकते हैं।';

  @override
  String get profileCompleteSetup => 'सेटअप पूरा करें';

  @override
  String get profileContinue => 'आगे बढ़ें';

  @override
  String get profilePhotoSheetTitle => 'प्रोफ़ाइल फ़ोटो';

  @override
  String get profileTakePhoto => 'फ़ोटो लें';

  @override
  String get profileChoosePhoto => 'फ़ोटो चुनें';

  @override
  String get profileChooseFromGallery => 'गैलरी से चुनें';

  @override
  String get profileRemovePhoto => 'फ़ोटो हटाएँ';

  @override
  String get profileChooseAvatar => 'अवतार चुनें';

  @override
  String get profileDatePickerDone => 'हो गया';

  @override
  String get profileDatePickerDay => 'दिन';

  @override
  String get profileDatePickerMonth => 'महीना';

  @override
  String get profileDatePickerYear => 'साल';

  @override
  String get profileStateSheetTitle => 'अपना राज्य चुनें';

  @override
  String get profileStateSearchHint => 'राज्य खोजें';

  @override
  String get profileClose => 'बंद करें';

  @override
  String get profileCropHint => 'एडजस्ट करने के लिए पिंच करें और खींचें';

  @override
  String get profileCropArea => 'क्रॉप करने के लिए फ़ोटो';

  @override
  String get profileUsePhoto => 'फ़ोटो इस्तेमाल करें';

  @override
  String get profileChooseAnother => 'दूसरी चुनें';

  @override
  String get navExplore => 'खोजें';

  @override
  String get navMessages => 'मैसेज';

  @override
  String get navWallet => 'वॉलेट';

  @override
  String get navProfile => 'प्रोफ़ाइल';

  @override
  String get navDashboard => 'डैशबोर्ड';

  @override
  String get navLeaderboard => 'लीडरबोर्ड';

  @override
  String get navEarnings => 'कमाई';

  @override
  String get navBadgeOverflow => '99+';

  @override
  String navUnreadSemantics(String label, int count) {
    return '$label, $count अपठित';
  }

  @override
  String drawerUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get drawerCopyId => 'ID कॉपी करें';

  @override
  String get drawerIdCopied => 'ID कॉपी हो गई';

  @override
  String get drawerEditProfile => 'प्रोफ़ाइल बदलें';

  @override
  String drawerAvailable(String amount) {
    return 'उपलब्ध $amount';
  }

  @override
  String get drawerProfileSettings => 'प्रोफ़ाइल और सेटिंग्स';

  @override
  String get drawerRecharge => 'डायमंड रिचार्ज करें';

  @override
  String get drawerTransactions => 'लेन-देन का इतिहास';

  @override
  String get drawerBlocked => 'ब्लॉक किए गए यूज़र';

  @override
  String get drawerNotifications => 'नोटिफ़िकेशन';

  @override
  String get drawerLanguage => 'भाषा';

  @override
  String get drawerSafety => 'सुरक्षा केंद्र';

  @override
  String get drawerHelp => 'सहायता केंद्र';

  @override
  String get drawerAbout => 'Dilki के बारे में';

  @override
  String get drawerSwitchToHost => 'होस्ट मोड पर जाएँ';

  @override
  String get drawerSwitchToUser => 'यूज़र व्यू पर जाएँ';

  @override
  String get drawerEarnings => 'कमाई';

  @override
  String get drawerCallHistory => 'कॉल इतिहास';

  @override
  String get drawerLogOut => 'लॉग आउट';

  @override
  String drawerVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get drawerLogOutTitle => 'Dilki से लॉग आउट करें?';

  @override
  String get drawerLogOutBody => 'आप अपने फ़ोन नंबर से फिर लॉग इन कर सकते हैं।';

  @override
  String get drawerCancel => 'रद्द करें';

  @override
  String get drawerCloseMenu => 'मेन्यू बंद करें';

  @override
  String get drawerLoadError => 'आपकी प्रोफ़ाइल लोड नहीं हो पाई। फिर कोशिश के लिए टैप करें।';

  @override
  String get hostsClose => 'बंद करें';

  @override
  String get hostsCallMode => 'कॉल मोड';

  @override
  String get hostsModeAll => 'सभी';

  @override
  String get hostsModeVideo => 'सिर्फ़ वीडियो';

  @override
  String get hostsModeVoice => 'सिर्फ़ वॉइस';

  @override
  String get hostsLanguage => 'भाषा';

  @override
  String get hostsShowAll => 'सभी दिखाएँ';

  @override
  String get hostsAgeGroup => 'आयु वर्ग';

  @override
  String get hostsAgeGroupBadge => 'Q2';

  @override
  String get hostsApplyFilters => 'फ़िल्टर लगाएँ';

  @override
  String get hostsResetFilters => 'फ़िल्टर हटाएँ';

  @override
  String get hostsFiltersError => 'फ़िल्टर लोड नहीं हो पाए। थोड़ी देर में फिर कोशिश करें।';

  @override
  String get hostsTryAgain => 'फिर कोशिश करें';

  @override
  String get hostsStatusOnline => 'ऑनलाइन';

  @override
  String get hostsStatusBusy => 'व्यस्त';

  @override
  String get hostsStatusOffline => 'ऑफ़लाइन';

  @override
  String get hostsPlayIntro => 'इंट्रो चलाएँ';

  @override
  String hostsHostId(String id) {
    return 'होस्ट ID: $id';
  }

  @override
  String hostsLanguagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count भाषाएँ', one: '1 भाषा');
    return '$_temp0';
  }

  @override
  String hostsReviewsInBrackets(int count) {
    return '($count रिव्यू)';
  }

  @override
  String hostsTalkHours(int hours) {
    return '$hours घं';
  }

  @override
  String get hostsTalkTime => 'बातचीत का समय';

  @override
  String get hostsFollowersLabel => 'फ़ॉलोअर्स';

  @override
  String get hostsReadMore => 'और पढ़ें';

  @override
  String get hostsVoice => 'वॉइस';

  @override
  String get hostsVideo => 'वीडियो';

  @override
  String get hostsModeNotAvailable => 'अभी उपलब्ध नहीं';

  @override
  String hostsRatePerMin(int rate) {
    return '$rate/मिनट';
  }

  @override
  String get hostsReviews => 'रिव्यू';

  @override
  String hostsReviewsTotal(int count) {
    return '$count रिव्यू';
  }

  @override
  String get hostsNoReviewsTitle => 'अभी कोई रिव्यू नहीं';

  @override
  String hostsNoReviewsBody(String name) {
    return '$name से बात करने वाले पहले व्यक्ति बनें।';
  }

  @override
  String get hostsShowMore => 'और दिखाएँ';

  @override
  String hostsDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count दिन पहले', one: '1 दिन पहले');
    return '$_temp0';
  }

  @override
  String hostsWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count हफ़्ते पहले', one: '1 हफ़्ता पहले');
    return '$_temp0';
  }

  @override
  String get hostsToday => 'आज';

  @override
  String get hostsOfflineNow => 'होस्ट अभी ऑफ़लाइन हैं';

  @override
  String hostsBusyNow(String name) {
    return '$name दूसरी कॉल पर हैं';
  }

  @override
  String get hostsChatOff => 'यह होस्ट मैसेज नहीं ले रहे हैं';

  @override
  String get hostsRechargeToCall => 'कॉल के लिए रिचार्ज करें';

  @override
  String get hostsReport => 'रिपोर्ट करें';

  @override
  String get hostsBlock => 'ब्लॉक करें';

  @override
  String get hostsProfileError => 'यह प्रोफ़ाइल लोड नहीं हो पाई। थोड़ी देर में फिर कोशिश करें।';

  @override
  String get hostsBack => 'वापस';

  @override
  String get hostsFavorite => 'पसंदीदा';

  @override
  String get hostsMore => 'और विकल्प';

  @override
  String get hostsMessage => 'मैसेज';

  @override
  String get verifyMethodTitle => 'होस्टिंग शुरू करने के लिए अपनी पहचान वेरिफ़ाई करें';

  @override
  String get verifyMethodDescription => 'एक छोटा वीडियो हमें यह पक्का करने में मदद करता है कि हर होस्ट असली है।';

  @override
  String get verifyMethodVideoTitle => 'वीडियो (फ़ास्ट ट्रैक)';

  @override
  String get verifyMethodVideoDescription =>
      'एक छोटी स्क्रिप्ट ज़ोर से पढ़ते हुए आपका 15 सेकंड का वीडियो। 1 से 2 घंटे में रिव्यू।';

  @override
  String get verifyMethodPrivacyTitle => 'आपकी गोपनीयता ज़रूरी है';

  @override
  String get verifyMethodPrivacyBody =>
      'आपका वीडियो सिर्फ़ हमारी रिव्यू टीम देखती है। इसे कभी सार्वजनिक नहीं दिखाया जाता और आपकी समीक्षा पूरी होने के 7 दिन बाद यह अपने आप मिटा दिया जाता है।';

  @override
  String get verifyMethodProceed => 'चुने गए तरीके से आगे बढ़ें';

  @override
  String get verifyVideoTitle => 'अपना सत्यापन\nवीडियो रिकॉर्ड करें';

  @override
  String get verifyVideoSubtitle => 'अपना चेहरा गोले में रखें और साफ़ पढ़ें।';

  @override
  String get verifyScriptLanguageTitle => 'अपनी स्क्रिप्ट की भाषा चुनें';

  @override
  String get verifyScriptLanguageBody => 'आप कैमरे पर एक छोटी स्क्रिप्ट ज़ोर से पढ़ेंगे।';

  @override
  String get verifyScriptLanguageContinue => 'आगे बढ़ें';

  @override
  String verifyScriptLanguageChange(String language) {
    return 'स्क्रिप्ट की भाषा बदलें, अभी $language';
  }

  @override
  String get verifyScriptStepLight => 'अच्छी रोशनी';

  @override
  String get verifyScriptStepLightHint => 'रोशनी की ओर मुँह करके बैठें और चेहरा गोले में रखें।';

  @override
  String get verifyScriptStepRead => 'ज़ोर से पढ़ें';

  @override
  String get verifyScriptStepReadHint => 'स्क्रिप्ट की हर लाइन ज़ोर से और साफ़ पढ़ें।';

  @override
  String verifyScriptStepTime(int seconds) {
    return '$seconds सेकंड';
  }

  @override
  String get verifyScriptStepTimeHint => 'रिकॉर्डिंग अपने आप रुक जाएगी।';

  @override
  String get verifyScriptCardTitle => 'आपकी स्क्रिप्ट';

  @override
  String get verifyScriptNow => 'यह लाइन अभी पढ़ें';

  @override
  String verifyScriptCountdown(int seconds) {
    return 'रिकॉर्डिंग $seconds में शुरू होगी';
  }

  @override
  String get verifyMicOffTitle => 'माइक्रोफ़ोन बंद है';

  @override
  String get verifyMicOffBody => 'सेटिंग्स में माइक्रोफ़ोन चालू करें ताकि हमारी टीम आपको स्क्रिप्ट पढ़ते हुए सुन सके।';

  @override
  String get verifyVideoPromptDone => 'हो गया। अपना वीडियो देखें।';

  @override
  String get verifyVideoPromptSending => 'आपका वीडियो भेजा जा रहा है…';

  @override
  String get verifyVideoCheckFace => 'चेहरा बीच में';

  @override
  String get verifyVideoCheckLight => 'अच्छी रोशनी';

  @override
  String get verifyVideoCheckMic => 'माइक चालू';

  @override
  String get verifyVideoLowLight => 'हमें बेहतर रोशनी चाहिए।';

  @override
  String get verifyVideoOffCentre => 'अपना चेहरा गोले के बीच में रखें।';

  @override
  String get verifyVideoFaceLost => 'आपका चेहरा नहीं दिखा। फिर से शुरू करते हैं।';

  @override
  String get verifyVideoDailyLimit => 'आज की सारी कोशिशें हो गईं। कल फिर आएँ।';

  @override
  String get verifyVideoUploadPaused => 'अपलोड रुका हुआ है। अपना कनेक्शन देखें।';

  @override
  String get verifyVideoStart => 'शुरू करें';

  @override
  String get verifyVideoCancel => 'रद्द करें';

  @override
  String get verifyVideoSubmit => 'जमा करें';

  @override
  String get verifyVideoRetake => 'फिर से लें';

  @override
  String get verifyVideoTryAgain => 'फिर कोशिश करें';

  @override
  String verifyVideoUploading(int percent) {
    return 'अपलोड हो रहा है… $percent%';
  }

  @override
  String get verifyVideoPlay => 'अपना वीडियो चलाएँ';

  @override
  String get verifyCameraOffTitle => 'कैमरा बंद है';

  @override
  String get verifyCameraOffBody => 'अपना वीडियो रिकॉर्ड करने के लिए सेटिंग्स में कैमरा चालू करें।';

  @override
  String get verifyOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get verifyNotNow => 'अभी नहीं';

  @override
  String get verifyLanguagesTitle => 'आप कौन-सी भाषाएँ बोल सकते हैं?';

  @override
  String verifyLanguagesDescription(int max) {
    return 'ज़्यादा से ज़्यादा $max चुनें। कॉल करने वाले इसी से आपको ढूँढते हैं।';
  }

  @override
  String get verifyLanguagesSearch => 'भाषाएँ खोजें';

  @override
  String verifyLanguagesCount(int count, int max) {
    return '$max में से $count चुनी गईं';
  }

  @override
  String verifyLanguagesCountLimit(int count, int max) {
    return '$max में से $count चुनी गईं · यही अधिकतम सीमा है';
  }

  @override
  String get verifyLanguagesLoadFailed => 'हम भाषाएँ लोड नहीं कर पाए। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get verifyLanguagesRetry => 'फिर से कोशिश करें';

  @override
  String get verifyLanguagesNoResultTitle => 'हमें वह भाषा नहीं मिली';

  @override
  String get verifyLanguagesNoResultBody => 'वर्तनी जाँचें या कोई दूसरा नाम आज़माएँ।';

  @override
  String get verifyLanguagesContinue => 'आगे बढ़ें';

  @override
  String get verifyLanguagesSave => 'सेव करें';

  @override
  String hostCardLanguagesMore(String languages, int count) {
    return '$languages +$count';
  }

  @override
  String hostCardSemantics(String name, String status, String languages, int rate) {
    return '$name, $status, $languages, $rate डायमंड प्रति मिनट';
  }

  @override
  String diamondPillSemantics(String balance) {
    return 'डायमंड बैलेंस $balance। रिचार्ज करें';
  }

  @override
  String get homeMenu => 'मेन्यू खोलें';

  @override
  String get homeFilters => 'फ़िल्टर';

  @override
  String homeFiltersActive(int count) {
    return 'फ़िल्टर, $count चालू';
  }

  @override
  String get homeCategoryPopular => 'लोकप्रिय';

  @override
  String get homeCategoryNew => 'नए';

  @override
  String get homeCategoryVideo => 'वीडियो होस्ट';

  @override
  String get homeCategoryAudio => 'ऑडियो होस्ट';

  @override
  String get homeCategoryNearby => 'आस-पास';

  @override
  String get homeAllHosts => 'सभी होस्ट';

  @override
  String get homeQuickMatch => 'क्विक मैच';

  @override
  String get homeNewHosts => 'नए होस्ट्स ↑';

  @override
  String get homeNewHostsSemantics => 'नए होस्ट्स ऑनलाइन, ऊपर स्क्रॉल करें';

  @override
  String get homeEmptyTitle => 'अभी कोई होस्ट उपलब्ध नहीं है।';

  @override
  String get homeEmptyBody => 'क्विक मैच आज़माएँ।';

  @override
  String get homeOfflineCached => 'आप ऑफ़लाइन हैं। सेव किए गए होस्ट दिखाए जा रहे हैं।';

  @override
  String get homeGuestPending => 'होस्ट वेरिफ़िकेशन जारी है';

  @override
  String get homeLoadError => 'हम होस्ट लोड नहीं कर पाए। फिर से कोशिश करने के लिए नीचे खींचें।';

  @override
  String get qmTitle => 'आप कैसे बात करना चाहते हैं?';

  @override
  String get qmVoice => 'वॉइस';

  @override
  String get qmVideo => 'वीडियो';

  @override
  String qmFrom(int price) {
    return '$price से शुरू';
  }

  @override
  String get qmPerMinute => '/मिनट';

  @override
  String get qmFewHosts => 'कम होस्ट\nऑनलाइन';

  @override
  String qmBalanceCovers(int minutes) {
    return 'आपका बैलेंस लगभग $minutes मिनट चलेगा।';
  }

  @override
  String get qmBalanceLow => 'आपको कम से कम 1 मिनट का बैलेंस चाहिए।';

  @override
  String get qmMatchLanguages => 'पहले मेरी भाषाओं से मैच करें';

  @override
  String get qmStart => 'मैचिंग शुरू करें';

  @override
  String get qmRecharge => 'जारी रखने के लिए रिचार्ज करें';

  @override
  String get radarVideoMatch => 'वीडियो मैच';

  @override
  String get radarVoiceMatch => 'वॉइस मैच';

  @override
  String get radarSearching => 'उपलब्ध होस्ट से मैच किया जा रहा है…';

  @override
  String get radarStillLooking => 'अभी भी ढूँढ रहे हैं…';

  @override
  String get radarCancelling => 'रद्द किया जा रहा है…';

  @override
  String get radarWaiting => 'कनेक्शन का इंतज़ार है…';

  @override
  String get radarUsually => 'इसमें आमतौर पर कुछ सेकंड लगते हैं।';

  @override
  String get radarStillBody => 'रुकिए, हम और होस्ट देख रहे हैं।';

  @override
  String get radarCancel => 'मैच रद्द करें';

  @override
  String get radarNoHostsTitle => 'अभी कोई होस्ट उपलब्ध नहीं है';

  @override
  String get radarNoHostsBody => 'थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get radarTryAgain => 'फिर से कोशिश करें';

  @override
  String get radarBackHome => 'होम पर वापस जाएँ';

  @override
  String get pendingTitle => 'आवेदन की समीक्षा हो रही है';

  @override
  String get pendingUsually => 'वीडियो की समीक्षा में आमतौर पर 1 से 2 घंटे लगते हैं।';

  @override
  String get pendingTakingLonger => 'इसमें सामान्य से थोड़ा ज़्यादा समय लग रहा है। हम इस पर काम कर रहे हैं।';

  @override
  String get pendingNotify => 'फ़ैसला तैयार होने पर आपके आवेदन की स्थिति यहाँ बदल जाएगी।';

  @override
  String get pendingExploreGuest => 'गेस्ट यूज़र के रूप में ऐप देखें';

  @override
  String get pendingBanner => 'होस्ट वेरिफ़िकेशन जारी है';

  @override
  String get resultHostMode => 'होस्ट मोड';

  @override
  String get resultVerified => 'वेरिफ़िकेशन सफल हुआ';

  @override
  String get resultWelcome => 'आपका वीडियो स्वीकृत हो गया है। होस्टिंग शुरू करने के लिए अंतिम सेटअप पूरा करें।';

  @override
  String get resultLaunchDashboard => 'होस्ट डैशबोर्ड खोलें';

  @override
  String get resultContinueSetup => 'सेटअप जारी रखें';

  @override
  String get resultRejectedTitle => 'आपका वीडियो सत्यापित नहीं हो पाया';

  @override
  String get resultReapply => 'फिर से रिकॉर्ड करें';

  @override
  String get resultPermanentBody =>
      'अब नया वीडियो जमा नहीं किया जा सकता। अगर आपको लगता है कि यह गलती है, तो सपोर्ट से संपर्क करें।';

  @override
  String get resultContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get resultReasonPoorLighting => 'रोशनी बहुत कम थी। किसी ज़्यादा रोशनी वाली जगह पर फिर से कोशिश करें।';

  @override
  String get resultReasonScriptMismatch => 'आपने जो कहा, वह स्क्रिप्ट से मेल नहीं खाया। फिर से कोशिश करें।';

  @override
  String get resultReasonLivenessFailed =>
      'हम लाइव रिकॉर्डिंग की पुष्टि नहीं कर पाए। स्क्रिप्ट का पालन करते हुए खुद नया वीडियो रिकॉर्ड करें।';

  @override
  String get resultReasonFaceNotVisible => 'पूरी रिकॉर्डिंग में अपना पूरा चेहरा साफ़ दिखाई देने दें।';

  @override
  String get resultReasonSuspectedMinor => 'हम पुष्टि नहीं कर पाए कि आप हमारी उम्र की शर्त पूरी करते हैं।';

  @override
  String get resultReasonDuplicateAccount => 'यह पहले से मौजूद किसी अकाउंट जैसा लगता है।';

  @override
  String get tutorialTitle => 'होस्ट दिशानिर्देश';

  @override
  String get tutorialHeading => 'शुरू करने से पहले';

  @override
  String get tutorialTermsUpdated => 'हमारी होस्ट शर्तें अपडेट हो गई हैं';

  @override
  String tutorialAccept(String terms) {
    return 'मैं $terms स्वीकार करता/करती हूँ';
  }

  @override
  String get tutorialTermsLink => 'होस्ट नियम और शर्तें';

  @override
  String get tutorialLockedHint => 'आगे बढ़ने के लिए दिशानिर्देश पूरे करें';

  @override
  String tutorialVideoHint(int percent) {
    return 'आगे बढ़ने के लिए कम से कम $percent% देखें';
  }

  @override
  String tutorialVideoDone(int percent) {
    return '$percent% देख लिया। अब आप आगे बढ़ सकते हैं।';
  }

  @override
  String get tutorialPlayVideo => 'ट्यूटोरियल वीडियो चलाएँ';

  @override
  String get tutorialProceed => 'डैशबोर्ड पर जाएँ';

  @override
  String get tutorialTryAgain => 'फिर से कोशिश करें';

  @override
  String get ringVideoCall => 'वीडियो कॉल';

  @override
  String get ringVoiceCall => 'वॉइस कॉल';

  @override
  String ringCalling(String name) {
    return '$name को कॉल किया जा रहा है…';
  }

  @override
  String get ringCallingNoName => 'कॉल किया जा रहा है…';

  @override
  String get ringConnecting => 'कनेक्ट हो रहा है…';

  @override
  String ringBusyTitle(String name) {
    return '$name दूसरी कॉल पर हैं';
  }

  @override
  String get ringBusyBody => 'कुछ मिनट में फिर से कोशिश करें।';

  @override
  String ringRate(int rate) {
    return '$rate/मिनट, कॉल उठते ही चार्ज शुरू होगा।';
  }

  @override
  String get ringUnavailableTitle => 'होस्ट उपलब्ध नहीं है';

  @override
  String get ringNotCharged => 'आपसे कोई चार्ज नहीं लिया गया।';

  @override
  String get ringDroppedTitle => 'आपका कनेक्शन टूट गया';

  @override
  String get ringDroppedBody => 'आपसे कोई चार्ज नहीं लिया गया। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get ringOfflineTitle => 'आप ऑफ़लाइन हैं';

  @override
  String ringOfflineBody(String name) {
    return '$name को कॉल करने के लिए इंटरनेट से कनेक्ट करें।';
  }

  @override
  String get ringOfflineBodyNoName => 'यह कॉल करने के लिए इंटरनेट से कनेक्ट करें।';

  @override
  String get ringBackToProfile => 'प्रोफ़ाइल पर वापस जाएँ';

  @override
  String get callMute => 'म्यूट';

  @override
  String get callCancel => 'कॉल रद्द करें';

  @override
  String get callSpeaker => 'स्पीकर';

  @override
  String get callVerified => 'वेरिफ़ाइड';

  @override
  String callRatingLabel(String rating, int count) {
    return '$count रिव्यू से $rating रेटिंग';
  }

  @override
  String callPhotoOf(String name) {
    return '$name की फ़ोटो';
  }

  @override
  String get incomingVideoCall => 'आने वाली वीडियो कॉल…';

  @override
  String get incomingVoiceCall => 'आने वाली वॉइस कॉल…';

  @override
  String incomingRecharged(int amount) {
    final intl.NumberFormat amountNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String amountString = amountNumberFormat.format(amount);

    return '$amountString+ रिचार्ज किया';
  }

  @override
  String incomingSecondsLeft(int seconds) {
    return 'जवाब देने के लिए $seconds सेकंड बाकी';
  }

  @override
  String get incomingAutoDeclined => 'अपने आप अस्वीकार हो गई';

  @override
  String get incomingMissedBody => 'आपसे यह कॉल छूट गई। अगर वे फिर से कॉल करेंगे, तो हम आपको बताएँगे।';

  @override
  String get incomingBackToDashboard => 'डैशबोर्ड पर वापस जाएँ';

  @override
  String get incomingAccepting => 'स्वीकार किया जा रहा है…';

  @override
  String get incomingActionFailed => 'कुछ गड़बड़ हो गई। कृपया फिर से कोशिश करें।';

  @override
  String get callMessage => 'मैसेज';

  @override
  String get callDecline => 'अस्वीकार करें';

  @override
  String get callAccept => 'स्वीकार करें';

  @override
  String get moderationTitle => 'नीति के संभावित उल्लंघन का पता चला';

  @override
  String get moderationWarningBody =>
      'कृपया कॉल पर सम्मान से बात करें। अगर यह जारी रहा, तो कॉल खत्म हो जाएगी और आपके अकाउंट पर रोक लग सकती है।';

  @override
  String get moderationOwnCameraBody => 'आपके कैमरे को फ़्लैग किया गया है। कृपया देखें कि क्या दिख रहा है।';

  @override
  String get moderationUnderstand => 'मैंने समझ लिया';

  @override
  String get moderationTerminatedTitle => 'नीति के उल्लंघन के कारण यह कॉल खत्म कर दी गई।';

  @override
  String get moderationTerminatedBody => 'अगर आपको लगता है कि यह गलती है, तो सपोर्ट से संपर्क करें।';

  @override
  String get moderationOk => 'ठीक है';

  @override
  String dashGreeting(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String get dashMenu => 'मेन्यू खोलें';

  @override
  String get dashOfflineTitle => 'आप ऑफ़लाइन हैं';

  @override
  String get dashOnlineTitle => 'आप ऑनलाइन हैं';

  @override
  String get dashOnCallTitle => 'कॉल पर';

  @override
  String get dashOfflineCaption => 'अपनी उपलब्धता दिखाने के लिए ऑनलाइन हों।';

  @override
  String get dashOnlineCaption => 'दूसरे उपयोगकर्ता देख सकते हैं कि आप उपलब्ध हैं।';

  @override
  String get dashOnCallCaption => 'आप अभी कॉल पर हैं।';

  @override
  String get dashMasterSwitch => 'ऑनलाइन';

  @override
  String get dashVoiceMode => 'वॉइस मोड';

  @override
  String get dashVideoMode => 'वीडियो मोड';

  @override
  String get dashChatMode => 'चैट मोड';

  @override
  String get dashChannelsHint => 'ऑनलाइन होने के लिए कम से कम वॉइस या वीडियो चालू करें।';

  @override
  String get dashToday => 'आज';

  @override
  String get dashDiamondsEarned => 'कमाए गए डायमंड';

  @override
  String get dashCallsCompleted => 'पूरी हुई कॉल';

  @override
  String get dashTalkTime => 'बातचीत का समय';

  @override
  String get dashMissedCalls => 'छूटी हुई कॉल';

  @override
  String get dashHealthTitle => 'कनेक्शन की स्थिति';

  @override
  String get dashHealthSubtitle => 'आपके डिवाइस तैयार हैं';

  @override
  String get dashHealthSubtitleIssue => 'कॉल लेने के लिए नीचे दी गई चीज़ें ठीक करें';

  @override
  String get dashHealthAllReady => 'सब कुछ तैयार है';

  @override
  String get dashHealthAttention => 'ध्यान देने की ज़रूरत है';

  @override
  String get dashNetwork => 'नेटवर्क';

  @override
  String get dashMicrophone => 'माइक्रोफ़ोन';

  @override
  String get dashCamera => 'कैमरा';

  @override
  String get dashHealthGood => 'अच्छा';

  @override
  String get dashHealthReady => 'तैयार';

  @override
  String get dashHealthNoConnection => 'कनेक्शन नहीं है';

  @override
  String get dashHealthOff => 'बंद';

  @override
  String get dashLinkCallHistory => 'कॉल हिस्ट्री';

  @override
  String get dashLinkEarnings => 'कमाई';

  @override
  String get dashLinkProfile => 'प्रोफ़ाइल';

  @override
  String dashAutoOffline(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कॉल छूटने के बाद आपको ऑफ़लाइन कर दिया गया।',
      one: '$count कॉल छूटने के बाद आपको ऑफ़लाइन कर दिया गया।',
    );
    return '$_temp0';
  }

  @override
  String get dashLoadError => 'हम आपका डैशबोर्ड लोड नहीं कर पाए। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get dashErrorTitle => 'कुछ लोड नहीं हुआ';

  @override
  String get dashErrorBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get dashRetry => 'फिर से कोशिश करें';

  @override
  String get dashSaveError => 'हम वह बदलाव सेव नहीं कर पाए। फिर से कोशिश करें।';

  @override
  String get dashBeforeTitle => 'ऑनलाइन होने से पहले';

  @override
  String get dashBeforeBody => 'कॉल पाना शुरू करने के लिए इन्हें ठीक करें।';

  @override
  String get dashPermissionsLabel => 'अनुमतियाँ';

  @override
  String get dashPermissionsDetail => 'कैमरा, माइक्रोफ़ोन, नोटिफ़िकेशन';

  @override
  String get dashLanguagesLabel => 'भाषाएँ';

  @override
  String get dashLanguagesDetailEmpty => 'वे भाषाएँ चुनें जो आप बोलते हैं';

  @override
  String get dashTermsLabel => 'शर्तें स्वीकार की गईं';

  @override
  String get dashTermsDetail => 'नई होस्ट शर्तें स्वीकार करें';

  @override
  String get dashDone => 'हो गया';

  @override
  String get dashFix => 'ठीक करें';

  @override
  String dashFixSemantics(String item) {
    return '$item ठीक करें';
  }

  @override
  String get dashClose => 'बंद करें';

  @override
  String get callHistoryTitle => 'कॉल हिस्ट्री';

  @override
  String get callHistoryDates => 'तारीखें चुनें';

  @override
  String get callHistoryFilterAll => 'सभी';

  @override
  String get callHistoryFilterAnswered => 'उठाई गई';

  @override
  String get callHistoryFilterMissed => 'छूटी हुई';

  @override
  String get callHistoryFilterRejected => 'अस्वीकार की गई';

  @override
  String get callHistoryToday => 'आज';

  @override
  String get callHistoryYesterday => 'कल';

  @override
  String get callHistoryLoadingMore => 'और कॉल लोड हो रही हैं…';

  @override
  String get callHistoryOfflineCached => 'आप ऑफ़लाइन हैं। आपकी आखिरी सेव की गई कॉल दिखाई जा रही हैं।';

  @override
  String get callHistoryEmptyTitle => 'अभी तक कोई कॉल नहीं।';

  @override
  String get callHistoryEmptyBody => 'कॉल पाना शुरू करने के लिए ऑनलाइन हो जाएँ।';

  @override
  String get callHistoryEmptyLink => 'डैशबोर्ड पर जाएँ';

  @override
  String get callHistoryEmptyFilteredTitle => 'इन फ़िल्टर से कोई कॉल मेल नहीं खाती।';

  @override
  String get callHistoryResetFilters => 'फ़िल्टर रीसेट करें';

  @override
  String get callHistoryErrorTitle => 'हम आपकी कॉल लोड नहीं कर पाए';

  @override
  String get callHistoryErrorBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get callHistoryRetry => 'फिर से कोशिश करें';

  @override
  String get callHistoryQuick7 => '7 दिन';

  @override
  String get callHistoryQuick30 => '30 दिन';

  @override
  String get callHistoryFrom => 'कब से';

  @override
  String get callHistoryTo => 'तक';

  @override
  String get callHistoryApply => 'लागू करें';

  @override
  String get callHistoryReset => 'रीसेट करें';

  @override
  String get callHistoryDay => 'दिन';

  @override
  String get callHistoryMonth => 'महीना';

  @override
  String get callHistoryYear => 'साल';

  @override
  String get callHistoryPickerDone => 'हो गया';

  @override
  String get callHistoryDetailDate => 'तारीख';

  @override
  String get callHistoryDetailDuration => 'अवधि';

  @override
  String get callHistoryDetailType => 'कॉल का प्रकार';

  @override
  String get callHistoryDetailStatus => 'स्थिति';

  @override
  String get callHistoryTypeVideo => 'वीडियो';

  @override
  String get callHistoryTypeVoice => 'वॉइस';

  @override
  String get callHistoryVideoCall => 'वीडियो कॉल';

  @override
  String get callHistoryVoiceCall => 'वॉइस कॉल';

  @override
  String get callHistoryGross => 'कुल';

  @override
  String callHistoryCommission(int percent) {
    return 'कमीशन ($percent%)';
  }

  @override
  String callHistoryCommissionValue(String amount) {
    return '−$amount';
  }

  @override
  String get callHistoryNet => 'शुद्ध';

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
    return '$minutes मि $seconds से';
  }

  @override
  String callHistoryDurationHm(int hours, int minutes) {
    return '$hours घं $minutes मि';
  }

  @override
  String get inCallMute => 'म्यूट';

  @override
  String get inCallUnmute => 'अनम्यूट';

  @override
  String get inCallMuted => 'म्यूट है';

  @override
  String get inCallEndCall => 'कॉल खत्म करें';

  @override
  String inCallRate(int rate) {
    return '-$rate/मिनट';
  }

  @override
  String get inCallReconnecting => 'फिर से कनेक्ट हो रहा है…';

  @override
  String get inCallLoading => 'कॉल खोली जा रही है';

  @override
  String get inCallLoadFailedTitle => 'कॉल नहीं खुल पाई';

  @override
  String get inCallLoadFailedBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get inCallRetry => 'फिर से कोशिश करें';

  @override
  String get inCallLeave => 'बाहर निकलें';

  @override
  String get videoCallStopVideo => 'वीडियो बंद करें';

  @override
  String get videoCallStartVideo => 'वीडियो चालू करें';

  @override
  String get videoCallChat => 'चैट';

  @override
  String get videoCallFlip => 'पलटें';

  @override
  String get videoCallSafety => 'सुरक्षा';

  @override
  String get videoCallSelfPreview => 'आपका कैमरा';

  @override
  String videoCallRemoteCameraOff(String name) {
    return '$name ने कैमरा बंद कर दिया';
  }

  @override
  String get videoCallWeakTitle => 'आपका कनेक्शन कमज़ोर है। सिर्फ़ ऑडियो पर जाएँ?';

  @override
  String get videoCallSwitchAudio => 'ऑडियो पर जाएँ';

  @override
  String get videoCallKeepVideo => 'वीडियो चालू रखें';

  @override
  String videoCallFaceHiddenTitle(String name) {
    return '$name का चेहरा नहीं दिख रहा';
  }

  @override
  String videoCallFaceHiddenBody(String name) {
    return 'जब तक $name वापस नज़र नहीं आते, वीडियो धुंधला रहेगा।';
  }

  @override
  String videoCallOwnFaceHidden(String name) {
    return 'हमें आपका चेहरा नहीं दिख रहा। जब तक आप वापस नज़र नहीं आते, $name को धुंधला वीडियो दिखेगा।';
  }

  @override
  String videoCallScreenRecording(String name) {
    return 'स्क्रीन रिकॉर्डिंग चालू है। कृपया $name की निजता का सम्मान करें।';
  }

  @override
  String get videoCallShieldTitle => 'सुरक्षित रहें';

  @override
  String get videoCallReportBlock => 'रिपोर्ट या ब्लॉक करें';

  @override
  String get videoCallSafetyTips => 'सुरक्षा टिप्स';

  @override
  String videoCallChatTitle(String name) {
    return '$name से चैट';
  }

  @override
  String get videoCallChatHint => 'मैसेज लिखें';

  @override
  String get videoCallChatSend => 'भेजें';

  @override
  String get videoCallChatClose => 'बंद करें';

  @override
  String get videoCallChatError => 'चैट लोड नहीं हो पाई।';

  @override
  String get videoCallChatRetry => 'फिर से कोशिश करें';

  @override
  String get videoCallChatSendFailed => 'मैसेज नहीं भेजा गया। फिर से कोशिश करें।';

  @override
  String get voiceCallBluetooth => 'ब्लूटूथ हेडसेट';

  @override
  String voiceCallHostMuted(String name) {
    return '$name ने अपना माइक म्यूट किया';
  }

  @override
  String get lowBalanceBannerRunningLow => 'डायमंड कम हो रहे हैं।';

  @override
  String get lowBalanceBannerAdd => 'जोड़ें';

  @override
  String lowBalanceBannerEndsIn(String time) {
    return 'अगर आप डायमंड नहीं जोड़ते, तो आपकी कॉल $time में खत्म हो जाएगी।';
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
  String get paymentSuccessTitle => 'भुगतान सफल रहा';

  @override
  String paymentAmountAdded(String amount) {
    return '+$amount जोड़े गए';
  }

  @override
  String paymentBonusDiamonds(String bonus) {
    return 'इसमें $bonus बोनस डायमंड शामिल हैं';
  }

  @override
  String get paymentNewBalanceLabel => 'नया बैलेंस';

  @override
  String get paymentOrderIdLabel => 'ऑर्डर ID';

  @override
  String get paymentContinue => 'आगे बढ़ें';

  @override
  String get paymentViewReceipt => 'रसीद देखें';

  @override
  String get paymentPendingTitle => 'भुगतान प्रोसेस हो रहा है…';

  @override
  String get paymentPendingBody => 'हम आपके बैंक से पुष्टि का इंतज़ार कर रहे हैं।';

  @override
  String get paymentCheckStatus => 'स्थिति देखें';

  @override
  String get paymentBackToApp => 'ऐप पर वापस जाएँ';

  @override
  String get paymentFailedTitle => 'यह भुगतान नहीं हो पाया।';

  @override
  String get paymentReasonDeclined => 'आपके कार्ड या अकाउंट ने भुगतान अस्वीकार कर दिया।';

  @override
  String get paymentReasonFunds => 'अकाउंट में पर्याप्त पैसे नहीं थे।';

  @override
  String get paymentReasonStore => 'स्टोर में कोई समस्या आई। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get paymentReasonTimeout => 'भुगतान की पुष्टि में बहुत देर लगी।';

  @override
  String get paymentFailureNote => 'अगर कोई पैसा कटा है, तो वह 5 से 7 कामकाजी दिनों में अपने आप वापस आ जाएगा।';

  @override
  String get paymentTryAgain => 'फिर से कोशिश करें';

  @override
  String get paymentChooseAnotherBundle => 'कोई दूसरा बंडल चुनें';

  @override
  String get paymentContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get paymentCompactFailedTitle => 'भुगतान नहीं हो पाया';

  @override
  String get paymentCompactDeclinedBody => 'आपका कार्ड अस्वीकार हो गया।';

  @override
  String paymentCompactSuccessBody(String balance) {
    return 'नया बैलेंस $balance। बात जारी रखें!';
  }

  @override
  String get paymentCompactPendingBody => 'हम आपके बैंक से पुष्टि का इंतज़ार कर रहे हैं।';

  @override
  String get paymentCompactContinueCall => 'कॉल जारी रखें';

  @override
  String get paymentCompactBackToCall => 'कॉल पर वापस जाएँ';

  @override
  String get paymentLoading => 'आपका भुगतान जाँचा जा रहा है…';

  @override
  String get paymentLoadErrorTitle => 'हम यह भुगतान जाँच नहीं पाए।';

  @override
  String get paymentLoadErrorBody => 'आपके डायमंड सुरक्षित हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get endedCallEnded => 'कॉल खत्म हुई';

  @override
  String get endedDuration => 'अवधि';

  @override
  String get endedSpent => 'खर्च';

  @override
  String get endedGrossEarned => 'कुल कमाई';

  @override
  String endedCommission(int percent) {
    return 'कमीशन ($percent%)';
  }

  @override
  String get endedNetCredited => 'शुद्ध जमा';

  @override
  String get endedHowWasCall => 'आपकी कॉल कैसी रही?';

  @override
  String get endedTagFriendly => 'दोस्ताना';

  @override
  String get endedTagGreatVoice => 'शानदार आवाज़';

  @override
  String get endedTagPolite => 'विनम्र';

  @override
  String get endedCommentPlaceholder => 'टिप्पणी जोड़ें (वैकल्पिक)';

  @override
  String get endedAddFriend => 'दोस्त बनाएँ';

  @override
  String get endedAddedFriend => 'दोस्त बन गए';

  @override
  String get endedAddToFavorites => 'पसंदीदा में जोड़ें';

  @override
  String get endedInFavorites => 'पसंदीदा में है';

  @override
  String get endedWantToReport => 'कुछ रिपोर्ट करना चाहते हैं?';

  @override
  String get endedReport => 'रिपोर्ट करें';

  @override
  String get endedSubmit => 'सबमिट करें';

  @override
  String get endedSkip => 'छोड़ें';

  @override
  String get endedDone => 'हो गया';

  @override
  String get endedOfflineBanner => 'आप ऑफ़लाइन हैं। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get endedErrorBanner => 'हम आपकी रेटिंग नहीं भेज पाए। फिर से कोशिश करें।';

  @override
  String get endedClose => 'बंद करें';

  @override
  String get endedRetry => 'फिर से कोशिश करें';

  @override
  String get endedLoading => 'आपकी कॉल का सारांश लोड हो रहा है…';

  @override
  String get endedLoadErrorTitle => 'हम यह कॉल लोड नहीं कर पाए।';

  @override
  String get endedLoadErrorBody => 'फिर से कोशिश करें या ऐप पर वापस जाएँ।';

  @override
  String endedStarLabel(int stars) {
    String _temp0 = intl.Intl.pluralLogic(stars, locale: localeName, other: '$stars स्टार', one: '1 स्टार');
    return '$_temp0';
  }

  @override
  String get storeTabTitle => 'वॉलेट';

  @override
  String get storePushedTitle => 'रिचार्ज';

  @override
  String get storeBalanceLabel => 'आपका बैलेंस';

  @override
  String get storeHistory => 'हिस्ट्री';

  @override
  String get storeChooseBundle => 'बंडल चुनें';

  @override
  String get storeStarter => 'स्टार्टर';

  @override
  String storeBonusPercent(int percent) {
    return '+$percent% बोनस';
  }

  @override
  String get storeVip => 'VIP';

  @override
  String get storeSecurityNotice => 'भुगतान Razorpay के ज़रिए सुरक्षित रूप से किए जाते हैं।';

  @override
  String get storeNegativeBalance => 'रिफ़ंड की वजह से आपका बैलेंस शून्य से कम है। जारी रखने के लिए डायमंड जोड़ें।';

  @override
  String get storeOffline => 'आप ऑफ़लाइन हैं। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get storeFailedTitle => 'हम कीमतें लोड नहीं कर पाए।';

  @override
  String get storeFailedBody => 'फिर से कोशिश करें।';

  @override
  String get storeRetry => 'फिर से कोशिश करें';

  @override
  String get storeProcessing => 'प्रोसेस हो रहा है…';

  @override
  String get storePurchaseFailed => 'वह खरीदारी नहीं हो पाई। फिर से कोशिश करें।';

  @override
  String storeBundleLabel(String diamonds, String price) {
    return '$price में $diamonds डायमंड';
  }

  @override
  String get storeLoading => 'कीमतें लोड हो रही हैं…';

  @override
  String get txTitle => 'लेन-देन हिस्ट्री';

  @override
  String get txExport => 'मेरी रसीदें ईमेल करें';

  @override
  String get txExported => 'रसीदें आपके ईमेल पर भेज दी गईं';

  @override
  String get txExportFailed => 'हम आपकी रसीदें नहीं भेज पाए। फिर से कोशिश करें।';

  @override
  String get txTabAll => 'सभी';

  @override
  String get txTabPurchases => 'खरीदारी';

  @override
  String get txFilterAllTypes => 'सभी प्रकार';

  @override
  String get txFilterRecharges => 'रिचार्ज';

  @override
  String get txFilterCalls => 'कॉल';

  @override
  String get txFilterChat => 'चैट';

  @override
  String get txFilterAll => 'सभी';

  @override
  String get txStatusSuccess => 'सफल';

  @override
  String get txStatusPending => 'बाकी';

  @override
  String get txStatusFailed => 'विफल';

  @override
  String get txRecharge => 'रिचार्ज';

  @override
  String txCallWith(String name) {
    return '$name के साथ कॉल';
  }

  @override
  String txChatWith(String name) {
    return '$name के साथ चैट';
  }

  @override
  String txMinutes(String duration) {
    return '$duration मिनट';
  }

  @override
  String txMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count मैसेज', one: '1 मैसेज');
    return '$_temp0';
  }

  @override
  String get txDiamonds => 'डायमंड';

  @override
  String get txEmptyTitle => 'अभी तक कोई लेन-देन नहीं।';

  @override
  String get txEmptyBody => 'रिचार्ज, कॉल और चैट यहाँ दिखेंगे।';

  @override
  String get txErrorTitle => 'हम आपकी हिस्ट्री लोड नहीं कर पाए।';

  @override
  String get txErrorBody => 'थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get txRetry => 'फिर से कोशिश करें';

  @override
  String get txLoading => 'आपके लेन-देन लोड हो रहे हैं…';

  @override
  String get txLoadingMore => 'और लोड हो रहा है…';

  @override
  String get txClose => 'बंद करें';

  @override
  String get txReceipt => 'रसीद';

  @override
  String get txPaymentPending => 'भुगतान बाकी है';

  @override
  String get txCallDetails => 'कॉल का विवरण';

  @override
  String get txBundle => 'बंडल';

  @override
  String txBundleBonus(String diamonds, String bonus) {
    return '$diamonds + $bonus बोनस';
  }

  @override
  String get txAmountPaid => 'भुगतान की गई राशि';

  @override
  String get txPaymentMethod => 'भुगतान का तरीका';

  @override
  String get txStatus => 'स्थिति';

  @override
  String get txOrderId => 'ऑर्डर ID';

  @override
  String get txInvoice => 'इनवॉइस';

  @override
  String get txDownloadPdf => 'PDF डाउनलोड करें';

  @override
  String get txPaymentIssue => 'भुगतान में समस्या?';

  @override
  String get txCheckStatus => 'स्थिति देखें';

  @override
  String get txHost => 'होस्ट';

  @override
  String get txType => 'प्रकार';

  @override
  String get txVideoCall => 'वीडियो कॉल';

  @override
  String get txVoiceCall => 'वॉइस कॉल';

  @override
  String get txDuration => 'अवधि';

  @override
  String get txRate => 'दर';

  @override
  String txRateValue(String rate) {
    return '$rate / मिनट';
  }

  @override
  String get txCharged => 'चार्ज किया गया';

  @override
  String get txChargeNote => 'चार्ज की शिकायत करने का विकल्प बाद में आएगा।';

  @override
  String txRowLabel(String title, String amount, String time) {
    return '$title, $amount डायमंड, $time';
  }

  @override
  String get lowBalanceRunningLow => 'डायमंड कम हो रहे हैं।';

  @override
  String get lowBalanceAdd => 'जोड़ें';

  @override
  String lowBalanceGrace(String time) {
    return 'बैलेंस 0 है। अगर आप डायमंड नहीं जोड़ते, तो आपकी कॉल $time में खत्म हो जाएगी।';
  }

  @override
  String get lowBalanceTitle => 'बात जारी रखने के लिए डायमंड जोड़ें';

  @override
  String lowBalanceMinutesLeft(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'आपके पास लगभग $minutes मिनट बचे हैं।',
      one: 'आपके पास लगभग 1 मिनट बचा है।',
      zero: 'आपके पास एक मिनट से कम बचा है।',
    );
    return '$_temp0';
  }

  @override
  String get lowBalanceFailed => 'यह भुगतान नहीं हो पाया। फिर से कोशिश करें।';

  @override
  String get lowBalanceSeeAll => 'सभी बंडल देखें';

  @override
  String lowBalanceAdded(String diamonds) {
    return '+$diamonds डायमंड जोड़े गए';
  }

  @override
  String get inCallSafety => 'सुरक्षा';

  @override
  String get inCallStopVideo => 'वीडियो बंद करें';

  @override
  String get inCallStartVideo => 'वीडियो चालू करें';

  @override
  String get inCallChat => 'चैट';

  @override
  String get inCallFlip => 'पलटें';

  @override
  String get inCallSpeaker => 'स्पीकर';

  @override
  String inCallRemoteCameraOff(String name) {
    return '$name ने कैमरा बंद कर दिया';
  }

  @override
  String get inCallWeakTitle => 'आपका कनेक्शन कमज़ोर है। वीडियो कुछ पल के लिए रुक सकता है।';

  @override
  String get inCallWeakOk => 'ठीक है';

  @override
  String inCallRecording(String name) {
    return 'स्क्रीन रिकॉर्डिंग चालू है। कृपया $name की निजता का सम्मान करें।';
  }

  @override
  String inCallOwnFaceHidden(String name) {
    return 'हमें आपका चेहरा नहीं दिख रहा। जब तक आप वापस नज़र नहीं आते, $name को धुंधला वीडियो दिखेगा।';
  }

  @override
  String inCallFaceHiddenTitle(String name) {
    return '$name का चेहरा नहीं दिख रहा';
  }

  @override
  String inCallFaceHiddenBody(String name) {
    return 'जब तक $name वापस नज़र नहीं आते, वीडियो धुंधला रहेगा।';
  }

  @override
  String get inCallStaySafe => 'सुरक्षित रहें';

  @override
  String get inCallReportBlock => 'रिपोर्ट या ब्लॉक करें';

  @override
  String get inCallSafetyTips => 'सुरक्षा टिप्स';

  @override
  String inCallChatWith(String name) {
    return '$name से चैट';
  }

  @override
  String get inCallTypeMessage => 'मैसेज लिखें';

  @override
  String get inCallSend => 'भेजें';

  @override
  String get inCallClose => 'बंद करें';

  @override
  String inCallHostMuted(String name) {
    return '$name ने अपना माइक म्यूट किया';
  }

  @override
  String get inCallBluetooth => 'ब्लूटूथ हेडसेट';

  @override
  String get inCallBrand => 'Dilki';

  @override
  String get inCallEnding => 'कॉल खत्म की जा रही है…';

  @override
  String inCallGrace(String time) {
    return 'अगर आप डायमंड नहीं जोड़ते, तो आपकी कॉल $time में खत्म हो जाएगी।';
  }

  @override
  String get hostProfileTitle => 'मेरी प्रोफ़ाइल';

  @override
  String get hostProfileSave => 'सेव करें';

  @override
  String get hostProfileSaved => 'सेव हो गया';

  @override
  String get hostProfileSaveError => 'हम आपके बदलाव सेव नहीं कर पाए। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get hostProfileGreeting => 'अभिवादन';

  @override
  String get hostProfileGreetingHint => 'कॉल करने वालों को नमस्ते कहें';

  @override
  String get hostProfileLimit => 'यही सीमा है';

  @override
  String get hostProfileLanguages => 'भाषाएँ';

  @override
  String get hostProfileEdit => 'बदलें';

  @override
  String get hostProfileAddCover => 'कवर फ़ोटो जोड़ें';

  @override
  String get hostProfileChange => 'बदलें';

  @override
  String hostProfileUploading(int percent) {
    return 'अपलोड हो रहा है… $percent%';
  }

  @override
  String get hostProfileUnderReview => 'समीक्षा में';

  @override
  String get hostProfileCoverRejected => 'इस फ़ोटो का इस्तेमाल नहीं हो सकता।';

  @override
  String get hostProfileCoverRejectedHint => 'कोई दूसरी आज़माएँ।';

  @override
  String get hostProfileAccountSettings => 'अकाउंट सेटिंग्स';

  @override
  String get hostProfileSwitchUser => 'यूज़र व्यू पर जाएँ';

  @override
  String get hostProfileUnsavedTitle => 'अपने बदलाव सेव करें?';

  @override
  String get hostProfileUnsavedBody => 'आपने अपनी प्रोफ़ाइल बदली है। जाने से पहले सेव करें?';

  @override
  String get hostProfileDiscard => 'छोड़ दें';

  @override
  String get hostProfileLoadError => 'हम आपकी प्रोफ़ाइल लोड नहीं कर पाए।';

  @override
  String get hostProfileRetry => 'फिर से कोशिश करें';

  @override
  String get blockedTitle => 'ब्लॉक किए गए यूज़र';

  @override
  String blockedSince(String date) {
    return '$date को ब्लॉक किया';
  }

  @override
  String get blockedUnblock => 'अनब्लॉक करें';

  @override
  String blockedUnblockLabel(String name) {
    return '$name को अनब्लॉक करें';
  }

  @override
  String get blockedNote => 'ब्लॉक किए गए लोग आपको कॉल या मैसेज नहीं कर सकते, और वे आपको ऐप में नहीं दिखेंगे।';

  @override
  String get blockedEmptyTitle => 'आपने किसी को ब्लॉक नहीं किया है।';

  @override
  String get blockedEmptyBody => 'आप जिन्हें ब्लॉक करेंगे, वे यहाँ दिखेंगे।';

  @override
  String get blockedErrorTitle => 'हम यह सूची लोड नहीं कर पाए।';

  @override
  String get blockedErrorBody => 'थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get blockedOfflineTitle => 'आप ऑफ़लाइन हैं।';

  @override
  String get blockedOfflineBody => 'आपने किसे ब्लॉक किया है, यह देखने के लिए इंटरनेट से कनेक्ट करें।';

  @override
  String get blockedRetry => 'फिर से कोशिश करें';

  @override
  String get blockedLoading => 'ब्लॉक किए गए यूज़र लोड हो रहे हैं';

  @override
  String blockedConfirmTitle(String name) {
    return '$name को अनब्लॉक करें?';
  }

  @override
  String get blockedConfirmBody => 'वे फिर से आपकी प्रोफ़ाइल देख पाएँगे, आपको कॉल और मैसेज कर पाएँगे।';

  @override
  String get blockedCancel => 'रद्द करें';

  @override
  String blockedDone(String name) {
    return '$name अनब्लॉक हो गए';
  }

  @override
  String blockedFailed(String name) {
    return '$name को अनब्लॉक नहीं कर पाए। फिर से कोशिश करें।';
  }

  @override
  String blockedFailedOffline(String name) {
    return 'आप ऑफ़लाइन हैं। $name को अनब्लॉक करने के लिए कनेक्ट करें।';
  }

  @override
  String get safetyTitle => 'सुरक्षा केंद्र';

  @override
  String get safetyHeroTitle => 'आपकी सुरक्षा सबसे पहले';

  @override
  String get safetyHeroBody => 'टिप्स, टूल और कुछ गलत होने पर मदद।';

  @override
  String get safetyTipsLabel => 'सुरक्षा टिप्स';

  @override
  String get safetyTipPrivateTitle => 'निजी जानकारी गुप्त रखें';

  @override
  String get safetyTipPrivateBody => 'अपना फ़ोन नंबर, पता, OTP या बैंक की जानकारी कभी शेयर न करें।';

  @override
  String get safetyTipMoneyTitle => 'कभी पैसे न भेजें';

  @override
  String get safetyTipMoneyBody => 'Dilki का स्टाफ़ और होस्ट आपसे कभी पैसे या गिफ़्ट कार्ड नहीं माँगेंगे।';

  @override
  String get safetyTipStayTitle => 'Dilki पर ही रहें';

  @override
  String get safetyTipStayBody => 'दूसरे ऐप पर न जाएँ। हम आपकी सुरक्षा सिर्फ़ यहीं कर सकते हैं।';

  @override
  String get safetyTipScamsTitle => 'धोखाधड़ी पहचानें';

  @override
  String get safetyTipScamsBody => 'लिंक, जल्दबाज़ी वाले अनुरोधों या बहुत अच्छे लगने वाले ऑफ़र से सावधान रहें।';

  @override
  String get safetyProtectLabel => 'हम आपकी सुरक्षा कैसे करते हैं';

  @override
  String get safetyProtectVerifiedTitle => 'वेरिफ़ाइड होस्ट';

  @override
  String get safetyProtectVerifiedBody => 'हर होस्ट कॉल लेने से पहले वीडियो जाँच पास करता है।';

  @override
  String get safetyProtectContactTitle => 'संपर्क जानकारी छिपी रहती है';

  @override
  String get safetyProtectContactBody => 'चैट में फ़ोन नंबर और ईमेल अपने आप छिप जाते हैं।';

  @override
  String get safetyProtectModeratedTitle => 'कॉल की निगरानी होती है';

  @override
  String get safetyProtectModeratedBody => 'जो कॉल हमारे नियम तोड़ती हैं, उन्हें हम धुंधला करके खत्म कर देते हैं।';

  @override
  String get safetyReportLabel => 'रिपोर्ट और ब्लॉक';

  @override
  String get safetyHowToReport => 'किसी को रिपोर्ट कैसे करें';

  @override
  String get safetyBlockedUsers => 'ब्लॉक किए गए यूज़र';

  @override
  String get safetyGuidelines => 'कम्युनिटी दिशानिर्देश';

  @override
  String safetyEmergencyLabel(String region) {
    return 'आपातकालीन मदद ($region)';
  }

  @override
  String safetyCallHelpline(String label, String number) {
    return '$label को कॉल करें, $number';
  }

  @override
  String get safetyAdultsOnly => 'Dilki सिर्फ़ 18+ वयस्कों के लिए है।';

  @override
  String get safetyHelplinesLoading => 'हेल्पलाइन लोड हो रही हैं';

  @override
  String get safetyHelplinesError => 'हम हेल्पलाइन लोड नहीं कर पाए।';

  @override
  String get safetyHelplinesOffline => 'आप ऑफ़लाइन हैं। हेल्पलाइन लोड करने के लिए कनेक्ट करें।';

  @override
  String get safetyRetry => 'फिर से कोशिश करें';

  @override
  String get safetyReportEmergency => 'आपात स्थिति की रिपोर्ट करें';

  @override
  String get safetyDangerTitle => 'क्या आप अभी खतरे में हैं?';

  @override
  String safetyDangerBody(String number) {
    return 'पहले $number पर कॉल करें। फिर हमें बताएँ कि क्या हुआ, हमारी सुरक्षा टीम तुरंत कार्रवाई करेगी।';
  }

  @override
  String get safetyDangerBodyNoNumber =>
      'पहले अपने स्थानीय आपातकालीन नंबर पर कॉल करें। फिर हमें बताएँ कि क्या हुआ, हमारी सुरक्षा टीम तुरंत कार्रवाई करेगी।';

  @override
  String safetyCallNumber(String number) {
    return '$number पर कॉल करें';
  }

  @override
  String get safetyReportToDilki => 'Dilki को रिपोर्ट करें';

  @override
  String get safetyCancel => 'रद्द करें';

  @override
  String get safetyEmergencyLabelPlain => 'आपातकालीन मदद';

  @override
  String safetyAdultsOnlyWithNote(String note) {
    return 'Dilki सिर्फ़ 18+ वयस्कों के लिए है। $note';
  }

  @override
  String get notifPrefsTitle => 'नोटिफ़िकेशन';

  @override
  String get notifPrefsOsOff => 'इस फ़ोन पर Dilki के नोटिफ़िकेशन बंद हैं।';

  @override
  String get notifPrefsOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get notifPrefsOffline => 'आप ऑफ़लाइन हैं। अभी बदलाव सेव नहीं हो सकते।';

  @override
  String get notifPrefsGroupFavourites => 'पसंदीदा होस्ट';

  @override
  String get notifPrefsGroupHost => 'होस्ट अलर्ट';

  @override
  String get notifPrefsGroupOther => 'अन्य';

  @override
  String get notifPrefsPresence => 'ऑनलाइन अलर्ट';

  @override
  String get notifPrefsPresenceSub => 'जब कोई पसंदीदा होस्ट ऑनलाइन आए';

  @override
  String get notifPrefsIncomingCalls => 'आने वाली कॉल';

  @override
  String get notifPrefsChatMessages => 'चैट मैसेज';

  @override
  String get notifPrefsChatRequests => 'चैट अनुरोध';

  @override
  String get notifPrefsPayoutsKyc => 'पेआउट और KYC';

  @override
  String get notifPrefsOffers => 'ऑफ़र और प्रमोशन';

  @override
  String get notifPrefsPayments => 'भुगतान और वॉलेट';

  @override
  String get notifPrefsAccountSafety => 'अकाउंट और सुरक्षा';

  @override
  String get notifPrefsLockOnline => 'ऑनलाइन रहते हुए इसे बंद नहीं किया जा सकता';

  @override
  String get notifPrefsLockSecurity => 'आपकी सुरक्षा के लिए हमेशा चालू';

  @override
  String get notifPrefsLocked => 'लॉक है';

  @override
  String get notifPrefsSaving => 'सेव हो रहा है';

  @override
  String get notifPrefsFreqAll => 'सभी अलर्ट';

  @override
  String get notifPrefsFreqDaily => 'दिन में अधिकतम 1';

  @override
  String get notifPrefsQuietSection => 'शांत समय';

  @override
  String get notifPrefsQuietRow => 'शांत समय';

  @override
  String notifPrefsQuietOn(String from, String to) {
    return '$from – $to · ऑनलाइन अलर्ट और प्रमोशन';
  }

  @override
  String get notifPrefsQuietOff => 'बंद';

  @override
  String get notifPrefsQuietTitle => 'शांत समय';

  @override
  String get notifPrefsQuietBody => 'इन घंटों में ऑनलाइन या प्रमोशन अलर्ट नहीं आएँगे।';

  @override
  String get notifPrefsQuietFrom => 'से';

  @override
  String get notifPrefsQuietTo => 'तक';

  @override
  String get notifPrefsQuietPick => 'चुनें';

  @override
  String get notifPrefsQuietSave => 'सेव करें';

  @override
  String get notifPrefsQuietTurnOff => 'शांत समय बंद करें';

  @override
  String get notifPrefsQuietSameTime => 'खत्म होने का अलग समय चुनें।';

  @override
  String get notifPrefsQuietDone => 'हो गया';

  @override
  String get notifPrefsQuietHour => 'घंटा';

  @override
  String get notifPrefsQuietMinute => 'मिनट';

  @override
  String get notifPrefsSaveFailed => 'सेव नहीं हो पाया। फिर से कोशिश करें।';

  @override
  String get notifPrefsLoading => 'नोटिफ़िकेशन सेटिंग्स लोड हो रही हैं';

  @override
  String get notifPrefsErrorTitle => 'हम आपकी सेटिंग्स लोड नहीं कर पाए।';

  @override
  String get notifPrefsErrorBody => 'थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get notifPrefsOfflineTitle => 'आप ऑफ़लाइन हैं।';

  @override
  String get notifPrefsOfflineBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get notifPrefsRetry => 'फिर से कोशिश करें';

  @override
  String get aboutTitle => 'Dilki के बारे में';

  @override
  String get aboutAppName => 'Dilki';

  @override
  String aboutVersion(String version) {
    return 'वर्ज़न $version';
  }

  @override
  String aboutVersionBuild(String version, String build) {
    return 'वर्ज़न $version (बिल्ड $build)';
  }

  @override
  String get aboutCheckUpdate => 'अपडेट देखें';

  @override
  String get aboutChecking => 'अपडेट देखे जा रहे हैं';

  @override
  String aboutUpdateAvailable(String version) {
    return 'अपडेट उपलब्ध है · $version';
  }

  @override
  String get aboutLatest => 'आप सबसे नए वर्ज़न पर हैं';

  @override
  String get aboutCheckFailed => 'अपडेट नहीं देख पाए। फिर से कोशिश करें।';

  @override
  String get aboutSectionLegal => 'कानूनी';

  @override
  String get aboutSectionMore => 'और';

  @override
  String get aboutSectionCompany => 'कंपनी';

  @override
  String get aboutLicences => 'ओपन-सोर्स लाइसेंस';

  @override
  String get aboutRate => 'Dilki को रेटिंग दें';

  @override
  String get aboutCopyDiagnostic => 'डायग्नोस्टिक ID कॉपी करें';

  @override
  String get aboutDiagnosticCopied => 'डायग्नोस्टिक ID कॉपी हो गई';

  @override
  String get aboutDiagnosticFailed => 'डायग्नोस्टिक ID कॉपी नहीं हो पाई।';

  @override
  String get aboutCompany => 'कंपनी';

  @override
  String get aboutGrievance => 'शिकायत अधिकारी';

  @override
  String get aboutSupport => 'सपोर्ट';

  @override
  String get aboutLoading => 'ऐप की जानकारी लोड हो रही है';

  @override
  String get aboutErrorTitle => 'हम यह पेज लोड नहीं कर पाए।';

  @override
  String get aboutErrorBody => 'थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get aboutOfflineTitle => 'आप ऑफ़लाइन हैं।';

  @override
  String get aboutOfflineBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get aboutRetry => 'फिर से कोशिश करें';

  @override
  String get helpTitle => 'मदद और सपोर्ट';

  @override
  String get helpSearchHint => 'मदद के लेख खोजें';

  @override
  String get helpBrowse => 'विषय के अनुसार देखें';

  @override
  String get helpTopQuestions => 'मुख्य सवाल';

  @override
  String helpResults(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '\"$query\" के लिए $count नतीजे',
      one: '\"$query\" के लिए 1 नतीजा',
    );
    return '$_temp0';
  }

  @override
  String get helpNoResultsTitle => 'कोई लेख नहीं मिला।';

  @override
  String get helpNoResultsBody => 'दूसरे शब्द आज़माएँ, या सपोर्ट से संपर्क करें।';

  @override
  String get helpWasHelpful => 'क्या इससे मदद मिली?';

  @override
  String get helpYes => 'हाँ';

  @override
  String get helpNo => 'नहीं';

  @override
  String get helpThanks => 'आपकी राय के लिए धन्यवाद';

  @override
  String get helpContact => 'सपोर्ट से संपर्क करें';

  @override
  String get helpOfflineCached => 'आप ऑफ़लाइन हैं। सेव किए गए लेख दिखाए जा रहे हैं।';

  @override
  String get helpLoading => 'मदद के लेख लोड हो रहे हैं';

  @override
  String get helpErrorTitle => 'हम मदद के लेख लोड नहीं कर पाए।';

  @override
  String get helpErrorBody => 'थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get helpOfflineTitle => 'आप ऑफ़लाइन हैं।';

  @override
  String get helpOfflineBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get helpRetry => 'फिर से कोशिश करें';

  @override
  String get hostWalletTitle => 'कमाई';

  @override
  String get hostWalletAvailable => 'निकालने के लिए उपलब्ध';

  @override
  String hostWalletEstimate(String amount) {
    return '≈ $amount अनुमानित';
  }

  @override
  String hostWalletAvailableLabel(String amount) {
    return 'निकालने के लिए उपलब्ध: $amount डायमंड';
  }

  @override
  String get hostWalletKycVerified => 'KYC वेरिफ़ाइड';

  @override
  String get hostWalletKycPending => 'KYC बाकी';

  @override
  String get hostWalletKycActionNeeded => 'KYC पर कार्रवाई ज़रूरी';

  @override
  String get hostWalletLifetime => 'अब तक की कमाई';

  @override
  String get hostWalletCommission => 'कमीशन';

  @override
  String hostWalletPercent(int percent) {
    return '$percent%';
  }

  @override
  String get hostWalletCommissionInfo => 'कमाई कैसे होती है';

  @override
  String get hostWalletPending => 'बाकी पेआउट';

  @override
  String get hostWalletHistory => 'निकासी हिस्ट्री';

  @override
  String get hostWalletMethod => 'पेआउट का तरीका';

  @override
  String get hostWalletMethodAdd => 'जोड़ें';

  @override
  String hostWalletMethodMasked(String type, String last4) {
    return '$type ••• $last4';
  }

  @override
  String get hostWalletTypeUpi => 'UPI';

  @override
  String get hostWalletTypeBank => 'बैंक';

  @override
  String get hostWalletTypePaypal => 'PayPal';

  @override
  String get hostWalletTypeLocalWallet => 'वॉलेट';

  @override
  String get hostWalletKycRow => 'KYC स्थिति';

  @override
  String get hostWalletKycValueVerified => 'वेरिफ़ाइड';

  @override
  String get hostWalletKycValuePending => 'जाँच जारी';

  @override
  String get hostWalletKycValueActionNeeded => 'कार्रवाई ज़रूरी';

  @override
  String get hostWalletCashOut => 'कैश आउट का अनुरोध करें';

  @override
  String get hostWalletAddMethod => 'पेआउट तरीका जोड़ें';

  @override
  String get hostWalletKycNote => 'पैसे निकालने के लिए KYC पूरा करें।';

  @override
  String hostWalletMinimumNote(String amount) {
    return 'कम से कम $amount डायमंड निकालने होंगे।';
  }

  @override
  String get hostWalletOffline => 'आप ऑफ़लाइन हैं। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get hostWalletLoading => 'आपकी कमाई लोड हो रही है';

  @override
  String get hostWalletFailedTitle => 'हम आपकी कमाई लोड नहीं कर सके।';

  @override
  String get hostWalletFailedBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get hostWalletRetry => 'फिर से कोशिश करें';

  @override
  String get hostWalletSheetTitle => 'कमाई कैसे होती है';

  @override
  String hostWalletSheetBody(int keep, int fee) {
    return 'कॉलर जितना खर्च करते हैं, उसका $keep% आपको मिलता है। ऐप, पेमेंट और सुरक्षा चलाने के लिए Dilki $fee% रखता है।';
  }

  @override
  String get hostWalletSheetSpends => 'कॉलर का खर्च';

  @override
  String hostWalletSheetCommission(int percent) {
    return 'कमीशन ($percent%)';
  }

  @override
  String get hostWalletSheetEarn => 'आपकी कमाई';

  @override
  String hostWalletSheetMinus(String amount) {
    return '−$amount';
  }

  @override
  String get payoutSetupTitle => 'पेआउट तरीका';

  @override
  String get payoutSetupQuestion => 'हम आपके पैसे कहाँ भेजें?';

  @override
  String get payoutSetupUpi => 'UPI';

  @override
  String get payoutSetupUpiDescription => 'किसी भी UPI ID पर तुरंत';

  @override
  String get payoutSetupBank => 'बैंक ट्रांसफ़र';

  @override
  String get payoutSetupBankDescription => 'IFSC + खाता नंबर';

  @override
  String get payoutSetupPaypal => 'PayPal';

  @override
  String get payoutSetupPaypalDescription => 'भारत से बाहर के होस्ट के लिए';

  @override
  String get payoutSetupLocalWallet => 'लोकल वॉलेट';

  @override
  String get payoutSetupLocalWalletDescription => 'Paytm, PhonePe और अन्य';

  @override
  String get payoutSetupContinue => 'आगे बढ़ें';

  @override
  String get payoutSetupUnavailable => 'यह पेआउट तरीका अभी उपलब्ध नहीं है।';

  @override
  String payoutSetupCooldown(String changed, String after) {
    return 'आपने $changed को पेआउट विवरण बदला था। आप $after से फिर पैसे निकाल सकते हैं।';
  }

  @override
  String get payoutSetupCooldownToast => 'आपने हाल ही में पेआउट विवरण बदला है। बाद में फिर कोशिश करें।';

  @override
  String get payoutSetupUpiTitle => 'UPI विवरण';

  @override
  String get payoutSetupBankTitle => 'बैंक ट्रांसफ़र विवरण';

  @override
  String get payoutSetupNameLabel => 'खाताधारक का नाम';

  @override
  String get payoutSetupUpiLabel => 'UPI ID';

  @override
  String get payoutSetupUpiHint => 'name@bank';

  @override
  String get payoutSetupAccountLabel => 'खाता नंबर';

  @override
  String payoutSetupAccountMasked(String last4) {
    return '$last4 पर खत्म होने वाला खाता नंबर';
  }

  @override
  String get payoutSetupIfscLabel => 'IFSC कोड';

  @override
  String get payoutSetupPanLabel => 'PAN';

  @override
  String get payoutSetupNameError => 'अपने खाते पर लिखा नाम डालें।';

  @override
  String get payoutSetupUpiError => 'name@bank जैसी UPI ID डालें।';

  @override
  String get payoutSetupAccountError => 'सही खाता नंबर डालें, 9 से 18 अंक।';

  @override
  String get payoutSetupIfscError => '11 अक्षरों का सही IFSC डालें, जैसे HDFC0001234।';

  @override
  String get payoutSetupPanError => '10 अक्षरों का सही PAN डालें, जैसे ABCDE1234F।';

  @override
  String get payoutSetupNote => 'आपकी जानकारी एन्क्रिप्ट की जाती है। हम जाँचते हैं कि नाम आपके PAN से मेल खाता हो।';

  @override
  String get payoutSetupSubmit => 'सबमिट करें';

  @override
  String get payoutSetupSaveFailed => 'हम आपका पेआउट तरीका सेव नहीं कर सके। फिर से कोशिश करें।';

  @override
  String get payoutSetupOffline => 'आप ऑफ़लाइन हैं। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get payoutSetupLoading => 'आपका पेआउट तरीका लोड हो रहा है';

  @override
  String get payoutSetupFailedTitle => 'हम आपका पेआउट तरीका लोड नहीं कर सके।';

  @override
  String get payoutSetupFailedBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get payoutSetupRetry => 'फिर से कोशिश करें';

  @override
  String get kycTitle => 'KYC स्थिति';

  @override
  String get kycStepIdentity => 'पहचान';

  @override
  String get kycStepPayout => 'बैंक / UPI';

  @override
  String get kycStepReview => 'समीक्षा';

  @override
  String kycStepState(String step, int number, String state) {
    return '$step, 3 में से चरण $number, $state';
  }

  @override
  String get kycStepTodo => 'शुरू नहीं हुआ';

  @override
  String get kycStepCurrent => 'चल रहा है';

  @override
  String get kycStepDone => 'पूरा';

  @override
  String get kycStepFailed => 'विफल';

  @override
  String get kycPillNotStarted => 'शुरू नहीं हुआ';

  @override
  String get kycPillInReview => 'समीक्षा में';

  @override
  String get kycPillVerified => 'वेरिफ़ाइड';

  @override
  String get kycPillRejected => 'अस्वीकृत';

  @override
  String get kycNotStartedTitle => 'पैसे पाने के लिए वेरिफ़ाई करें';

  @override
  String get kycNotStartedBody => 'अपना पैन और भुगतान विवरण जोड़ें, फिर समीक्षा के लिए पहचान दस्तावेज़ अपलोड करें।';

  @override
  String get kycInReviewTitle => 'हम आपके विवरण की जाँच कर रहे हैं';

  @override
  String get kycInReviewBody => 'हमारी समीक्षा टीम आपके विवरण की जाँच कर रही है।';

  @override
  String get kycVerifiedTitle => 'केवाईसी सत्यापित';

  @override
  String get kycVerifiedBody => 'आपकी पहचान का विवरण स्वीकृत हो गया है।';

  @override
  String get kycManualTitle => 'हमारी टीम इसकी समीक्षा करेगी';

  @override
  String get kycManualBody =>
      'व्यक्ति पहचान दस्तावेज़ और भुगतान विवरण की समीक्षा करेगा। बैंक या PAN के स्वचालित सत्यापन का दावा नहीं है।';

  @override
  String get kycRejectedNameTitle => 'नाम मेल नहीं खाते';

  @override
  String get kycRejectedNameBody => 'आपके बैंक खाते का नाम आपके PAN के नाम से मेल खाना चाहिए।';

  @override
  String get kycRejectedPanTitle => 'हम आपका PAN वेरिफ़ाई नहीं कर सके';

  @override
  String get kycRejectedPanBody => 'PAN अमान्य या निष्क्रिय है। इसे जाँचें और फिर से कोशिश करें।';

  @override
  String get kycRejectedBankTitle => 'हम आपका खाता जाँच नहीं सके';

  @override
  String get kycRejectedBankBody => 'आपके खाते में टेस्ट जमा विफल रहा। खाता नंबर और IFSC जाँचें।';

  @override
  String get kycRejectedDocumentTitle => 'अपना दस्तावेज़ अपडेट करें';

  @override
  String get kycRejectedDocumentBody => 'दस्तावेज़ की फ़ोटो स्पष्ट नहीं है। साफ़ और पूरी तस्वीर अपलोड करें।';

  @override
  String get kycRejectedAgeTitle => 'आपकी उम्र 18 या उससे ज़्यादा होनी चाहिए';

  @override
  String get kycRejectedAgeBody => 'होस्ट वयस्क होने चाहिए। अगर यह गलती है तो सपोर्ट से संपर्क करें।';

  @override
  String get kycDetails => 'आपका विवरण';

  @override
  String get kycDetailPan => 'PAN';

  @override
  String get kycDetailName => 'नाम';

  @override
  String get kycDetailPayout => 'पेआउट';

  @override
  String get kycTimeline => 'टाइमलाइन';

  @override
  String get kycEventSubmitted => 'विवरण सबमिट किया गया';

  @override
  String get kycEventPanVerified => 'PAN वेरिफ़ाइड';

  @override
  String get kycEventBankCheck => 'बैंक जाँच';

  @override
  String get kycEventApproved => 'मंज़ूर';

  @override
  String get kycEventInReview => 'समीक्षा में';

  @override
  String get kycEventNow => 'अभी';

  @override
  String get kycComplete => 'KYC पूरा करें';

  @override
  String get kycReupload => 'विवरण फिर से अपलोड करें';

  @override
  String get kycCashOut => 'कैश आउट का अनुरोध करें';

  @override
  String get kycContactSupport => 'सपोर्ट से संपर्क करें';

  @override
  String get kycActionFailed => 'हम आगे नहीं बढ़ सके। फिर से कोशिश करें।';

  @override
  String get kycDocumentUnavailable => 'हम कैमरा नहीं खोल सके। सेटिंग्स में कैमरा की अनुमति दें, फिर कोशिश करें।';

  @override
  String get kycOffline => 'आप ऑफ़लाइन हैं। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get kycLoading => 'आपकी KYC स्थिति लोड हो रही है';

  @override
  String get kycFailedTitle => 'हम आपकी KYC स्थिति लोड नहीं कर सके।';

  @override
  String get kycFailedBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get kycRetry => 'फिर से कोशिश करें';

  @override
  String get withdrawTitle => 'कैश आउट';

  @override
  String get withdrawAmountLabel => 'रुपयों में राशि';

  @override
  String withdrawAvailable(String amount) {
    return '$amount उपलब्ध';
  }

  @override
  String get withdrawAmountHint => '0';

  @override
  String get withdrawAmountField => 'डायमंड में रकम';

  @override
  String get withdrawMax => 'अधिकतम';

  @override
  String get withdrawMaxLabel => 'जितना उपलब्ध है सब निकालें';

  @override
  String withdrawBelowMinimum(String amount) {
    return 'न्यूनतम निकासी $amount है।';
  }

  @override
  String withdrawAboveAvailable(String amount) {
    return 'राशि उपलब्ध कमाई $amount से अधिक है।';
  }

  @override
  String get withdrawPayoutEstimate => 'निकासी राशि';

  @override
  String get withdrawFee => 'प्लेटफ़ॉर्म फ़ीस';

  @override
  String withdrawFeeValue(String amount) {
    return '−$amount';
  }

  @override
  String get withdrawYouReceive => 'आपको मिलेगा';

  @override
  String get withdrawSentTo => 'यहाँ भेजा जाएगा';

  @override
  String withdrawDestUpi(String account) {
    return 'UPI $account';
  }

  @override
  String withdrawDestBank(String account) {
    return 'बैंक $account';
  }

  @override
  String get withdrawArrival => 'पेआउट आमतौर पर 3 से 5 कामकाजी दिनों में पहुँचता है।';

  @override
  String get withdrawConfirm => 'निकासी की पुष्टि करें';

  @override
  String get withdrawQuoteFailed => 'अनुमान नहीं मिल सका।';

  @override
  String get withdrawTryAgain => 'फिर से कोशिश करें';

  @override
  String get withdrawCheckingQuote => 'अनुमान निकाला जा रहा है';

  @override
  String get withdrawBlockedTitle => 'पैसे निकालने के लिए KYC पूरा करें';

  @override
  String get withdrawBlockedBody => 'आपकी पहचान और पेआउट विवरण वेरिफ़ाई होने के बाद निकासी शुरू होती है।';

  @override
  String get withdrawGoToKyc => 'KYC स्थिति पर जाएँ';

  @override
  String get withdrawBackToWallet => 'वॉलेट पर वापस जाएँ';

  @override
  String get withdrawRequestedTitle => 'निकासी का अनुरोध भेजा गया';

  @override
  String withdrawRequestedBody(String amount, String destination) {
    return 'हम $amount $destination पर भेजेंगे। यह आमतौर पर 3 से 5 कामकाजी दिनों में पहुँचता है।';
  }

  @override
  String get withdrawViewWithdrawal => 'निकासी देखें';

  @override
  String get withdrawLoading => 'कैश आउट लोड हो रहा है';

  @override
  String get withdrawErrorTitle => 'कैश आउट लोड नहीं हो सका';

  @override
  String get withdrawErrorBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get withdrawOffline => 'आप ऑफ़लाइन हैं। कैश आउट का अनुरोध करने के लिए कनेक्ट करें।';

  @override
  String get withdrawSubmitFailed => 'हम निकासी का अनुरोध नहीं कर सके। फिर से कोशिश करें।';

  @override
  String get reauthTitle => 'पुष्टि करें कि यह आप हैं';

  @override
  String reauthSentTo(int length, String destination) {
    return '$destination पर भेजा गया $length अंकों का कोड डालें।';
  }

  @override
  String get reauthCodeField => 'वेरिफ़िकेशन कोड';

  @override
  String reauthResendIn(String time) {
    return '$time में कोड फिर भेजें';
  }

  @override
  String get reauthResend => 'कोड फिर भेजें';

  @override
  String get reauthConfirm => 'पुष्टि करें';

  @override
  String get reauthClose => 'बंद करें';

  @override
  String reauthWrong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count कोशिशें बची हैं।',
      one: '1 कोशिश बची है।',
    );
    return 'यह कोड गलत है। $_temp0';
  }

  @override
  String get reauthWrongNoCount => 'यह कोड गलत है। फिर से कोशिश करें।';

  @override
  String get reauthExpired => 'इस कोड की समय-सीमा खत्म हो गई है। नया कोड माँगें।';

  @override
  String get reauthLocked => 'बहुत ज़्यादा कोशिशें। बाद में फिर कोशिश करें।';

  @override
  String get reauthNetwork => 'Dilki से कनेक्ट नहीं हो सका। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get reauthFailed => 'कुछ गलत हो गया। फिर से कोशिश करें।';

  @override
  String get reauthSending => 'कोड भेजा जा रहा है…';

  @override
  String get reauthSendFailed => 'हम कोड नहीं भेज सके।';

  @override
  String get reauthTryAgain => 'फिर से कोशिश करें';

  @override
  String get reauthBiometricTitle => 'फ़िंगरप्रिंट से पुष्टि करें';

  @override
  String get reauthBiometricLabel => 'फ़िंगरप्रिंट सेंसर को छुएँ';

  @override
  String get reauthUseCode => 'इसके बजाय कोड इस्तेमाल करें';

  @override
  String get wdHistoryTitle => 'निकासी';

  @override
  String wdHistoryAmount(String amount) {
    return '$amount';
  }

  @override
  String get wdHistoryPending => 'बाकी';

  @override
  String get wdHistoryProcessing => 'प्रोसेस हो रहा है';

  @override
  String get wdHistoryCompleted => 'पूरा हुआ';

  @override
  String get wdHistoryFailed => 'विफल';

  @override
  String wdHistoryRowLabel(String amount, String date, String status) {
    return '$amount, $date, $status';
  }

  @override
  String get wdHistoryEmptyTitle => 'अभी तक कोई निकासी नहीं।';

  @override
  String get wdHistoryEmptyBody => 'आपके कैश आउट अनुरोध यहाँ दिखेंगे।';

  @override
  String get wdHistoryErrorTitle => 'निकासी लोड नहीं हो सकी';

  @override
  String get wdHistoryErrorBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get wdHistoryOfflineTitle => 'आप ऑफ़लाइन हैं';

  @override
  String get wdHistoryOfflineBody => 'अपनी निकासी देखने के लिए कनेक्ट करें।';

  @override
  String get wdHistoryOffline => 'आप ऑफ़लाइन हैं। यह सूची पुरानी हो सकती है।';

  @override
  String get wdHistoryRetry => 'फिर से कोशिश करें';

  @override
  String get wdHistoryLoading => 'निकासी लोड हो रही है';

  @override
  String get wdHistoryLoadingMore => 'और निकासी लोड हो रही है';

  @override
  String get wdHistoryDetailsTitle => 'निकासी की जानकारी';

  @override
  String get wdHistoryAmountLabel => 'रकम';

  @override
  String get wdHistoryReceived => 'आपको मिला';

  @override
  String get wdHistoryPayout => 'पेआउट';

  @override
  String get wdHistorySentTo => 'यहाँ भेजा गया';

  @override
  String get wdHistoryReference => 'रेफ़रेंस ID';

  @override
  String wdHistoryRefunded(String reason, String amount) {
    return '$reason आपके $amount डायमंड आपके वॉलेट में वापस आ गए हैं।';
  }

  @override
  String get wdHistoryDownloadReceipt => 'रसीद डाउनलोड करें';

  @override
  String get wdHistoryClose => 'बंद करें';

  @override
  String get chatConvOnline => 'ऑनलाइन';

  @override
  String get chatConvVoiceCall => 'वॉइस कॉल';

  @override
  String get chatConvVideoCall => 'वीडियो कॉल';

  @override
  String get chatConvMore => 'और विकल्प';

  @override
  String chatConvOpenProfile(String name) {
    return '$name की प्रोफ़ाइल खोलें';
  }

  @override
  String chatConvQuotaLeft(int left, int limit) {
    return 'आज $limit में से $left फ़्री मैसेज बाकी हैं';
  }

  @override
  String chatConvQuotaUsed(int price) {
    String _temp0 = intl.Intl.pluralLogic(
      price,
      locale: localeName,
      other: 'आज के फ़्री मैसेज खत्म हो गए। अब हर मैसेज पर $price डायमंड लगेंगे।',
      one: 'आज के फ़्री मैसेज खत्म हो गए। अब हर मैसेज पर 1 डायमंड लगेगा।',
    );
    return '$_temp0';
  }

  @override
  String get chatConvHostNotAccepting => 'यह होस्ट अभी मैसेज नहीं ले रहे हैं';

  @override
  String get chatConvOffline => 'आप ऑफ़लाइन हैं। दोबारा कनेक्ट होने पर मैसेज भेज दिए जाएँगे।';

  @override
  String get chatConvToday => 'आज';

  @override
  String get chatConvYesterday => 'कल';

  @override
  String chatConvTyping(String name) {
    return '$name लिख रहे हैं';
  }

  @override
  String get chatConvStatusSending => 'भेजा जा रहा है';

  @override
  String get chatConvStatusSent => 'भेजा गया';

  @override
  String get chatConvStatusDelivered => 'पहुँच गया';

  @override
  String get chatConvStatusRead => 'पढ़ लिया';

  @override
  String get chatConvStatusFailed => 'नहीं भेजा गया · फिर से भेजने के लिए टैप करें';

  @override
  String chatConvRetryLabel(String text) {
    return 'मैसेज नहीं भेजा गया: $text। फिर से भेजने के लिए दो बार टैप करें';
  }

  @override
  String get chatConvHint => 'मैसेज लिखें';

  @override
  String get chatConvMessageField => 'मैसेज';

  @override
  String get chatConvSend => 'भेजें';

  @override
  String chatConvEmptyTitle(String name) {
    return '$name को हाय कहें';
  }

  @override
  String get chatConvEmptyBody => 'किसी दोस्ताना बात से शुरू करें।';

  @override
  String chatConvPendingNote(String name) {
    return 'मैसेज भेज दिया गया। $name के जवाब का इंतज़ार है।';
  }

  @override
  String chatConvPendingComposer(String name) {
    return '$name के स्वीकार करने का इंतज़ार है';
  }

  @override
  String get chatConvBlockedNote => 'आपने इन्हें ब्लॉक किया है।';

  @override
  String get chatConvUnblock => 'अनब्लॉक करें';

  @override
  String get chatConvLowBalance => 'चैट जारी रखने के लिए डायमंड जोड़ें';

  @override
  String get chatConvRecharge => 'रिचार्ज';

  @override
  String get chatConvViewProfile => 'प्रोफ़ाइल देखें';

  @override
  String get chatConvMute => 'म्यूट करें';

  @override
  String get chatConvUnmute => 'अनम्यूट करें';

  @override
  String get chatConvReport => 'रिपोर्ट करें';

  @override
  String get chatConvBlock => 'ब्लॉक करें';

  @override
  String get chatConvClear => 'चैट साफ़ करें';

  @override
  String get chatConvMuteTitle => 'नोटिफ़िकेशन म्यूट करें';

  @override
  String get chatConvMuteHour => '1 घंटा';

  @override
  String get chatConvMuteEightHours => '8 घंटे';

  @override
  String get chatConvMuteWeek => '1 हफ़्ता';

  @override
  String get chatConvMuteAlways => 'हमेशा';

  @override
  String get chatConvMuted => 'नोटिफ़िकेशन म्यूट हो गए';

  @override
  String chatConvBlockTitle(String name) {
    return '$name को ब्लॉक करें?';
  }

  @override
  String get chatConvBlockBody => 'वह आपको मैसेज या कॉल नहीं कर पाएँगी।';

  @override
  String get chatConvBlockBodyHost => 'वह आपको मैसेज या कॉल नहीं कर पाएँगे।';

  @override
  String get chatConvCancel => 'रद्द करें';

  @override
  String get chatConvClearTitle => 'यह चैट साफ़ करें?';

  @override
  String get chatConvClearBody => 'मैसेज सिर्फ़ इस फ़ोन से हटाए जाएँगे।';

  @override
  String get chatConvActionFailed => 'यह नहीं हो पाया। फिर से कोशिश करें।';

  @override
  String get chatConvErrorTitle => 'हम यह चैट लोड नहीं कर पाए';

  @override
  String get chatConvErrorBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get chatConvRetry => 'फिर से कोशिश करें';

  @override
  String get chatConvLoading => 'मैसेज लोड हो रहे हैं';

  @override
  String get settingsTitle => 'प्रोफ़ाइल';

  @override
  String get settingsHostTitle => 'अकाउंट सेटिंग्स';

  @override
  String get settingsLoading => 'आपकी प्रोफ़ाइल लोड हो रही है';

  @override
  String get settingsLoadError => 'आपकी प्रोफ़ाइल लोड नहीं हो पाई।';

  @override
  String get settingsRetry => 'फिर से कोशिश करें';

  @override
  String settingsUserId(String id) {
    return 'ID: $id';
  }

  @override
  String get settingsCopyId => 'ID कॉपी करें';

  @override
  String get settingsIdCopied => 'ID कॉपी हो गई';

  @override
  String get settingsEdit => 'बदलें';

  @override
  String get settingsSectionAccount => 'अकाउंट';

  @override
  String get settingsSectionActivity => 'गतिविधि';

  @override
  String get settingsSectionHelp => 'मदद';

  @override
  String get settingsSectionAbout => 'जानकारी';

  @override
  String get settingsEditProfile => 'प्रोफ़ाइल बदलें';

  @override
  String get settingsNotifications => 'नोटिफ़िकेशन सेटिंग्स';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsTheme => 'थीम';

  @override
  String get settingsThemeSystem => 'सिस्टम';

  @override
  String get settingsThemeLight => 'लाइट';

  @override
  String get settingsThemeDark => 'डार्क';

  @override
  String get settingsPurchaseHistory => 'खरीदारी की हिस्ट्री';

  @override
  String get settingsBlocked => 'ब्लॉक किए गए यूज़र';

  @override
  String get settingsHelp => 'मदद और सपोर्ट';

  @override
  String get settingsSafety => 'सुरक्षा केंद्र';

  @override
  String get settingsAbout => 'Dilki के बारे में';

  @override
  String get settingsTerms => 'सेवा की शर्तें';

  @override
  String get settingsPrivacy => 'गोपनीयता नीति';

  @override
  String get settingsLogOut => 'लॉग आउट';

  @override
  String get settingsDelete => 'अकाउंट डिलीट करें';

  @override
  String settingsVersion(String version) {
    return 'Dilki v$version';
  }

  @override
  String get settingsLogOutTitle => 'Dilki से लॉग आउट करें?';

  @override
  String get settingsLogOutBody => 'आप अपने फ़ोन नंबर से फिर लॉग इन कर सकते हैं।';

  @override
  String get settingsCancel => 'रद्द करें';

  @override
  String get editProfileTitle => 'प्रोफ़ाइल बदलें';

  @override
  String get editProfileChangePhoto => 'फ़ोटो बदलें';

  @override
  String get editProfileNicknameInvalid => '3 से 20 अक्षर, अंक या अंडरस्कोर इस्तेमाल करें।';

  @override
  String editProfileDobValue(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('dd / MM / yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get editProfileGender => 'जेंडर';

  @override
  String get editProfileLockedNote => 'जन्म तारीख और जेंडर बदले नहीं जा सकते।';

  @override
  String get editProfileDobLocked => 'जन्म तारीख बदली नहीं जा सकती';

  @override
  String get editProfileGenderLocked => 'लिंग बदला नहीं जा सकता';

  @override
  String get editProfileSave => 'सेव करें';

  @override
  String get editProfileSaved => 'प्रोफ़ाइल अपडेट हो गई';

  @override
  String get editProfileSaveFailed => 'हम आपके बदलाव सेव नहीं कर पाए। फिर से कोशिश करें।';

  @override
  String get editProfilePhotoFailed => 'हम वह फ़ोटो अपलोड नहीं कर पाए। फिर से कोशिश करें।';

  @override
  String get editProfileLoadError => 'हम आपकी प्रोफ़ाइल लोड नहीं कर पाए।';

  @override
  String get editProfileRetry => 'फिर से कोशिश करें';

  @override
  String get editProfileGoBack => 'वापस जाएँ';

  @override
  String get editProfileUnsavedTitle => 'अपने बदलाव छोड़ दें?';

  @override
  String get editProfileUnsavedBody => 'आपने अपनी प्रोफ़ाइल बदली है। जाने से पहले सेव करें?';

  @override
  String get editProfileDiscard => 'छोड़ दें';

  @override
  String get editProfileKeepEditing => 'बदलाव जारी रखें';

  @override
  String get deletionTitle => 'अकाउंट डिलीट करें';

  @override
  String get deletionHeading => 'अपना अकाउंट डिलीट करें';

  @override
  String get deletionIntro =>
      'आपका अकाउंट तुरंत छिपा दिया जाता है। फिर से लॉग इन करके अपना फ़ैसला बदलने के लिए आपके पास 14 दिन हैं।';

  @override
  String get deletionEarningsUnpaid =>
      'खाता हटाने के बाद भी बकाया होस्ट कमाई देय रहेगी। भुगतान के लिए वित्तीय रिकॉर्ड रखे जाएंगे।';

  @override
  String deletionFinancialReference(String reference) {
    return 'भुगतान के लिए यह खाता संदर्भ सहेजें: $reference';
  }

  @override
  String get deletionRestoreLimitWarning =>
      'आप बारह महीनों में अनुमत तीनों पुनर्स्थापन इस्तेमाल कर चुके हैं। हटाने का अनुरोध करने के बाद यह खाता पुनर्स्थापित नहीं होगा।';

  @override
  String get deletionNoRestoreAcknowledge =>
      'मैं समझता/समझती हूँ कि हटाने का अनुरोध करने के बाद यह खाता पुनर्स्थापित नहीं होगा।';

  @override
  String get restoreErasurePending => 'स्थायी रूप से हटाना अभी बाकी है';

  @override
  String get leaderboardUnavailableTitle => 'लीडरबोर्ड अभी उपलब्ध नहीं है';

  @override
  String get leaderboardUnavailableBody => 'आपके खाते के लिए कमाई का लीडरबोर्ड चालू होने पर रैंकिंग दिखाई देगी।';

  @override
  String chatPaidPendingProgress(int delivered, int messages, int blocks) {
    return 'लंबित सशुल्क समूह: $blocks · पहुँचे संदेश: $delivered/$messages';
  }

  @override
  String deletionPayoutPending(String amount) {
    return 'आपकी $amount की निकासी अभी बाकी है। डिलीट करने से पहले इसके पूरा होने का इंतज़ार करें।';
  }

  @override
  String get deletionPayoutPendingNoAmount =>
      'आपकी एक निकासी अभी बाकी है। डिलीट करने से पहले इसके पूरा होने का इंतज़ार करें।';

  @override
  String get deletionDiamondsTitle => 'डायमंड खत्म हो जाएँगे';

  @override
  String deletionDiamondsBody(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'आपके $countString डायमंड का बैलेंस ज़ब्त हो जाएगा। इसका रिफ़ंड नहीं हो सकता।';
  }

  @override
  String get deletionChatsTitle => 'चैट और हिस्ट्री';

  @override
  String get deletionChatsBody => 'आपकी चैट, पसंदीदा और कॉल हिस्ट्री 14 दिन बाद डिलीट हो जाती हैं।';

  @override
  String get deletionRecordsTitle => 'कुछ रिकॉर्ड रखे जाते हैं';

  @override
  String get deletionRecordsBody =>
      'पेमेंट और कानूनी रिकॉर्ड कानून के मुताबिक रखे जाते हैं, आपकी निजी जानकारी के बिना।';

  @override
  String get deletionUnderstand =>
      'मैं समझता/समझती हूँ कि मेरे डायमंड खत्म हो जाएँगे और 14 दिन बाद इसे वापस नहीं किया जा सकता।';

  @override
  String get deletionDelete => 'अकाउंट हमेशा के लिए डिलीट करें';

  @override
  String get deletionKeep => 'मेरा अकाउंट रखें';

  @override
  String get deletionOtpTitle => 'डिलीट करने की पुष्टि करें';

  @override
  String deletionOtpBody(int length, String phone) {
    return '$phone पर भेजा गया $length अंकों का कोड डालें।';
  }

  @override
  String get deletionOtpButton => 'अकाउंट डिलीट करें';

  @override
  String get deletionOtpFailed => 'हम कोड जाँच नहीं पाए। फिर से कोशिश करें।';

  @override
  String get deletionSendFailed => 'हम कोड नहीं भेज पाए। फिर से कोशिश करें।';

  @override
  String get deletionDoneTitle => 'आपका अकाउंट डिलीट होने के लिए शेड्यूल हो गया है';

  @override
  String deletionDoneBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat('d MMM yyyy', localeName);
    final String dateString = dateDateFormat.format(date);

    return 'यह $dateString को डिलीट हो जाएगा। इसे वापस पाने के लिए उससे पहले लॉग इन करें।';
  }

  @override
  String get deletionOk => 'ठीक है';

  @override
  String get deletionLoadError => 'हम आपके अकाउंट की जानकारी लोड नहीं कर पाए।';

  @override
  String get deletionRetry => 'फिर से कोशिश करें';

  @override
  String get deletionGoBack => 'वापस जाएँ';

  @override
  String get deletionClose => 'बंद करें';

  @override
  String get chatListTitle => 'मैसेज';

  @override
  String get chatListSearchHint => 'मैसेज खोजें';

  @override
  String get chatListTabChats => 'चैट';

  @override
  String get chatListTabRequests => 'अनुरोध';

  @override
  String get chatListTabNotices => 'सिस्टम सूचनाएँ';

  @override
  String get chatListOffline => 'आप ऑफ़लाइन हैं। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get chatListChatOff => 'चैट बंद है। मैसेज पाने के लिए इसे अपने डैशबोर्ड से चालू करें।';

  @override
  String get chatListTurnOn => 'चालू करें';

  @override
  String get chatListTurnOnFailed => 'हम चैट चालू नहीं कर पाए। फिर से कोशिश करें।';

  @override
  String get chatListTyping => 'लिख रहे हैं…';

  @override
  String get chatListYesterday => 'कल';

  @override
  String chatListUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count अपठित मैसेज', one: '1 अपठित मैसेज');
    return '$_temp0';
  }

  @override
  String get chatListMute => 'म्यूट करें';

  @override
  String get chatListUnmute => 'अनम्यूट करें';

  @override
  String get chatListDelete => 'डिलीट करें';

  @override
  String get chatListDeleteTitle => 'यह चैट डिलीट करें?';

  @override
  String get chatListDeleteBody => 'यह बातचीत आपकी सूची से हट जाएगी। आप 5 सेकंड तक इसे वापस ला सकते हैं।';

  @override
  String get chatListRemoved => 'बातचीत हटा दी गई';

  @override
  String get chatListUndo => 'वापस लाएँ';

  @override
  String get chatListCancel => 'रद्द करें';

  @override
  String get chatListActionFailed => 'यह नहीं हो पाया। फिर से कोशिश करें।';

  @override
  String get chatListLoading => 'बातचीत लोड हो रही हैं';

  @override
  String get chatListLoadingMore => 'और लोड हो रहा है';

  @override
  String get chatListEmptyTitle => 'अभी तक कोई बातचीत नहीं।';

  @override
  String get chatListEmptyBody => 'बात करने के लिए किसी को ढूँढें।';

  @override
  String get chatListHostEmptyBody => 'आप जिनसे बात करते हैं, उनके मैसेज यहाँ दिखेंगे।';

  @override
  String get chatListExplore => 'होस्ट देखें';

  @override
  String get chatListNoResultsTitle => 'कोई नतीजा नहीं';

  @override
  String get chatListNoResultsBody => 'कोई दूसरा नाम या शब्द आज़माएँ।';

  @override
  String get chatListNoticesEmptyTitle => 'कुछ नया नहीं।';

  @override
  String get chatListNoticesEmptyBody => 'आपके अकाउंट और वॉलेट से जुड़े अपडेट यहाँ दिखेंगे।';

  @override
  String get chatListRequestsEmptyTitle => 'कोई नया अनुरोध नहीं।';

  @override
  String get chatListRequestsEmptyBody => 'जिन लोगों से आपने अभी तक बात नहीं की है, उनके नए मैसेज यहाँ दिखेंगे।';

  @override
  String get chatListErrorTitle => 'आपके मैसेज लोड नहीं हो पाए';

  @override
  String get chatListErrorBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get chatListRetry => 'फिर से कोशिश करें';

  @override
  String chatListRecharged(String amount) {
    return '$amount+ रिचार्ज किया';
  }

  @override
  String get chatListNewUser => 'नया यूज़र';

  @override
  String get chatListAccept => 'स्वीकार करें';

  @override
  String get chatListDecline => 'अस्वीकार करें';

  @override
  String chatListAcceptLabel(String name) {
    return '$name का अनुरोध स्वीकार करें';
  }

  @override
  String chatListDeclineLabel(String name) {
    return '$name का अनुरोध अस्वीकार करें';
  }

  @override
  String chatListRequestsExpire(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'अनुरोध $days दिन बाद खत्म हो जाते हैं',
      one: 'अनुरोध 1 दिन बाद खत्म हो जाते हैं',
    );
    return '$_temp0';
  }

  @override
  String reportTitle(String name) {
    return '$name को रिपोर्ट करें';
  }

  @override
  String get reportClose => 'बंद करें';

  @override
  String get reportLoading => 'लोड हो रहा है';

  @override
  String get reportPrivacy => 'आपकी रिपोर्ट निजी है। उन्हें पता नहीं चलेगा कि यह आपने की है।';

  @override
  String get reportReasonNudity => 'नग्नता या अनुचित सामग्री';

  @override
  String get reportReasonHarassment => 'उत्पीड़न या दुर्व्यवहार';

  @override
  String get reportReasonUnderage => 'नाबालिग होने का शक';

  @override
  String get reportReasonFraud => 'धोखाधड़ी या स्कैम';

  @override
  String get reportReasonImpersonation => 'किसी और का रूप धरना';

  @override
  String get reportScreenshot => 'स्क्रीनशॉट (वैकल्पिक)';

  @override
  String get reportAddScreenshot => 'स्क्रीनशॉट जोड़ें';

  @override
  String get reportRemoveScreenshot => 'स्क्रीनशॉट हटाएँ';

  @override
  String get reportScreenshotUploading => 'स्क्रीनशॉट अपलोड हो रहा है';

  @override
  String get reportScreenshotFailed => 'स्क्रीनशॉट अपलोड नहीं हुआ। फिर से कोशिश करें या इसे हटा दें।';

  @override
  String get reportScreenshotRejected => 'यह फ़ोटो जोड़ी नहीं जा सकती। कोई दूसरी आज़माएँ।';

  @override
  String get reportCommentHint => 'हमें बताएँ क्या हुआ (वैकल्पिक)';

  @override
  String get reportAlsoBlocks => 'रिपोर्ट करने पर यह व्यक्ति ब्लॉक भी हो जाएगा।';

  @override
  String get reportSubmit => 'रिपोर्ट करें और ब्लॉक करें';

  @override
  String get reportSendFailed => 'हम आपकी रिपोर्ट नहीं भेज पाए। फिर से कोशिश करें।';

  @override
  String get reportOffline => 'आप ऑफ़लाइन हैं। अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get reportTargetFailed => 'हम यह रिपोर्ट लोड नहीं कर पाए।';

  @override
  String get reportRetry => 'फिर से कोशिश करें';

  @override
  String get reportDoneTitle => 'हमें बताने के लिए धन्यवाद';

  @override
  String reportDoneBody(String name) {
    return '$name को ब्लॉक कर दिया गया है। हमारी सुरक्षा टीम आपकी रिपोर्ट की समीक्षा करेगी।';
  }

  @override
  String get reportDoneBodyNoName =>
      'इस व्यक्ति को ब्लॉक कर दिया गया है। हमारी सुरक्षा टीम आपकी रिपोर्ट की समीक्षा करेगी।';

  @override
  String reportCaseId(String id) {
    return 'केस ID: $id';
  }

  @override
  String get reportDone => 'हो गया';

  @override
  String get reportMissingTitle => 'रिपोर्ट करने के लिए कुछ नहीं';

  @override
  String get reportMissingBody =>
      'इस लिंक में यह नहीं बताया गया कि किसे रिपोर्ट करना है। उनकी प्रोफ़ाइल, कॉल या चैट से रिपोर्ट खोलें।';

  @override
  String get reportGoBack => 'वापस जाएँ';

  @override
  String blockConfirmTitle(String name) {
    return '$name को ब्लॉक करें?';
  }

  @override
  String get blockConfirmBody =>
      'वे आपको ढूँढ, कॉल या मैसेज नहीं कर पाएँगे। आप बाद में ब्लॉक किए गए यूज़र में जाकर अनब्लॉक कर सकते हैं।';

  @override
  String get blockConfirm => 'ब्लॉक करें';

  @override
  String get blockCancel => 'रद्द करें';

  @override
  String blockFailed(String name) {
    return '$name को ब्लॉक नहीं कर पाए। फिर से कोशिश करें।';
  }

  @override
  String blockFailedOffline(String name) {
    return 'आप ऑफ़लाइन हैं। $name को ब्लॉक करने के लिए कनेक्ट करें।';
  }

  @override
  String blockDone(String name) {
    return '$name ब्लॉक हो गए';
  }

  @override
  String get reportScreenshotUnavailable => 'स्क्रीनशॉट अभी जोड़े नहीं जा सकते। नीचे बताएँ कि क्या हुआ।';

  @override
  String get chatConvMissingTitle => 'चैट उपलब्ध नहीं है';

  @override
  String get chatConvMissingBody => 'इस लिंक से चैट नहीं खुलती। इसे मैसेज या उस व्यक्ति की प्रोफ़ाइल से खोलें।';

  @override
  String get chatConvGoBack => 'वापस जाएँ';

  @override
  String get chatListNoConversation => 'आपकी अभी तक इस व्यक्ति से कोई चैट नहीं है।';

  @override
  String withdrawDestOther(String type, String account) {
    return '$type $account';
  }

  @override
  String get chatConvUnmuted => 'नोटिफ़िकेशन चालू';

  @override
  String get kycDocumentRetake => 'यह फ़ोटो स्वीकार नहीं हुई। अच्छी रोशनी में, पूरा कार्ड दिखाते हुए फिर से फ़ोटो लें।';

  @override
  String get videoRequest => 'वीडियो का अनुरोध करें';

  @override
  String videoRequestWait(int seconds) {
    return 'वीडियो $seconds सेकंड में';
  }

  @override
  String videoAskTitle(String name) {
    return '$name से वीडियो पर आने के लिए पूछ रहे हैं…';
  }

  @override
  String videoRate(int rate) {
    return 'वीडियो: $rate/मिनट';
  }

  @override
  String videoAskBilling(String name) {
    return '$name के स्वीकार करने तक आप वॉइस कॉल की दर से भुगतान करेंगे।';
  }

  @override
  String get videoAskCancel => 'अनुरोध रद्द करें';

  @override
  String videoOfferTitle(String name) {
    return '$name वीडियो पर आना चाहते हैं';
  }

  @override
  String videoOfferEarn(int net) {
    return 'आप लगभग $net/मिनट कमाएँगे';
  }

  @override
  String get videoOfferAccept => 'स्वीकार करें';

  @override
  String get videoOfferDecline => 'अस्वीकार करें';

  @override
  String get videoOfferCameraBody => 'वीडियो पर आने के लिए सेटिंग्स में कैमरा की अनुमति दें।';

  @override
  String get videoOfferOpenSettings => 'सेटिंग्स खोलें';

  @override
  String videoSecondsLeft(int seconds) {
    return '$seconds सेकंड बाकी';
  }

  @override
  String get videoDeclinedToast => 'होस्ट केवल वॉइस पसंद करते हैं';

  @override
  String videoTimedOutToast(String name) {
    return '$name ने जवाब नहीं दिया। एक मिनट बाद फिर पूछ सकते हैं।';
  }

  @override
  String get videoStartedToast => 'अब आप वीडियो पर हैं';

  @override
  String get videoCooldownToast => 'फिर से पूछने से पहले एक मिनट रुकें।';

  @override
  String get videoLimitToast => 'एक कॉल में आप 3 बार वीडियो के लिए पूछ सकते हैं।';

  @override
  String videoWithdrawnToast(String name) {
    return '$name ने वीडियो अनुरोध रद्द कर दिया';
  }

  @override
  String get videoFailedToast => 'यह भेजा नहीं जा सका। फिर से कोशिश करें।';

  @override
  String homeCardSemantics(String name, String status, String languages, String rating) {
    return '$name, $status, $languages, रेटिंग $rating';
  }

  @override
  String homeCardSemanticsWithState(String name, String status, String state, String languages, String rating) {
    return '$name, $status, $state से, $languages, रेटिंग $rating';
  }

  @override
  String homeCardVoiceCall(String name) {
    return '$name को वॉइस कॉल करें';
  }

  @override
  String homeCardVideoCall(String name) {
    return '$name को वीडियो कॉल करें';
  }

  @override
  String homeCardMessage(String name) {
    return '$name को मैसेज करें';
  }

  @override
  String homeCardRate(int rate) {
    return '$rate/मिनट';
  }

  @override
  String get homeCardVoice => 'वॉइस';

  @override
  String get homeCardVideo => 'वीडियो';

  @override
  String get offerEyebrowFirst => 'पहला रिचार्ज';

  @override
  String get offerHeadlineFirst => 'वेलकम ऑफ़र';

  @override
  String get offerTitleFirst => 'पहले रिचार्ज का वेलकम ऑफ़र';

  @override
  String get offerEyebrowPromo => 'सीमित समय';

  @override
  String get offerHeadlinePromo => 'डिस्काउंट ऑफ़र';

  @override
  String get offerTitlePromo => 'सीमित समय का डिस्काउंट ऑफ़र';

  @override
  String get offerExpiresIn => 'खत्म होने में';

  @override
  String offerExpiresSemantics(String time) {
    return '$time में खत्म';
  }

  @override
  String offerDiamondsSemantics(String diamonds) {
    return '$diamonds डायमंड';
  }

  @override
  String offerBonus(String diamonds) {
    return '+$diamonds बोनस डायमंड';
  }

  @override
  String offerPriceSemantics(String price) {
    return 'कीमत $price';
  }

  @override
  String offerDiscountSemantics(String price, String was) {
    return 'अब $price, पहले $was';
  }

  @override
  String offerDiscountTag(int percent) {
    return '-$percent%';
  }

  @override
  String get offerBuyNow => 'अभी खरीदें';

  @override
  String get offerFootnote => 'एक बार का ऑफ़र। भुगतान Google Play या App Store से।';

  @override
  String get offerClose => 'ऑफ़र बंद करें';

  @override
  String offerBalanceSemantics(String balance) {
    return 'डायमंड बैलेंस $balance';
  }

  @override
  String get spinEyebrow => 'घुमाएँ और जीतें';

  @override
  String get spinTitle => 'रिचार्ज पर छूट';

  @override
  String spinSegment(int percent) {
    return '$percent% छूट';
  }

  @override
  String spinWheelSemantics(String prizes) {
    return 'इनाम का पहिया: $prizes। घुमाएँ';
  }

  @override
  String get spinButton => 'घुमाएँ';

  @override
  String get spinSpinning => 'घूम रहा है…';

  @override
  String spinLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आज $count स्पिन बाकी',
      one: 'आज 1 स्पिन बाकी',
    );
    return '$_temp0';
  }

  @override
  String get spinNoneLeft => 'आज कोई स्पिन बाकी नहीं। कल फिर आएँ।';

  @override
  String get spinFailed => 'स्पिन नहीं हो पाया। कनेक्शन देखें और फिर कोशिश करें।';

  @override
  String get spinLoadError => 'पहिया लोड नहीं हो पाया।';

  @override
  String get spinRetry => 'फिर कोशिश करें';

  @override
  String get spinClose => 'बंद करें';

  @override
  String get spinCongratsTitle => 'बधाई हो!';

  @override
  String get spinCongratsBody => 'आपको अगले रिचार्ज पर छूट मिली है';

  @override
  String spinCongratsUntil(String date) {
    return '$date तक इस्तेमाल करें';
  }

  @override
  String get spinCongratsNext => 'आपके अगले रिचार्ज पर लागू';

  @override
  String get spinCongratsRecharge => 'अभी रिचार्ज करें';

  @override
  String get spinCongratsLater => 'बाद में';

  @override
  String get leaderboardTitle => 'लीडरबोर्ड';

  @override
  String get leaderboardSubtitle => 'निपटाई गई सेवा कमाई के आधार पर रैंक।';

  @override
  String get leaderboardPlace1 => 'पहला स्थान';

  @override
  String get leaderboardPlace2 => 'दूसरा स्थान';

  @override
  String get leaderboardPlace3 => 'तीसरा स्थान';

  @override
  String leaderboardPodiumSemantics(String place, String name, String diamonds) {
    return '$place, $name, $diamonds डायमंड';
  }

  @override
  String leaderboardRowSemantics(int rank, String name, String diamonds) {
    return 'रैंक $rank, $name, $diamonds डायमंड';
  }

  @override
  String leaderboardRank(int rank) {
    return '#$rank';
  }

  @override
  String get leaderboardYou => 'आप';

  @override
  String leaderboardNudge(String diamonds, int rank) {
    return '#$rank तक पहुँचने के लिए $diamonds और कमाएँ';
  }

  @override
  String get leaderboardUnranked => 'बोर्ड में आने के लिए आज डायमंड कमाएँ।';

  @override
  String leaderboardYouSemantics(int rank, String diamonds) {
    return 'आप, रैंक $rank, आज $diamonds डायमंड';
  }

  @override
  String leaderboardYouUnrankedSemantics(String diamonds) {
    return 'आप, अभी कोई रैंक नहीं, आज $diamonds डायमंड';
  }

  @override
  String get leaderboardLoading => 'लीडरबोर्ड लोड हो रहा है';

  @override
  String get leaderboardEmptyTitle => 'अभी निपटाई गई कमाई नहीं है';

  @override
  String get leaderboardEmptyBody => 'निपटाई गई सेवा कमाई यहाँ दिखेगी।';

  @override
  String get leaderboardErrorTitle => 'लीडरबोर्ड लोड नहीं हो पाया';

  @override
  String get leaderboardErrorBody => 'अपना कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get leaderboardRetry => 'फिर कोशिश करें';

  @override
  String get verifyPositionCorrect => 'उदाहरण: सही स्थिति';

  @override
  String get verifyPositionIncorrect => 'उदाहरण: अपना चेहरा गाइड के अंदर रखें';

  @override
  String get verifyPositionSkip => 'छोड़ें';

  @override
  String get verifyPositionReplay => 'गाइड फिर देखें';

  @override
  String get verifyScriptPending => 'सेटअप पूरा होने पर आपकी स्क्रिप्ट यहाँ दिखेगी।';

  @override
  String get verifyVideoReviewTitle => 'अपना वेरिफ़िकेशन\nवीडियो देखें';

  @override
  String get verifyVideoSendingTitle => 'आपका वेरिफ़िकेशन\nवीडियो जमा हो रहा है';

  @override
  String get verifyVideoReviewHint => 'जमा करने से पहले अपना वीडियो जाँच लें।';

  @override
  String get verifyVideoPause => 'वीडियो रोकें';

  @override
  String get verifyVideoPlaybackError => 'यह वीडियो चल नहीं पाया।';

  @override
  String get verifyVideoPreparingPlayback => 'वीडियो चलाने की तैयारी हो रही है…';

  @override
  String get verifyCameraUnavailable => 'आपका कैमरा शुरू नहीं हो पाया। जाँचें कि वह उपलब्ध है, फिर कोशिश करें।';

  @override
  String get verifyCameraRetry => 'कैमरा फिर शुरू करें';

  @override
  String get verifyVideoPreparing => 'वीडियो तैयार हो रहा है…';

  @override
  String get verifyVideoFinalizing => 'पूरा हो रहा है… 100%';

  @override
  String get verifyVideoPreparationFailed => 'यह वीडियो तैयार नहीं हो पाया। कृपया फिर से रिकॉर्ड करें।';

  @override
  String get verifyVideoSubmitFailed => 'आपका वीडियो जमा नहीं हो पाया। फिर कोशिश करें।';

  @override
  String get resultPermanentTitle => 'यह आवेदन स्वीकृत नहीं हुआ';

  @override
  String get resultReasonLabel => 'अस्वीकृति का कारण';

  @override
  String get resultReasonPoorLightingTitle => 'रोशनी कम है';

  @override
  String get resultReasonScriptMismatchTitle => 'स्क्रिप्ट से मेल नहीं खाता';

  @override
  String get resultReasonLivenessFailedTitle => 'लाइव रिकॉर्डिंग की पुष्टि नहीं हुई';

  @override
  String get resultReasonFaceNotVisibleTitle => 'चेहरा साफ़ दिखाई नहीं दे रहा';

  @override
  String get resultReasonSuspectedMinorTitle => 'आवेदक की उम्र 18 वर्ष से कम हो सकती है';

  @override
  String get resultReasonDuplicateAccountTitle => 'डुप्लिकेट अकाउंट';

  @override
  String get resultRetryUnavailable => 'अभी रिकॉर्डिंग उपलब्ध नहीं है। कृपया बाद में फिर से देखें।';

  @override
  String resultRetryAfter(String time) {
    return 'आप $time के बाद फिर से रिकॉर्ड कर सकते हैं।';
  }

  @override
  String get dashConnectingTitle => 'ऑनलाइन हो रहे हैं…';

  @override
  String get dashDisconnectingTitle => 'ऑफ़लाइन हो रहे हैं…';

  @override
  String get dashElsewhereTitle => 'दूसरे डिवाइस पर ऑनलाइन';

  @override
  String get dashElsewhereBody =>
      'आप दूसरे डिवाइस पर ऑनलाइन हैं। वहाँ ऑफ़लाइन हों या कनेक्शन समाप्त होने तक प्रतीक्षा करें।';

  @override
  String get dashReconnectingTitle => 'कनेक्शन जाँचा जा रहा है';

  @override
  String get dashReconnectingBody => 'उपलब्धता की पुष्टि नहीं हो सकी। फिर से कनेक्ट हो रहे हैं…';

  @override
  String get dashActivityUnavailable => 'कॉलिंग उपलब्ध होने पर आपकी गतिविधि यहाँ दिखेगी।';

  @override
  String get dashEarningsUnavailable => 'कमाई अभी उपलब्ध नहीं है। कमाई की शेष राशि की गणना नहीं हुई है।';

  @override
  String get dashStatsError => 'गतिविधि लोड नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get dashNoActivity => 'अभी कोई गतिविधि नहीं है।';

  @override
  String get dashProfilePreview => 'प्रीव्यू';

  @override
  String get dashChannelsPreviewHint => 'आपकी चैनल प्राथमिकताएँ सहेजी गई हैं। कॉल और चैट अभी उपलब्ध नहीं हैं।';

  @override
  String get dashReviewRequirements => 'ज़रूरी चीज़ें देखें';

  @override
  String get dashWelcomeBack => 'वापस स्वागत है 👋';

  @override
  String get dashHostAvailability => 'होस्ट उपलब्धता';

  @override
  String get dashGoOnline => 'ऑनलाइन जाएँ';

  @override
  String get dashGoOffline => 'ऑफ़लाइन जाएँ';

  @override
  String get dashCallPreferences => 'कॉल प्राथमिकताएँ';

  @override
  String get dashCallPreferencesBody => 'चुनें कि आप कॉल कैसे लेना चाहते हैं।';

  @override
  String get dashVoiceCalls => 'वॉइस कॉल';

  @override
  String get dashVoiceCallsBody => 'यूज़र्स से वॉइस कॉल पाएँ';

  @override
  String get dashVideoCalls => 'वीडियो कॉल';

  @override
  String get dashVideoCallsBody => 'यूज़र्स से वीडियो कॉल पाएँ';

  @override
  String get dashMetricUnavailable => '—';

  @override
  String get dashMetricsUnavailableBody => 'गतिविधि और कमाई अभी उपलब्ध नहीं हैं।';

  @override
  String get profilePersonalDetails => 'व्यक्तिगत जानकारी';

  @override
  String get profilePhoneLabel => 'फ़ोन नंबर';

  @override
  String get profileWalletTitle => 'आपका वॉलेट';

  @override
  String get profileDiamondBalance => 'डायमंड बैलेंस';

  @override
  String get profileUserAccount => 'व्यक्तिगत प्रोफ़ाइल';

  @override
  String get profileHostAccount => 'होस्ट प्रोफ़ाइल';

  @override
  String profileId(String id) {
    return 'आईडी: $id';
  }

  @override
  String get profileValueUnavailable => 'अभी उपलब्ध नहीं';

  @override
  String get profileCoverTitle => 'कवर फ़ोटो';

  @override
  String get profileIntroAudioTitle => 'परिचय ऑडियो';

  @override
  String get profileIntroRecord => 'परिचय रिकॉर्ड करें';

  @override
  String get profileDuration => 'अवधि';

  @override
  String get profileCallRatesTitle => 'कॉल दरें';

  @override
  String get profileRateUnit => 'डायमंड / मिनट';

  @override
  String get profileRateLimits => 'अनुमत सीमा';

  @override
  String get profileEditingUnavailable => 'प्रोफ़ाइल संपादन अभी उपलब्ध नहीं है।';

  @override
  String get profileAudioLimit => 'अधिकतम अवधि';

  @override
  String get profileMediaReview => 'समीक्षा स्थिति';

  @override
  String get profileAudioUpload => 'ऑडियो अपलोड करें';

  @override
  String get callNonBillable => 'टेस्ट कॉल · कोई शुल्क नहीं';

  @override
  String get callConnectingAudio => 'ऑडियो कनेक्ट हो रहा है…';

  @override
  String get callAudioResult => 'ऑडियो कॉल';

  @override
  String get callEndReasonTitle => 'परिणाम';

  @override
  String get callEndHungUp => 'कॉल पूरी हुई';

  @override
  String get callEndCancelled => 'कॉलर ने रद्द किया';

  @override
  String get callEndDeclined => 'होस्ट ने मना किया';

  @override
  String get callEndNoAnswer => 'कोई जवाब नहीं';

  @override
  String get callEndUnavailable => 'होस्ट उपलब्ध नहीं';

  @override
  String get callEndDropped => 'कनेक्शन टूट गया';

  @override
  String get callEndOther => 'कॉल समाप्त हुई';

  @override
  String get callControlAudio => 'ऑडियो';

  @override
  String get callControlEnd => 'समाप्त';

  @override
  String get callControlAnswer => 'जवाब दें';

  @override
  String get callAgain => 'फिर कॉल करें';

  @override
  String get callKeepVoice => 'वॉइस जारी रखें';

  @override
  String get callAcceptVideo => 'वीडियो स्वीकारें';

  @override
  String get callVoiceContinues => 'वॉइस कॉल जारी है';

  @override
  String get callVideoUnavailableTitle => 'वीडियो कॉल जल्द आ रही है';

  @override
  String get callVideoUnavailableBody => 'आप यह वॉइस कॉल जारी रख सकते हैं।';

  @override
  String get callControlEmojis => 'इमोजी';

  @override
  String get callMinimize => 'कॉल छोटी करें';

  @override
  String get callFloatingSoon => 'फ़्लोटिंग कॉल जल्द आ रही है। कॉल जारी रखने के लिए Dilki खुला रखें।';

  @override
  String get callChatSoon => 'चैट जल्द आ रही है। आपकी कॉल जारी है।';

  @override
  String get callReactionsSoon => 'रिएक्शन जल्द आ रहे हैं। आपकी कॉल जारी है।';

  @override
  String get callPreviewOnly => 'जल्द आ रहा है';

  @override
  String get callShowControls => 'कॉल कंट्रोल दिखाएँ';

  @override
  String get callHideControls => 'कॉल कंट्रोल छिपाएँ';

  @override
  String get callSwapVideo => 'वीडियो प्रीव्यू बदलें';

  @override
  String get callReactionLove => '❤️';

  @override
  String get callReactionLoveLabel => 'प्यार';

  @override
  String get callReactionSmile => '😊';

  @override
  String get callReactionSmileLabel => 'मुस्कान';

  @override
  String get callReactionLaugh => '😂';

  @override
  String get callReactionLaughLabel => 'हँसी';

  @override
  String get callReactionClap => '👏';

  @override
  String get callReactionClapLabel => 'तालियाँ';

  @override
  String get callReactionWave => '👋';

  @override
  String get callReactionWaveLabel => 'हाथ हिलाएँ';

  @override
  String get callReactionCelebrate => '🎉';

  @override
  String get callReactionCelebrateLabel => 'जश्न';

  @override
  String dashAvailableUntil(String time) {
    return '$time (IST) तक उपलब्ध।';
  }

  @override
  String get dashBackgroundUnavailable =>
      'बैकग्राउंड कॉल के लिए सूचनाएँ और पंजीकृत डिवाइस चाहिए। पंजीकरण होने तक Dilki खुला रखें।';

  @override
  String get dashAvailabilityExpired => 'आपकी उपलब्धता समाप्त हो गई। 30 मिनट के नए सत्र के लिए ऑनलाइन जाएँ दबाएँ।';

  @override
  String get callHistoryCompleted => 'पूरी हुई';

  @override
  String get callHistoryUnanswered => 'अनुत्तरित';

  @override
  String get callHistoryDeclined => 'अस्वीकृत';

  @override
  String get callHistoryCancelled => 'रद्द';

  @override
  String get callHistoryFailed => 'विफल';

  @override
  String get callHistoryInterrupted => 'बाधित';

  @override
  String get callHistoryUnavailable => 'अनुपलब्ध';

  @override
  String get callEndBlocked => 'आप दोनों में से किसी एक ने दूसरे को ब्लॉक किया है, इसलिए कॉल समाप्त हो गई।';

  @override
  String get callInteractionBlocked => 'आप इस खाते से संपर्क नहीं कर सकते।';

  @override
  String hostsProfileRetryAfter(String time) {
    return 'कृपया $time प्रतीक्षा करें, फिर यह प्रोफ़ाइल दोबारा खोलें।';
  }

  @override
  String get failureOfflineBody => 'इंटरनेट से जुड़ें, फिर दोबारा कोशिश करें।';

  @override
  String get failureConnectionBody => 'Dilki से संपर्क नहीं हो सका। कृपया दोबारा कोशिश करें।';

  @override
  String get failureTimeoutBody => 'अनुरोध में ज़्यादा समय लग गया। कृपया दोबारा कोशिश करें।';

  @override
  String get failureServerBody => 'Dilki यह अनुरोध पूरा नहीं कर सका। थोड़ी देर में दोबारा कोशिश करें।';

  @override
  String get failureUnavailableBody => 'यह सामग्री अब उपलब्ध नहीं है। वापस जाकर दूसरा विकल्प चुनें।';

  @override
  String get failureForbiddenBody => 'आपके खाते को इस सामग्री या कार्रवाई की अनुमति नहीं है।';

  @override
  String get failureSessionBody => 'आपका सत्र समाप्त हो गया है। कृपया फिर से साइन इन करें।';

  @override
  String failureRateLimitBody(String time) {
    return 'कृपया $time रुकें, फिर दोबारा कोशिश करें।';
  }

  @override
  String get failureRateLimitUnknownBody => 'दोबारा कोशिश करने से पहले थोड़ी देर रुकें।';

  @override
  String get failureUnexpectedBody => 'यह ठीक से लोड नहीं हो सका। कृपया दोबारा कोशिश करें।';

  @override
  String get failureSecureBody => 'सुरक्षित कनेक्शन नहीं बन सका। कृपया बाद में दोबारा कोशिश करें।';

  @override
  String get failureValidationBody => 'कुछ जानकारी स्वीकार नहीं हो सकी। दोबारा कोशिश करने से पहले उसे जाँचें।';

  @override
  String failureRetryIn(String time) {
    return '$time में दोबारा कोशिश करें';
  }

  @override
  String get homeLoadFailedTitle => 'होस्ट लोड नहीं हो सके';

  @override
  String get homeRefreshFailedTitle => 'होस्ट की जानकारी ताज़ा नहीं हो सकी';

  @override
  String get hostsProfileLoadFailedTitle => 'प्रोफ़ाइल लोड नहीं हो सकी';

  @override
  String get hostsProfileRefreshFailedTitle => 'प्रोफ़ाइल की जानकारी ताज़ा नहीं हो सकी';

  @override
  String get hostsFiltersLoadFailedTitle => 'फ़िल्टर लोड नहीं हो सके';

  @override
  String get verificationStatusUnavailableTitle => 'सत्यापन की स्थिति उपलब्ध नहीं है';

  @override
  String get editProfilePhotoRejected => 'यह फ़ोटो स्वीकार नहीं हो सकी। दूसरी फ़ोटो चुनें।';

  @override
  String get editProfilePhotoTooLarge => 'यह फ़ोटो बहुत बड़ी है। छोटी फ़ोटो चुनें।';

  @override
  String get editProfilePhotoPermission => 'फ़ोटो की अनुमति बंद है। सेटिंग्स में अनुमति दें, फिर दोबारा कोशिश करें।';

  @override
  String get editProfilePhotoReadFailed => 'यह फ़ोटो खुल नहीं सकी। दूसरी फ़ोटो चुनें या नई फ़ोटो लें।';

  @override
  String get verificationUploadFailedTitle => 'वीडियो जमा नहीं हो सका';

  @override
  String get editProfilePhotoProcessing => 'इस फ़ोटो की जाँच जारी है। थोड़ी देर में दोबारा कोशिश करें।';

  @override
  String get failureStorageBody => 'ऐप में सहेजा डेटा खुल नहीं सका। कृपया दोबारा कोशिश करें।';

  @override
  String get failureConfigurationBody =>
      'मौजूदा सेटिंग्स के साथ Dilki कनेक्ट नहीं हो सकता। कृपया सहायता से संपर्क करें।';

  @override
  String get editProfileSaveFailedTitle => 'बदलाव सहेजे नहीं गए';

  @override
  String get editProfilePhotoFailedTitle => 'फ़ोटो अपडेट नहीं हुई';

  @override
  String get restoreLoadFailedTitle => 'खाते की जानकारी लोड नहीं हो सकी';

  @override
  String get restoreActionFailedTitle => 'खाता बहाल नहीं हो सका';

  @override
  String get chatNoticesLoadFailedTitle => 'सूचनाएँ लोड नहीं हो सकीं';

  @override
  String get chatRequestsLoadFailedTitle => 'मैसेज अनुरोध लोड नहीं हो सके';

  @override
  String get qmSetupFailedTitle => 'क्विक मैच लोड नहीं हो सका';

  @override
  String get qmLanguagePreferenceBody =>
      'पहले मेरी चुनी हुई भाषाओं में होस्ट खोजें। कोई उपलब्ध न हो तो दूसरे उपलब्ध होस्ट से मिलाएँ।';

  @override
  String get qmAlreadyInCall => 'आपकी एक कॉल पहले से चल रही है।';

  @override
  String get qmUnavailable => 'इस खाते के लिए क्विक मैच अभी उपलब्ध नहीं है।';

  @override
  String get qmMicrophoneRequired => 'कॉल शुरू करने के लिए माइक्रोफ़ोन की अनुमति दें।';

  @override
  String get qmCameraRequired => 'वीडियो कॉल शुरू करने के लिए कैमरा और माइक्रोफ़ोन की अनुमति दें।';

  @override
  String get qmLanguageFallback => 'किसी दूसरे उपलब्ध होस्ट से कनेक्ट हो रहा है';

  @override
  String get qmAnyLanguageBody => 'भाषा की परवाह किए बिना किसी भी उपलब्ध होस्ट को खोजें।';

  @override
  String get chatFreeTest => 'टेस्ट चैट मुफ़्त है। कोई डायमंड नहीं कटेगा।';

  @override
  String get chatAcceptRequests => 'नए संदेश अनुरोध स्वीकार करें';

  @override
  String get chatAcceptRequestsBody => 'अनुरोध बंद होने पर भी मौजूदा बातचीत जारी रहेगी।';

  @override
  String get chatOfflineDelivery => 'संदेश सेव हैं। होस्ट वापस आकर उन्हें पढ़ सकते हैं।';

  @override
  String get chatPushMessage => 'आपके लिए नया संदेश है';

  @override
  String get chatPushRequest => 'आपके लिए नया संदेश अनुरोध है';

  @override
  String get paymentCongratulations => 'बधाई हो!';

  @override
  String get paymentCelebrationBody => 'आपके डायमंड इस्तेमाल के लिए तैयार हैं।';

  @override
  String get paymentCelebrationAction => 'चलें';

  @override
  String get paymentInitiatedTitle => 'भुगतान शुरू हुआ';

  @override
  String get paymentInitiatedBody => 'आपका भुगतान अनुरोध मिल गया है।';

  @override
  String get paymentBankTitle => 'बैंक की पुष्टि';

  @override
  String get paymentBankBody => 'बैंक की पुष्टि का इंतज़ार है।';

  @override
  String get paymentCreditTitle => 'डायमंड जुड़ेंगे';

  @override
  String get paymentCreditBody => 'आपके डायमंड वॉलेट में दिखाई देंगे।';

  @override
  String get storeAddDiamonds => 'डायमंड जोड़ें';

  @override
  String get storeDiamonds => 'डायमंड';

  @override
  String get storeRecommended => 'सुझाया गया';

  @override
  String storeDiamondValue(String price) {
    return '1 डायमंड = $price';
  }

  @override
  String get storePopular => 'लोकप्रिय';

  @override
  String get storeMoreBundles => 'और बंडल';

  @override
  String get storeLearnMoreDiamonds => 'हीरों के बारे में और जानें';

  @override
  String get storeDiamondInfoTitle => 'हीरों के बारे में';

  @override
  String get storeDiamondInfoBody =>
      'वॉइस कॉल, वीडियो कॉल और भुगतान वाले संदेशों के लिए हीरों का उपयोग करें। सफल भुगतान के बाद वॉलेट बैलेंस अपडेट होता है।';

  @override
  String get storeInfoClose => 'बंद करें';

  @override
  String get storeDiamondRounding =>
      'वॉलेट बैलेंस और बंडल के कुल डायमंड दिखाने के लिए निकटतम पूर्ण डायमंड तक राउंड किए जाते हैं। 0.5 या अधिक का अंश ऊपर राउंड होता है; जैसे 20.67 डायमंड 21 दिखते हैं। आपका सटीक आंशिक बैलेंस सुरक्षित रहता है और क्रेडिट तथा उपयोग शुल्क के लिए इस्तेमाल होता है। दिखाने के लिए राउंड करने से डायमंड जुड़ते या घटते नहीं हैं।';

  @override
  String get hostEarningsLast7 => 'पिछले 7 दिन';

  @override
  String get hostEarningsLast30 => 'पिछले 30 दिन';

  @override
  String get hostEarningsLast90 => 'पिछले 90 दिन';

  @override
  String get hostEarningsLastYear => 'पिछला एक साल';

  @override
  String get hostEarningsFilterTitle => 'कमाई फ़िल्टर करें';

  @override
  String get hostEarningsPeriodTotal => 'इस अवधि में जमा';

  @override
  String get hostEarningsVoice => 'वॉइस कॉल';

  @override
  String get hostEarningsVideo => 'वीडियो कॉल';

  @override
  String get hostEarningsMessages => 'संदेश';

  @override
  String hostEarningsMessageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count सशुल्क संदेश',
      one: '1 सशुल्क संदेश',
    );
    return '$_temp0';
  }

  @override
  String get hostEarningsActivity => 'कमाई का विवरण';

  @override
  String get hostEarningsTimeNote =>
      'तारीखें भारत के समय के अनुसार हैं। कॉल अवधि में इस अवधि के लिए भुगतान किया गया समय शामिल है।';

  @override
  String get hostEarningsEmptyTitle => 'इस अवधि में कोई कमाई नहीं';

  @override
  String get hostEarningsEmptyBody => 'कॉल और संदेशों से मिली कमाई यहाँ दिखेगी। आप दूसरी अवधि भी चुन सकते हैं।';

  @override
  String get hostEarningsRefreshFailed => 'कमाई रीफ़्रेश नहीं हुई। पिछली लोड की गई जानकारी दिखाई जा रही है।';

  @override
  String get hostEarningsLoadMore => 'और कमाई दिखाएँ';

  @override
  String get hostEarningVoiceCall => 'वॉइस कॉल';

  @override
  String get hostEarningVideoCall => 'वीडियो कॉल';

  @override
  String get hostEarningMixedCall => 'वॉइस + वीडियो कॉल';

  @override
  String get hostEarningMessage => 'भुगतान वाला संदेश';

  @override
  String get hostEarningsAdjustment => 'वॉलेट समायोजन';

  @override
  String hostEarningsFrom(String name) {
    return '$name से';
  }

  @override
  String get hostEarningsUnknownMember => 'एक सदस्य';

  @override
  String hostEarningsCreditedAt(String date) {
    return '$date IST पर जमा';
  }

  @override
  String hostEarningsDuration(String duration) {
    return 'भुगतान वाली कॉल अवधि: $duration';
  }

  @override
  String hostEarningsModeSplit(String voice, String video) {
    return 'वॉइस $voice · वीडियो $video';
  }

  @override
  String get hostEarningsDurationLabel => 'सशुल्क कॉल अवधि';

  @override
  String get hostEarningsLifetimeInfo =>
      'आपके जुड़ने के बाद से कॉल और संदेशों के लिए मिली कुल कमाई, जिसमें चुनी गई अवधि के बाहर के क्रेडिट भी शामिल हैं। यह आपकी उपलब्ध शेष राशि नहीं है।';

  @override
  String get storeCheckoutBusy => 'आपके कई भुगतान पहले से चल रहे हैं। फिर कोशिश करने से पहले लेन-देन का इतिहास देखें।';

  @override
  String get storeRechargeLimit => 'अभी रिचार्ज की सीमा पूरी हो गई है। बाद में फिर कोशिश करें।';

  @override
  String get storePlanChanged => 'यह प्लान बदल गया है। कीमतें रीफ़्रेश कर दी गई हैं; कृपया फिर चुनें।';

  @override
  String get storePaymentUnavailable => 'भुगतान अभी उपलब्ध नहीं है। कृपया बाद में फिर कोशिश करें।';

  @override
  String get storePurchaseOffline => 'भुगतान से कनेक्ट नहीं हो सका। अपना इंटरनेट जाँचें और फिर कोशिश करें।';

  @override
  String get paymentCheckoutIncompleteBody =>
      'भुगतान पूरा होने से पहले चेकआउट बंद हो गया या समय समाप्त हो गया। आप फिर कोशिश कर सकते हैं। पैसे कटे हों तो पुष्टि मिलने पर वॉलेट में जोड़ दिए जाएँगे।';

  @override
  String get paymentCompactCheckoutIncompleteBody => 'भुगतान पूरा नहीं हुआ। फिर से कोशिश करें।';

  @override
  String get paymentNotCompletedTitle => 'भुगतान पूरा\nनहीं हुआ';

  @override
  String get paymentRecoveryTitle => 'भुगतान की पुष्टि';

  @override
  String get paymentRecoveryBody => 'पुष्टि किया गया भुगतान अपने आप आपके वॉलेट में जुड़ जाएगा।';

  @override
  String get paymentWalletSafeTitle => 'आपका वॉलेट सुरक्षित है';

  @override
  String get paymentWalletSafeBody => 'पुष्टि के बाद ही डायमंड जोड़े जाते हैं।';

  @override
  String get storeCheckoutRateLimited =>
      'चेकआउट अभी व्यस्त है। एक मिनट बाद फिर कोशिश करें। अगर पैसे कटे हैं, तो पहले खरीदारी का इतिहास देखें।';

  @override
  String get promoReminderEyebrow => 'आपका वॉलेट';

  @override
  String get promoReminderHeadline => 'बातचीत जारी रखें';

  @override
  String get promoReminderTitle => 'डायमंड जोड़ें';

  @override
  String promoTerms(String maximum, String minimum) {
    return '$maximum तक छूट · न्यूनतम रिचार्ज $minimum';
  }

  @override
  String get promoSpinOdds => 'हर दिन एक मुफ़्त स्पिन। हर हिस्से की संभावना समान है।';

  @override
  String get promoQuoteTitle => 'रिचार्ज की जानकारी देखें';

  @override
  String promoQuoteSavings(String amount) {
    return 'आपकी बचत $amount';
  }

  @override
  String promoPay(String amount) {
    return '$amount चुकाएँ';
  }

  @override
  String get promoResume => 'छूट वाला रिचार्ज जारी रखें';

  @override
  String get receiptExportTitle => 'खरीद की रसीदें ईमेल पर भेजें';

  @override
  String get receiptEmailLabel => 'ईमेल पता';

  @override
  String get receiptCodeLabel => 'सत्यापन कोड';

  @override
  String get receiptSendCode => 'कोड भेजें';

  @override
  String get receiptVerifyAndQueue => 'सत्यापित करके निर्यात कतार में जोड़ें';

  @override
  String get receiptCheckStatus => 'स्थिति जाँचें';

  @override
  String get receiptQueued => 'रसीदों का निर्यात कतार में है। उसकी स्थिति यहाँ देखें।';

  @override
  String get receiptAccepted => 'ईमेल प्रदाता ने आपका निर्यात स्वीकार किया है। इनबॉक्स में पहुँचने में समय लग सकता है।';

  @override
  String get receiptCaptured => 'इस स्थानीय परीक्षण में निर्यात दर्ज हुआ है। कोई ईमेल नहीं भेजा गया।';

  @override
  String get receiptEmpty => 'इस अवधि में कोई सफल खरीद नहीं मिली।';

  @override
  String get receiptFailed => 'यह निर्यात भेजा नहीं गया। दोबारा प्रयास करने से पहले उसकी स्थिति देखें।';

  @override
  String get receiptReview => 'डिलीवरी की पुष्टि नहीं हो सकी। दोबारा निर्यात करने से पहले सहायता टीम से संपर्क करें।';

  @override
  String get receiptCodeSent => 'सत्यापन कोड भेज दिया गया है। यह 10 मिनट में समाप्त हो जाएगा।';

  @override
  String get receiptRetry => 'फिर से प्रयास करें';

  @override
  String get receiptClose => 'बंद करें';

  @override
  String get safetyIndiaRegion => 'भारत';

  @override
  String get safetyBundledEmergency => 'पुलिस, अग्निशमन और चिकित्सा आपातकाल';

  @override
  String get safetyBundledNote =>
      'भारत के लिए समीक्षा किया गया आपातकालीन संसाधन। आपातकालीन सेवाओं से संपर्क करने के लिए डायलर का उपयोग करें।';

  @override
  String get receiptNewExport => 'नया निर्यात';

  @override
  String get receiptRecoverPending => 'निर्यात का परिणाम अज्ञात है। उसी अनुरोध की स्थिति पाने के लिए फिर प्रयास करें।';

  @override
  String get payoutTestNotice =>
      'टेस्ट मोड: वास्तविक भुगतान नहीं होगा। केवल काल्पनिक पहचान और बैंक विवरण इस्तेमाल करें।';

  @override
  String get payoutWithdrawalRule =>
      'न्यूनतम ₹100। स्वीकृति के बाद हर 24 घंटे में एक निकासी। सत्यापित KYC और OTP ज़रूरी।';

  @override
  String payoutNextWithdrawal(String time) {
    return 'अगली निकासी: $time';
  }

  @override
  String get payoutFundsHeld => 'प्रदाता का परिणाम जाँचे जाने तक राशि आरक्षित रहेगी।';

  @override
  String get payoutFundsReturned => 'राशि जारी या आपकी कमाई में वापस की गई।';

  @override
  String get payoutStatusReview => 'समीक्षा जारी';

  @override
  String get payoutStatusCancelled => 'रद्द';

  @override
  String get payoutStatusReversed => 'वापस हुई';

  @override
  String get payoutCurrencySymbol => '₹';

  @override
  String payoutMaximum(String amount) {
    return 'हर टेस्ट निकासी में अधिकतम $amount।';
  }

  @override
  String get payoutKycRejectedTitle => 'अपना विवरण अपडेट करें';

  @override
  String get payoutKycRejectedBody => 'आपके विवरण में बदलाव चाहिए। विवरण जाँचें, सुधारें और फिर से जमा करें।';

  @override
  String get withdrawTds => 'टीडीएस';

  @override
  String get withdrawGst => 'जीएसटी';

  @override
  String get withdrawTaxReviewPending => 'कर नीति की समीक्षा होने तक टीडीएस और जीएसटी की कटौती बंद है।';

  @override
  String get hostEarningsAvailable => 'निकासी के लिए उपलब्ध';

  @override
  String get hostEarningsToday => 'आज की कमाई';

  @override
  String get hostEarningsVerifyToWithdraw => 'निकासी के लिए अपनी पहचान सत्यापित करें';

  @override
  String get hostEarningsIdentity => 'पहचान सत्यापन';

  @override
  String get hostEarningsRequired => 'ज़रूरी';

  @override
  String get hostEarningsAccount => 'भुगतान खाता';

  @override
  String get hostEarningsAddAccount => 'खाता जोड़ें';

  @override
  String get hostEarningsWithdraw => 'निकासी करें';

  @override
  String hostEarningsWithdrawalRule(String amount) {
    return 'न्यूनतम $amount · हर 24 घंटे में एक बार';
  }

  @override
  String get hostEarningsEmptyToday => 'आज कोई कमाई नहीं';

  @override
  String get hostEarningsEmptyShort => 'आपकी कॉल और संदेशों की कमाई यहाँ दिखेगी।';

  @override
  String get hostEarningsViewKyc => 'KYC स्थिति देखें';

  @override
  String get hostEarningsWithdrawUnavailable => 'फ़िलहाल निकासी उपलब्ध नहीं है।';

  @override
  String hostEarningsPaidCount(int count) {
    return 'सशुल्क: $count';
  }

  @override
  String get kycBackToEarnings => 'कमाई पर वापस जाएँ';

  @override
  String get kycReuploadDocument => 'दस्तावेज़ फिर से अपलोड करें';

  @override
  String get kycActionRequired => 'कार्रवाई ज़रूरी है';

  @override
  String get kycReviewerNote => 'समीक्षक की टिप्पणी';

  @override
  String get kycReviewInProgress => 'समीक्षा जारी है';

  @override
  String get kycVerificationComplete => 'सत्यापन पूरा हुआ';

  @override
  String get kycChangesRequested => 'बदलाव माँगे गए';

  @override
  String get callBalanceWarningTitle => 'कॉल का समय खत्म होने वाला है';

  @override
  String callBalanceWarningMinutes(int minutes, int seconds) {
    return 'आपकी कॉल $minutes मिनट $seconds सेकंड में समाप्त होगी। बात जारी रखने के लिए अभी डायमंड जोड़ें।';
  }

  @override
  String callBalanceWarningSeconds(int seconds) {
    return 'आपकी कॉल $seconds सेकंड में समाप्त होगी। बात जारी रखने के लिए अभी डायमंड जोड़ें।';
  }

  @override
  String get callBalanceAddNow => 'अभी डायमंड जोड़ें';
}
