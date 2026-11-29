/** Versioned profile reference data, owned by the backend; never imports mock/test modules.
 * Codes and translated labels retain the existing app catalogue for compatibility.
 * Union Territory reference: https://www.mha.gov.in/union-territories-divisions
 */
export const profileLocales = ['en', 'hi', 'kn', 'ta', 'te'] as const;
export type ProfileLocale = (typeof profileLocales)[number];
interface ProfileReference {
  readonly code: string;
  readonly names: Readonly<Record<ProfileLocale, string>>;
}

export const profileRules = {
  nickname: { max_length: 20 },
  date_of_birth: { min_age: 18, max_age: 100 },
  languages: { min: 1, max: 5 },
} as const;

/** Approved hosts retain the eight-language limit used by host onboarding. */
export function profileLanguageRules(role: string) {
  return { ...profileRules.languages, max: role === 'HOST' ? 8 : profileRules.languages.max };
}

export const profileLanguages = [
  {
    code: 'hi',
    names: {
      en: 'Hindi',
      hi: 'हिंदी',
      kn: 'ಹಿಂದಿ',
      ta: 'இந்தி',
      te: 'హిందీ',
    },
  },
  {
    code: 'en',
    names: {
      en: 'English',
      hi: 'अंग्रेज़ी',
      kn: 'ಇಂಗ್ಲಿಷ್',
      ta: 'ஆங்கிலம்',
      te: 'ఇంగ్లీష్',
    },
  },
  {
    code: 'kn',
    names: {
      en: 'Kannada',
      hi: 'कन्नड़',
      kn: 'ಕನ್ನಡ',
      ta: 'கன்னடம்',
      te: 'కన్నడ',
    },
  },
  {
    code: 'ta',
    names: {
      en: 'Tamil',
      hi: 'तमिल',
      kn: 'ತಮಿಳು',
      ta: 'தமிழ்',
      te: 'తమిళం',
    },
  },
  {
    code: 'te',
    names: {
      en: 'Telugu',
      hi: 'तेलुगु',
      kn: 'ತೆಲುಗು',
      ta: 'தெலுங்கு',
      te: 'తెలుగు',
    },
  },
  {
    code: 'mr',
    names: {
      en: 'Marathi',
      hi: 'मराठी',
      kn: 'ಮರಾಠಿ',
      ta: 'மராத்தி',
      te: 'మరాఠీ',
    },
  },
  {
    code: 'bn',
    names: {
      en: 'Bengali',
      hi: 'बंगाली',
      kn: 'ಬಂಗಾಳಿ',
      ta: 'வங்காளம்',
      te: 'బెంగాలీ',
    },
  },
  {
    code: 'ml',
    names: {
      en: 'Malayalam',
      hi: 'मलयालम',
      kn: 'ಮಲಯಾಳಂ',
      ta: 'மலையாளம்',
      te: 'మలయాళం',
    },
  },
  {
    code: 'gu',
    names: {
      en: 'Gujarati',
      hi: 'गुजराती',
      kn: 'ಗುಜರಾತಿ',
      ta: 'குஜராத்தி',
      te: 'గుజరాతీ',
    },
  },
  {
    code: 'pa',
    names: {
      en: 'Punjabi',
      hi: 'पंजाबी',
      kn: 'ಪಂಜಾಬಿ',
      ta: 'பஞ்சாபி',
      te: 'పంజాబీ',
    },
  },
  {
    code: 'ur',
    names: {
      en: 'Urdu',
      hi: 'उर्दू',
      kn: 'ಉರ್ದು',
      ta: 'உருது',
      te: 'ఉర్దూ',
    },
  },
  {
    code: 'or',
    names: {
      en: 'Odia',
      hi: 'ओड़िया',
      kn: 'ಒಡಿಯಾ',
      ta: 'ஒடியா',
      te: 'ఒడియా',
    },
  },
] as const satisfies readonly ProfileReference[];

