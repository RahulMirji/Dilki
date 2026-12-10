import { preferredLanguage } from "../../../platform/http/accept-language.js";

export const locales = ["en", "hi", "kn", "ta", "te"] as const;
export type ContentLanguage = (typeof locales)[number];
export const contentVersion = "2026-12-08";

export function locale(header?: string): ContentLanguage {
  return preferredLanguage(header, locales, "en");
}

const categoryDefinitions = [
  { id: "calls", icon: "phone" },
  { id: "wallet", icon: "wallet" },
  { id: "safety", icon: "shield-check" },
  { id: "account", icon: "user" },
] as const;
const articleDefinitions = [
  { id: "calls-start", category: "calls" },
  { id: "recharge-history", category: "wallet" },
  { id: "withdrawals-unavailable", category: "wallet" },
  { id: "report-block", category: "safety" },
  { id: "account-restoration", category: "account" },
  { id: "receipt-export", category: "wallet" },
] as const;

type CategoryId = (typeof categoryDefinitions)[number]["id"];
type ArticleId = (typeof articleDefinitions)[number]["id"];
export const noticeTemplates = [
  "RECHARGE_SUCCEEDED",
  "RECHARGE_FAILED",
  "VERIFICATION_APPROVED",
  "VERIFICATION_REJECTED",
  "SAFETY_WARNING",
  "SAFETY_REVERSED",
  "RECEIPT_ACCEPTED",
  "RECEIPT_FAILED",
] as const;
type NoticeTemplate = (typeof noticeTemplates)[number];
type NoticeCopy = { title: string; body: string };
type Translation = {
  categories: Record<CategoryId, string>;
  articles: Record<ArticleId, { question: string; answer: string }>;
  safety: {
    region: string;
    emergency: string;
    cybercrime: string;
    note: string;
  };
  notices: Record<NoticeTemplate, NoticeCopy>;
};

