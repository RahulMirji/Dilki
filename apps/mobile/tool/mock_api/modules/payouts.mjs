/**
 * Payouts (32 Host Earnings Wallet, 33 Withdrawal Method Setup, 51 KYC Status). DEVELOPMENT ONLY: this module serves
 * sample data by design and must never be imported by the app. Contract and scenarios: payouts.md.
 */

import { findUpload } from './uploads.mjs';

// The helpers of server.mjs, loaded by `ready()` at the start of every handler (a static import
// deadlocks `node server.mjs`, see strikes.mjs).
let lib;
const ready = async () => {
  lib ??= await import('../server.mjs');
};

export const scenarios = {
  payout_wallet: {
    endpoint: 'GET /v1/host/wallet',
    default: 'ok',
    values: {
      ok: '200, 12400 available, KYC VERIFIED, UPI ending 1234 (32 Default)',
      below_minimum: '200 like ok with 3200 available, under the 5000 minimum (32 Below-Minimum)',
      kyc_pending: '200 like ok with KYC PENDING (32 KYC-Pending)',
      kyc_action_needed: '200 like ok with KYC ACTION_NEEDED (32 KYC-Action-Needed)',
      no_method: '200 like kyc_action_needed with no payout method (32 No-Payout-Method)',
      no_rate: '200 like ok without fiat_estimate (32 hides the estimate line)',
      contract_error: '200 without kyc_status (32 error state)',
      slow: 'Waits 3 s, then answers like ok (32 Loading)',
      drop: 'Closes the connection without a response (32 error state)',
      server_error: '500 SERVER_ERROR (32 error state)',
    },
  },
  payout_method: {
    endpoint: 'GET /v1/host/payout-method, POST /v1/host/payout-method',
    default: 'none',
    values: {
      none: 'GET 200 with method null; POST validates and saves (33 Select-Method, UPI-Empty, Submitting)',
      saved: 'GET 200 with UPI ending 1234, editable (33 Method-Selected)',
      cooldown: 'GET 200 with UPI ending 1234 and a cooldown until 15 Oct; POST 409 PAYOUT_EDIT_COOLDOWN (33 Edit-Cooldown)',
      pan_invalid: 'POST 422 PAYOUT_PAN_INVALID (33 PAN-Error)',
      account_invalid: 'POST 422 PAYOUT_ACCOUNT_INVALID (33 inline error under the account field)',
      slow: 'Waits 3 s, then answers like none (33 Submitting)',
      drop: 'Closes the connection without a response (33 error toast)',
      server_error: '500 SERVER_ERROR (33 error toast)',
    },
  },
  payout_kyc: {
    endpoint: 'GET /v1/host/kyc, POST /v1/host/kyc',
    default: 'in_review',
    values: {
      not_started: 'GET 200 NOT_STARTED, no details or timeline (51 Not-Started)',
      in_review: 'GET 200 IN_REVIEW with the timeline (51 In-Review)',
      verified: 'GET 200 VERIFIED (51 Verified)',
      rejected_name: 'GET 200 REJECTED with NAME_MISMATCH (51 Rejected-Name-Mismatch)',
      rejected_pan: 'GET 200 REJECTED with INVALID_PAN (51 Rejected-Invalid-PAN)',
      rejected_document:
        'GET 200 REJECTED with DOCUMENT_UNCLEAR; POST /documents with a ready KYC_DOCUMENT upload moves it to IN_REVIEW',
      manual_review: 'GET 200 MANUAL_REVIEW after 3 failed checks (51 Manual-Review)',
      contract_error: 'GET 200 with an unknown status (51 error state)',
      slow: 'Waits 3 s, then answers like in_review (51 loading)',
      drop: 'Closes the connection without a response (51 error state)',
      server_error: '500 SERVER_ERROR (51 error state)',
    },
  },
};

