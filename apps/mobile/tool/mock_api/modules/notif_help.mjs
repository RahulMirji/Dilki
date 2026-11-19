/**
 * Notification preferences (60), app info (63) and Help Center articles (65). DEVELOPMENT ONLY:
 * this module serves sample data by design and must never be imported by the app.
 * Contract and scenarios: notif_help.md.
 */

// The helpers of server.mjs, loaded lazily (a static import deadlocks `node server.mjs`).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const transport = {
  slow: 'Waits 3 s, then answers like the default',
  drop: 'Closes the connection without a response',
  server_error: '500 SERVER_ERROR',
};

export const scenarios = {
  nh_prefs: {
    endpoint: 'GET /v1/notification-preferences',
    default: 'user',
    values: {
      user: '200, a user: presence on with All alerts, offers off, quiet hours 22:00 to 08:00 (60 Default)',
      user_presence_off: '200, a user with presence alerts off: no frequency tabs (60 Presence-Off)',
      host: '200, a host: host alerts with incoming calls locked while online (60 Host)',
      contract_error: '200 without "groups" (60 error state)',
      ...transport,
    },
  },
  nh_prefs_save: {
    endpoint: 'PATCH /v1/notification-preferences',
    default: 'ok',
    values: {
      ok: '200 with the preferences after the change',
      locked: '409 NOTIFICATION_LOCKED for any change (60 Save-Failed-Toast)',
      ...transport,
    },
  },
  nh_app_info: {
    endpoint: 'GET /v1/app-info',
    default: 'ok',
    values: {
      ok: '200 with the company, the grievance officer, support and the legal documents (63 Default)',
      update_available: '200 like ok with latest_version 1.1.0 (63 Update-Available)',
      contract_error: '200 without "company" (63 error state)',
      ...transport,
    },
  },
  nh_help: {
    endpoint: 'GET /v1/help/articles',
    default: 'ok',
    values: {
      ok: '200 with the categories and the articles (filtered by ?q= and ?category=) (65 Default, Category, Search-Results)',
      empty: '200 with categories and no articles (65 No-Results)',
      contract_error: '200 with an article without "answer" (65 error state)',
      ...transport,
    },
  },
  nh_help_feedback: {
    endpoint: 'POST /v1/help/articles/:id/feedback',
    default: 'ok',
    values: {
      ok: '204 (65 Helpful-Thanks)',
      ...transport,
    },
  },
};

// ------------------------------------------------------------------ 60

/** The text of `lang` from `{ en, hi, kn, ta, te }`, falling back to English. */
const pick = (texts, lang) => texts[lang] ?? texts.en;

const LOCKED = {
  en: 'This notification cannot be turned off.',
  hi: 'यह नोटिफ़िकेशन बंद नहीं किया जा सकता।',
  kn: 'ಈ ನೋಟಿಫಿಕೇಶನ್ ಅನ್ನು ಆಫ್ ಮಾಡಲು ಆಗುವುದಿಲ್ಲ.',
  ta: 'இந்த அறிவிப்பை அணைக்க முடியாது.',
  te: 'ఈ నోటిఫికేషన్‌ను ఆఫ్ చేయడం సాధ్యం కాదు.',
};
const lockedError = (req) => new lib.ApiError(409, 'NOTIFICATION_LOCKED', lib.localized(req, LOCKED));

const cat = (key, enabled, lock = null) => ({ key, enabled, lock });

function basePrefs(kind) {
  if (kind === 'host') {
    return {
      groups: [
        {
          kind: 'HOST_ALERTS',
          categories: [
            cat('incoming_calls', true, 'ONLINE'),
            cat('chat_messages', true),
            cat('chat_requests', true),
            cat('payouts_kyc', true, 'SECURITY'),
          ],
        },
        { kind: 'OTHER', categories: [cat('offers', false), cat('account_safety', true, 'SECURITY')] },
      ],
      presence_frequency: null,
      quiet_hours: { from: '22:00', to: '08:00' },
    };
  }
  return {
    groups: [
      { kind: 'FAVOURITE_HOSTS', categories: [cat('presence', kind !== 'user_presence_off')] },
      {
        kind: 'OTHER',
        categories: [
          cat('chat_messages', true),
          cat('offers', false),
          cat('payments', true),
          cat('account_safety', true, 'SECURITY'),
        ],
      },
    ],
    presence_frequency: 'ALL',
    quiet_hours: { from: '22:00', to: '08:00' },
  };
}

const TIME = /^([01]\d|2[0-3]):[0-5]\d$/;
const FREQUENCIES = ['ALL', 'MAX_ONE_PER_DAY'];