const translations: Record<ContentLanguage, Translation> = {
  en: {
    categories: {
      calls: "Calls",
      wallet: "Wallet and receipts",
      safety: "Safety",
      account: "Account",
    },
    articles: {
      "calls-start": {
        question: "What do I need to start a call?",
        answer:
          "Allow microphone access and use a stable connection. Video also needs camera access. The host must be available and have the selected call type enabled. For a paid call, check the displayed rate and available diamonds before calling. The server confirms the call duration and final charge.",
      },
      "recharge-history": {
        question: "Where can I check a recharge and my transaction history?",
        answer:
          "Open Wallet and Transaction History. Open the purchase to see its current status and use Check status when available. Diamonds are added only after the server confirms payment. A pending payment or a closed checkout is not proof of success. Do not pay again until you check the original order. Test payments are not live payments.",
      },
      "withdrawals-unavailable": {
        question: "Can hosts withdraw their earnings now?",
        answer:
          "Withdrawals and financial KYC are not available yet. Host earnings are recorded in rupees and are separate from user diamonds. Do not send bank details or documents through chat. An earnings balance does not mean a payout has been sent.",
      },
      "report-block": {
        question: "How do I report and block someone?",
        answer:
          "Use Report and Block on a host profile or from a call. Select the reason and describe what happened without sharing passwords or private contact details. Save the case reference shown after submission. Blocking stops permitted interactions with that account; it does not contact emergency services. Open the Safety Centre for emergency resources.",
      },
      "account-restoration": {
        question: "Can I restore an account scheduled for deletion?",
        answer:
          "Deletion normally has a 14-day grace period. Sign in with the registered phone and use Restore account before the displayed deletion deadline, subject to the restore eligibility shown in the app. Restoration keeps eligible account data and balances and leaves hosts offline. Permanently erased accounts cannot be restored.",
      },
      "receipt-export": {
        question: "How do I email a purchase receipt summary?",
        answer:
          "Open Transaction History and choose the receipt export action. Enter an email address you control and verify its code. Select the date range and request the export. The export contains your successful recharge records in CSV format. Queued or accepted by the email provider does not mean delivered to your inbox. Check export status before retrying. Test records are labelled as test records.",
      },
    },
    safety: {
      region: "India",
      emergency: "Emergency services",
      cybercrime: "Financial cyber fraud reporting",
      note: "For immediate danger, contact emergency services directly. Dilki cannot dispatch emergency assistance. Use the financial cyber fraud helpline to report financial cyber fraud.",
    },
    notices: {
      RECHARGE_SUCCEEDED: {
        title: "Recharge confirmed",
        body: "Your recharge was confirmed and the purchased diamonds were credited. Open Wallet to view the order.",
      },
      RECHARGE_FAILED: {
        title: "Recharge not completed",
        body: "This recharge did not complete successfully. Check the original order in Wallet before trying another payment.",
      },
      VERIFICATION_APPROVED: {
        title: "Host verification approved",
        body: "Your host verification was approved. Open your verification screen to complete any remaining activation steps.",
      },
      VERIFICATION_REJECTED: {
        title: "Host verification needs attention",
        body: "Your host verification was not approved. Open your verification screen for the decision and available next steps.",
      },
      SAFETY_WARNING: {
        title: "Account safety notice",
        body: "A safety notice needs your attention. Open the notice, read its details and acknowledge it when requested.",
      },
      SAFETY_REVERSED: {
        title: "Safety action reversed",
        body: "A safety action on your account was reversed. Your current account status determines which features are available.",
      },
      RECEIPT_ACCEPTED: {
        title: "Receipt email accepted",
        body: "The email provider accepted your receipt export. Inbox delivery may take time. Check the export status in Wallet.",
      },
      RECEIPT_FAILED: {
        title: "Receipt export could not be sent",
        body: "Your receipt export could not be sent. Open Wallet to check its status before retrying.",
      },
    },
  },
  hi: {
    categories: {
      calls: "कॉल",
      wallet: "वॉलेट और रसीदें",
      safety: "सुरक्षा",
      account: "खाता",
    },
    articles: {
      "calls-start": {
        question: "कॉल शुरू करने के लिए क्या चाहिए?",
        answer:
          "माइक्रोफ़ोन की अनुमति दें और स्थिर इंटरनेट कनेक्शन इस्तेमाल करें। वीडियो के लिए कैमरे की अनुमति भी चाहिए। होस्ट उपलब्ध होना चाहिए और चुनी गई कॉल सुविधा चालू होनी चाहिए। सशुल्क कॉल से पहले दिखाई गई दर और उपलब्ध डायमंड जाँचें। सर्वर कॉल की अवधि और अंतिम शुल्क की पुष्टि करता है।",
      },
      "recharge-history": {
        question: "रिचार्ज की स्थिति और लेनदेन का इतिहास कहाँ देखें?",
        answer:
          "वॉलेट में लेनदेन का इतिहास खोलें। खरीद खोलकर उसकी मौजूदा स्थिति देखें और उपलब्ध होने पर स्थिति जाँचें दबाएँ। सर्वर से भुगतान की पुष्टि के बाद ही डायमंड मिलते हैं। लंबित भुगतान या बंद किया गया चेकआउट सफलता का प्रमाण नहीं है। दोबारा भुगतान करने से पहले मूल ऑर्डर जाँचें। परीक्षण भुगतान वास्तविक भुगतान नहीं हैं।",
      },
      "withdrawals-unavailable": {
        question: "क्या होस्ट अभी अपनी कमाई निकाल सकते हैं?",
        answer:
          "निकासी और वित्तीय KYC अभी उपलब्ध नहीं हैं। होस्ट की कमाई रुपये में दर्ज होती है और उपयोगकर्ता के डायमंड से अलग है। बैंक विवरण या दस्तावेज़ चैट में न भेजें। कमाई का बैलेंस दिखने का अर्थ यह नहीं है कि भुगतान भेज दिया गया है।",
      },
      "report-block": {
        question: "किसी की रिपोर्ट करके उसे ब्लॉक कैसे करें?",
        answer:
          "होस्ट प्रोफ़ाइल या कॉल से रिपोर्ट और ब्लॉक का विकल्प चुनें। कारण चुनें और पासवर्ड या निजी संपर्क विवरण साझा किए बिना घटना बताएँ। रिपोर्ट भेजने के बाद दिखने वाला केस संदर्भ सुरक्षित रखें। ब्लॉक करने से उस खाते के साथ अनुमत बातचीत रुकती है; आपातकालीन सेवाओं को सूचना नहीं जाती। आपातकालीन संसाधनों के लिए सुरक्षा केंद्र खोलें।",
      },
      "account-restoration": {
        question: "हटाने के लिए निर्धारित खाता वापस मिल सकता है?",
        answer:
          "खाता हटाने में सामान्यतः 14 दिन की मोहलत होती है। पंजीकृत फ़ोन से साइन इन करें और दिखाई गई समय सीमा से पहले खाता बहाल करें चुनें। ऐप में दिखाई गई बहाली की पात्रता लागू होती है। बहाली से पात्र खाता डेटा और बैलेंस सुरक्षित रहते हैं और होस्ट ऑफ़लाइन रहते हैं। स्थायी रूप से मिटाए गए खाते बहाल नहीं हो सकते।",
      },
      "receipt-export": {
        question: "खरीद की रसीदों का सारांश ईमेल पर कैसे भेजें?",
        answer:
          "लेनदेन का इतिहास खोलकर रसीद निर्यात का विकल्प चुनें। अपने नियंत्रण वाला ईमेल पता दर्ज करें और उसका कोड सत्यापित करें। तारीखों की सीमा चुनकर निर्यात का अनुरोध करें। इसमें सफल रिचार्ज के रिकॉर्ड CSV प्रारूप में होते हैं। कतार में होना या ईमेल प्रदाता का स्वीकार करना इनबॉक्स में पहुँचने की पुष्टि नहीं है। दोबारा अनुरोध करने से पहले निर्यात की स्थिति देखें। परीक्षण रिकॉर्ड पर परीक्षण का चिह्न होता है।",
      },
    },
    safety: {
      region: "भारत",
      emergency: "आपातकालीन सेवाएँ",
      cybercrime: "वित्तीय साइबर धोखाधड़ी की रिपोर्ट",
      note: "तत्काल खतरे में सीधे आपातकालीन सेवाओं से संपर्क करें। Dilki आपातकालीन सहायता भेज नहीं सकता। वित्तीय साइबर धोखाधड़ी की रिपोर्ट के लिए वित्तीय साइबर धोखाधड़ी हेल्पलाइन का उपयोग करें।",
    },
    notices: {
      RECHARGE_SUCCEEDED: {
        title: "रिचार्ज की पुष्टि हुई",
        body: "आपके रिचार्ज की पुष्टि हुई और खरीदे गए डायमंड जोड़ दिए गए हैं। ऑर्डर देखने के लिए वॉलेट खोलें।",
      },
      RECHARGE_FAILED: {
        title: "रिचार्ज पूरा नहीं हुआ",
        body: "यह रिचार्ज सफलतापूर्वक पूरा नहीं हुआ। दोबारा भुगतान करने से पहले वॉलेट में मूल ऑर्डर जाँचें।",
      },
      VERIFICATION_APPROVED: {
        title: "होस्ट सत्यापन स्वीकृत",
        body: "आपका होस्ट सत्यापन स्वीकृत हो गया है। सक्रिय करने के बाकी चरण पूरे करने के लिए सत्यापन स्क्रीन खोलें।",
      },
      VERIFICATION_REJECTED: {
        title: "होस्ट सत्यापन पर ध्यान दें",
        body: "आपका होस्ट सत्यापन स्वीकृत नहीं हुआ। निर्णय और उपलब्ध अगले चरण देखने के लिए सत्यापन स्क्रीन खोलें।",
      },
      SAFETY_WARNING: {
        title: "खाते की सुरक्षा सूचना",
        body: "एक सुरक्षा सूचना पर आपका ध्यान चाहिए। सूचना खोलकर विवरण पढ़ें और माँगे जाने पर पावती दें।",
      },
      SAFETY_REVERSED: {
        title: "सुरक्षा कार्रवाई वापस ली गई",
        body: "आपके खाते पर की गई एक सुरक्षा कार्रवाई वापस ली गई है। उपलब्ध सुविधाएँ खाते की मौजूदा स्थिति पर निर्भर हैं।",
      },
      RECEIPT_ACCEPTED: {
        title: "रसीद का ईमेल स्वीकार हुआ",
        body: "ईमेल प्रदाता ने आपकी रसीदों का निर्यात स्वीकार किया है। इनबॉक्स में पहुँचने में समय लग सकता है। वॉलेट में निर्यात की स्थिति देखें।",
      },
      RECEIPT_FAILED: {
        title: "रसीदों का निर्यात भेजा नहीं जा सका",
        body: "आपकी रसीदों का निर्यात भेजा नहीं जा सका। दोबारा अनुरोध करने से पहले वॉलेट में उसकी स्थिति देखें।",
      },
    },
  },
  kn: {
    categories: {
      calls: "ಕರೆಗಳು",
      wallet: "ವಾಲೆಟ್ ಮತ್ತು ರಸೀದಿಗಳು",
      safety: "ಸುರಕ್ಷತೆ",
      account: "ಖಾತೆ",
    },
    articles: {
      "calls-start": {
        question: "ಕರೆ ಪ್ರಾರಂಭಿಸಲು ಏನು ಬೇಕು?",
        answer:
          "ಮೈಕ್ರೊಫೋನ್ ಅನುಮತಿ ನೀಡಿ ಮತ್ತು ಸ್ಥಿರ ಇಂಟರ್ನೆಟ್ ಸಂಪರ್ಕ ಬಳಸಿ. ವೀಡಿಯೊಗೆ ಕ್ಯಾಮೆರಾ ಅನುಮತಿಯೂ ಬೇಕು. ಹೋಸ್ಟ್ ಲಭ್ಯವಿರಬೇಕು ಮತ್ತು ಆಯ್ಕೆ ಮಾಡಿದ ಕರೆ ಸೌಲಭ್ಯವನ್ನು ಸಕ್ರಿಯಗೊಳಿಸಿರಬೇಕು. ಶುಲ್ಕದ ಕರೆಗೆ ಮೊದಲು ತೋರಿಸಿರುವ ದರ ಮತ್ತು ಲಭ್ಯವಿರುವ ಡೈಮಂಡ್‌ಗಳನ್ನು ಪರಿಶೀಲಿಸಿ. ಸರ್ವರ್ ಕರೆ ಅವಧಿ ಮತ್ತು ಅಂತಿಮ ಶುಲ್ಕವನ್ನು ದೃಢಪಡಿಸುತ್ತದೆ.",
      },
      "recharge-history": {
        question: "ರೀಚಾರ್ಜ್ ಸ್ಥಿತಿ ಮತ್ತು ವಹಿವಾಟಿನ ಇತಿಹಾಸವನ್ನು ಎಲ್ಲಿ ನೋಡಬಹುದು?",
        answer:
          "ವಾಲೆಟ್‌ನಲ್ಲಿ ವಹಿವಾಟಿನ ಇತಿಹಾಸ ತೆರೆಯಿರಿ. ಖರೀದಿಯನ್ನು ತೆರೆದು ಅದರ ಪ್ರಸ್ತುತ ಸ್ಥಿತಿಯನ್ನು ನೋಡಿ; ಲಭ್ಯವಿದ್ದಾಗ ಸ್ಥಿತಿ ಪರಿಶೀಲಿಸಿ ಆಯ್ಕೆ ಬಳಸಿ. ಸರ್ವರ್ ಪಾವತಿಯನ್ನು ದೃಢಪಡಿಸಿದ ನಂತರ ಮಾತ್ರ ಡೈಮಂಡ್‌ಗಳು ಸೇರುತ್ತವೆ. ಬಾಕಿಯಿರುವ ಪಾವತಿ ಅಥವಾ ಮುಚ್ಚಿದ ಚೆಕ್‌ಔಟ್ ಯಶಸ್ಸಿನ ಪುರಾವೆಯಲ್ಲ. ಮತ್ತೆ ಪಾವತಿಸುವ ಮೊದಲು ಮೂಲ ಆರ್ಡರ್ ಪರಿಶೀಲಿಸಿ. ಪರೀಕ್ಷಾ ಪಾವತಿಗಳು ನೈಜ ಪಾವತಿಗಳಲ್ಲ.",
      },
      "withdrawals-unavailable": {
        question: "ಹೋಸ್ಟ್‌ಗಳು ಈಗ ತಮ್ಮ ಗಳಿಕೆಯನ್ನು ಹಿಂಪಡೆಯಬಹುದೇ?",
        answer:
          "ಹಣ ಹಿಂಪಡೆಯುವಿಕೆ ಮತ್ತು ಹಣಕಾಸಿನ KYC ಇನ್ನೂ ಲಭ್ಯವಿಲ್ಲ. ಹೋಸ್ಟ್ ಗಳಿಕೆಯನ್ನು ರೂಪಾಯಿಗಳಲ್ಲಿ ದಾಖಲಿಸಲಾಗುತ್ತದೆ; ಅದು ಬಳಕೆದಾರರ ಡೈಮಂಡ್‌ಗಳಿಂದ ಪ್ರತ್ಯೇಕವಾಗಿದೆ. ಬ್ಯಾಂಕ್ ವಿವರಗಳು ಅಥವಾ ದಾಖಲೆಗಳನ್ನು ಚಾಟ್ ಮೂಲಕ ಕಳುಹಿಸಬೇಡಿ. ಗಳಿಕೆಯ ಶಿಲ್ಕು ಕಾಣಿಸುವುದರಿಂದ ಹಣ ಪಾವತಿಸಲಾಗಿದೆ ಎಂದರ್ಥವಲ್ಲ.",
      },
      "report-block": {
        question: "ಯಾರನ್ನಾದರೂ ವರದಿ ಮಾಡಿ ಬ್ಲಾಕ್ ಮಾಡುವುದು ಹೇಗೆ?",
        answer:
          "ಹೋಸ್ಟ್ ಪ್ರೊಫೈಲ್ ಅಥವಾ ಕರೆಯಿಂದ ವರದಿ ಮತ್ತು ಬ್ಲಾಕ್ ಆಯ್ಕೆ ಬಳಸಿ. ಕಾರಣವನ್ನು ಆಯ್ದು, ಪಾಸ್‌ವರ್ಡ್ ಅಥವಾ ಖಾಸಗಿ ಸಂಪರ್ಕ ವಿವರಗಳನ್ನು ಹಂಚಿಕೊಳ್ಳದೆ ನಡೆದದ್ದನ್ನು ವಿವರಿಸಿ. ಸಲ್ಲಿಸಿದ ನಂತರ ಕಾಣುವ ಪ್ರಕರಣದ ಉಲ್ಲೇಖವನ್ನು ಉಳಿಸಿ. ಬ್ಲಾಕ್ ಮಾಡುವುದರಿಂದ ಆ ಖಾತೆಯೊಂದಿಗೆ ಅನುಮತಿಸಲಾದ ಸಂವಹನ ನಿಲ್ಲುತ್ತದೆ; ತುರ್ತು ಸೇವೆಗಳಿಗೆ ಮಾಹಿತಿ ಹೋಗುವುದಿಲ್ಲ. ತುರ್ತು ಸಂಪನ್ಮೂಲಗಳಿಗಾಗಿ ಸುರಕ್ಷತಾ ಕೇಂದ್ರ ತೆರೆಯಿರಿ.",
      },
      "account-restoration": {
        question: "ಅಳಿಸಲು ನಿಗದಿಪಡಿಸಿದ ಖಾತೆಯನ್ನು ಮರುಸ್ಥಾಪಿಸಬಹುದೇ?",
        answer:
          "ಖಾತೆ ಅಳಿಸುವಿಕೆಗೆ ಸಾಮಾನ್ಯವಾಗಿ 14 ದಿನಗಳ ಕಾಲಾವಕಾಶವಿರುತ್ತದೆ. ನೋಂದಾಯಿತ ಫೋನ್ ಬಳಸಿ ಸೈನ್ ಇನ್ ಮಾಡಿ ಮತ್ತು ತೋರಿಸಿರುವ ಗಡುವಿನ ಮೊದಲು ಖಾತೆ ಮರುಸ್ಥಾಪಿಸಿ ಆಯ್ಕೆ ಬಳಸಿ. ಆ್ಯಪ್‌ನಲ್ಲಿ ತೋರಿಸಿರುವ ಮರುಸ್ಥಾಪನೆ ಅರ್ಹತೆ ಅನ್ವಯಿಸುತ್ತದೆ. ಮರುಸ್ಥಾಪನೆಯು ಅರ್ಹ ಖಾತೆ ಮಾಹಿತಿ ಮತ್ತು ಶಿಲ್ಕನ್ನು ಉಳಿಸುತ್ತದೆ; ಹೋಸ್ಟ್‌ಗಳು ಆಫ್‌ಲೈನ್‌ನಲ್ಲೇ ಇರುತ್ತಾರೆ. ಶಾಶ್ವತವಾಗಿ ಅಳಿಸಿದ ಖಾತೆಗಳನ್ನು ಮರುಸ್ಥಾಪಿಸಲಾಗುವುದಿಲ್ಲ.",
      },
      "receipt-export": {
        question: "ಖರೀದಿ ರಸೀದಿಗಳ ಸಾರಾಂಶವನ್ನು ಇಮೇಲ್ ಮಾಡುವುದು ಹೇಗೆ?",
        answer:
          "ವಹಿವಾಟಿನ ಇತಿಹಾಸ ತೆರೆಯಿರಿ ಮತ್ತು ರಸೀದಿ ರಫ್ತು ಆಯ್ಕೆ ಬಳಸಿ. ನಿಮ್ಮ ನಿಯಂತ್ರಣದಲ್ಲಿರುವ ಇಮೇಲ್ ವಿಳಾಸ ನಮೂದಿಸಿ ಅದರ ಕೋಡ್ ಪರಿಶೀಲಿಸಿ. ದಿನಾಂಕದ ಅವಧಿಯನ್ನು ಆಯ್ದು ರಫ್ತು ವಿನಂತಿಸಿ. ಯಶಸ್ವಿ ರೀಚಾರ್ಜ್ ದಾಖಲೆಗಳು CSV ರೂಪದಲ್ಲಿರುತ್ತವೆ. ಸರದಿಯಲ್ಲಿರುವುದು ಅಥವಾ ಇಮೇಲ್ ಸೇವೆಯು ಸ್ವೀಕರಿಸಿರುವುದು ಇನ್‌ಬಾಕ್ಸ್‌ಗೆ ತಲುಪಿದ ದೃಢೀಕರಣವಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸುವ ಮೊದಲು ರಫ್ತು ಸ್ಥಿತಿ ನೋಡಿ. ಪರೀಕ್ಷಾ ದಾಖಲೆಗಳನ್ನು ಪರೀಕ್ಷೆ ಎಂದು ಗುರುತಿಸಲಾಗುತ್ತದೆ.",
      },
    },
    safety: {
      region: "ಭಾರತ",
      emergency: "ತುರ್ತು ಸೇವೆಗಳು",
      cybercrime: "ಹಣಕಾಸು ಸೈಬರ್ ವಂಚನೆ ವರದಿ",
      note: "ತಕ್ಷಣದ ಅಪಾಯವಿದ್ದರೆ ನೇರವಾಗಿ ತುರ್ತು ಸೇವೆಗಳನ್ನು ಸಂಪರ್ಕಿಸಿ. Dilki ತುರ್ತು ನೆರವನ್ನು ಕಳುಹಿಸಲು ಸಾಧ್ಯವಿಲ್ಲ. ಹಣಕಾಸು ಸೈಬರ್ ವಂಚನೆಯನ್ನು ವರದಿ ಮಾಡಲು ಅದರ ಸಹಾಯವಾಣಿಯನ್ನು ಬಳಸಿ.",
    },
    notices: {
      RECHARGE_SUCCEEDED: {
        title: "ರೀಚಾರ್ಜ್ ದೃಢಪಟ್ಟಿದೆ",
        body: "ನಿಮ್ಮ ರೀಚಾರ್ಜ್ ದೃಢಪಟ್ಟಿದೆ ಮತ್ತು ಖರೀದಿಸಿದ ಡೈಮಂಡ್‌ಗಳು ಸೇರಿವೆ. ಆರ್ಡರ್ ನೋಡಲು ವಾಲೆಟ್ ತೆರೆಯಿರಿ.",
      },
      RECHARGE_FAILED: {
        title: "ರೀಚಾರ್ಜ್ ಪೂರ್ಣವಾಗಿಲ್ಲ",
        body: "ಈ ರೀಚಾರ್ಜ್ ಯಶಸ್ವಿಯಾಗಿ ಪೂರ್ಣವಾಗಿಲ್ಲ. ಮತ್ತೆ ಪಾವತಿಸುವ ಮೊದಲು ವಾಲೆಟ್‌ನಲ್ಲಿ ಮೂಲ ಆರ್ಡರ್ ಪರಿಶೀಲಿಸಿ.",
      },
      VERIFICATION_APPROVED: {
        title: "ಹೋಸ್ಟ್ ಪರಿಶೀಲನೆ ಅನುಮೋದಿಸಲಾಗಿದೆ",
        body: "ನಿಮ್ಮ ಹೋಸ್ಟ್ ಪರಿಶೀಲನೆ ಅನುಮೋದಿಸಲಾಗಿದೆ. ಉಳಿದ ಸಕ್ರಿಯಗೊಳಿಸುವ ಹಂತಗಳಿಗಾಗಿ ಪರಿಶೀಲನೆ ಪರದೆ ತೆರೆಯಿರಿ.",
      },
      VERIFICATION_REJECTED: {
        title: "ಹೋಸ್ಟ್ ಪರಿಶೀಲನೆಗೆ ಗಮನ ಬೇಕು",
        body: "ನಿಮ್ಮ ಹೋಸ್ಟ್ ಪರಿಶೀಲನೆ ಅನುಮೋದನೆಯಾಗಿಲ್ಲ. ನಿರ್ಧಾರ ಮತ್ತು ಮುಂದಿನ ಲಭ್ಯ ಹಂತಗಳಿಗಾಗಿ ಪರಿಶೀಲನೆ ಪರದೆ ತೆರೆಯಿರಿ.",
      },
      SAFETY_WARNING: {
        title: "ಖಾತೆಯ ಸುರಕ್ಷತಾ ಸೂಚನೆ",
        body: "ಸುರಕ್ಷತಾ ಸೂಚನೆಗೆ ನಿಮ್ಮ ಗಮನ ಬೇಕು. ಸೂಚನೆ ತೆರೆದು ವಿವರ ಓದಿ; ಕೇಳಿದಾಗ ಓದಿರುವುದನ್ನು ದೃಢಪಡಿಸಿ.",
      },
      SAFETY_REVERSED: {
        title: "ಸುರಕ್ಷತಾ ಕ್ರಮ ಹಿಂಪಡೆಯಲಾಗಿದೆ",
        body: "ನಿಮ್ಮ ಖಾತೆಯ ಮೇಲಿನ ಸುರಕ್ಷತಾ ಕ್ರಮವನ್ನು ಹಿಂಪಡೆಯಲಾಗಿದೆ. ಲಭ್ಯ ಸೌಲಭ್ಯಗಳು ಖಾತೆಯ ಪ್ರಸ್ತುತ ಸ್ಥಿತಿಯನ್ನು ಅವಲಂಬಿಸಿವೆ.",
      },
      RECEIPT_ACCEPTED: {
        title: "ರಸೀದಿ ಇಮೇಲ್ ಸ್ವೀಕರಿಸಲಾಗಿದೆ",
        body: "ಇಮೇಲ್ ಸೇವೆಯು ನಿಮ್ಮ ರಸೀದಿ ರಫ್ತನ್ನು ಸ್ವೀಕರಿಸಿದೆ. ಇನ್‌ಬಾಕ್ಸ್‌ಗೆ ತಲುಪಲು ಸಮಯ ಬೇಕಾಗಬಹುದು. ವಾಲೆಟ್‌ನಲ್ಲಿ ರಫ್ತು ಸ್ಥಿತಿ ನೋಡಿ.",
      },
      RECEIPT_FAILED: {
        title: "ರಸೀದಿ ರಫ್ತು ಕಳುಹಿಸಲಾಗಲಿಲ್ಲ",
        body: "ನಿಮ್ಮ ರಸೀದಿ ರಫ್ತನ್ನು ಕಳುಹಿಸಲಾಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸುವ ಮೊದಲು ವಾಲೆಟ್‌ನಲ್ಲಿ ಅದರ ಸ್ಥಿತಿ ನೋಡಿ.",
      },
    },
  },
  ta: {
    categories: {
      calls: "அழைப்புகள்",
      wallet: "வாலட் மற்றும் ரசீதுகள்",
      safety: "பாதுகாப்பு",
      account: "கணக்கு",
    },
    articles: {
      "calls-start": {
        question: "அழைப்பைத் தொடங்க என்ன தேவை?",
        answer:
          "மைக்ரோஃபோன் அனுமதி வழங்கி நிலையான இணைய இணைப்பைப் பயன்படுத்துங்கள். வீடியோவிற்கு கேமரா அனுமதியும் தேவை. ஹோஸ்ட் கிடைக்க வேண்டும்; தேர்ந்தெடுத்த அழைப்பு வசதியை இயக்கியிருக்க வேண்டும். கட்டண அழைப்புக்கு முன் காட்டப்படும் விலையையும் கிடைக்கும் டைமண்டுகளையும் சரிபாருங்கள். அழைப்பின் நேரத்தையும் இறுதிக் கட்டணத்தையும் சேவையகம் உறுதிசெய்கிறது.",
      },
      "recharge-history": {
        question:
          "ரீசார்ஜ் நிலையையும் பரிவர்த்தனை வரலாற்றையும் எங்கு பார்க்கலாம்?",
        answer:
          "வாலட்டில் பரிவர்த்தனை வரலாற்றைத் திறக்கவும். வாங்கிய பதிவைத் திறந்து தற்போதைய நிலையைப் பாருங்கள்; கிடைக்கும்போது நிலையைச் சரிபார் என்பதைப் பயன்படுத்துங்கள். சேவையகம் பணம் செலுத்தியதை உறுதிசெய்த பிறகே டைமண்டுகள் சேர்க்கப்படும். நிலுவைப் பணம் அல்லது மூடப்பட்ட செக்அவுட் வெற்றிக்கான ஆதாரம் அல்ல. மீண்டும் செலுத்தும்முன் அசல் ஆர்டரைச் சரிபாருங்கள். சோதனைப் பணப்பரிவர்த்தனைகள் உண்மையான பணப்பரிவர்த்தனைகள் அல்ல.",
      },
      "withdrawals-unavailable": {
        question: "ஹோஸ்ட்கள் இப்போது வருமானத்தைப் பெற முடியுமா?",
        answer:
          "பணம் எடுத்தலும் நிதி KYC வசதியும் இன்னும் கிடைக்கவில்லை. ஹோஸ்ட் வருமானம் ரூபாயில் பதிவாகிறது; அது பயனரின் டைமண்டுகளிலிருந்து தனியானது. வங்கி விவரங்களையோ ஆவணங்களையோ அரட்டையில் அனுப்பாதீர்கள். வருமான இருப்பு தெரிவது பணம் அனுப்பப்பட்டதைக் குறிக்காது.",
      },
      "report-block": {
        question: "ஒருவரைப் புகாரளித்துத் தடுப்பது எப்படி?",
        answer:
          "ஹோஸ்ட் சுயவிவரத்தில் அல்லது அழைப்பிலிருந்து புகாரளித்துத் தடு என்பதைப் பயன்படுத்துங்கள். காரணத்தைத் தேர்ந்தெடுத்து, கடவுச்சொற்கள் அல்லது தனிப்பட்ட தொடர்பு விவரங்களைப் பகிராமல் நடந்ததை விவரியுங்கள். சமர்ப்பித்த பிறகு காட்டப்படும் வழக்கு குறிப்பைச் சேமியுங்கள். தடுப்பது அந்தக் கணக்குடன் அனுமதிக்கப்பட்ட தொடர்புகளை நிறுத்தும்; அவசர சேவைகளுக்கு தகவல் அனுப்பாது. அவசர உதவி விவரங்களுக்குப் பாதுகாப்பு மையத்தைத் திறக்கவும்.",
      },
      "account-restoration": {
        question: "நீக்கத் திட்டமிடப்பட்ட கணக்கை மீட்டெடுக்க முடியுமா?",
        answer:
          "கணக்கு நீக்கத்திற்கு பொதுவாக 14 நாள் அவகாசம் உண்டு. பதிவுசெய்த தொலைபேசியுடன் உள்நுழைந்து, காட்டப்படும் காலக்கெடுவுக்கு முன் கணக்கை மீட்டெடு என்பதைப் பயன்படுத்துங்கள். செயலியில் காட்டப்படும் மீட்புத் தகுதி பொருந்தும். மீட்டெடுப்பது தகுதியான கணக்குத் தரவையும் இருப்பையும் பாதுகாக்கும்; ஹோஸ்ட்கள் ஆஃப்லைனிலேயே இருப்பார்கள். நிரந்தரமாக அழிக்கப்பட்ட கணக்குகளை மீட்டெடுக்க முடியாது.",
      },
      "receipt-export": {
        question: "வாங்கிய ரசீதுகளின் சுருக்கத்தை மின்னஞ்சலில் பெறுவது எப்படி?",
        answer:
          "பரிவர்த்தனை வரலாற்றைத் திறந்து ரசீது ஏற்றுமதியைத் தேர்ந்தெடுங்கள். உங்கள் கட்டுப்பாட்டில் உள்ள மின்னஞ்சல் முகவரியை உள்ளிட்டு அதன் குறியீட்டைச் சரிபாருங்கள். தேதிகளின் வரம்பைத் தேர்ந்தெடுத்து ஏற்றுமதியைக் கோருங்கள். வெற்றிகரமான ரீசார்ஜ் பதிவுகள் CSV வடிவில் இருக்கும். வரிசையில் இருப்பதோ மின்னஞ்சல் சேவை ஏற்றுக்கொண்டதோ இன்பாக்ஸில் கிடைத்ததை உறுதிசெய்யாது. மீண்டும் முயலும்முன் ஏற்றுமதி நிலையைப் பாருங்கள். சோதனைப் பதிவுகள் சோதனை எனக் குறிக்கப்படும்.",
      },
    },
    safety: {
      region: "இந்தியா",
      emergency: "அவசர சேவைகள்",
      cybercrime: "நிதி இணைய மோசடிப் புகார்",
      note: "உடனடி ஆபத்தில் அவசர சேவைகளை நேரடியாகத் தொடர்புகொள்ளுங்கள். Dilki அவசர உதவியை அனுப்ப முடியாது. நிதி இணைய மோசடியைப் புகாரளிக்க அதற்கான உதவி எண்ணைப் பயன்படுத்துங்கள்.",
    },
    notices: {
      RECHARGE_SUCCEEDED: {
        title: "ரீசார்ஜ் உறுதிசெய்யப்பட்டது",
        body: "உங்கள் ரீசார்ஜ் உறுதிசெய்யப்பட்டு வாங்கிய டைமண்டுகள் சேர்க்கப்பட்டன. ஆர்டரைப் பார்க்க வாலட்டைத் திறக்கவும்.",
      },
      RECHARGE_FAILED: {
        title: "ரீசார்ஜ் முடியவில்லை",
        body: "இந்த ரீசார்ஜ் வெற்றிகரமாக முடியவில்லை. மீண்டும் பணம் செலுத்தும்முன் வாலட்டில் அசல் ஆர்டரைச் சரிபாருங்கள்.",
      },
      VERIFICATION_APPROVED: {
        title: "ஹோஸ்ட் சரிபார்ப்பு அங்கீகரிக்கப்பட்டது",
        body: "உங்கள் ஹோஸ்ட் சரிபார்ப்பு அங்கீகரிக்கப்பட்டது. மீதமுள்ள செயல்படுத்தும் படிகளுக்குச் சரிபார்ப்புத் திரையைத் திறக்கவும்.",
      },
      VERIFICATION_REJECTED: {
        title: "ஹோஸ்ட் சரிபார்ப்பில் கவனம் தேவை",
        body: "உங்கள் ஹோஸ்ட் சரிபார்ப்பு அங்கீகரிக்கப்படவில்லை. முடிவையும் கிடைக்கும் அடுத்த படிகளையும் காண சரிபார்ப்புத் திரையைத் திறக்கவும்.",
      },
      SAFETY_WARNING: {
        title: "கணக்குப் பாதுகாப்பு அறிவிப்பு",
        body: "பாதுகாப்பு அறிவிப்பில் உங்கள் கவனம் தேவை. அறிவிப்பைத் திறந்து விவரங்களைப் படித்து, கேட்கப்பட்டால் படித்ததை உறுதிசெய்யுங்கள்.",
      },
      SAFETY_REVERSED: {
        title: "பாதுகாப்பு நடவடிக்கை திரும்பப் பெறப்பட்டது",
        body: "உங்கள் கணக்கின் மீதான ஒரு பாதுகாப்பு நடவடிக்கை திரும்பப் பெறப்பட்டது. கிடைக்கும் வசதிகள் தற்போதைய கணக்கு நிலையைப் பொறுத்தவை.",
      },
      RECEIPT_ACCEPTED: {
        title: "ரசீது மின்னஞ்சல் ஏற்கப்பட்டது",
        body: "மின்னஞ்சல் சேவை உங்கள் ரசீது ஏற்றுமதியை ஏற்றுக்கொண்டது. இன்பாக்ஸில் கிடைக்க நேரம் ஆகலாம். வாலட்டில் ஏற்றுமதி நிலையைப் பாருங்கள்.",
      },
      RECEIPT_FAILED: {
        title: "ரசீது ஏற்றுமதியை அனுப்ப முடியவில்லை",
        body: "உங்கள் ரசீது ஏற்றுமதியை அனுப்ப முடியவில்லை. மீண்டும் முயலும்முன் வாலட்டில் அதன் நிலையைப் பாருங்கள்.",
      },
    },
  },
  te: {
    categories: {
      calls: "కాల్‌లు",
      wallet: "వాలెట్ మరియు రసీదులు",
      safety: "భద్రత",
      account: "ఖాతా",
    },
    articles: {
      "calls-start": {
        question: "కాల్ ప్రారంభించడానికి ఏమి కావాలి?",
        answer:
          "మైక్రోఫోన్ అనుమతి ఇచ్చి స్థిరమైన ఇంటర్నెట్ కనెక్షన్ ఉపయోగించండి. వీడియోకు కెమెరా అనుమతి కూడా అవసరం. హోస్ట్ అందుబాటులో ఉండాలి; ఎంచుకున్న కాల్ సదుపాయాన్ని ప్రారంభించి ఉండాలి. చెల్లింపు కాల్‌కు ముందు చూపిన ధరను, అందుబాటులో ఉన్న డైమండ్‌లను తనిఖీ చేయండి. సర్వర్ కాల్ వ్యవధిని, తుది ఛార్జీని నిర్ధారిస్తుంది.",
      },
      "recharge-history": {
        question: "రీఛార్జ్ స్థితి, లావాదేవీల చరిత్ర ఎక్కడ చూడాలి?",
        answer:
          "వాలెట్‌లో లావాదేవీల చరిత్ర తెరవండి. కొనుగోలును తెరిచి ప్రస్తుత స్థితిని చూడండి; అందుబాటులో ఉన్నప్పుడు స్థితిని తనిఖీ చేయండి ఎంపికను ఉపయోగించండి. సర్వర్ చెల్లింపును నిర్ధారించిన తర్వాతే డైమండ్‌లు జమ అవుతాయి. పెండింగ్ చెల్లింపు లేదా మూసివేసిన చెక్అవుట్ విజయానికి ఆధారం కాదు. మళ్లీ చెల్లించే ముందు అసలు ఆర్డర్‌ను తనిఖీ చేయండి. పరీక్ష చెల్లింపులు నిజమైన చెల్లింపులు కావు.",
      },
      "withdrawals-unavailable": {
        question: "హోస్ట్‌లు ఇప్పుడు తమ సంపాదనను తీసుకోవచ్చా?",
        answer:
          "డబ్బు ఉపసంహరణ, ఆర్థిక KYC ఇంకా అందుబాటులో లేవు. హోస్ట్ సంపాదన రూపాయల్లో నమోదవుతుంది; అది వినియోగదారు డైమండ్‌లకు వేరు. బ్యాంక్ వివరాలు లేదా పత్రాలను చాట్‌లో పంపవద్దు. సంపాదన నిల్వ కనిపించడం అంటే చెల్లింపు పంపబడిందని కాదు.",
      },
      "report-block": {
        question: "ఒకరిపై ఫిర్యాదు చేసి బ్లాక్ చేయడం ఎలా?",
        answer:
          "హోస్ట్ ప్రొఫైల్‌లో లేదా కాల్ నుంచి ఫిర్యాదు చేసి బ్లాక్ చేయండి ఎంపికను ఉపయోగించండి. కారణం ఎంచుకుని, పాస్‌వర్డ్‌లు లేదా వ్యక్తిగత సంప్రదింపు వివరాలు పంచుకోకుండా జరిగిన విషయాన్ని వివరించండి. సమర్పించిన తర్వాత చూపిన కేసు సూచనను భద్రపరచండి. బ్లాక్ చేయడం ఆ ఖాతాతో అనుమతించిన పరస్పర చర్యలను నిలిపివేస్తుంది; అత్యవసర సేవలకు సమాచారం పంపదు. అత్యవసర వనరుల కోసం భద్రతా కేంద్రం తెరవండి.",
      },
      "account-restoration": {
        question: "తొలగింపునకు నిర్ణయించిన ఖాతాను పునరుద్ధరించవచ్చా?",
        answer:
          "ఖాతా తొలగింపుకు సాధారణంగా 14 రోజుల గడువు ఉంటుంది. నమోదైన ఫోన్‌తో సైన్ ఇన్ చేసి, చూపిన తొలగింపు గడువుకు ముందు ఖాతాను పునరుద్ధరించండి ఎంపికను ఉపయోగించండి. యాప్‌లో చూపిన పునరుద్ధరణ అర్హత వర్తిస్తుంది. పునరుద్ధరణ అర్హమైన ఖాతా డేటా, నిల్వలను కాపాడుతుంది; హోస్ట్‌లు ఆఫ్‌లైన్‌లోనే ఉంటారు. శాశ్వతంగా తొలగించిన ఖాతాలను పునరుద్ధరించలేరు.",
      },
      "receipt-export": {
        question: "కొనుగోలు రసీదుల సారాంశాన్ని ఇమెయిల్‌లో ఎలా పొందాలి?",
        answer:
          "లావాదేవీల చరిత్ర తెరిచి రసీదు ఎగుమతి ఎంపికను ఎంచుకోండి. మీ నియంత్రణలో ఉన్న ఇమెయిల్ చిరునామా ఇచ్చి దాని కోడ్‌ను ధృవీకరించండి. తేదీల పరిధిని ఎంచుకుని ఎగుమతి కోరండి. విజయవంతమైన రీఛార్జ్ రికార్డులు CSV రూపంలో ఉంటాయి. క్యూలో ఉండటం లేదా ఇమెయిల్ సేవ అంగీకరించడం ఇన్‌బాక్స్‌కు చేరిన నిర్ధారణ కాదు. మళ్లీ ప్రయత్నించే ముందు ఎగుమతి స్థితిని చూడండి. పరీక్ష రికార్డులు పరీక్ష అని గుర్తించబడతాయి.",
      },
    },
    safety: {
      region: "భారతదేశం",
      emergency: "అత్యవసర సేవలు",
      cybercrime: "ఆర్థిక సైబర్ మోసం ఫిర్యాదు",
      note: "తక్షణ ప్రమాదంలో నేరుగా అత్యవసర సేవలను సంప్రదించండి. Dilki ద్వారా అత్యవసర సహాయం పంపడం సాధ్యం కాదు. ఆర్థిక సైబర్ మోసాన్ని ఫిర్యాదు చేయడానికి దానికి సంబంధించిన సహాయవాణిని ఉపయోగించండి.",
    },
    notices: {
      RECHARGE_SUCCEEDED: {
        title: "రీఛార్జ్ నిర్ధారించబడింది",
        body: "మీ రీఛార్జ్ నిర్ధారించబడి కొనుగోలు చేసిన డైమండ్‌లు జమ అయ్యాయి. ఆర్డర్ చూడటానికి వాలెట్ తెరవండి.",
      },
      RECHARGE_FAILED: {
        title: "రీఛార్జ్ పూర్తి కాలేదు",
        body: "ఈ రీఛార్జ్ విజయవంతంగా పూర్తి కాలేదు. మళ్లీ చెల్లించే ముందు వాలెట్‌లో అసలు ఆర్డర్‌ను తనిఖీ చేయండి.",
      },
      VERIFICATION_APPROVED: {
        title: "హోస్ట్ ధృవీకరణ ఆమోదించబడింది",
        body: "మీ హోస్ట్ ధృవీకరణ ఆమోదించబడింది. మిగిలిన ప్రారంభ దశలను పూర్తి చేయడానికి ధృవీకరణ తెరను తెరవండి.",
      },
      VERIFICATION_REJECTED: {
        title: "హోస్ట్ ధృవీకరణపై శ్రద్ధ అవసరం",
        body: "మీ హోస్ట్ ధృవీకరణ ఆమోదించబడలేదు. నిర్ణయం, అందుబాటులో ఉన్న తదుపరి దశల కోసం ధృవీకరణ తెరను తెరవండి.",
      },
      SAFETY_WARNING: {
        title: "ఖాతా భద్రతా నోటీసు",
        body: "భద్రతా నోటీసుపై మీ శ్రద్ధ అవసరం. నోటీసు తెరిచి వివరాలు చదవండి; కోరినప్పుడు చదివినట్లు నిర్ధారించండి.",
      },
      SAFETY_REVERSED: {
        title: "భద్రతా చర్య వెనక్కి తీసుకోబడింది",
        body: "మీ ఖాతాపై ఒక భద్రతా చర్య వెనక్కి తీసుకోబడింది. అందుబాటులో ఉన్న సదుపాయాలు ప్రస్తుత ఖాతా స్థితిపై ఆధారపడి ఉంటాయి.",
      },
      RECEIPT_ACCEPTED: {
        title: "రసీదు ఇమెయిల్ అంగీకరించబడింది",
        body: "ఇమెయిల్ సేవ మీ రసీదు ఎగుమతిని అంగీకరించింది. ఇన్‌బాక్స్‌కు చేరడానికి సమయం పట్టవచ్చు. వాలెట్‌లో ఎగుమతి స్థితిని చూడండి.",
      },
      RECEIPT_FAILED: {
        title: "రసీదు ఎగుమతి పంపడం సాధ్యపడలేదు",
        body: "మీ రసీదు ఎగుమతిని పంపడం సాధ్యపడలేదు. మళ్లీ ప్రయత్నించే ముందు వాలెట్‌లో దాని స్థితిని చూడండి.",
      },
    },
  },
};