// User-facing error messages, in the request's language (Accept-Language).
const MESSAGES = {
  cooldown: {
    en: 'You changed your payout details recently.',
    hi: 'आपने हाल ही में अपनी पेआउट डिटेल्स बदली हैं।',
    kn: 'ನೀವು ಇತ್ತೀಚೆಗೆ ನಿಮ್ಮ ಪೇಔಟ್ ವಿವರಗಳನ್ನು ಬದಲಾಯಿಸಿದ್ದೀರಿ.',
    ta: 'சமீபத்தில் உங்கள் பேஅவுட் விவரங்களை மாற்றியுள்ளீர்கள்.',
    te: 'మీరు ఇటీవలే మీ పేఅవుట్ వివరాలను మార్చారు.',
  },
  name: {
    en: 'Enter the name on the account.',
    hi: 'अकाउंट पर लिखा नाम डालें।',
    kn: 'ಖಾತೆಯಲ್ಲಿರುವ ಹೆಸರನ್ನು ನಮೂದಿಸಿ.',
    ta: 'கணக்கில் உள்ள பெயரை உள்ளிடவும்.',
    te: 'ఖాతాలో ఉన్న పేరును నమోదు చేయండి.',
  },
  pan: {
    en: 'Enter a valid 10-character PAN, like ABCDE1234F.',
    hi: 'सही 10 अक्षरों का PAN डालें, जैसे ABCDE1234F।',
    kn: 'ABCDE1234F ರೀತಿಯ ಸರಿಯಾದ 10 ಅಕ್ಷರಗಳ PAN ನಮೂದಿಸಿ.',
    ta: 'ABCDE1234F போன்ற சரியான 10 எழுத்து PAN-ஐ உள்ளிடவும்.',
    te: 'ABCDE1234F లాంటి సరైన 10 అక్షరాల PAN నమోదు చేయండి.',
  },
  upi: {
    en: 'Enter a UPI ID like name@bank.',
    hi: 'name@bank जैसी UPI ID डालें।',
    kn: 'name@bank ರೀತಿಯ UPI ID ನಮೂದಿಸಿ.',
    ta: 'name@bank போன்ற UPI ID-ஐ உள்ளிடவும்.',
    te: 'name@bank లాంటి UPI ID నమోదు చేయండి.',
  },
  account: {
    en: 'Enter a valid account number.',
    hi: 'सही अकाउंट नंबर डालें।',
    kn: 'ಸರಿಯಾದ ಖಾತೆ ಸಂಖ್ಯೆಯನ್ನು ನಮೂದಿಸಿ.',
    ta: 'சரியான கணக்கு எண்ணை உள்ளிடவும்.',
    te: 'సరైన ఖాతా నంబర్ నమోదు చేయండి.',
  },
  ifsc: {
    en: 'Enter a valid IFSC code.',
    hi: 'सही IFSC कोड डालें।',
    kn: 'ಸರಿಯಾದ IFSC ಕೋಡ್ ನಮೂದಿಸಿ.',
    ta: 'சரியான IFSC குறியீட்டை உள்ளிடவும்.',
    te: 'సరైన IFSC కోడ్ నమోదు చేయండి.',
  },
  nothingToFix: {
    en: 'There is nothing to fix right now.',
    hi: 'अभी ठीक करने के लिए कुछ नहीं है।',
    kn: 'ಸದ್ಯಕ್ಕೆ ಸರಿಪಡಿಸಲು ಏನೂ ಇಲ್ಲ.',
    ta: 'இப்போது சரிசெய்ய எதுவும் இல்லை.',
    te: 'ప్రస్తుతం సరిచేయాల్సింది ఏమీ లేదు.',
  },
  noUpload: {
    en: 'No such upload.',
    hi: 'ऐसा कोई अपलोड नहीं मिला।',
    kn: 'ಅಂತಹ ಯಾವುದೇ ಅಪ್‌ಲೋಡ್ ಇಲ್ಲ.',
    ta: 'அப்படி ஒரு பதிவேற்றம் இல்லை.',
    te: 'అలాంటి అప్‌లోడ్ ఏదీ లేదు.',
  },
  notReady: {
    en: 'The document is still being checked.',
    hi: 'डॉक्यूमेंट की जांच अभी चल रही है।',
    kn: 'ದಾಖಲೆಯನ್ನು ಇನ್ನೂ ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ.',
    ta: 'ஆவணம் இன்னும் சரிபார்க்கப்படுகிறது.',
    te: 'డాక్యుమెంట్‌ను ఇంకా తనిఖీ చేస్తున్నాం.',
  },
  alreadyStarted: {
    en: 'Your KYC is already submitted.',
    hi: 'आपका KYC पहले ही जमा हो चुका है।',
    kn: 'ನಿಮ್ಮ KYC ಈಗಾಗಲೇ ಸಲ್ಲಿಸಲಾಗಿದೆ.',
    ta: 'உங்கள் KYC ஏற்கனவே சமர்ப்பிக்கப்பட்டுள்ளது.',
    te: 'మీ KYC ఇప్పటికే సమర్పించబడింది.',
  },
};