/** Applies a PATCH body to `prefs` in place; answers an ApiError for an invalid or locked change. */
function applyChange(prefs, body, req) {
  const keys = Object.keys(body);
  if (keys.length === 0) return lib.errors.badRequest('Send categories, presence_frequency or quiet_hours.');
  for (const key of keys) {
    if (key === 'categories') {
      if (!lib.isPlainObject(body.categories)) return lib.errors.badRequest('categories must be an object.');
      for (const [name, enabled] of Object.entries(body.categories)) {
        if (typeof enabled !== 'boolean') return lib.errors.badRequest(`categories.${name} must be a boolean.`);
        const found = prefs.groups.flatMap((g) => g.categories).find((c) => c.key === name);
        if (!found) return lib.errors.badRequest(`Unknown category ${name}.`);
        if (found.lock) return lockedError(req);
        found.enabled = enabled;
      }
    } else if (key === 'presence_frequency') {
      if (!FREQUENCIES.includes(body.presence_frequency)) return lib.errors.badRequest('presence_frequency is ALL or MAX_ONE_PER_DAY.');
      if (prefs.presence_frequency === null) return lib.errors.badRequest('Hosts have no presence alerts.');
      prefs.presence_frequency = body.presence_frequency;
    } else if (key === 'quiet_hours') {
      const q = body.quiet_hours;
      if (q !== null && !(lib.isPlainObject(q) && TIME.test(q.from) && TIME.test(q.to))) {
        return lib.errors.badRequest('quiet_hours is null or {"from": "HH:MM", "to": "HH:MM"}.');
      }
      prefs.quiet_hours = q;
    } else {
      return lib.errors.badRequest(`Unknown field ${key}.`);
    }
  }
  return null;
}

async function getPrefs(ctx) {
  await ready();
  const scenario = ctx.app.store.get().nh_prefs;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (scenario === 'contract_error') {
    const { groups: _missing, ...broken } = basePrefs('user');
    return lib.json(200, broken);
  }
  return lib.json(200, SAMPLE_KINDS.includes(scenario) ? currentPrefs(scenario) : basePrefs(scenario));
}

// The preferences as changed during this mock run, for the `nh_prefs` value they started from.
let saved = null;

/** Called by POST /__mock/reset. */
export function reset() {
  saved = null;
}

const SAMPLE_KINDS = ['user', 'user_presence_off', 'host'];

/** The current preferences of `kind`: its sample with the changes of this run. */
function currentPrefs(kind) {
  return saved?.kind === kind ? structuredClone(saved.prefs) : basePrefs(kind);
}

/** PATCH: merges the fields sent into the current preferences (fields not sent stay as they are). */
async function patchPrefs(ctx) {
  await ready();
  const state = ctx.app.store.get();
  await lib.applyTransportScenario(ctx, state.nh_prefs_save);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (state.nh_prefs_save === 'locked') throw lockedError(ctx.req);
  const kind = SAMPLE_KINDS.includes(state.nh_prefs) ? state.nh_prefs : 'user';
  const prefs = currentPrefs(kind);
  const error = applyChange(prefs, lib.bodyObject(ctx.body), ctx.req);
  if (error) throw error;
  saved = { kind, prefs: structuredClone(prefs) };
  return lib.json(200, prefs);
}

// ------------------------------------------------------------------ 63

const LEGAL_TITLES = {
  terms: { en: 'Terms of Service', hi: 'सेवा की शर्तें', kn: 'ಸೇವಾ ನಿಯಮಗಳು', ta: 'சேவை விதிமுறைகள்', te: 'సేవా నిబంధనలు' },
  privacy: { en: 'Privacy Policy', hi: 'गोपनीयता नीति', kn: 'ಗೌಪ್ಯತಾ ನೀತಿ', ta: 'தனியுரிமைக் கொள்கை', te: 'గోప్యతా విధానం' },
  community_guidelines: {
    en: 'Community Guidelines',
    hi: 'कम्युनिटी दिशानिर्देश',
    kn: 'ಸಮುದಾಯ ಮಾರ್ಗಸೂಚಿಗಳು',
    ta: 'சமூக வழிகாட்டுதல்கள்',
    te: 'కమ్యూనిటీ మార్గదర్శకాలు',
  },
  refund: { en: 'Refund Policy', hi: 'रिफ़ंड नीति', kn: 'ರೀಫಂಡ್ ನೀತಿ', ta: 'பணத்திரும்பல் கொள்கை', te: 'రీఫండ్ విధానం' },
};

