/**
 * Legal documents (screen 68 Legal Viewer): read a document in English or Hindi, and record the
 * acceptance of new terms (the blocking variant). Contract and scenarios in legal.md.
 * DEVELOPMENT ONLY: the document texts below are sample text, never shipped.
 */
// The helpers of server.mjs, loaded by `ready()` at the start of every handler. A static import
// of '../server.mjs' deadlocks `node server.mjs` (its top-level `await main()` is still pending
// while main() imports this module).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

const transport = {
  slow: 'Waits 3 s, then answers like ok',
  drop: 'Closes the connection without a response',
  server_error: '500 SERVER_ERROR',
};

export const scenarios = {
  legal_doc: {
    endpoint: 'GET /v1/legal/:type',
    default: 'ok',
    values: {
      ok: '200 with the document in the language of ?lang= (else Accept-Language)',
      ...transport,
      broken: '200 without "version" (breaks the contract: 68 shows its load error)',
    },
  },
  legal_accept: {
    endpoint: 'POST /v1/legal/accept',
    default: 'ok',
    values: {
      ok: '200 with the next session (legal_acceptance_required false)',
      ...transport,
      version_mismatch: '409 LEGAL_VERSION_MISMATCH: a newer version is in effect (68 loads it again)',
    },
  },
};

// ---------------------------------------------------------------- sample documents
// Sample text for development. The real texts come from the CMS behind the backend.

const section = (heading, ...paragraphs) => [
  { type: 'heading', text: heading },
  ...paragraphs.map((text) => (Array.isArray(text) ? { type: 'list', items: text } : { type: 'paragraph', text })),
];

