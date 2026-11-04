/**
 * Host discovery (13 Home Feed, 14 Filter & Search, 16 Host Profile). DEVELOPMENT ONLY: this module
 * serves sample data by design and must never be imported by the app. Contract and scenarios: hosts.md.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// The helpers of server.mjs (`lib.json`, `lib.ApiError`, ...), loaded by `ready()` at the start of
// every handler. A static `import ... from '../server.mjs'` deadlocks `node server.mjs`: its
// top-level `await main()` is still pending while main() imports this module (exit code 13).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const HERE = path.dirname(fileURLToPath(import.meta.url));
const DAY = 24 * 60 * 60 * 1000;

// The host photos are the pictures the Phase 2 golden tests use, served by this mock so the app
// loads them like CDN images.
const PHOTO_PATH = '/__mock/hosts/photo/:name';
const PHOTO_DIR = path.join(HERE, '..', '..', '..', 'test', 'fixtures', 'home');
const PHOTO_FILES = {
  priya: 'priya.jpg',
  priya_alt: 'priya_alt.jpg',
  priya_full: 'priya_full.jpg',
  ananya: 'ananya.jpg',
  ananya_alt: 'ananya_alt.jpg',
};

const CATEGORIES = ['POPULAR', 'NEW', 'VIDEO', 'AUDIO', 'NEARBY'];
const FEATURED_COUNT = 3; // the carousel, on the first page only
const PAGE_SIZE = 4; // hosts per page of the grid
const RECENT_MAX = 5;
const PRESENCE_FLIP_MS = 15 * 1000;

const LANGUAGES = {
  hi: 'Hindi',
  en: 'English',
  kn: 'Kannada',
  ta: 'Tamil',
  te: 'Telugu',
  mr: 'Marathi',
  bn: 'Bengali',
};
const COUNTRIES = { IN: 'India' }; // Frndu launches in India only

// The names above in the other app languages, shown in the request's language (Accept-Language).
const LANGUAGE_NAMES = {
  hi: { hi: 'हिंदी', kn: 'ಹಿಂದಿ', ta: 'இந்தி', te: 'హిందీ' },
  en: { hi: 'अंग्रेज़ी', kn: 'ಇಂಗ್ಲಿಷ್', ta: 'ஆங்கிலம்', te: 'ఇంగ్లీష్' },
  kn: { hi: 'कन्नड़', kn: 'ಕನ್ನಡ', ta: 'கன்னடம்', te: 'కన్నడ' },
  ta: { hi: 'तमिल', kn: 'ತಮಿಳು', ta: 'தமிழ்', te: 'తమిళం' },
  te: { hi: 'तेलुगु', kn: 'ತೆಲುಗು', ta: 'தெலுங்கு', te: 'తెలుగు' },
  mr: { hi: 'मराठी', kn: 'ಮರಾಠಿ', ta: 'மராத்தி', te: 'మరాఠీ' },
  bn: { hi: 'बंगाली', kn: 'ಬಂಗಾಳಿ', ta: 'வங்காளம்', te: 'బెంగాలీ' },
};
const COUNTRY_NAMES = { IN: { hi: 'भारत', kn: 'ಭಾರತ', ta: 'இந்தியா', te: 'భారతదేశం' } };
const STATE_NAMES = {
  Karnataka: { hi: 'कर्नाटक', kn: 'ಕರ್ನಾಟಕ', ta: 'கர்நாடகா', te: 'కర్ణాటక' },
  Maharashtra: { hi: 'महाराष्ट्र', kn: 'ಮಹಾರಾಷ್ಟ್ರ', ta: 'மகாராஷ்டிரா', te: 'మహారాష్ట్ర' },
  Telangana: { hi: 'तेलंगाना', kn: 'ತೆಲಂಗಾಣ', ta: 'தெலங்கானா', te: 'తెలంగాణ' },
  'Tamil Nadu': { hi: 'तमिलनाडु', kn: 'ತಮಿಳುನಾಡು', ta: 'தமிழ்நாடு', te: 'తమిళనాడు' },
  'West Bengal': { hi: 'पश्चिम बंगाल', kn: 'ಪಶ್ಚಿಮ ಬಂಗಾಳ', ta: 'மேற்கு வங்கம்', te: 'పశ్చిమ బెంగాల్' },
  'Andhra Pradesh': { hi: 'आंध्र प्रदेश', kn: 'ಆಂಧ್ರಪ್ರದೇಶ', ta: 'ஆந்திரப் பிரதேசம்', te: 'ఆంధ్రప్రదేశ్' },
  Delhi: { hi: 'दिल्ली', kn: 'ದೆಹಲಿ', ta: 'டெல்லி', te: 'ఢిల్లీ' },
  'Uttar Pradesh': { hi: 'उत्तर प्रदेश', kn: 'ಉತ್ತರ ಪ್ರದೇಶ', ta: 'உத்தரப் பிரதேசம்', te: 'ఉత్తరప్రదేశ్' },
  Kerala: { hi: 'केरल', kn: 'ಕೇರಳ', ta: 'கேரளா', te: 'కేరళ' },
};
const languageName = (ctx, code) => lib.localized(ctx.req, { en: LANGUAGES[code], ...LANGUAGE_NAMES[code] });
const countryName = (ctx, code) => lib.localized(ctx.req, { en: COUNTRIES[code], ...COUNTRY_NAMES[code] });
const stateName = (ctx, state) => lib.localized(ctx.req, { en: state, ...STATE_NAMES[state] });

const LONG_NAME = 'Lakshmi Priyadarshini Venkataraman';

function makeHost(n, publicId, name, age, country, langs, photos, rest) {
  const bio =
    `Hi, I am ${name}. I love long talks about books, music and food. I am a good listener, so tell me about ` +
    `your day. I speak ${langs.map((l) => LANGUAGES[l]).join(' and ')} and I am usually online in the evening.`;
  return { n, id: `HST-${n}`, public_id: publicId, name, age, country, langs, photos, bio, ...rest };
}

/**
 * The sample hosts (shared with match.mjs). `voice` / `video` are diamonds per minute, null when the
 * mode is off; `joined` is the days since the host joined; `near` marks the Nearby category; `state` is the
 * Indian state the host is from (13 shows it on the card).
 */