/** The app info with the legal titles in `lang` (English by default). */
function appInfo(scenario, lang = 'en') {
  const info = {
    latest_version: scenario === 'update_available' ? '1.1.0' : '1.0.0',
    company: { name: 'Frndu Technologies Pvt Ltd' },
    grievance_officer: { email: 'grievance@frndu.app' },
    support: { email: 'support@frndu.app' },
    legal: Object.entries(LEGAL_TITLES).map(([type, title]) => ({ type, title: pick(title, lang) })),
    licences_url: 'https://frndu.app/legal/open-source',
  };
  if (scenario === 'contract_error') delete info.company;
  return info;
}

async function getAppInfo(ctx) {
  await ready();
  const scenario = ctx.app.store.get().nh_app_info;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return lib.json(200, appInfo(scenario, lib.appLanguage(ctx.req)));
}

// ------------------------------------------------------------------ 65

const CATEGORIES = [
  { id: 'account', title: { en: 'Account & Login', hi: 'अकाउंट और लॉगिन', kn: 'ಖಾತೆ ಮತ್ತು ಲಾಗಿನ್', ta: 'கணக்கு & உள்நுழைவு', te: 'అకౌంట్ & లాగిన్' }, icon: 'user' },
  { id: 'calls', title: { en: 'Calls & Billing', hi: 'कॉल और बिलिंग', kn: 'ಕಾಲ್‌ಗಳು ಮತ್ತು ಬಿಲ್ಲಿಂಗ್', ta: 'அழைப்புகள் & கட்டணம்', te: 'కాల్స్ & బిల్లింగ్' }, icon: 'phone' },
  { id: 'wallet', title: { en: 'Wallet & Payments', hi: 'वॉलेट और पेमेंट', kn: 'ವಾಲೆಟ್ ಮತ್ತು ಪಾವತಿಗಳು', ta: 'வாலெட் & பணம் செலுத்துதல்', te: 'వాలెట్ & పేమెంట్స్' }, icon: 'wallet' },
  { id: 'host', title: { en: 'Host Verification & Payouts', hi: 'होस्ट वेरिफ़िकेशन और पेआउट', kn: 'ಹೋಸ್ಟ್ ಪರಿಶೀಲನೆ ಮತ್ತು ಪೇಔಟ್‌ಗಳು', ta: 'ஹோஸ்ட் சரிபார்ப்பு & பேஅவுட்கள்', te: 'హోస్ట్ వెరిఫికేషన్ & పేఅవుట్స్' }, icon: 'badge-check' },
  { id: 'safety', title: { en: 'Safety & Reporting', hi: 'सुरक्षा और रिपोर्ट', kn: 'ಸುರಕ್ಷತೆ ಮತ್ತು ರಿಪೋರ್ಟ್', ta: 'பாதுகாப்பு & புகாரளித்தல்', te: 'భద్రత & రిపోర్టింగ్' }, icon: 'shield-check' },
  { id: 'chat', title: { en: 'Chat', hi: 'चैट', kn: 'ಚಾಟ್', ta: 'சாட்', te: 'చాట్' }, icon: 'message-circle' },
];