/** The message [key] of MESSAGES in the language of the request. */
const message = (ctx, key) => lib.localized(ctx.req, MESSAGES[key]);

// ------------------------------------------------------------------ wallet

const UPI = { type: 'UPI', last4: '1234' };

/** GET /v1/host/wallet (Bearer auth). */
async function getWallet(ctx) {
  await ready();
  const scenario = ctx.app.store.get().payout_wallet;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  const available = scenario === 'below_minimum' ? 3200 : 12400;
  const kyc = {
    kyc_pending: 'PENDING',
    kyc_action_needed: 'ACTION_NEEDED',
    no_method: 'ACTION_NEEDED',
  }[scenario] ?? 'VERIFIED';
  const wallet = {
    available,
    lifetime_earned: 86950,
    pending: 5000,
    commission_percent: 30,
    min_withdrawal: 5000,
    // 10,000 diamonds = 70.00 USD.
    fiat_estimate: { amount_minor: Math.round(available * 0.7), currency: 'USD' },
    kyc_status: kyc,
    payout_method: scenario === 'no_method' ? null : UPI,
  };
  if (scenario === 'no_rate') delete wallet.fiat_estimate;
  if (scenario === 'contract_error') delete wallet.kyc_status;
  return lib.json(200, wallet);
}

// ------------------------------------------------------------------ payout method

const PAN = /^[A-Z]{5}[0-9]{4}[A-Z]$/;
const IFSC = /^[A-Z]{4}0[A-Z0-9]{6}$/;
const UPI_ID = /^[A-Za-z0-9._-]{2,256}@[A-Za-z]{2,64}$/;
const ACCOUNT = /^[0-9]{9,18}$/;
const COOLDOWN = { changed_at: '2026-10-08T10:00:00Z', withdraw_after: '2026-10-15T10:00:00Z' };

async function methodScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().payout_method;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return scenario;
}

/** GET /v1/host/payout-method (Bearer auth). */
async function getMethod(ctx) {
  const scenario = await methodScenario(ctx);
  const saved = scenario === 'saved' || scenario === 'cooldown';
  return lib.json(200, {
    method: saved ? UPI : null,
    cooldown: scenario === 'cooldown' ? COOLDOWN : null,
  });
}

/** POST /v1/host/payout-method {"type", "holder_name", "pan", "upi_id" | "account_number" + "ifsc"} (Bearer auth). */
async function saveMethod(ctx) {
  const scenario = await methodScenario(ctx);
  const body = lib.bodyObject(ctx.body);
  if (scenario === 'cooldown') {
    throw new lib.ApiError(409, 'PAYOUT_EDIT_COOLDOWN', message(ctx, 'cooldown'), COOLDOWN);
  }
  const text = (key) => (typeof body[key] === 'string' ? body[key].trim() : '');
  if (body.type !== 'UPI' && body.type !== 'BANK') throw lib.errors.badRequest('type must be UPI or BANK.');
  if (text('holder_name').length < 2) throw new lib.ApiError(422, 'PAYOUT_NAME_INVALID', message(ctx, 'name'));
  if (scenario === 'pan_invalid' || !PAN.test(text('pan'))) {
    throw new lib.ApiError(422, 'PAYOUT_PAN_INVALID', message(ctx, 'pan'));
  }
  let last4;
  if (body.type === 'UPI') {
    if (!UPI_ID.test(text('upi_id'))) throw new lib.ApiError(422, 'PAYOUT_UPI_INVALID', message(ctx, 'upi'));
    last4 = text('upi_id').split('@')[0].slice(-4);
  } else {
    if (scenario === 'account_invalid' || !ACCOUNT.test(text('account_number'))) {
      throw new lib.ApiError(422, 'PAYOUT_ACCOUNT_INVALID', message(ctx, 'account'));
    }
    if (!IFSC.test(text('ifsc'))) throw new lib.ApiError(422, 'PAYOUT_IFSC_INVALID', message(ctx, 'ifsc'));
    last4 = text('account_number').slice(-4);
  }
  return lib.json(200, { method: { type: body.type, last4 }, kyc_status: 'IN_REVIEW' });
}