export const profileStates = [
  {
    code: 'AN',
    names: {
      en: 'Andaman & Nicobar Islands',
      hi: 'अंडमान और निकोबार द्वीप समूह',
      kn: 'ಅಂಡಮಾನ್ ಮತ್ತು ನಿಕೋಬಾರ್ ದ್ವೀಪಗಳು',
      ta: 'அந்தமான் நிக்கோபார் தீவுகள்',
      te: 'అండమాన్ నికోబార్ దీవులు',
    },
  },
  {
    code: 'AP',
    names: {
      en: 'Andhra Pradesh',
      hi: 'आंध्र प्रदेश',
      kn: 'ಆಂಧ್ರ ಪ್ರದೇಶ',
      ta: 'ஆந்திரப் பிரதேசம்',
      te: 'ఆంధ్రప్రదేశ్',
    },
  },
  {
    code: 'AR',
    names: {
      en: 'Arunachal Pradesh',
      hi: 'अरुणाचल प्रदेश',
      kn: 'ಅರುಣಾಚಲ ಪ್ರದೇಶ',
      ta: 'அருணாச்சலப் பிரதேசம்',
      te: 'అరుణాచల్ ప్రదేశ్',
    },
  },
  {
    code: 'AS',
    names: {
      en: 'Assam',
      hi: 'असम',
      kn: 'ಅಸ್ಸಾಂ',
      ta: 'அசாம்',
      te: 'అస్సాం',
    },
  },
  {
    code: 'BR',
    names: {
      en: 'Bihar',
      hi: 'बिहार',
      kn: 'ಬಿಹಾರ',
      ta: 'பீகார்',
      te: 'బీహార్',
    },
  },
  {
    code: 'CH',
    names: {
      en: 'Chandigarh',
      hi: 'चंडीगढ़',
      kn: 'ಚಂಡೀಗಢ',
      ta: 'சண்டிகர்',
      te: 'చండీగఢ్',
    },
  },
  {
    code: 'CG',
    names: {
      en: 'Chhattisgarh',
      hi: 'छत्तीसगढ़',
      kn: 'ಛತ್ತೀಸ್‌ಗಢ',
      ta: 'சத்தீஸ்கர்',
      te: 'ఛత్తీస్‌గఢ్',
    },
  },
  {
    code: 'DH',
    names: {
      en: 'Dadra & Nagar Haveli and Daman & Diu',
      hi: 'दादरा और नगर हवेली और दमन और दीव',
      kn: 'ದಾದ್ರಾ ಮತ್ತು ನಗರ್ ಹವೇಲಿ ಹಾಗೂ ದಮನ್ ಮತ್ತು ದಿಯು',
      ta: 'தாத்ரா நகர் ஹவேலி மற்றும் டாமன் டையூ',
      te: 'దాద్రా నగర్ హవేలీ మరియు డామన్ డయ్యూ',
    },
  },
  {
    code: 'DL',
    names: {
      en: 'Delhi',
      hi: 'दिल्ली',
      kn: 'ದೆಹಲಿ',
      ta: 'டெல்லி',
      te: 'ఢిల్లీ',
    },
  },
  {
    code: 'GA',
    names: {
      en: 'Goa',
      hi: 'गोवा',
      kn: 'ಗೋವಾ',
      ta: 'கோவா',
      te: 'గోవా',
    },
  },
  {
    code: 'GJ',
    names: {
      en: 'Gujarat',
      hi: 'गुजरात',
      kn: 'ಗುಜರಾತ್',
      ta: 'குஜராத்',
      te: 'గుజరాత్',
    },
  },
  {
    code: 'HR',
    names: {
      en: 'Haryana',
      hi: 'हरियाणा',
      kn: 'ಹರಿಯಾಣ',
      ta: 'ஹரியானா',
      te: 'హర్యానా',
    },
  },
  {
    code: 'HP',
    names: {
      en: 'Himachal Pradesh',
      hi: 'हिमाचल प्रदेश',
      kn: 'ಹಿಮಾಚಲ ಪ್ರದೇಶ',
      ta: 'இமாச்சலப் பிரதேசம்',
      te: 'హిమాచల్ ప్రదేశ్',
    },
  },
  {
    code: 'JK',
    names: {
      en: 'Jammu & Kashmir',
      hi: 'जम्मू और कश्मीर',
      kn: 'ಜಮ್ಮು ಮತ್ತು ಕಾಶ್ಮೀರ',
      ta: 'ஜம்மு காஷ்மீர்',
      te: 'జమ్మూ కశ్మీర్',
    },
  },
  {
    code: 'JH',
    names: {
      en: 'Jharkhand',
      hi: 'झारखंड',
      kn: 'ಜಾರ್ಖಂಡ್',
      ta: 'ஜார்க்கண்ட்',
      te: 'జార్ఖండ్',
    },
  },
  {
    code: 'KA',
    names: {
      en: 'Karnataka',
      hi: 'कर्नाटक',
      kn: 'ಕರ್ನಾಟಕ',
      ta: 'கர்நாடகா',
      te: 'కర్ణాటక',
    },
  },
  {
    code: 'KL',
    names: {
      en: 'Kerala',
      hi: 'केरल',
      kn: 'ಕೇರಳ',
      ta: 'கேரளா',
      te: 'కేరళ',
    },
  },
  {
    code: 'LA',
    names: {
      en: 'Ladakh',
      hi: 'लद्दाख',
      kn: 'ಲಡಾಖ್',
      ta: 'லடாக்',
      te: 'లడఖ్',
    },
  },
  {
    code: 'LD',
    names: {
      en: 'Lakshadweep',
      hi: 'लक्षद्वीप',
      kn: 'ಲಕ್ಷದ್ವೀಪ',
      ta: 'லட்சத்தீவு',
      te: 'లక్షద్వీప్',
    },
  },
  {
    code: 'MP',
    names: {
      en: 'Madhya Pradesh',
      hi: 'मध्य प्रदेश',
      kn: 'ಮಧ್ಯ ಪ್ರದೇಶ',
      ta: 'மத்தியப் பிரதேசம்',
      te: 'మధ్యప్రదేశ్',
    },
  },
  {
    code: 'MH',
    names: {
      en: 'Maharashtra',
      hi: 'महाराष्ट्र',
      kn: 'ಮಹಾರಾಷ್ಟ್ರ',
      ta: 'மகாராஷ்டிரா',
      te: 'మహారాష్ట్ర',
    },
  },
  {
    code: 'MN',
    names: {
      en: 'Manipur',
      hi: 'मणिपुर',
      kn: 'ಮಣಿಪುರ',
      ta: 'மணிப்பூர்',
      te: 'మణిపూర్',
    },
  },
  {
    code: 'ML',
    names: {
      en: 'Meghalaya',
      hi: 'मेघालय',
      kn: 'ಮೇಘಾಲಯ',
      ta: 'மேகாலயா',
      te: 'మేఘాలయ',
    },
  },
  {
    code: 'MZ',
    names: {
      en: 'Mizoram',
      hi: 'मिज़ोरम',
      kn: 'ಮಿಜೋರಾಂ',
      ta: 'மிசோரம்',
      te: 'మిజోరం',
    },
  },
  {
    code: 'NL',
    names: {
      en: 'Nagaland',
      hi: 'नागालैंड',
      kn: 'ನಾಗಾಲ್ಯಾಂಡ್',
      ta: 'நாகாலாந்து',
      te: 'నాగాలాండ్',
    },
  },
  {
    code: 'OD',
    names: {
      en: 'Odisha',
      hi: 'ओडिशा',
      kn: 'ಒಡಿಶಾ',
      ta: 'ஒடிசா',
      te: 'ఒడిశా',
    },
  },
  {
    code: 'PY',
    names: {
      en: 'Puducherry',
      hi: 'पुडुचेरी',
      kn: 'ಪುದುಚೇರಿ',
      ta: 'புதுச்சேரி',
      te: 'పుదుచ్చేరి',
    },
  },
  {
    code: 'PB',
    names: {
      en: 'Punjab',
      hi: 'पंजाब',
      kn: 'ಪಂಜಾಬ್',
      ta: 'பஞ்சாப்',
      te: 'పంజాబ్',
    },
  },
  {
    code: 'RJ',
    names: {
      en: 'Rajasthan',
      hi: 'राजस्थान',
      kn: 'ರಾಜಸ್ಥಾನ',
      ta: 'ராஜஸ்தான்',
      te: 'రాజస్థాన్',
    },
  },
  {
    code: 'SK',
    names: {
      en: 'Sikkim',
      hi: 'सिक्किम',
      kn: 'ಸಿಕ್ಕಿಂ',
      ta: 'சிக்கிம்',
      te: 'సిక్కిం',
    },
  },
  {
    code: 'TN',
    names: {
      en: 'Tamil Nadu',
      hi: 'तमिलनाडु',
      kn: 'ತಮಿಳುನಾಡು',
      ta: 'தமிழ்நாடு',
      te: 'తమిళనాడు',
    },
  },
  {
    code: 'TG',
    names: {
      en: 'Telangana',
      hi: 'तेलंगाना',
      kn: 'ತೆಲಂಗಾಣ',
      ta: 'தெலங்கானா',
      te: 'తెలంగాణ',
    },
  },
  {
    code: 'TR',
    names: {
      en: 'Tripura',
      hi: 'त्रिपुरा',
      kn: 'ತ್ರಿಪುರಾ',
      ta: 'திரிபுரா',
      te: 'త్రిపుర',
    },
  },
  {
    code: 'UP',
    names: {
      en: 'Uttar Pradesh',
      hi: 'उत्तर प्रदेश',
      kn: 'ಉತ್ತರ ಪ್ರದೇಶ',
      ta: 'உத்தரப் பிரதேசம்',
      te: 'ఉత్తరప్రదేశ్',
    },
  },
  {
    code: 'UK',
    names: {
      en: 'Uttarakhand',
      hi: 'उत्तराखंड',
      kn: 'ಉತ್ತರಾಖಂಡ',
      ta: 'உத்தராகண்ட்',
      te: 'ఉత్తరాఖండ్',
    },
  },
  {
    code: 'WB',
    names: {
      en: 'West Bengal',
      hi: 'पश्चिम बंगाल',
      kn: 'ಪಶ್ಚಿಮ ಬಂಗಾಳ',
      ta: 'மேற்கு வங்கம்',
      te: 'పశ్చిమ బెంగాల్',
    },
  },
] as const satisfies readonly ProfileReference[];