const ARTICLES = [
  {
    id: 'HA-101',
    category: 'calls',
    question: {
      en: 'How am I charged for a call?',
      hi: 'कॉल के लिए पैसे कैसे कटते हैं?',
      kn: 'ಕಾಲ್‌ಗೆ ನನಗೆ ಹೇಗೆ ಶುಲ್ಕ ವಿಧಿಸಲಾಗುತ್ತದೆ?',
      ta: 'அழைப்புக்கு எனக்கு எப்படி கட்டணம் வசூலிக்கப்படுகிறது?',
      te: 'కాల్‌కు నాకు ఛార్జ్ ఎలా పడుతుంది?',
    },
    answer: {
      en: 'The first minute is charged when the call connects. After that, each new minute is charged at the start of the minute. If the call never connects, the first minute is refunded automatically.',
      hi: 'कॉल कनेक्ट होते ही पहले मिनट के पैसे कटते हैं। उसके बाद हर नया मिनट शुरू होते ही उसके पैसे कटते हैं। अगर कॉल कनेक्ट ही नहीं होती, तो पहले मिनट के पैसे अपने-आप वापस आ जाते हैं।',
      kn: 'ಕಾಲ್ ಕನೆಕ್ಟ್ ಆದಾಗ ಮೊದಲ ನಿಮಿಷಕ್ಕೆ ಶುಲ್ಕ ಕಡಿತವಾಗುತ್ತದೆ. ನಂತರ ಪ್ರತಿ ಹೊಸ ನಿಮಿಷ ಶುರುವಾದಾಗ ಅದಕ್ಕೆ ಶುಲ್ಕ ಕಡಿತವಾಗುತ್ತದೆ. ಕಾಲ್ ಕನೆಕ್ಟ್ ಆಗದಿದ್ದರೆ, ಮೊದಲ ನಿಮಿಷದ ಶುಲ್ಕ ತಾನಾಗಿಯೇ ರೀಫಂಡ್ ಆಗುತ್ತದೆ.',
      ta: 'அழைப்பு இணைந்ததும் முதல் நிமிடத்துக்கான கட்டணம் எடுக்கப்படும். அதன் பிறகு ஒவ்வொரு புதிய நிமிடமும் தொடங்கும்போது அதற்கான கட்டணம் எடுக்கப்படும். அழைப்பு இணையவே இல்லை என்றால், முதல் நிமிடக் கட்டணம் தானாகவே திருப்பி அளிக்கப்படும்.',
      te: 'కాల్ కనెక్ట్ అయినప్పుడు మొదటి నిమిషానికి ఛార్జ్ పడుతుంది. ఆ తర్వాత ప్రతి కొత్త నిమిషం మొదలైనప్పుడు దానికి ఛార్జ్ పడుతుంది. కాల్ అసలు కనెక్ట్ కాకపోతే, మొదటి నిమిషం ఛార్జ్ ఆటోమేటిక్‌గా రీఫండ్ అవుతుంది.',
    },
    top: true,
  },
  {
    id: 'HA-102',
    category: 'calls',
    question: {
      en: 'What happens if my balance runs out?',
      hi: 'अगर मेरा बैलेंस खत्म हो जाए तो क्या होगा?',
      kn: 'ನನ್ನ ಬ್ಯಾಲೆನ್ಸ್ ಮುಗಿದರೆ ಏನಾಗುತ್ತದೆ?',
      ta: 'என் பேலன்ஸ் தீர்ந்துவிட்டால் என்ன ஆகும்?',
      te: 'నా బ్యాలెన్స్ అయిపోతే ఏమవుతుంది?',
    },
    answer: {
      en: 'You get a warning when you have about 2 minutes left. If your balance reaches zero, you have 15 seconds to add diamonds before the call ends.',
      hi: 'जब लगभग 2 मिनट बचते हैं, तो आपको चेतावनी मिलती है। अगर बैलेंस ज़ीरो हो जाए, तो कॉल खत्म होने से पहले डायमंड जोड़ने के लिए आपके पास 15 सेकंड होते हैं।',
      kn: 'ಸುಮಾರು 2 ನಿಮಿಷ ಉಳಿದಿರುವಾಗ ನಿಮಗೆ ಎಚ್ಚರಿಕೆ ಬರುತ್ತದೆ. ಬ್ಯಾಲೆನ್ಸ್ ಸೊನ್ನೆಯಾದರೆ, ಕಾಲ್ ಮುಗಿಯುವ ಮೊದಲು ಡೈಮಂಡ್ ಸೇರಿಸಲು ನಿಮಗೆ 15 ಸೆಕೆಂಡ್ ಸಿಗುತ್ತದೆ.',
      ta: 'சுமார் 2 நிமிடங்கள் மீதமிருக்கும்போது உங்களுக்கு எச்சரிக்கை வரும். பேலன்ஸ் பூஜ்ஜியமானால், அழைப்பு முடிவதற்குள் டைமண்ட் சேர்க்க உங்களுக்கு 15 விநாடிகள் இருக்கும்.',
      te: 'సుమారు 2 నిమిషాలు మిగిలి ఉన్నప్పుడు మీకు హెచ్చరిక వస్తుంది. బ్యాలెన్స్ సున్నా అయితే, కాల్ ముగిసేలోపు డైమండ్ జోడించడానికి మీకు 15 సెకన్లు ఉంటాయి.',
    },
    top: true,
  },
  {
    id: 'HA-103',
    category: 'calls',
    question: {
      en: 'Why did my call drop?',
      hi: 'मेरी कॉल क्यों कट गई?',
      kn: 'ನನ್ನ ಕಾಲ್ ಯಾಕೆ ಕಟ್ ಆಯಿತು?',
      ta: 'என் அழைப்பு ஏன் துண்டிக்கப்பட்டது?',
      te: 'నా కాల్ ఎందుకు కట్ అయింది?',
    },
    answer: {
      en: 'Calls end if the connection is lost for more than 10 seconds. You are only charged for minutes that started.',
      hi: 'अगर कनेक्शन 10 सेकंड से ज़्यादा टूटा रहे, तो कॉल खत्म हो जाती है। आपसे सिर्फ़ उन्हीं मिनटों के पैसे कटते हैं जो शुरू हो चुके थे।',
      kn: 'ಕನೆಕ್ಷನ್ 10 ಸೆಕೆಂಡ್‌ಗಿಂತ ಹೆಚ್ಚು ಸಮಯ ಕಡಿತಗೊಂಡರೆ ಕಾಲ್ ಮುಗಿಯುತ್ತದೆ. ಶುರುವಾದ ನಿಮಿಷಗಳಿಗೆ ಮಾತ್ರ ನಿಮಗೆ ಶುಲ್ಕ ವಿಧಿಸಲಾಗುತ್ತದೆ.',
      ta: 'இணைப்பு 10 விநாடிகளுக்கு மேல் துண்டிக்கப்பட்டால் அழைப்பு முடிந்துவிடும். தொடங்கிய நிமிடங்களுக்கு மட்டுமே உங்களிடம் கட்டணம் வசூலிக்கப்படும்.',
      te: 'కనెక్షన్ 10 సెకన్ల కంటే ఎక్కువ సేపు పోతే కాల్ ముగుస్తుంది. మొదలైన నిమిషాలకు మాత్రమే మీకు ఛార్జ్ పడుతుంది.',
    },
    top: true,
  },
  {
    id: 'HA-104',
    category: 'calls',
    question: {
      en: 'Can I get a refund?',
      hi: 'क्या मुझे रिफ़ंड मिल सकता है?',
      kn: 'ನನಗೆ ರೀಫಂಡ್ ಸಿಗುತ್ತದೆಯೇ?',
      ta: 'எனக்கு பணம் திரும்பக் கிடைக்குமா?',
      te: 'నాకు రీఫండ్ వస్తుందా?',
    },
    answer: {
      en: 'See the Refund Policy. Payments that fail are returned automatically in 5 to 7 business days.',
      hi: 'रिफ़ंड नीति देखें। फ़ेल हुए पेमेंट 5 से 7 कामकाजी दिनों में अपने-आप वापस आ जाते हैं।',
      kn: 'ರೀಫಂಡ್ ನೀತಿ ನೋಡಿ. ವಿಫಲವಾದ ಪಾವತಿಗಳು 5 ರಿಂದ 7 ಕೆಲಸದ ದಿನಗಳಲ್ಲಿ ತಾನಾಗಿಯೇ ವಾಪಸ್ ಬರುತ್ತವೆ.',
      ta: 'பணத்திரும்பல் கொள்கையைப் பார்க்கவும். தோல்வியடைந்த பேமெண்ட்கள் 5 முதல் 7 வேலை நாட்களில் தானாகவே திருப்பி அளிக்கப்படும்.',
      te: 'రీఫండ్ విధానం చూడండి. ఫెయిల్ అయిన పేమెంట్లు 5 నుండి 7 పని దినాల్లో ఆటోమేటిక్‌గా తిరిగి వస్తాయి.',
    },
    top: false,
  },
];

