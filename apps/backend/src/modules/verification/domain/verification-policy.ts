import { randomInt } from 'node:crypto';
export const verificationPolicy = {
  maxBytes: 15_000_000,
  maxOutputBytes: 2_000_000,
  durationSeconds: 15,
  challengeSeconds: 1800,
  dailyAttempts: 5,
  retentionDays: 7,
} as const;

/** Seven elapsed days after either review outcome. Pending reviews have no decision deadline. */
export function verificationMediaDeadline(decidedAt: Date | null): Date | null {
  return decidedAt === null
    ? null
    : new Date(decidedAt.getTime() + verificationPolicy.retentionDays * 86_400_000);
}
export const rejectReasons = [
  'POOR_LIGHTING',
  'SCRIPT_MISMATCH',
  'LIVENESS_FAILED',
  'FACE_NOT_VISIBLE',
  'SUSPECTED_MINOR',
  'DUPLICATE_ACCOUNT',
] as const;
export const scriptLanguages = [
  { code: 'en', name: 'English', native_name: 'English' },
  { code: 'hi', name: 'Hindi', native_name: 'हिन्दी' },
  { code: 'kn', name: 'Kannada', native_name: 'ಕನ್ನಡ' },
  { code: 'ta', name: 'Tamil', native_name: 'தமிழ்' },
  { code: 'te', name: 'Telugu', native_name: 'తెలుగు' },
] as const;
export function verificationScript(language: string): string[] {
  const code = String(randomInt(1000, 10000));
  const scripts: Record<string, string[]> = {
    en: [
      'Hello, I am recording this video to verify my Dilki host account.',
      'I will treat everyone with respect and follow the community guidelines.',
      `My verification code is ${code}. I am making this recording myself today.`,
    ],
    hi: [
      'नमस्ते, मैं अपने Dilki होस्ट खाते के सत्यापन के लिए यह वीडियो बना रही हूँ।',
      'मैं सभी का सम्मान करूँगी और सामुदायिक दिशानिर्देशों का पालन करूँगी।',
      `मेरा सत्यापन कोड ${code} है। आज यह रिकॉर्डिंग मैं स्वयं कर रही हूँ।`,
    ],
    kn: [
      'ನಮಸ್ಕಾರ, ನನ್ನ Dilki ಹೋಸ್ಟ್ ಖಾತೆಯನ್ನು ಪರಿಶೀಲಿಸಲು ಈ ವೀಡಿಯೊವನ್ನು ಮಾಡುತ್ತಿದ್ದೇನೆ.',
      'ನಾನು ಎಲ್ಲರನ್ನೂ ಗೌರವಿಸುತ್ತೇನೆ ಮತ್ತು ಸಮುದಾಯದ ಮಾರ್ಗಸೂಚಿಗಳನ್ನು ಪಾಲಿಸುತ್ತೇನೆ.',
      `ನನ್ನ ಪರಿಶೀಲನಾ ಕೋಡ್ ${code}. ಇಂದು ಈ ರೆಕಾರ್ಡಿಂಗ್ ಅನ್ನು ನಾನೇ ಮಾಡುತ್ತಿದ್ದೇನೆ.`,
    ],
    ta: [
      'வணக்கம், எனது Dilki ஹோஸ்ட் கணக்கைச் சரிபார்க்க இந்த வீடியோவைப் பதிவு செய்கிறேன்.',
      'நான் அனைவரையும் மதித்து சமூக வழிகாட்டுதல்களைப் பின்பற்றுவேன்.',
      `எனது சரிபார்ப்புக் குறியீடு ${code}. இன்று இந்தப் பதிவை நானே செய்கிறேன்.`,
    ],
    te: [
      'నమస్కారం, నా Dilki హోస్ట్ ఖాతాను ధృవీకరించడానికి ఈ వీడియోను రికార్డ్ చేస్తున్నాను.',
      'నేను అందరినీ గౌరవిస్తాను మరియు కమ్యూనిటీ మార్గదర్శకాలను పాటిస్తాను.',
      `నా ధృవీకరణ కోడ్ ${code}. ఈ రోజు ఈ రికార్డింగ్ నేనే చేస్తున్నాను.`,
    ],
  };
  return scripts[language];
}