export const HOSTS = [
  makeHost(1, 'H-20481', 'Priya', 24, 'IN', ['hi', 'en'], ['priya', 'priya_full', 'priya_alt'], {
    voice: 40, video: 80, rating: 4.8, reviews: 120, hours: 320, status: 'ONLINE', joined: 90, near: true,
    state: 'Karnataka',
  }),
  makeHost(2, 'H-10932', 'Ananya', 26, 'IN', ['kn', 'en'], ['ananya', 'ananya_alt'], {
    voice: 50, video: 90, rating: 4.9, reviews: 214, hours: 540, status: 'ONLINE', joined: 200, near: true,
    state: 'Karnataka',
  }),
  makeHost(3, 'H-33017', 'Meera', 23, 'IN', ['hi', 'mr'], ['priya_full'], {
    voice: 35, video: 70, rating: 4.7, reviews: 88, hours: 210, status: 'BUSY', joined: 40, near: false,
    state: 'Maharashtra',
  }),
  makeHost(4, 'H-41120', 'Sana', 25, 'IN', ['kn', 'hi', 'en'], ['ananya_alt'], {
    voice: 45, video: 85, rating: 4.6, reviews: 64, hours: 150, status: 'ONLINE', joined: 12, near: true,
    state: 'Telangana',
  }),
  makeHost(5, 'H-52277', 'Kavya', 27, 'IN', ['ta', 'en'], ['priya_alt'], {
    voice: 30, video: 60, rating: 4.5, reviews: 41, hours: 96, status: 'OFFLINE', joined: 5, near: false,
    state: 'Tamil Nadu',
  }),
  makeHost(6, 'H-60318', 'Riya', 22, 'IN', ['hi', 'en', 'bn'], ['priya'], {
    voice: 60, video: 110, rating: 4.9, reviews: 301, hours: 700, status: 'ONLINE', joined: 300, near: false,
    state: 'West Bengal',
  }),
  makeHost(7, 'H-71459', 'Neha', 28, 'IN', ['te', 'hi'], ['ananya'], {
    voice: 25, video: null, rating: 4.4, reviews: 33, hours: 80, status: 'ONLINE', joined: 20, near: false,
    state: 'Andhra Pradesh',
  }),
  makeHost(8, 'H-82046', 'Divya', 24, 'IN', ['ta', 'te'], ['priya_alt', 'priya'], {
    voice: null, video: 70, rating: 4.6, reviews: 52, hours: 120, status: 'ONLINE', joined: 8, near: true,
    state: 'Tamil Nadu',
  }),
  makeHost(9, 'H-93371', 'Aisha', 29, 'IN', ['hi', 'en'], [], {
    voice: 40, video: 75, rating: 4.3, reviews: 12, hours: 30, status: 'OFFLINE', joined: 3, near: false,
    state: 'Delhi',
  }),
  makeHost(10, 'H-10248', 'Tara', 21, 'IN', ['hi', 'en'], ['ananya'], {
    voice: 35, video: 65, rating: 4.2, reviews: 9, hours: 22, status: 'BUSY', joined: 2, near: false,
    state: 'Uttar Pradesh',
  }),
  makeHost(11, 'H-11590', 'Isha', 30, 'IN', ['ta', 'kn', 'en'], ['ananya_alt'], {
    voice: 55, video: 95, rating: 4.7, reviews: 77, hours: 180, status: 'ONLINE', joined: 60, near: false,
    state: 'Kerala',
  }),
  makeHost(12, 'H-12604', 'Pooja', 26, 'IN', ['mr', 'hi'], ['priya_full'], {
    voice: 38, video: 72, rating: 4.5, reviews: 58, hours: 140, status: 'ONLINE', joined: 30, near: true,
    state: 'Maharashtra',
  }),
];

export const hostById = (id) => HOSTS.find((h) => h.id === id);

const REVIEWS = [
  { author: 'Rohan', rating: 5, text: 'So easy to talk to. Made my evening better.', daysAgo: 2 },
  { author: 'Vikram', rating: 4, text: 'Friendly and polite. Good Hindi and English. Would call again for sure.', daysAgo: 7 },
  { author: 'Arjun', rating: 5, text: 'Great listener. We talked for an hour and it felt like ten minutes.', daysAgo: 14 },
  { author: 'Karthik', rating: 4, text: 'Nice conversation about music. The video was clear.', daysAgo: 30 },
  { author: 'Sameer', rating: 5, text: 'Warm and funny. Highly recommended.', daysAgo: 45 },
];
const REVIEWS_ON_PROFILE = 5;