const NO_CATEGORY = {
  en: 'There is no such category.',
  hi: 'ऐसी कोई कैटेगरी नहीं है।',
  kn: 'ಅಂತಹ ಯಾವುದೇ ವರ್ಗ ಇಲ್ಲ.',
  ta: 'அப்படி ஒரு பிரிவு இல்லை.',
  te: 'అలాంటి కేటగిరీ ఏదీ లేదు.',
};

const NO_ARTICLE = {
  en: 'There is no such article.',
  hi: 'ऐसा कोई लेख नहीं है।',
  kn: 'ಅಂತಹ ಯಾವುದೇ ಲೇಖನ ಇಲ್ಲ.',
  ta: 'அப்படி ஒரு கட்டுரை இல்லை.',
  te: 'అలాంటి ఆర్టికల్ ఏదీ లేదు.',
};

/** The categories with their titles in `lang`. */
const categoriesIn = (lang) => CATEGORIES.map((c) => ({ ...c, title: pick(c.title, lang) }));

/** The articles with their question and answer in `lang`. */
const articlesIn = (lang) => ARTICLES.map((a) => ({ ...a, question: pick(a.question, lang), answer: pick(a.answer, lang) }));

/** Search order of 65 Search-Results: question matches first, then answer matches (in the text of `lang`). */
function search(q, lang) {
  const needle = q.toLowerCase();
  const all = articlesIn(lang);
  const inQuestion = all.filter((a) => a.question.toLowerCase().includes(needle));
  const inAnswer = all.filter((a) => !inQuestion.includes(a) && a.answer.toLowerCase().includes(needle));
  return [...inQuestion, ...inAnswer];
}