const DOCS = {
  terms: {
    version: '3.2',
    effective_date: '2026-10-01',
    en: {
      title: 'Terms of Service',
      blocks: [
        ...section('1. Who can use Dilki', 'You must be 18 or older to use Dilki. We verify hosts with a video check before they can take calls.'),
        ...section('2. Your account', 'Keep your phone number up to date. You are responsible for activity on your account.'),
        ...section(
          '3. Diamonds and payments',
          'Diamonds are a virtual currency used for calls and chat. Diamonds have no cash value for users and are non-refundable except as stated in the Refund Policy.',
        ),
        ...section(
          '4. Community rules',
          'Be respectful. No nudity, harassment, fraud, or sharing of personal contact details. We may end calls, issue strikes, or suspend accounts that break these rules.',
        ),
        ...section('5. Hosts', 'Hosts earn diamonds from calls after the platform commission. Payouts need completed KYC.'),
      ],
    },
    hi: {
      title: 'सेवा की शर्तें',
      blocks: [
        ...section('1. Dilki कौन इस्तेमाल कर सकता है', 'Dilki इस्तेमाल करने के लिए आपकी उम्र 18 साल या उससे ज़्यादा होनी चाहिए। कॉल लेने से पहले हम वीडियो जाँच के ज़रिए होस्ट को वेरिफ़ाई करते हैं।'),
        ...section('2. आपका अकाउंट', 'अपना फ़ोन नंबर अपडेट रखें। अपने अकाउंट की हर गतिविधि के लिए आप ज़िम्मेदार हैं।'),
        ...section(
          '3. डायमंड और भुगतान',
          'डायमंड एक वर्चुअल करेंसी है जिसका इस्तेमाल कॉल और चैट के लिए किया जाता है। यूज़र्स के लिए डायमंड का कोई नकद मूल्य नहीं होता और रिफ़ंड नीति में बताई गई स्थितियों को छोड़कर ये नॉन-रिफ़ंडेबल हैं।',
        ),
        ...section(
          '4. कम्युनिटी नियम',
          'सम्मानजनक व्यवहार रखें। अश्लीलता, उत्पीड़न, धोखाधड़ी या निजी संपर्क विवरण साझा करने की अनुमति नहीं है। इन नियमों को तोड़ने पर हम कॉल बंद कर सकते हैं, स्ट्राइक दे सकते हैं या अकाउंट सस्पेंड कर सकते हैं।',
        ),
        ...section('5. होस्ट', 'प्लेटफ़ॉर्म कमीशन के बाद होस्ट कॉल से डायमंड कमाते हैं। पेआउट के लिए KYC पूरा होना ज़रूरी है।'),
      ],
    },
    kn: {
      title: 'ಸೇವಾ ನಿಯಮಗಳು',
      blocks: [
        ...section('1. Dilki ಅನ್ನು ಯಾರು ಬಳಸಬಹುದು', 'Dilki ಬಳಸಲು ನಿಮಗೆ 18 ಅಥವಾ ಅದಕ್ಕಿಂತ ಹೆಚ್ಚು ವಯಸ್ಸಾಗಿರಬೇಕು.'),
        ...section('2. ನಿಮ್ಮ ಖಾತೆ', 'ನಿಮ್ಮ ಫೋನ್ ಸಂಖ್ಯೆಯನ್ನು ನವೀಕರಿಸಿಡಿ. ನಿಮ್ಮ ಖಾತೆಯ ಎಲ್ಲಾ ಚಟುವಟಿಕೆಗೆ ನೀವೇ ಜವಾಬ್ದಾರರು.'),
      ],
    },
    ta: {
      title: 'சேவை விதிமுறைகள்',
      blocks: [
        ...section('1. Dilki-வை யார் பயன்படுத்தலாம்', 'Dilki-வைப் பயன்படுத்த உங்களுக்கு 18 வயது அல்லது அதற்கு மேல் இருக்க வேண்டும்.'),
        ...section('2. உங்கள் கணக்கு', 'உங்கள் தொலைபேசி எண்ணைப் புதுப்பித்து வைத்திருங்கள். உங்கள் கணக்கில் நடக்கும் அனைத்துச் செயல்பாடுகளுக்கும் நீங்களே பொறுப்பு.'),
      ],
    },
    te: {
      title: 'సేవా నిబంధనలు',
      blocks: [
        ...section('1. Dilki ను ఎవరు ఉపయోగించవచ్చు', 'Dilki ఉపయోగించడానికి మీకు 18 ఏళ్లు లేదా అంతకంటే ఎక్కువ వయస్సు ఉండాలి.'),
        ...section('2. మీ ఖాతా', 'మీ ఫోన్ నంబర్‌ను అప్‌డేట్‌గా ఉంచండి. మీ ఖాతాలో జరిగే ప్రతి కార్యకలాపానికి మీరే బాధ్యులు.'),
      ],
    },
  },
  privacy: {
    version: '2.1',
    effective_date: '2026-09-15',
    en: {
      title: 'Privacy Policy',
      blocks: [
        ...section('1. What we collect', 'Your phone number, your profile, and how you use Dilki. Hosts also share the documents needed for KYC.'),
        ...section('2. How we use it', 'To run your account, connect calls, process payments, and keep Dilki safe.', [
          'We never sell your data.',
          'Call content is not recorded.',
        ]),
        ...section('3. Your choices', 'You can download or delete your data from Settings at any time.'),
      ],
    },
    hi: {
      title: 'गोपनीयता नीति',
      blocks: [
        ...section('1. हम क्या जानकारी लेते हैं', 'आपका फ़ोन नंबर, आपकी प्रोफ़ाइल, और आप Dilki का इस्तेमाल कैसे करते हैं।'),
        ...section('2. हम इसका इस्तेमाल कैसे करते हैं', 'आपका अकाउंट चलाने, कॉल जोड़ने और Dilki को सुरक्षित रखने के लिए।'),
      ],
    },
    kn: {
      title: 'ಗೌಪ್ಯತಾ ನೀತಿ',
      blocks: [
        ...section('1. ನಾವು ಏನನ್ನು ಸಂಗ್ರಹಿಸುತ್ತೇವೆ', 'ನಿಮ್ಮ ಫೋನ್ ಸಂಖ್ಯೆ, ನಿಮ್ಮ ಪ್ರೊಫೈಲ್ ಮತ್ತು ನೀವು Dilki ಅನ್ನು ಹೇಗೆ ಬಳಸುತ್ತೀರಿ.'),
        ...section('2. ನಾವು ಅದನ್ನು ಹೇಗೆ ಬಳಸುತ್ತೇವೆ', 'ನಿಮ್ಮ ಖಾತೆಯನ್ನು ನಡೆಸಲು, ಕರೆಗಳನ್ನು ಸಂಪರ್ಕಿಸಲು ಮತ್ತು Dilki ಅನ್ನು ಸುರಕ್ಷಿತವಾಗಿಡಲು.'),
      ],
    },
    ta: {
      title: 'தனியுரிமைக் கொள்கை',
      blocks: [
        ...section('1. நாங்கள் எதைச் சேகரிக்கிறோம்', 'உங்கள் தொலைபேசி எண், உங்கள் சுயவிவரம் மற்றும் நீங்கள் Dilki-வை எப்படிப் பயன்படுத்துகிறீர்கள் என்பது.'),
        ...section('2. அதை எப்படிப் பயன்படுத்துகிறோம்', 'உங்கள் கணக்கை இயக்க, அழைப்புகளை இணைக்க மற்றும் Dilki-வைப் பாதுகாப்பாக வைத்திருக்க.'),
      ],
    },
    te: {
      title: 'గోప్యతా విధానం',
      blocks: [
        ...section('1. మేము ఏమి సేకరిస్తాము', 'మీ ఫోన్ నంబర్, మీ ప్రొఫైల్ మరియు మీరు Dilki ను ఎలా ఉపయోగిస్తారు.'),
        ...section('2. మేము దాన్ని ఎలా ఉపయోగిస్తాము', 'మీ ఖాతాను నడపడానికి, కాల్‌లను కనెక్ట్ చేయడానికి మరియు Dilki ను సురక్షితంగా ఉంచడానికి.'),
      ],
    },
  },
  community_guidelines: {
    version: '1.4',
    effective_date: '2026-09-01',
    en: {
      title: 'Community Guidelines',
      blocks: [
        ...section('Be kind', 'Treat everyone with respect, on calls and in chat.'),
        ...section('Not allowed', [
          'Nudity or sexual content',
          'Harassment, hate or threats',
          'Asking for or sharing personal contact details',
          'Fraud or scams',
        ]),
        ...section('What happens if you break the rules', 'We may end a call, issue a strike, or suspend the account.'),
      ],
    },
    hi: {
      title: 'कम्युनिटी दिशानिर्देश',
      blocks: [
        ...section('सबके साथ अच्छा व्यवहार करें', 'कॉल और चैट में सबके साथ सम्मान से पेश आएँ।'),
        ...section('इनकी इजाज़त नहीं है', ['नग्नता या यौन सामग्री', 'उत्पीड़न, नफ़रत या धमकी', 'निजी संपर्क जानकारी माँगना या देना']),
      ],
    },
    kn: {
      title: 'ಸಮುದಾಯ ಮಾರ್ಗಸೂಚಿಗಳು',
      blocks: [
        ...section('ದಯೆಯಿಂದ ಇರಿ', 'ಕರೆಗಳಲ್ಲಿ ಮತ್ತು ಚಾಟ್‌ನಲ್ಲಿ ಎಲ್ಲರನ್ನೂ ಗೌರವದಿಂದ ನಡೆಸಿಕೊಳ್ಳಿ.'),
        ...section('ಅನುಮತಿ ಇಲ್ಲ', ['ನಗ್ನತೆ ಅಥವಾ ಲೈಂಗಿಕ ವಿಷಯ', 'ಕಿರುಕುಳ, ದ್ವೇಷ ಅಥವಾ ಬೆದರಿಕೆ', 'ವೈಯಕ್ತಿಕ ಸಂಪರ್ಕ ವಿವರಗಳನ್ನು ಕೇಳುವುದು ಅಥವಾ ಹಂಚಿಕೊಳ್ಳುವುದು']),
      ],
    },
    ta: {
      title: 'சமூக வழிகாட்டுதல்கள்',
      blocks: [
        ...section('அன்பாக இருங்கள்', 'அழைப்புகளிலும் அரட்டையிலும் அனைவரையும் மரியாதையுடன் நடத்துங்கள்.'),
        ...section('அனுமதி இல்லை', ['நிர்வாணம் அல்லது பாலியல் உள்ளடக்கம்', 'துன்புறுத்தல், வெறுப்பு அல்லது மிரட்டல்', 'தனிப்பட்ட தொடர்பு விவரங்களைக் கேட்பது அல்லது பகிர்வது']),
      ],
    },
    te: {
      title: 'కమ్యూనిటీ మార్గదర్శకాలు',
      blocks: [
        ...section('దయగా ఉండండి', 'కాల్‌లలో మరియు చాట్‌లో అందరినీ గౌరవంగా చూడండి.'),
        ...section('అనుమతి లేదు', ['నగ్నత్వం లేదా లైంగిక కంటెంట్', 'వేధింపులు, ద్వేషం లేదా బెదిరింపులు', 'వ్యక్తిగత సంప్రదింపు వివరాలను అడగడం లేదా పంచుకోవడం']),
      ],
    },
  },
};