export const scenarios = {
  disc_home: {
    endpoint: 'GET /v1/home',
    default: 'ok',
    values: {
      ok: '200, balance of the Store scenario (1250), two banners (the OFFER card, then SPIN), the five categories (13 Default)',
      guest_pending: '200 with host_verification_pending true (13 Guest-Verification-Pending)',
      without_nearby: '200 without the NEARBY category (13 Without-Nearby)',
      no_banners: '200 with no banners',
      contract_error: '200 without "me" (13 load error: banner, pull down to retry)',
      slow: 'Waits 3 s, then answers like ok (13 Loading)',
      drop: 'Closes the connection without a response (13 load error)',
      server_error: '500 SERVER_ERROR (13 load error)',
    },
  },
  disc_hosts: {
    endpoint: 'GET /v1/hosts',
    default: 'ok',
    values: {
      ok: '200, 3 featured and 9 more hosts in pages of 4 (13 Default, Load-More)',
      empty: '200 with no hosts (13 Empty)',
      long_name_missing_photo: 'Like ok, but the first host has a very long name and no photo (13 Long-Name-Missing-Photo)',
      load_more_error: 'The first page is ok; the pages after it answer 500 SERVER_ERROR',
      contract_error: '200 with a host without photo_url (13 load error)',
      slow: 'Waits 3 s, then answers like ok (13 Loading)',
      drop: 'Closes the connection without a response (13 load error)',
      server_error: '500 SERVER_ERROR (13 load error)',
    },
  },
  disc_presence: {
    endpoint: 'GET /v1/hosts/presence',
    default: 'steady',
    values: {
      steady: 'Every host keeps its status',
      churn: 'Every 15 s, one host in four flips between ONLINE and BUSY (13 Busy-Status-Change)',
      server_error: '500 SERVER_ERROR (the next poll tries again)',
    },
  },
  disc_filters: {
    endpoint: 'GET /v1/hosts/filters',
    default: 'ok',
    values: {
      ok: '200, recent searches, 7 languages, age_groups null (14 Default)',
      with_age_groups: '200 with the four age groups (14 Q2-Age-Group)',
      no_recent: '200 with no recent searches',
      contract_error: '200 without age_groups (14 Error)',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response (14 Error)',
      server_error: '500 SERVER_ERROR (14 Error)',
    },
  },
  disc_search: {
    endpoint: 'GET /v1/hosts/search',
    default: 'ok',
    values: {
      ok: '200, the hosts whose name or ID contains the query (14 Results)',
      no_results: '200 with no hosts (14 No-Results)',
      slow: 'Waits 3 s, then answers like ok (14 Searching)',
      drop: 'Closes the connection without a response (14 Error)',
      server_error: '500 SERVER_ERROR (14 Error)',
    },
  },
  disc_profile: {
    endpoint: 'GET /v1/hosts/:id',
    default: 'ok',
    values: {
      ok: '200, Priya-like profile with reviews, three photos and both modes (16 Default)',
      long_bio: '200 with a bio of about 700 characters (16 Long-Bio)',
      no_reviews: '200 with no reviews and rating counts of 0 (16 No-Reviews)',
      no_photos: '200 with photos [] (16 Missing-Photos)',
      voice_only: '200 with video_rate null (16 Video-Mode-Off)',
      chat_off: '200 with chat_enabled false (16 Chat-Off-Toast)',
      busy: '200 with status BUSY (16 Host-Busy)',
      offline: '200 with status OFFLINE (16 Host-Offline)',
      not_found: '404 HOST_NOT_FOUND (16 Error)',
      contract_error: '200 without photos (16 Error)',
      slow: 'Waits 3 s, then answers like ok (16 Loading)',
      drop: 'Closes the connection without a response (16 Error)',
      server_error: '500 SERVER_ERROR (16 Error)',
    },
  },
  disc_favorite: {
    endpoint: 'PUT and DELETE /v1/hosts/:id/favorite',
    default: 'ok',
    values: {
      ok: '204, the choice is kept until /__mock/reset',
      slow: 'Waits 3 s, then answers like ok',
      drop: 'Closes the connection without a response (16 rolls the heart back)',
      server_error: '500 SERVER_ERROR (16 rolls the heart back)',
    },
  },
};

// --- state of this server run (cleared by /__mock/reset) ------------------------------------
const RECENT_START = ['Priya', 'H-10932', 'Ananya'];
let recent = [...RECENT_START];
const favorites = new Set();

export function reset() {
  recent = [...RECENT_START];
  favorites.clear();
}

// --- helpers -----------------------------------------------------------------------------------
function auth(ctx) {
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
}

const photoUrl = (ctx, name) => `http://${ctx.req.headers.host}${PHOTO_PATH.replace(':name', name)}`;
const firstPhoto = (ctx, h) => (h.photos.length === 0 ? null : photoUrl(ctx, h.photos[0]));

/** The viewer's diamonds, from the Store scenario so 13, 16 and 30 agree. */
export function balanceOf(ctx) {
  const scenario = ctx.app.store.get().wallet_store;
  return { balance_zero: 0, balance_five_digit: 12480, negative_balance: -120 }[scenario] ?? 1250;
}

/** A host's status now. With `churn`, one host in four flips ONLINE <-> BUSY for 15 s at a time. */
export function presenceOf(ctx, h) {
  if (ctx.app.store.get().disc_presence !== 'churn') return h.status;
  const flipped = (Math.floor(Date.now() / PRESENCE_FLIP_MS) + h.n) % 4 === 0;
  if (!flipped) return h.status;
  return h.status === 'ONLINE' ? 'BUSY' : h.status === 'BUSY' ? 'ONLINE' : h.status;
}

const popular = (a, b) => b.rating - a.rating || b.reviews - a.reviews;

function feedList(category, mode, languages) {
  let list = [...HOSTS];
  switch (category) {
    case 'NEW':
      list.sort((a, b) => a.joined - b.joined);
      break;
    case 'VIDEO':
      list = list.filter((h) => h.video !== null).sort(popular);
      break;
    case 'AUDIO':
      list = list.filter((h) => h.voice !== null).sort(popular);
      break;
    case 'NEARBY':
      list = list.filter((h) => h.near).sort(popular);
      break;
    default:
      list.sort(popular);
  }
  if (mode === 'VIDEO') list = list.filter((h) => h.video !== null);
  if (mode === 'VOICE') list = list.filter((h) => h.voice !== null);
  if (languages.length > 0) list = list.filter((h) => h.langs.some((l) => languages.includes(l)));
  return list;
}

function formatFollowers(count) {
  if (count >= 1000) return `${(count / 1000).toFixed(1)}K`;
  return String(count);
}

function feedHost(ctx, h, { longName = false } = {}) {
  const followersCount = (h.reviews ?? 10) * 10 + 40;
  return {
    id: h.id,
    name: longName ? LONG_NAME : h.name,
    photo_url: longName ? null : firstPhoto(ctx, h),
    presence: presenceOf(ctx, h),
    country: h.country,
    state: stateName(ctx, h.state),
    age: h.age,
    languages: h.langs.map((l) => languageName(ctx, l)),
    rating: h.rating,
    follower_count: followersCount,
    followers: formatFollowers(followersCount),
    voice_rate: 40,
    video_rate: 80,
  };
}