export function helpPage(language?: string, category?: string, q?: string) {
  const selected = locale(language);
  const copy = translations[selected];
  const query = q?.trim().toLocaleLowerCase(selected) ?? "";
  return {
    categories: categoryDefinitions.map((item) => ({
      ...item,
      title: copy.categories[item.id],
    })),
    articles: articleDefinitions
      .filter((item) => category === undefined || item.category === category)
      .map((item) => ({ ...item, ...copy.articles[item.id] }))
      .filter(
        (item) =>
          !query ||
          `${item.question} ${item.answer}`
            .toLocaleLowerCase(selected)
            .includes(query),
      ),
    content_version: contentVersion,
    content_language: selected,
  };
}

/** Official country resources reviewed before publication; not a list of crisis counselling services. */
export const safetySourceMetadata = {
  country: "IN",
  reviewed_at: "2026-12-08",
  sources: [
    {
      number: "112",
      url: "https://www.mha.gov.in/emergency-response-support-system-erss",
    },
    {
      number: "1930",
      url: "https://www.pib.gov.in/PressReleasePage.aspx?PRID=2226441&lang=2&reg=48",
    },
  ],
} as const;

export function safetyResources(language?: string) {
  const copy = translations[locale(language)].safety;
  return {
    region: copy.region,
    helplines: [
      { kind: "EMERGENCY" as const, number: "112", label: copy.emergency },
      { kind: "HELPLINE" as const, number: "1930", label: copy.cybercrime },
    ],
    note: copy.note,
    content_version: contentVersion,
  };
}