// ------------------------------------------------------------------ KYC

const EVENTS = {
  submitted: { kind: 'SUBMITTED', state: 'DONE', at: '2026-10-08T10:40:00Z' },
  pan_ok: { kind: 'PAN_VERIFIED', state: 'DONE', at: '2026-10-08T10:42:00Z' },
  pan_fail: { kind: 'PAN_VERIFIED', state: 'FAILED', at: '2026-10-08T10:42:00Z' },
  bank_ok: { kind: 'BANK_CHECK', state: 'DONE', at: '2026-10-08T10:50:00Z' },
  bank_fail: { kind: 'BANK_CHECK', state: 'FAILED', at: '2026-10-08T10:50:00Z' },
  approved: { kind: 'APPROVED', state: 'DONE', at: '2026-10-09T04:32:00Z' },
  review: { kind: 'IN_REVIEW', state: 'CURRENT', at: null },
};
const DETAILS = { pan_masked: 'XXXXX1234X', name: 'Priya Sharma', payout_method: UPI };

const KYC = {
  not_started: { status: 'NOT_STARTED', steps: ['TODO', 'TODO', 'TODO'], timeline: [] },
  in_review: { status: 'IN_REVIEW', steps: ['DONE', 'DONE', 'CURRENT'], timeline: ['submitted', 'pan_ok', 'bank_ok', 'review'] },
  verified: { status: 'VERIFIED', steps: ['DONE', 'DONE', 'DONE'], timeline: ['submitted', 'pan_ok', 'bank_ok', 'approved'] },
  rejected_name: {
    status: 'REJECTED',
    reason: 'NAME_MISMATCH',
    steps: ['DONE', 'FAILED', 'TODO'],
    timeline: ['submitted', 'pan_ok', 'bank_fail'],
  },
  rejected_pan: { status: 'REJECTED', reason: 'INVALID_PAN', steps: ['FAILED', 'TODO', 'TODO'], timeline: ['submitted', 'pan_fail'] },
  rejected_document: {
    status: 'REJECTED',
    reason: 'DOCUMENT_UNCLEAR',
    steps: ['FAILED', 'TODO', 'TODO'],
    timeline: ['submitted', 'pan_fail'],
  },
  manual_review: {
    status: 'MANUAL_REVIEW',
    steps: ['DONE', 'FAILED', 'CURRENT'],
    timeline: ['submitted', 'pan_ok', 'bank_fail', 'review'],
  },
};

function kycBody(scenario) {
  const k = KYC[scenario] ?? KYC.in_review;
  return {
    status: scenario === 'contract_error' ? 'SOMETHING_ELSE' : k.status,
    reason: k.reason ?? null,
    steps: { identity: k.steps[0], payout: k.steps[1], review: k.steps[2] },
    details: k.status === 'NOT_STARTED' ? { pan_masked: null, name: null, payout_method: null } : DETAILS,
    timeline: k.timeline.map((e) => EVENTS[e]),
  };
}

async function kycScenario(ctx) {
  await ready();
  const scenario = ctx.app.store.get().payout_kyc;
  await lib.applyTransportScenario(ctx, scenario);
  if (!lib.bearerToken(ctx.req)) throw lib.errors.unauthenticated();
  return scenario;
}

/** GET /v1/host/kyc (Bearer auth). */
async function getKyc(ctx) {
  const scenario = await kycScenario(ctx);
  // After a document was sent under rejected_document, the KYC is back in review.
  return lib.json(200, kycBody(scenario === 'rejected_document' && documentSent ? 'in_review' : scenario));
}