async function getArticles(ctx) {
  await ready();
  const scenario = ctx.app.store.get().nh_help;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const lang = lib.appLanguage(ctx.req);
  const q = (ctx.query.get('q') ?? '').trim();
  const category = ctx.query.get('category');
  if (category && !CATEGORIES.some((c) => c.id === category)) throw new lib.ApiError(404, 'HELP_CATEGORY_NOT_FOUND', lib.localized(ctx.req, NO_CATEGORY));
  let articles = q ? search(q, lang) : category ? articlesIn(lang).filter((a) => a.category === category) : articlesIn(lang).filter((a) => a.top);
  if (scenario === 'empty') articles = [];
  articles = articles.map(({ top: _top, ...a }) => a);
  if (scenario === 'contract_error') articles = articles.map(({ answer: _missing, ...a }) => a);
  return lib.json(200, { categories: categoriesIn(lang), articles });
}

async function postFeedback(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().nh_help_feedback);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  if (!ARTICLES.some((a) => a.id === ctx.params.id)) throw new lib.ApiError(404, 'HELP_ARTICLE_NOT_FOUND', lib.localized(ctx.req, NO_ARTICLE));
  const { helpful } = lib.bodyObject(ctx.body);
  if (typeof helpful !== 'boolean') throw lib.errors.badRequest('helpful must be a boolean.');
  return lib.noContent();
}