// --- GET /v1/home ----------------------------------------------------------------------------
function banners(ctx) {
  return [
    {
      id: 'BNR-1',
      title: lib.localized(ctx.req, {
        en: 'Get 50 bonus diamonds',
        hi: '50 बोनस डायमंड पाएं',
        kn: '50 ಬೋನಸ್ ಡೈಮಂಡ್ ಪಡೆಯಿರಿ',
        ta: '50 போனஸ் டைமண்ட் பெறுங்கள்',
        te: '50 బోనస్ డైమండ్‌లు పొందండి',
      }),
      body: lib.localized(ctx.req, {
        en: 'On your first recharge. Limited time.',
        hi: 'पहले रिचार्ज पर। सीमित समय के लिए।',
        kn: 'ನಿಮ್ಮ ಮೊದಲ ರೀಚಾರ್ಜ್‌ನಲ್ಲಿ. ಸೀಮಿತ ಅವಧಿಗೆ ಮಾತ್ರ.',
        ta: 'உங்கள் முதல் ரீசார்ஜில். குறுகிய காலம் மட்டும்.',
        te: 'మీ మొదటి రీఛార్జ్‌పై. పరిమిత సమయం మాత్రమే.',
      }),
      cta: lib.localized(ctx.req, {
        en: 'Recharge now',
        hi: 'अभी रिचार्ज करें',
        kn: 'ಈಗ ರೀಚಾರ್ಜ್ ಮಾಡಿ',
        ta: 'இப்போது ரீசார்ஜ் செய்யுங்கள்',
        te: 'ఇప్పుడే రీఛార్జ్ చేయండి',
      }),
      image_url: null,
      target: '30',
      host_id: null,
      kind: 'OFFER',
    },
    {
      id: 'BNR-2',
      title: lib.localized(ctx.req, {
        en: 'Spin & win',
        hi: 'स्पिन करें और जीतें',
        kn: 'ಸ್ಪಿನ್ ಮಾಡಿ, ಗೆಲ್ಲಿರಿ',
        ta: 'ஸ்பின் செய்து வெல்லுங்கள்',
        te: 'స్పిన్ చేసి గెలవండి',
      }),
      body: lib.localized(ctx.req, {
        en: 'Up to 90% off your next recharge.',
        hi: 'अगले रिचार्ज पर 90% तक की छूट।',
        kn: 'ಮುಂದಿನ ರೀಚಾರ್ಜ್‌ನಲ್ಲಿ 90% ವರೆಗೆ ರಿಯಾಯಿತಿ.',
        ta: 'அடுத்த ரீசார்ஜில் 90% வரை தள்ளுபடி.',
        te: 'తదుపరి రీఛార్జ్‌పై 90% వరకు తగ్గింపు.',
      }),
      cta: lib.localized(ctx.req, {
        en: 'Spin now',
        hi: 'अभी स्पिन करें',
        kn: 'ಈಗ ಸ್ಪಿನ್ ಮಾಡಿ',
        ta: 'இப்போது ஸ்பின் செய்யுங்கள்',
        te: 'ఇప్పుడే స్పిన్ చేయండి',
      }),
      image_url: null,
      target: 'SPIN',
      host_id: null,
      kind: 'SPIN',
    },
  ];
}

/** GET /v1/home (Bearer auth): the header and everything of 13 above the hosts. */
async function getHome(ctx) {
  await ready();
  const scenario = ctx.app.store.get().disc_home;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const body = {
    balance: balanceOf(ctx),
    me: { nickname: 'Aarav', avatar_url: null },
    banners: scenario === 'no_banners' ? [] : banners(ctx),
    categories: scenario === 'without_nearby' ? CATEGORIES.filter((c) => c !== 'NEARBY') : CATEGORIES,
    host_verification_pending: scenario === 'guest_pending',
  };
  if (scenario === 'contract_error') delete body.me;
  return lib.json(200, body);
}

// --- GET /v1/hosts ---------------------------------------------------------------------------
/** GET /v1/hosts?category=&mode=&languages=hi,en&cursor= (Bearer auth). */
async function getHosts(ctx) {
  await ready();
  const scenario = ctx.app.store.get().disc_hosts;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const category = ctx.query.get('category') ?? 'POPULAR';
  if (!CATEGORIES.includes(category)) throw lib.errors.badRequest(`category must be one of ${CATEGORIES.join(', ')}.`);
  const mode = ctx.query.get('mode');
  if (mode !== null && mode !== 'VIDEO' && mode !== 'VOICE') throw lib.errors.badRequest('mode must be VIDEO or VOICE.');
  const languages = (ctx.query.get('languages') ?? '').split(',').filter((l) => l !== '');
  if (languages.some((l) => !Object.hasOwn(LANGUAGES, l))) throw lib.errors.badRequest('languages must be language codes.');
  const cursor = ctx.query.get('cursor');
  let offset = 0;
  if (cursor !== null) {
    const m = /^o(\d+)$/.exec(cursor);
    if (!m) throw lib.errors.badRequest('cursor is not valid.');
    offset = Number(m[1]);
  }

  if (scenario === 'load_more_error' && cursor !== null) throw lib.errors.serverError();
  const list = scenario === 'empty' ? [] : feedList(category, mode, languages);
  const first = cursor === null;
  const featured = first ? list.slice(0, FEATURED_COUNT) : null;
  const start = FEATURED_COUNT + offset;
  const items = list.slice(start, start + PAGE_SIZE);
  const next = start + PAGE_SIZE < list.length ? `o${offset + PAGE_SIZE}` : null;

  const oddFirst = scenario === 'long_name_missing_photo' && first;
  const body = { items: items.map((h) => feedHost(ctx, h)), next_cursor: next };
  if (first) body.featured = featured.map((h, i) => feedHost(ctx, h, { longName: oddFirst && i === 0 }));
  if (scenario === 'contract_error' && body.items.length > 0) delete body.items[0].photo_url;
  return lib.json(200, body);
}

// --- GET /v1/hosts/presence --------------------------------------------------------------------
/** GET /v1/hosts/presence?ids=HST-1,HST-2 (Bearer auth): the status of each known host. */
async function getPresence(ctx) {
  await ready();
  const scenario = ctx.app.store.get().disc_presence;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const ids = (ctx.query.get('ids') ?? '').split(',').filter((id) => id !== '');
  const presence = {};
  for (const id of ids) {
    const h = hostById(id);
    if (h) presence[id] = presenceOf(ctx, h);
  }
  return lib.json(200, { presence });
}

// --- 14 Filter & Search -----------------------------------------------------------------------
const AGE_GROUPS = [
  { code: '18-24', label: '18–24' },
  { code: '25-34', label: '25–34' },
  { code: '35-44', label: '35–44' },
  { code: '45+', label: '45+' },
];

/** GET /v1/hosts/filters (Bearer auth): the options of 14 and the recent searches. */
async function getFilters(ctx) {
  await ready();
  const scenario = ctx.app.store.get().disc_filters;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const body = {
    recent_searches: scenario === 'no_recent' ? [] : recent,
    languages: Object.keys(LANGUAGES).map((code) => ({ code, label: languageName(ctx, code) })),
    age_groups: scenario === 'with_age_groups' ? AGE_GROUPS : null,
  };
  if (scenario === 'contract_error') delete body.age_groups;
  return lib.json(200, body);
}

/** DELETE /v1/hosts/recent-searches (Bearer auth). */
async function clearRecent(ctx) {
  await ready();
  auth(ctx);
  recent = [];
  return lib.noContent();
}