// Set by POST /v1/host/kyc/documents; cleared by /__mock/reset.
let documentSent = false;

export function reset() {
  documentSent = false;
}

/** POST /v1/host/kyc/documents {"upload_id"} (Bearer auth): a ready KYC_DOCUMENT upload for 51. */
async function postKycDocument(ctx) {
  const scenario = await kycScenario(ctx);
  const uploadId = lib.bodyObject(ctx.body).upload_id;
  if (typeof uploadId !== 'string' || uploadId.length === 0) throw lib.errors.badRequest('upload_id is required.');
  if (KYC[scenario]?.reason !== 'DOCUMENT_UNCLEAR' || documentSent) {
    throw new lib.ApiError(409, 'KYC_NOT_REJECTED', message(ctx, 'nothingToFix'));
  }
  const upload = findUpload(uploadId);
  if (!upload || upload.purpose !== 'KYC_DOCUMENT') throw new lib.ApiError(404, 'UPLOAD_NOT_FOUND', message(ctx, 'noUpload'));
  if (upload.status !== 'READY') throw new lib.ApiError(409, 'UPLOAD_NOT_READY', message(ctx, 'notReady'));
  documentSent = true;
  return lib.json(200, kycBody('in_review'));
}

/** POST /v1/host/kyc {"action": "START" | "RESUBMIT"} (Bearer auth): returns the next step to open. */
async function postKyc(ctx) {
  const scenario = await kycScenario(ctx);
  const body = lib.bodyObject(ctx.body);
  if (body.action !== 'START' && body.action !== 'RESUBMIT') throw lib.errors.badRequest('action must be START or RESUBMIT.');
  const status = KYC[scenario]?.status;
  if (body.action === 'START' && status !== 'NOT_STARTED') {
    throw new lib.ApiError(409, 'KYC_ALREADY_STARTED', message(ctx, 'alreadyStarted'));
  }
  if (body.action === 'RESUBMIT' && status !== 'REJECTED') {
    throw new lib.ApiError(409, 'KYC_NOT_REJECTED', message(ctx, 'nothingToFix'));
  }
  return lib.json(200, { next: 'PAYOUT_METHOD' });
}

export const routes = [
  { method: 'GET', path: '/v1/host/wallet', keys: ['payout_wallet'], handler: getWallet },
  { method: 'GET', path: '/v1/host/payout-method', keys: ['payout_method'], handler: getMethod },
  { method: 'POST', path: '/v1/host/payout-method', keys: ['payout_method'], handler: saveMethod },
  { method: 'GET', path: '/v1/host/kyc', keys: ['payout_kyc'], handler: getKyc },
  { method: 'POST', path: '/v1/host/kyc', keys: ['payout_kyc'], handler: postKyc },
  { method: 'POST', path: '/v1/host/kyc/documents', keys: ['payout_kyc', 'uploads'], handler: postKycDocument },
];