const LANGUAGES = ['en', 'hi', 'kn', 'ta', 'te'];

/** `?lang=en|hi|kn|ta|te` wins; else the first language of Accept-Language; else English. */
function languageOf(ctx) {
  const lang = ctx.query.get('lang');
  if (LANGUAGES.includes(lang)) return lang;
  const header = String(ctx.req.headers['accept-language'] ?? '').split(',')[0].trim().split(/[-_;]/)[0].toLowerCase();
  return LANGUAGES.includes(header) ? header : 'en';
}

const notFound = () => new lib.ApiError(404, 'LEGAL_NOT_FOUND', 'There is no legal document of this type.');

/** The document body GET /v1/legal/:type answers with. */
function documentBody(type, lang) {
  const doc = DOCS[type];
  return { type, title: doc[lang].title, version: doc.version, effective_date: doc.effective_date, blocks: doc[lang].blocks };
}

/** GET /v1/legal/:type?lang= (public: no token needed) */
async function getDocument(ctx) {
  await ready();
  const scenario = ctx.app.store.get().legal_doc;
  await lib.applyTransportScenario(ctx, scenario);
  const { type } = ctx.params;
  if (!Object.hasOwn(DOCS, type)) throw notFound();
  const body = documentBody(type, languageOf(ctx));
  if (scenario === 'broken') delete body.version;
  return lib.json(200, body);
}