function summary(ctx, h) {
  return { id: h.id, name: h.name, public_id: h.public_id, photo_url: firstPhoto(ctx, h), status: presenceOf(ctx, h) };
}

/** GET /v1/hosts/search?q=&mode=ALL|VIDEO|VOICE (Bearer auth): by name or host ID. */
async function search(ctx) {
  await ready();
  const scenario = ctx.app.store.get().disc_search;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const mode = ctx.query.get('mode') ?? 'ALL';
  if (mode !== 'ALL' && mode !== 'VIDEO' && mode !== 'VOICE') throw lib.errors.badRequest('mode must be ALL, VIDEO or VOICE.');
  const query = (ctx.query.get('q') ?? '').trim();
  if (query === '') return lib.json(200, { hosts: [] });
  recent = [query, ...recent.filter((r) => r.toLowerCase() !== query.toLowerCase())].slice(0, RECENT_MAX);
  if (scenario === 'no_results') return lib.json(200, { hosts: [] });
  const q = query.toLowerCase();
  const found = HOSTS.filter(
    (h) =>
      (h.name.toLowerCase().includes(q) || h.public_id.toLowerCase().includes(q)) &&
      (mode === 'ALL' || (mode === 'VIDEO' ? h.video !== null : h.voice !== null)),
  );
  return lib.json(200, { hosts: found.map((h) => summary(ctx, h)) });
}

// --- 16 Host Profile --------------------------------------------------------------------------
/** The counts of 5, 4, 3, 2 and 1 star reviews for [total] reviews at [rating]. */
function ratingCounts(total, rating) {
  const share = rating >= 4.7 ? [0.86, 0.1, 0.02, 0.01, 0.01] : rating >= 4.4 ? [0.65, 0.25, 0.06, 0.02, 0.02] : [0.5, 0.3, 0.12, 0.05, 0.03];
  const counts = share.map((s) => Math.floor(total * s));
  counts[0] += total - counts.reduce((a, b) => a + b, 0);
  return counts;
}

function profileOf(ctx, h, scenario) {
  const noReviews = scenario === 'no_reviews';
  const total = noReviews ? 0 : h.reviews;
  const counts = noReviews ? [0, 0, 0, 0, 0] : ratingCounts(total, h.rating);
  const reviews = noReviews
    ? []
    : REVIEWS.slice(0, REVIEWS_ON_PROFILE).map((r) => ({
        author: r.author,
        rating: r.rating,
        text: r.text,
        created_at: new Date(Date.now() - r.daysAgo * DAY).toISOString(),
      }));
  const bio = scenario === 'long_bio' ? `${h.bio} ${h.bio} ${h.bio} ${h.bio}`.slice(0, 700) : h.bio;
  const status = scenario === 'busy' ? 'BUSY' : scenario === 'offline' ? 'OFFLINE' : presenceOf(ctx, h);
  const followersCount = (h.reviews ?? 10) * 10 + 40;
  const body = {
    id: h.id,
    name: h.name,
    public_id: h.public_id,
    status,
    age: h.age,
    country: { code: h.country, name: countryName(ctx, h.country) },
    state: stateName(ctx, h.state),
    languages: h.langs.map((l) => languageName(ctx, l)),
    photos: scenario === 'no_photos' ? [] : h.photos.map((p) => photoUrl(ctx, p)),
    intro_url: null, // the app has no video player yet, so the mock offers no intro clip
    bio,
    rating: h.rating,
    review_count: total,
    talk_hours: h.hours,
    follower_count: followersCount,
    followers: formatFollowers(followersCount),
    voice_rate: 40,
    video_rate: scenario === 'voice_only' ? null : 80,
    chat_enabled: scenario !== 'chat_off',
    favorite: favorites.has(h.id),
    rating_counts: { 5: counts[0], 4: counts[1], 3: counts[2], 2: counts[3], 1: counts[4] },
    reviews,
    reviews_cursor: total > reviews.length ? 'page2' : null,
    viewer_balance: balanceOf(ctx),
  };
  if (scenario === 'contract_error') delete body.photos;
  return body;
}

const hostNotFound = (ctx) =>
  new lib.ApiError(
    404,
    'HOST_NOT_FOUND',
    lib.localized(ctx.req, {
      en: 'This host is not available.',
      hi: 'यह होस्ट अभी उपलब्ध नहीं है।',
      kn: 'ಈ ಹೋಸ್ಟ್ ಲಭ್ಯವಿಲ್ಲ.',
      ta: 'இந்த ஹோஸ்ட் தற்போது கிடைக்கவில்லை.',
      te: 'ఈ హోస్ట్ అందుబాటులో లేరు.',
    }),
  );

/** GET /v1/hosts/:id (Bearer auth). */
async function getProfile(ctx) {
  await ready();
  const scenario = ctx.app.store.get().disc_profile;
  await lib.applyTransportScenario(ctx, scenario);
  auth(ctx);
  const h = hostById(ctx.params.id);
  if (!h || scenario === 'not_found') throw hostNotFound(ctx);
  return lib.json(200, profileOf(ctx, h, scenario));
}

/** PUT and DELETE /v1/hosts/:id/favorite (Bearer auth): idempotent. */
async function setFavorite(ctx) {
  await ready();
  await lib.applyTransportScenario(ctx, ctx.app.store.get().disc_favorite);
  auth(ctx);
  const h = hostById(ctx.params.id);
  if (!h) throw hostNotFound(ctx);
  if (ctx.method === 'PUT') favorites.add(h.id);
  else favorites.delete(h.id);
  return lib.noContent();
}

/** GET /__mock/hosts/photo/:name (mock only, no auth): a host picture. */
async function getPhoto(ctx) {
  await ready();
  const file = PHOTO_FILES[ctx.params.name];
  if (!file) throw new lib.ApiError(404, 'NOT_FOUND', 'Unknown photo.');
  let jpg;
  try {
    jpg = fs.readFileSync(path.join(PHOTO_DIR, file));
  } catch {
    throw new lib.ApiError(404, 'NOT_FOUND', `The fixture test/fixtures/home/${file} is missing.`);
  }
  ctx.res.writeHead(200, {
    'Content-Type': 'image/jpeg',
    'Content-Length': jpg.length,
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
  });
  ctx.res.end(jpg); // written here: the dispatcher skips a finished response
  return { status: 200 };
}