export async function smoke(t) {
  const { assert } = t;
  const auth = { token: 'mock-access-smoke' };
  const upi = { type: 'UPI', holder_name: 'Priya Sharma', upi_id: 'priya@okhdfc', pan: 'ABCDE1234F' };
  const bank = { type: 'BANK', holder_name: 'Priya Sharma', account_number: '50100012344521', ifsc: 'HDFC0001234', pan: 'ABCDE1234F' };

  await t.check('payouts endpoints without a token -> 401 AUTH_UNAUTHENTICATED', async () => {
    await t.resetMock();
    for (const [method, path] of routes.map((r) => [r.method, r.path])) {
      t.assertError(await t.call(method, path, method === 'GET' ? {} : { body: {} }), 401, 'AUTH_UNAUTHENTICATED');
    }
  });
  await t.check('payout_wallet=ok -> 200 with the figures of 32 Default', async () => {
    await t.resetMock();
    const res = await t.call('GET', '/v1/host/wallet', auth);
    assert.equal(res.status, 200, res.text);
    assert.deepEqual(
      [res.json.available, res.json.lifetime_earned, res.json.pending, res.json.commission_percent, res.json.min_withdrawal],
      [12400, 86950, 5000, 30, 5000],
    );
    assert.deepEqual(res.json.fiat_estimate, { amount_minor: 8680, currency: 'USD' });
    assert.equal(res.json.kyc_status, 'VERIFIED');
    assert.deepEqual(res.json.payout_method, { type: 'UPI', last4: '1234' });
  });
  await t.check('payout_wallet variants: below minimum, KYC states, no method, no rate, contract error', async () => {
    const read = async (value) => {
      await t.setState({ payout_wallet: value });
      return (await t.call('GET', '/v1/host/wallet', auth)).json;
    };
    assert.equal((await read('below_minimum')).available, 3200);
    assert.equal((await read('kyc_pending')).kyc_status, 'PENDING');
    assert.equal((await read('kyc_action_needed')).kyc_status, 'ACTION_NEEDED');
    const none = await read('no_method');
    assert.equal(none.payout_method, null);
    assert.equal(none.kyc_status, 'ACTION_NEEDED');
    assert.equal((await read('no_rate')).fiat_estimate, undefined);
    assert.equal((await read('contract_error')).kyc_status, undefined);
  });
  await t.check('payout_wallet=server_error -> 500 SERVER_ERROR', async () => {
    await t.setState({ payout_wallet: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/wallet', auth), 500, 'SERVER_ERROR');
  });
  await t.check('payout_method GET: none, saved, cooldown', async () => {
    await t.resetMock();
    assert.deepEqual((await t.call('GET', '/v1/host/payout-method', auth)).json, { method: null, cooldown: null });
    await t.setState({ payout_method: 'saved' });
    assert.deepEqual((await t.call('GET', '/v1/host/payout-method', auth)).json.method, UPI);
    await t.setState({ payout_method: 'cooldown' });
    assert.equal((await t.call('GET', '/v1/host/payout-method', auth)).json.cooldown.withdraw_after, COOLDOWN.withdraw_after);
  });
  await t.check('payout_method POST: UPI and bank save and return the masked method', async () => {
    await t.resetMock();
    const a = await t.call('POST', '/v1/host/payout-method', { ...auth, body: upi });
    assert.equal(a.status, 200, a.text);
    assert.deepEqual(a.json, { method: { type: 'UPI', last4: 'riya' }, kyc_status: 'IN_REVIEW' });
    const b = await t.call('POST', '/v1/host/payout-method', { ...auth, body: bank });
    assert.deepEqual(b.json.method, { type: 'BANK', last4: '4521' });
  });
  await t.check('payout_method POST validation: type 400, bad PAN / UPI / account / IFSC / name 422', async () => {
    await t.resetMock();
    const post = (body) => t.call('POST', '/v1/host/payout-method', { ...auth, body });
    t.assertError(await post({ ...upi, type: 'CASH' }), 400, 'BAD_REQUEST');
    t.assertError(await post({ ...upi, pan: 'ABCD1234' }), 422, 'PAYOUT_PAN_INVALID');
    t.assertError(await post({ ...upi, upi_id: 'priya' }), 422, 'PAYOUT_UPI_INVALID');
    t.assertError(await post({ ...bank, account_number: '12' }), 422, 'PAYOUT_ACCOUNT_INVALID');
    t.assertError(await post({ ...bank, ifsc: 'HDFC1' }), 422, 'PAYOUT_IFSC_INVALID');
    t.assertError(await post({ ...upi, holder_name: '' }), 422, 'PAYOUT_NAME_INVALID');
  });
  await t.check('payout_method scenarios: pan_invalid, account_invalid, cooldown, server_error', async () => {
    const post = (body) => t.call('POST', '/v1/host/payout-method', { ...auth, body });
    await t.setState({ payout_method: 'pan_invalid' });
    t.assertError(await post(upi), 422, 'PAYOUT_PAN_INVALID');
    await t.setState({ payout_method: 'account_invalid' });
    t.assertError(await post(bank), 422, 'PAYOUT_ACCOUNT_INVALID');
    await t.setState({ payout_method: 'cooldown' });
    t.assertError(await post(upi), 409, 'PAYOUT_EDIT_COOLDOWN', COOLDOWN);
    await t.setState({ payout_method: 'server_error' });
    t.assertError(await post(upi), 500, 'SERVER_ERROR');
  });
  await t.check('payout_kyc GET: every state of 51', async () => {
    const read = async (value) => {
      await t.setState({ payout_kyc: value });
      return (await t.call('GET', '/v1/host/kyc', auth)).json;
    };
    const ns = await read('not_started');
    assert.equal(ns.status, 'NOT_STARTED');
    assert.deepEqual(ns.timeline, []);
    assert.equal(ns.details.pan_masked, null);
    assert.deepEqual((await read('in_review')).steps, { identity: 'DONE', payout: 'DONE', review: 'CURRENT' });
    assert.equal((await read('verified')).timeline.at(-1).kind, 'APPROVED');
    assert.equal((await read('rejected_name')).reason, 'NAME_MISMATCH');
    assert.equal((await read('rejected_pan')).reason, 'INVALID_PAN');
    assert.equal((await read('manual_review')).status, 'MANUAL_REVIEW');
    assert.equal((await read('contract_error')).status, 'SOMETHING_ELSE');
  });
  await t.check('payout_kyc POST: START when not started, RESUBMIT when rejected, else 409; bad action 400', async () => {
    const post = (action) => t.call('POST', '/v1/host/kyc', { ...auth, body: { action } });
    await t.setState({ payout_kyc: 'not_started' });
    assert.deepEqual((await post('START')).json, { next: 'PAYOUT_METHOD' });
    t.assertError(await post('RESUBMIT'), 409, 'KYC_NOT_REJECTED');
    t.assertError(await post('NOPE'), 400, 'BAD_REQUEST');
    await t.setState({ payout_kyc: 'rejected_pan' });
    assert.equal((await post('RESUBMIT')).status, 200);
    t.assertError(await post('START'), 409, 'KYC_ALREADY_STARTED');
    await t.setState({ payout_kyc: 'server_error' });
    t.assertError(await t.call('GET', '/v1/host/kyc', auth), 500, 'SERVER_ERROR');
  });
  await t.check('payout_method POST with Accept-Language: kn -> the 422 message in Kannada', async () => {
    await t.resetMock();
    const headers = { 'Accept-Language': 'kn' };
    const res = await t.call('POST', '/v1/host/payout-method', { ...auth, headers, body: { ...upi, pan: 'ABCD1234' } });
    t.assertError(res, 422, 'PAYOUT_PAN_INVALID');
    assert.equal(res.json.error.message, MESSAGES.pan.kn);
  });
  await t.check('payout_kyc=rejected_document: a ready KYC_DOCUMENT upload moves 51 to IN_REVIEW', async () => {
    await t.resetMock();
    await t.setState({ payout_kyc: 'rejected_document' });
    const before = (await t.call('GET', '/v1/host/kyc', auth)).json;
    assert.deepEqual([before.status, before.reason], ['REJECTED', 'DOCUMENT_UNCLEAR']);
    const send = (uploadId) => t.call('POST', '/v1/host/kyc/documents', { ...auth, body: { upload_id: uploadId } });
    t.assertError(await send(''), 400, 'BAD_REQUEST');
    t.assertError(await send('upl_0000000000000000'), 404, 'UPLOAD_NOT_FOUND');
    const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01, 0xff, 0xd9]);
    const sign = { purpose: 'KYC_DOCUMENT', content_type: 'image/jpeg', size: jpeg.length };
    const ticket = (await t.call('POST', '/v1/uploads/sign', { ...auth, body: sign })).json;
    const url = new URL(ticket.url);
    await t.call('PUT', url.pathname + url.search, { rawBody: jpeg, headers: { 'Content-Type': 'image/jpeg' } });
    await t.call('POST', `/v1/uploads/${ticket.upload_id}/complete`, auth);
    t.assertError(await send(ticket.upload_id), 409, 'UPLOAD_NOT_READY');
    await t.sleep(1300);
    const sent = await send(ticket.upload_id);
    assert.equal(sent.status, 200, sent.text);
    assert.equal(sent.json.status, 'IN_REVIEW');
    assert.equal((await t.call('GET', '/v1/host/kyc', auth)).json.status, 'IN_REVIEW');
    t.assertError(await send(ticket.upload_id), 409, 'KYC_NOT_REJECTED');
  });
}