export const routes = [
  { method: 'GET', path: '/v1/notification-preferences', keys: ['nh_prefs'], handler: getPrefs },
  { method: 'PATCH', path: '/v1/notification-preferences', keys: ['nh_prefs', 'nh_prefs_save'], handler: patchPrefs },
  { method: 'GET', path: '/v1/app-info', keys: ['nh_app_info'], handler: getAppInfo },
  { method: 'GET', path: '/v1/help/articles', keys: ['nh_help'], handler: getArticles },
  { method: 'POST', path: '/v1/help/articles/:id/feedback', keys: ['nh_help_feedback'], handler: postFeedback },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const slowOk = (res) => assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);

  await t.check('notif_help endpoints without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/notification-preferences'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('PATCH', '/v1/notification-preferences', { body: { presence_frequency: 'ALL' } }), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/app-info'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/help/articles'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('POST', '/v1/help/articles/HA-101/feedback', { body: { helpful: true } }), 401, 'AUTH_UNAUTHENTICATED');
  });

  // 60
  await t.check('nh_prefs=user -> 200 with presence on, All alerts and quiet hours', async () => {
    const res = await t.call('GET', '/v1/notification-preferences', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, basePrefs('user'));
  });
  await t.check('nh_prefs=user_presence_off and host -> 200 with their groups', async () => {
    await t.setState({ nh_prefs: 'user_presence_off' });
    let res = await t.call('GET', '/v1/notification-preferences', auth);
    assert.equal(res.json.groups[0].categories[0].enabled, false);
    await t.setState({ nh_prefs: 'host' });
    res = await t.call('GET', '/v1/notification-preferences', auth);
    assert.deepEqual(res.json.groups.map((g) => g.kind), ['HOST_ALERTS', 'OTHER']);
    assert.equal(res.json.presence_frequency, null);
    assert.equal(res.json.groups[0].categories[0].lock, 'ONLINE');
  });
  await t.check('nh_prefs=contract_error -> 200 without groups', async () => {
    await t.setState({ nh_prefs: 'contract_error' });
    const res = await t.call('GET', '/v1/notification-preferences', auth);
    assert.equal(res.status, 200);
    assert.equal(Object.hasOwn(res.json, 'groups'), false);
  });
  await t.check('nh_prefs=server_error -> 500; drop -> no response', async () => {
    await t.setState({ nh_prefs: 'server_error' });
    t.assertError(await t.call('GET', '/v1/notification-preferences', auth), 500, 'SERVER_ERROR');
    await t.setState({ nh_prefs: 'drop' });
    await t.assertDropped('GET', '/v1/notification-preferences', auth);
  });
  await t.check('PATCH categories / presence_frequency / quiet_hours -> 200, merged into what was saved before', async () => {
    await t.resetMock();
    let res = await t.call('PATCH', '/v1/notification-preferences', { ...auth, body: { categories: { offers: true } } });
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.groups[1].categories[1].enabled, true);
    res = await t.call('PATCH', '/v1/notification-preferences', { ...auth, body: { presence_frequency: 'MAX_ONE_PER_DAY' } });
    assert.equal(res.json.presence_frequency, 'MAX_ONE_PER_DAY');
    res = await t.call('PATCH', '/v1/notification-preferences', { ...auth, body: { quiet_hours: { from: '23:00', to: '07:30' } } });
    assert.deepEqual(res.json.quiet_hours, { from: '23:00', to: '07:30' });
    res = await t.call('PATCH', '/v1/notification-preferences', { ...auth, body: { quiet_hours: null } });
    assert.equal(res.json.quiet_hours, null);
    // A merge: the earlier changes are still there, and a GET shows them.
    assert.equal(res.json.groups[1].categories[1].enabled, true);
    assert.equal((await t.call('GET', '/v1/notification-preferences', auth)).json.presence_frequency, 'MAX_ONE_PER_DAY');
  });
  await t.check('PATCH a locked category -> 409 NOTIFICATION_LOCKED; bad bodies -> 400', async () => {
    t.assertError(
      await t.call('PATCH', '/v1/notification-preferences', { ...auth, body: { categories: { account_safety: false } } }),
      409,
      'NOTIFICATION_LOCKED',
    );
    for (const body of [{}, { categories: { offers: 'yes' } }, { categories: { nope: true } }, { presence_frequency: 'HOURLY' }, { quiet_hours: { from: '25:00', to: '08:00' } }, { other: 1 }]) {
      t.assertError(await t.call('PATCH', '/v1/notification-preferences', { ...auth, body }), 400, 'BAD_REQUEST');
    }
  });
  await t.check('nh_prefs_save=locked -> 409; server_error -> 500; drop -> no response', async () => {
    const body = { categories: { offers: true } };
    await t.setState({ nh_prefs_save: 'locked' });
    t.assertError(await t.call('PATCH', '/v1/notification-preferences', { ...auth, body }), 409, 'NOTIFICATION_LOCKED');
    await t.setState({ nh_prefs_save: 'server_error' });
    t.assertError(await t.call('PATCH', '/v1/notification-preferences', { ...auth, body }), 500, 'SERVER_ERROR');
    await t.setState({ nh_prefs_save: 'drop' });
    await t.assertDropped('PATCH', '/v1/notification-preferences', { ...auth, body });
  });

  // 63
  await t.check('nh_app_info=ok and update_available -> 200 app info', async () => {
    await t.resetMock();
    let res = await t.call('GET', '/v1/app-info', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, appInfo('ok'));
    await t.setState({ nh_app_info: 'update_available' });
    res = await t.call('GET', '/v1/app-info', auth);
    assert.equal(res.json.latest_version, '1.1.0');
  });
  await t.check('nh_app_info=contract_error -> 200 without company; server_error -> 500; drop', async () => {
    await t.setState({ nh_app_info: 'contract_error' });
    const res = await t.call('GET', '/v1/app-info', auth);
    assert.equal(Object.hasOwn(res.json, 'company'), false);
    await t.setState({ nh_app_info: 'server_error' });
    t.assertError(await t.call('GET', '/v1/app-info', auth), 500, 'SERVER_ERROR');
    await t.setState({ nh_app_info: 'drop' });
    await t.assertDropped('GET', '/v1/app-info', auth);
  });

  // 65
  await t.check('nh_help=ok -> categories and the top questions; ?category and ?q filter', async () => {
    await t.resetMock();
    let res = await t.call('GET', '/v1/help/articles', auth);
    assert.equal(res.status, 200, res.text);
    assert.equal(res.json.categories.length, 6);
    assert.deepEqual(res.json.articles.map((a) => a.id), ['HA-101', 'HA-102', 'HA-103']);
    assert.deepEqual(Object.keys(res.json.articles[0]), ['id', 'category', 'question', 'answer']);
    res = await t.call('GET', '/v1/help/articles?category=calls', auth);
    assert.deepEqual(res.json.articles.map((a) => a.id), ['HA-101', 'HA-102', 'HA-103', 'HA-104']);
    res = await t.call('GET', '/v1/help/articles?q=refund', auth);
    assert.deepEqual(res.json.articles.map((a) => a.id), ['HA-104', 'HA-101']);
    res = await t.call('GET', '/v1/help/articles?q=xyz', auth);
    assert.deepEqual(res.json.articles, []);
    t.assertError(await t.call('GET', '/v1/help/articles?category=nope', auth), 404, 'HELP_CATEGORY_NOT_FOUND');
  });
  await t.check('Accept-Language kn -> help, legal titles and errors in Kannada; ?q searches the Kannada text', async () => {
    await t.resetMock();
    const kn = { ...auth, headers: { 'Accept-Language': 'kn-IN,kn;q=0.9' } };
    let res = await t.call('GET', '/v1/help/articles', kn);
    assert.equal(res.json.categories[1].title, 'ಕಾಲ್‌ಗಳು ಮತ್ತು ಬಿಲ್ಲಿಂಗ್');
    assert.equal(res.json.articles[1].question, 'ನನ್ನ ಬ್ಯಾಲೆನ್ಸ್ ಮುಗಿದರೆ ಏನಾಗುತ್ತದೆ?');
    res = await t.call('GET', '/v1/help/articles?q=ರೀಫಂಡ್', kn);
    assert.deepEqual(res.json.articles.map((a) => a.id), ['HA-104', 'HA-101']);
    res = await t.call('GET', '/v1/app-info', kn);
    assert.equal(res.json.legal[0].title, 'ಸೇವಾ ನಿಯಮಗಳು');
    res = await t.call('PATCH', '/v1/notification-preferences', { ...kn, body: { categories: { account_safety: false } } });
    t.assertError(res, 409, 'NOTIFICATION_LOCKED');
    assert.equal(res.json.error.message, 'ಈ ನೋಟಿಫಿಕೇಶನ್ ಅನ್ನು ಆಫ್ ಮಾಡಲು ಆಗುವುದಿಲ್ಲ.');
  });
  await t.check('nh_help=empty -> no articles; contract_error -> articles without answer', async () => {
    await t.setState({ nh_help: 'empty' });
    let res = await t.call('GET', '/v1/help/articles', auth);
    assert.deepEqual(res.json.articles, []);
    assert.equal(res.json.categories.length, 6);
    await t.setState({ nh_help: 'contract_error' });
    res = await t.call('GET', '/v1/help/articles', auth);
    assert.equal(Object.hasOwn(res.json.articles[0], 'answer'), false);
  });
  await t.check('nh_help=server_error -> 500; drop -> no response', async () => {
    await t.setState({ nh_help: 'server_error' });
    t.assertError(await t.call('GET', '/v1/help/articles', auth), 500, 'SERVER_ERROR');
    await t.setState({ nh_help: 'drop' });
    await t.assertDropped('GET', '/v1/help/articles', auth);
  });
  await t.check('POST feedback -> 204; unknown article 404; bad body 400; server_error 500; drop', async () => {
    await t.resetMock();
    const res = await t.call('POST', '/v1/help/articles/HA-101/feedback', { ...auth, body: { helpful: true } });
    assert.equal(res.status, 204, res.text);
    t.assertError(await t.call('POST', '/v1/help/articles/HA-999/feedback', { ...auth, body: { helpful: true } }), 404, 'HELP_ARTICLE_NOT_FOUND');
    t.assertError(await t.call('POST', '/v1/help/articles/HA-101/feedback', { ...auth, body: { helpful: 'y' } }), 400, 'BAD_REQUEST');
    await t.setState({ nh_help_feedback: 'server_error' });
    t.assertError(await t.call('POST', '/v1/help/articles/HA-101/feedback', { ...auth, body: { helpful: true } }), 500, 'SERVER_ERROR');
    await t.setState({ nh_help_feedback: 'drop' });
    await t.assertDropped('POST', '/v1/help/articles/HA-101/feedback', { ...auth, body: { helpful: true } });
  });
  await t.check('nh_* slow -> 3 s, then the default answers', async () => {
    await t.setState({ nh_prefs: 'slow', nh_prefs_save: 'slow', nh_app_info: 'slow', nh_help: 'slow', nh_help_feedback: 'slow' });
    const [prefs, save, info, help, feedback] = await Promise.all([
      t.call('GET', '/v1/notification-preferences', auth),
      t.call('PATCH', '/v1/notification-preferences', { ...auth, body: { categories: { offers: true } } }),
      t.call('GET', '/v1/app-info', auth),
      t.call('GET', '/v1/help/articles', auth),
      t.call('POST', '/v1/help/articles/HA-101/feedback', { ...auth, body: { helpful: false } }),
    ]);
    for (const res of [prefs, save, info, help, feedback]) slowOk(res);
    assert.deepEqual(prefs.json, basePrefs('user'));
    assert.equal(save.status, 200);
    assert.equal(info.json.latest_version, '1.0.0');
    assert.equal(help.json.articles.length, 3);
    assert.equal(feedback.status, 204);
  });
}