// Literal paths come before /v1/hosts/:id: the first route that matches wins.
export const routes = [
  { method: 'GET', path: '/v1/home', keys: ['disc_home', 'wallet_store'], handler: getHome },
  { method: 'GET', path: '/v1/hosts', keys: ['disc_hosts', 'disc_presence'], handler: getHosts },
  { method: 'GET', path: '/v1/hosts/presence', keys: ['disc_presence'], handler: getPresence },
  { method: 'GET', path: '/v1/hosts/filters', keys: ['disc_filters'], handler: getFilters },
  { method: 'DELETE', path: '/v1/hosts/recent-searches', keys: [], handler: clearRecent },
  { method: 'GET', path: '/v1/hosts/search', keys: ['disc_search'], handler: search },
  { method: 'GET', path: '/v1/hosts/:id', keys: ['disc_profile', 'disc_presence', 'wallet_store'], handler: getProfile },
  { method: 'PUT', path: '/v1/hosts/:id/favorite', keys: ['disc_favorite'], handler: setFavorite },
  { method: 'DELETE', path: '/v1/hosts/:id/favorite', keys: ['disc_favorite'], handler: setFavorite },
  { method: 'GET', path: PHOTO_PATH, keys: [], handler: getPhoto },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const isoUtc = (v) => typeof v === 'string' && v.endsWith('Z') && !Number.isNaN(Date.parse(v));
  const PRESENCE = ['ONLINE', 'BUSY', 'OFFLINE'];

  await t.check('GET /v1/home without a bearer token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    t.assertError(await t.call('GET', '/v1/home'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/hosts'), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await t.call('GET', '/v1/hosts/HST-1'), 401, 'AUTH_UNAUTHENTICATED');
  });

  await t.check('disc_home=ok -> the header, two banners and the five categories', async () => {
    const res = await t.call('GET', '/v1/home', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(Object.keys(res.json), ['balance', 'me', 'banners', 'categories', 'host_verification_pending']);
    assert.equal(res.json.balance, 1250);
    assert.deepEqual(res.json.me, { nickname: 'Aarav', avatar_url: null });
    assert.deepEqual(res.json.categories, CATEGORIES);
    assert.equal(res.json.host_verification_pending, false);
    assert.equal(res.json.banners.length, 2);
    for (const b of res.json.banners) {
      assert.deepEqual(Object.keys(b), ['id', 'title', 'body', 'cta', 'image_url', 'target', 'host_id', 'kind']);
    }
    assert.deepEqual(res.json.banners.map((b) => b.kind), ['OFFER', 'SPIN']);
  });

  await t.check('disc_home variants: guest_pending, without_nearby, no_banners, contract_error', async () => {
    await t.setState({ disc_home: 'guest_pending' });
    assert.equal((await t.call('GET', '/v1/home', auth)).json.host_verification_pending, true);
    await t.setState({ disc_home: 'without_nearby' });
    assert.deepEqual((await t.call('GET', '/v1/home', auth)).json.categories, ['POPULAR', 'NEW', 'VIDEO', 'AUDIO']);
    await t.setState({ disc_home: 'no_banners' });
    assert.deepEqual((await t.call('GET', '/v1/home', auth)).json.banners, []);
    await t.setState({ disc_home: 'contract_error' });
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/home', auth)).json, 'me'), false);
  });

  await t.check('the home balance follows the Store scenario', async () => {
    await t.resetMock();
    await t.setState({ wallet_store: 'balance_zero' });
    assert.equal((await t.call('GET', '/v1/home', auth)).json.balance, 0);
    await t.setState({ wallet_store: 'balance_five_digit' });
    assert.equal((await t.call('GET', '/v1/home', auth)).json.balance, 12480);
  });

  await t.check('disc_home=server_error / drop / slow', async () => {
    await t.resetMock();
    await t.setState({ disc_home: 'server_error' });
    t.assertError(await t.call('GET', '/v1/home', auth), 500, 'SERVER_ERROR');
    await t.setState({ disc_home: 'drop' });
    await t.assertDropped('GET', '/v1/home', auth);
    await t.setState({ disc_home: 'slow' });
    const slow = await t.call('GET', '/v1/home', auth);
    assert.equal(slow.status, 200);
    assert.ok(slow.ms >= 2900 && slow.ms < 6000, `took ${Math.round(slow.ms)} ms`);
  });

  await t.check('GET /v1/hosts: 3 featured, then 4 + 4 + 1 hosts over three pages, each host once', async () => {
    await t.resetMock();
    const p1 = await t.call('GET', '/v1/hosts?category=POPULAR', auth);
    assert.equal(p1.status, 200, p1.text);
    assert.equal(p1.json.featured.length, 3);
    assert.equal(p1.json.items.length, 4);
    assert.equal(p1.json.next_cursor, 'o4');
    const host = p1.json.featured[0];
    assert.deepEqual(Object.keys(host), ['id', 'name', 'photo_url', 'presence', 'country', 'state', 'age', 'languages', 'rating', 'follower_count', 'followers', 'voice_rate', 'video_rate']);
    assert.ok(PRESENCE.includes(host.presence));
    assert.match(host.photo_url, /\/__mock\/hosts\/photo\/\w+$/);
    const p2 = await t.call('GET', `/v1/hosts?category=POPULAR&cursor=${p1.json.next_cursor}`, auth);
    assert.equal(Object.hasOwn(p2.json, 'featured'), false, 'featured comes with the first page only');
    assert.equal(p2.json.items.length, 4);
    const p3 = await t.call('GET', `/v1/hosts?category=POPULAR&cursor=${p2.json.next_cursor}`, auth);
    assert.equal(p3.json.items.length, 1);
    assert.equal(p3.json.next_cursor, null);
    const ids = [...p1.json.featured, ...p1.json.items, ...p2.json.items, ...p3.json.items].map((h) => h.id);
    assert.equal(new Set(ids).size, 12);
    assert.equal(ids[0], 'HST-6', 'Popular puts the best rated first');
    const all = [...p1.json.featured, ...p1.json.items, ...p2.json.items, ...p3.json.items];
    assert.ok(all.every((h) => h.country === 'IN'), 'every sample host is in India');
    assert.ok(all.every((h) => typeof h.state === 'string' && h.state.length > 0), 'every sample host names its state');
    assert.equal(all.find((h) => h.id === 'HST-2').state, 'Karnataka');
  });

  await t.check('GET /v1/hosts: categories and filters narrow the list; bad input -> 400', async () => {
    // Every host the query lists: the carousel, then the pages until the cursor ends.
    const ids = async (query) => {
      const out = [];
      let cursor = null;
      do {
        const res = await t.call('GET', `/v1/hosts?${query}${cursor === null ? '' : `&cursor=${cursor}`}`, auth);
        assert.equal(res.status, 200, res.text);
        out.push(...(res.json.featured ?? []), ...res.json.items);
        cursor = res.json.next_cursor;
      } while (cursor !== null);
      return out.map((h) => h.id);
    };
    const video = await ids('category=VIDEO');
    assert.equal(video.length, 11, 'one host has video off');
    assert.equal((await ids('category=AUDIO')).length, 11, 'one host has voice off');
    assert.deepEqual((await ids('category=NEARBY')).sort(), ['HST-1', 'HST-12', 'HST-2', 'HST-4', 'HST-8']);
    assert.equal((await ids('category=NEW'))[0], 'HST-10', 'New puts the newest first');
    assert.equal((await ids('category=POPULAR&mode=VOICE')).includes('HST-8'), false);
    assert.ok((await ids('category=POPULAR&languages=kn')).every((id) => ['HST-2', 'HST-4', 'HST-11'].includes(id)));
    t.assertError(await t.call('GET', '/v1/hosts?category=BOGUS', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/hosts?mode=BOGUS', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/hosts?languages=xx', auth), 400, 'BAD_REQUEST');
    t.assertError(await t.call('GET', '/v1/hosts?cursor=abc', auth), 400, 'BAD_REQUEST');
  });

  await t.check('disc_hosts variants: empty, long_name_missing_photo, load_more_error, contract_error', async () => {
    await t.setState({ disc_hosts: 'empty' });
    const empty = await t.call('GET', '/v1/hosts', auth);
    assert.deepEqual(empty.json, { items: [], next_cursor: null, featured: [] });
    await t.setState({ disc_hosts: 'long_name_missing_photo' });
    const odd = (await t.call('GET', '/v1/hosts', auth)).json.featured[0];
    assert.equal(odd.name, LONG_NAME);
    assert.equal(odd.photo_url, null);
    await t.setState({ disc_hosts: 'load_more_error' });
    assert.equal((await t.call('GET', '/v1/hosts', auth)).status, 200);
    t.assertError(await t.call('GET', '/v1/hosts?cursor=o4', auth), 500, 'SERVER_ERROR');
    await t.setState({ disc_hosts: 'contract_error' });
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/hosts', auth)).json.featured[0], 'photo_url'), true);
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/hosts', auth)).json.items[0], 'photo_url'), false);
  });

  await t.check('disc_hosts=server_error / drop', async () => {
    await t.setState({ disc_hosts: 'server_error' });
    t.assertError(await t.call('GET', '/v1/hosts', auth), 500, 'SERVER_ERROR');
    await t.setState({ disc_hosts: 'drop' });
    await t.assertDropped('GET', '/v1/hosts', auth);
  });

  await t.check('GET /v1/hosts/presence: known ids only; churn flips some hosts', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/hosts/presence?ids=HST-1,HST-3,HST-99', auth);
    assert.deepEqual(res.json, { presence: { 'HST-1': 'ONLINE', 'HST-3': 'BUSY' } });
    await t.setState({ disc_presence: 'churn' });
    const all = HOSTS.map((h) => h.id).join(',');
    const churned = (await t.call('GET', `/v1/hosts/presence?ids=${all}`, auth)).json.presence;
    const changed = HOSTS.filter((h) => h.status !== 'OFFLINE' && churned[h.id] !== h.status);
    assert.ok(changed.length >= 1 && changed.length <= 4, `${changed.length} hosts flipped`);
    await t.setState({ disc_presence: 'server_error' });
    t.assertError(await t.call('GET', '/v1/hosts/presence?ids=HST-1', auth), 500, 'SERVER_ERROR');
  });

  await t.check('GET /v1/hosts/filters: recent searches, seven languages, age_groups null; variants', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/hosts/filters', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json.recent_searches, RECENT_START);
    assert.deepEqual(res.json.languages.map((l) => l.code), ['hi', 'en', 'kn', 'ta', 'te', 'mr', 'bn']);
    assert.equal(res.json.age_groups, null);
    await t.setState({ disc_filters: 'with_age_groups' });
    assert.equal((await t.call('GET', '/v1/hosts/filters', auth)).json.age_groups.length, 4);
    await t.setState({ disc_filters: 'no_recent' });
    assert.deepEqual((await t.call('GET', '/v1/hosts/filters', auth)).json.recent_searches, []);
    await t.setState({ disc_filters: 'contract_error' });
    assert.equal(Object.hasOwn((await t.call('GET', '/v1/hosts/filters', auth)).json, 'age_groups'), false);
  });

  await t.check('GET /v1/hosts/search by name or ID; a search is remembered; DELETE clears the recent ones', async () => {
    await t.resetMock();
    const byName = await t.call('GET', '/v1/hosts/search?q=priy&mode=ALL', auth);
    assert.equal(byName.status, 200, byName.text);
    assert.deepEqual(byName.json.hosts.map((h) => h.id), ['HST-1']);
    assert.deepEqual(Object.keys(byName.json.hosts[0]), ['id', 'name', 'public_id', 'photo_url', 'status']);
    assert.deepEqual((await t.call('GET', '/v1/hosts/search?q=h-10932', auth)).json.hosts.map((h) => h.id), ['HST-2']);
    assert.deepEqual((await t.call('GET', '/v1/hosts/search?q=neha&mode=VIDEO', auth)).json.hosts, []);
    assert.deepEqual((await t.call('GET', '/v1/hosts/search?q=', auth)).json.hosts, []);
    const filters = (await t.call('GET', '/v1/hosts/filters', auth)).json;
    assert.deepEqual(filters.recent_searches.slice(0, 2), ['neha', 'h-10932']);
    assert.equal(filters.recent_searches.length, 5);
    const del = await t.call('DELETE', '/v1/hosts/recent-searches', auth);
    assert.equal(del.status, 204);
    assert.deepEqual((await t.call('GET', '/v1/hosts/filters', auth)).json.recent_searches, []);
    t.assertError(await t.call('GET', '/v1/hosts/search?q=a&mode=BOGUS', auth), 400, 'BAD_REQUEST');
    await t.setState({ disc_search: 'no_results' });
    assert.deepEqual((await t.call('GET', '/v1/hosts/search?q=priya', auth)).json.hosts, []);
    await t.setState({ disc_search: 'server_error' });
    t.assertError(await t.call('GET', '/v1/hosts/search?q=priya', auth), 500, 'SERVER_ERROR');
  });

  await t.check('GET /v1/hosts/:id: the full profile', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/hosts/HST-1', auth);
    assert.equal(res.status, 200, res.text);
    const p = res.json;
    assert.deepEqual(Object.keys(p), [
      'id', 'name', 'public_id', 'status', 'age', 'country', 'state', 'languages', 'photos', 'intro_url', 'bio', 'rating',
      'review_count', 'talk_hours', 'follower_count', 'followers', 'voice_rate', 'video_rate', 'chat_enabled', 'favorite', 'rating_counts', 'reviews',
      'reviews_cursor', 'viewer_balance',
    ]);
    assert.deepEqual([p.name, p.public_id, p.status, p.age], ['Priya', 'H-20481', 'ONLINE', 24]);
    assert.deepEqual(p.country, { code: 'IN', name: 'India' });
    assert.deepEqual(p.languages, ['Hindi', 'English']);
    assert.equal(p.photos.length, 3);
    assert.deepEqual([p.voice_rate, p.video_rate, p.chat_enabled, p.favorite, p.viewer_balance], [40, 80, true, false, 1250]);
    assert.deepEqual(Object.keys(p.rating_counts), ['1', '2', '3', '4', '5']);
    assert.equal(Object.values(p.rating_counts).reduce((a, b) => a + b, 0), p.review_count);
    assert.equal(p.reviews.length, 5);
    assert.ok(p.reviews.every((r) => isoUtc(r.created_at)));
    assert.equal(p.reviews_cursor, 'page2');
    assert.equal(p.intro_url, null);
  });

  await t.check('Accept-Language kn -> banners, states, languages, country and errors in Kannada', async () => {
    await t.resetMock();
    const kn = { ...auth, headers: { 'Accept-Language': 'kn-IN,kn;q=0.9' } };
    assert.equal((await t.call('GET', '/v1/home', kn)).json.banners[0].cta, 'ಈಗ ರೀಚಾರ್ಜ್ ಮಾಡಿ');
    const p = (await t.call('GET', '/v1/hosts/HST-2', kn)).json;
    assert.deepEqual(p.languages, ['ಕನ್ನಡ', 'ಇಂಗ್ಲಿಷ್']);
    assert.deepEqual(p.country, { code: 'IN', name: 'ಭಾರತ' });
    assert.equal(p.name, 'Ananya');
    const feed = (await t.call('GET', '/v1/hosts?category=NEARBY', kn)).json;
    assert.equal([...feed.featured, ...feed.items].find((h) => h.id === 'HST-2').state, 'ಕರ್ನಾಟಕ');
    const filters = (await t.call('GET', '/v1/hosts/filters', kn)).json;
    assert.deepEqual(filters.languages[0], { code: 'hi', label: 'ಹಿಂದಿ' });
    const missing = await t.call('GET', '/v1/hosts/HST-999', kn);
    t.assertError(missing, 404, 'HOST_NOT_FOUND');
    assert.equal(missing.json.error.message, 'ಈ ಹೋಸ್ಟ್ ಲಭ್ಯವಿಲ್ಲ.');
  });

  await t.check('disc_profile variants map to the 16 frames', async () => {
    const get = async (scenario, id = 'HST-1') => {
      await t.setState({ disc_profile: scenario });
      return t.call('GET', `/v1/hosts/${id}`, auth);
    };
    assert.ok((await get('long_bio')).json.bio.length >= 600);
    const none = (await get('no_reviews')).json;
    assert.deepEqual([none.review_count, none.reviews, none.reviews_cursor], [0, [], null]);
    assert.deepEqual((await get('no_photos')).json.photos, []);
    assert.equal((await get('voice_only')).json.video_rate, null);
    assert.equal((await get('chat_off')).json.chat_enabled, false);
    assert.equal((await get('busy')).json.status, 'BUSY');
    assert.equal((await get('offline')).json.status, 'OFFLINE');
    t.assertError(await get('not_found'), 404, 'HOST_NOT_FOUND');
    assert.equal(Object.hasOwn((await get('contract_error')).json, 'photos'), false);
    t.assertError(await get('server_error'), 500, 'SERVER_ERROR');
    await t.setState({ disc_profile: 'drop' });
    await t.assertDropped('GET', '/v1/hosts/HST-1', auth);
    t.assertError(await get('ok', 'HST-999'), 404, 'HOST_NOT_FOUND');
  });

  await t.check('PUT and DELETE /v1/hosts/:id/favorite are kept, idempotent, and shown on the profile', async () => {
    await t.resetMock();
    assert.equal((await t.call('PUT', '/v1/hosts/HST-2/favorite', auth)).status, 204);
    assert.equal((await t.call('PUT', '/v1/hosts/HST-2/favorite', auth)).status, 204);
    assert.equal((await t.call('GET', '/v1/hosts/HST-2', auth)).json.favorite, true);
    assert.equal((await t.call('DELETE', '/v1/hosts/HST-2/favorite', auth)).status, 204);
    assert.equal((await t.call('GET', '/v1/hosts/HST-2', auth)).json.favorite, false);
    t.assertError(await t.call('PUT', '/v1/hosts/HST-999/favorite', auth), 404, 'HOST_NOT_FOUND');
    await t.setState({ disc_favorite: 'server_error' });
    t.assertError(await t.call('PUT', '/v1/hosts/HST-2/favorite', auth), 500, 'SERVER_ERROR');
    await t.setState({ disc_favorite: 'drop' });
    await t.assertDropped('PUT', '/v1/hosts/HST-2/favorite', auth);
  });

  await t.check('GET /__mock/hosts/photo/:name -> 200 image/jpeg for every sample photo; unknown -> 404', async () => {
    await t.resetMock();
    for (const name of Object.keys(PHOTO_FILES)) {
      const res = await fetch(`${t.server.base}/__mock/hosts/photo/${name}`);
      assert.equal(res.status, 200, name);
      assert.equal(res.headers.get('content-type'), 'image/jpeg');
      const bytes = Buffer.from(await res.arrayBuffer());
      assert.deepEqual([...bytes.subarray(0, 3)], [0xff, 0xd8, 0xff]);
    }
    assert.equal((await fetch(`${t.server.base}/__mock/hosts/photo/nobody`)).status, 404);
  });
}