/** POST /v1/legal/accept {"type": "terms", "version": "3.2"} (bearer token) */
async function postAccept(ctx) {
  await ready();
  const scenario = ctx.app.store.get().legal_accept;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const { type, version } = lib.bodyObject(ctx.body);
  if (typeof type !== 'string' || !Object.hasOwn(DOCS, type)) throw notFound();
  if (typeof version !== 'string' || version === '') throw lib.errors.badRequest('version must be the version that was shown.');
  if (scenario === 'version_mismatch' || version !== DOCS[type].version) {
    throw new lib.ApiError(409, 'LEGAL_VERSION_MISMATCH', 'A newer version of this document is in effect. Please read it again.');
  }
  return lib.json(200, { session: lib.sessionWith({ legal_acceptance_required: false }) });
}

export const routes = [
  { method: 'GET', path: '/v1/legal/:type', keys: ['legal_doc'], handler: getDocument },
  { method: 'POST', path: '/v1/legal/accept', keys: ['legal_accept'], handler: postAccept },
];

// ---------------------------------------------------------------- smoke checks (smoke.mjs)
const TOKEN = 'smoke-token';

export async function smoke(t) {
  await ready();
  const { assert } = t;
  const get = (route, headers) => t.call('GET', route, { headers });
  const accept = (body, token = TOKEN) => t.call('POST', '/v1/legal/accept', { body, token });
  const withState = async (patch, run) => {
    await t.setState(patch);
    try {
      await run();
    } finally {
      await t.resetMock();
    }
  };
  const assertDocument = (res, type, title) => {
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(Object.keys(res.json), ['type', 'title', 'version', 'effective_date', 'blocks']);
    assert.equal(res.json.type, type);
    assert.equal(res.json.title, title);
    assert.match(res.json.version, /^\S+$/);
    assert.match(res.json.effective_date, /^\d{4}-\d{2}-\d{2}$/);
    assert.ok(res.json.blocks.length > 0, 'blocks must not be empty');
    for (const b of res.json.blocks) {
      if (b.type === 'list') assert.ok(b.items.length > 0 && b.items.every((i) => typeof i === 'string' && i !== ''));
      else assert.ok(['heading', 'paragraph'].includes(b.type) && typeof b.text === 'string' && b.text !== '', JSON.stringify(b));
    }
  };

  await t.check('GET /v1/legal/{terms,privacy,community_guidelines} -> 200 documents (English by default)', async () => {
    assertDocument(await get('/v1/legal/terms'), 'terms', 'Terms of Service');
    assertDocument(await get('/v1/legal/privacy'), 'privacy', 'Privacy Policy');
    assertDocument(await get('/v1/legal/community_guidelines'), 'community_guidelines', 'Community Guidelines');
  });
  await t.check('?lang=hi or Accept-Language hi -> the Hindi text; ?lang wins over the header', async () => {
    assertDocument(await get('/v1/legal/terms?lang=hi'), 'terms', 'सेवा की शर्तें');
    assertDocument(await get('/v1/legal/terms', { 'Accept-Language': 'hi-IN,hi;q=0.9' }), 'terms', 'सेवा की शर्तें');
    assertDocument(await get('/v1/legal/terms?lang=en', { 'Accept-Language': 'hi' }), 'terms', 'Terms of Service');
    assertDocument(await get('/v1/legal/privacy?lang=fr'), 'privacy', 'Privacy Policy');
    assertDocument(await get('/v1/legal/terms?lang=kn'), 'terms', 'ಸೇವಾ ನಿಯಮಗಳು');
    assertDocument(await get('/v1/legal/privacy', { 'Accept-Language': 'ta-IN' }), 'privacy', 'தனியுரிமைக் கொள்கை');
    assertDocument(await get('/v1/legal/community_guidelines?lang=te'), 'community_guidelines', 'కమ్యూనిటీ మార్గదర్శకాలు');
    const en = await get('/v1/legal/terms');
    const hi = await get('/v1/legal/terms?lang=hi');
    assert.equal(hi.json.version, en.json.version, 'both languages are the same version');
  });
  await t.check('unknown type -> 404 LEGAL_NOT_FOUND', async () => {
    t.assertError(await get('/v1/legal/refunds'), 404, 'LEGAL_NOT_FOUND');
    t.assertError(await get('/v1/legal/constructor'), 404, 'LEGAL_NOT_FOUND');
  });
  await t.check('legal_doc=broken -> 200 without version', async () => {
    await withState({ legal_doc: 'broken' }, async () => {
      const res = await get('/v1/legal/terms');
      assert.equal(res.status, 200);
      assert.equal(res.json.version, undefined);
    });
  });
  await t.check('POST /v1/legal/accept with the current version -> 200 with the next session', async () => {
    const version = (await get('/v1/legal/terms')).json.version;
    const res = await accept({ type: 'terms', version });
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(res.json, { session: lib.sessionWith({ legal_acceptance_required: false }) });
  });
  await t.check('POST /v1/legal/accept: no token 401, unknown type 404, no version 400, old version 409', async () => {
    t.assertError(await accept({ type: 'terms', version: '3.2' }, null), 401, 'AUTH_UNAUTHENTICATED');
    t.assertError(await accept({ type: 'refunds', version: '3.2' }), 404, 'LEGAL_NOT_FOUND');
    t.assertError(await accept({ type: 'terms' }), 400, 'BAD_REQUEST');
    t.assertError(await accept({ type: 'terms', version: '3.1' }), 409, 'LEGAL_VERSION_MISMATCH');
  });
  await t.check('legal_accept=version_mismatch -> 409 LEGAL_VERSION_MISMATCH', async () => {
    await withState({ legal_accept: 'version_mismatch' }, async () => {
      t.assertError(await accept({ type: 'terms', version: '3.2' }), 409, 'LEGAL_VERSION_MISMATCH');
    });
  });
  await t.check('server_error -> 500 and drop -> no response, on both routes', async () => {
    await withState({ legal_doc: 'server_error', legal_accept: 'server_error' }, async () => {
      t.assertError(await get('/v1/legal/terms'), 500, 'SERVER_ERROR');
      t.assertError(await accept({ type: 'terms', version: '3.2' }), 500, 'SERVER_ERROR');
    });
    await withState({ legal_doc: 'drop', legal_accept: 'drop' }, async () => {
      await t.assertDropped('GET', '/v1/legal/terms');
      await t.assertDropped('POST', '/v1/legal/accept', { body: { type: 'terms', version: '3.2' }, token: TOKEN });
    });
  });
  await t.check('slow -> about 3 s, then like ok, on both routes', async () => {
    await withState({ legal_doc: 'slow', legal_accept: 'slow' }, async () => {
      const results = await Promise.all([get('/v1/legal/terms'), accept({ type: 'terms', version: '3.2' })]);
      for (const res of results) {
        assert.equal(res.status, 200, res.text);
        assert.ok(res.ms >= 2900 && res.ms < 6000, `took ${Math.round(res.ms)} ms`);
      }
    });
  });
}