export function noticeText(template: string, language?: string): NoticeCopy {
  if(template==='PAYOUT_KYC_REVIEWED'||template==='PAYOUT_UPDATED'){
    const copy:Record<ContentLanguage,readonly[string,string,string,string]>={
      en:['Test KYC reviewed','Open KYC to see the review result. Test approval does not verify a live payment account.','Test withdrawal updated','Open withdrawal history for the current status and funds held or returned.'],
      hi:['टेस्ट KYC की समीक्षा हुई','समीक्षा परिणाम KYC में देखें। टेस्ट स्वीकृति लाइव भुगतान खाते का सत्यापन नहीं है।','टेस्ट निकासी अपडेट हुई','वर्तमान स्थिति और रोकी या लौटाई गई राशि निकासी इतिहास में देखें।'],
      kn:['ಪರೀಕ್ಷಾ KYC ಪರಿಶೀಲಿಸಲಾಗಿದೆ','ಪರಿಶೀಲನೆಯ ಫಲಿತಾಂಶವನ್ನು KYCಯಲ್ಲಿ ನೋಡಿ. ಪರೀಕ್ಷಾ ಅನುಮೋದನೆ ನೈಜ ಪಾವತಿ ಖಾತೆಯ ಪರಿಶೀಲನೆಯಲ್ಲ.','ಪರೀಕ್ಷಾ ಹಿಂಪಡೆಯುವಿಕೆ ನವೀಕರಿಸಲಾಗಿದೆ','ಪ್ರಸ್ತುತ ಸ್ಥಿತಿ ಮತ್ತು ತಡೆಹಿಡಿದ ಅಥವಾ ಮರಳಿಸಿದ ಮೊತ್ತಕ್ಕಾಗಿ ಇತಿಹಾಸ ನೋಡಿ.'],
      ta:['சோதனை KYC மதிப்பாய்வு செய்யப்பட்டது','முடிவை KYCஇல் காணவும். சோதனை ஒப்புதல் நேரடிப் பணக் கணக்கைச் சரிபார்க்காது.','சோதனைப் பணமெடுப்பு புதுப்பிக்கப்பட்டது','தற்போதைய நிலை மற்றும் பிடித்த அல்லது திருப்பிய தொகையை வரலாற்றில் காணவும்.'],
      te:['పరీక్ష KYC సమీక్షించబడింది','ఫలితాన్ని KYCలో చూడండి. పరీక్ష ఆమోదం నిజమైన చెల్లింపు ఖాతా ధృవీకరణ కాదు.','పరీక్ష ఉపసంహరణ నవీకరించబడింది','ప్రస్తుత స్థితి మరియు నిలిపిన లేదా తిరిగిచ్చిన మొత్తాన్ని చరిత్రలో చూడండి.'],
    };const c=copy[locale(language)],offset=template==='PAYOUT_UPDATED'?2:0;return {title:c[offset]!,body:c[offset+1]!};
  }
  if (!noticeTemplates.includes(template as NoticeTemplate))
    throw new Error("Unknown notice template");
  return {
    ...translations[locale(language)].notices[template as NoticeTemplate],
  };
}

const legalTitles: Record<ContentLanguage, readonly [string, string]> = {
  en: ["Terms of service", "Privacy policy"],
  hi: ["सेवा की शर्तें", "गोपनीयता नीति"],
  kn: ["ಸೇವಾ ನಿಯಮಗಳು", "ಗೌಪ್ಯತಾ ನೀತಿ"],
  ta: ["சேவை விதிமுறைகள்", "தனியுரிமைக் கொள்கை"],
  te: ["సేవా నిబంధనలు", "గోప్యతా విధానం"],
};

export function legalLinks(language?: string) {
  const [terms, privacy] = legalTitles[locale(language)];
  return [
    { type: "terms", title: terms },
    { type: "privacy", title: privacy },
  ];
}
