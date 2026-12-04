import assert from "node:assert/strict";
import { test } from "node:test";
import { maskContact } from "../src/modules/chat/domain/contact-masker.js";

test("masks ordinary, international, spaced and dotted phone numbers", () => {
  for (const phone of [
    "9876543210",
    "+91 98765 43210",
    "(987) 654-3210",
    "9 8 7 6 5 4 3 2 1 0",
    "987.654.3210",
    "+९१ ९८७६५ ४३२१०",
  ])
    assert.deepEqual(
      maskContact(`Call ${phone} please.`),
      { text: "Call XXXXXXXX please.", masked: true },
      phone,
    );
});

test("detects Unicode Indic digits without changing surrounding multilingual prose", () => {
  for (const phone of [
    "९८७६५४३२१०",
    "৯৮৭৬৫৪৩২১০",
    "੯੮੭੬੫੪੩੨੧੦",
    "૯૮૭૬૫૪૩૨૧૦",
    "୯୮୭୬୫୪୩୨୧୦",
    "௯௮௭௬௫௪௩௨௧௦",
    "౯౮౭౬౫౪౩౨౧౦",
    "೯೮೭೬೫೪೩೨೧೦",
    "൯൮൭൬൫൪൩൨൧൦",
    "٩٨٧٦٥٤٣٢١٠",
  ])
    assert.deepEqual(
      maskContact(`नमस्ते, मेरा नंबर ${phone} है।`),
      { text: "नमस्ते, मेरा नंबर XXXXXXXX है।", masked: true },
      phone,
    );
});

test("normalizes fullwidth characters and zero-width contact bypasses", () => {
  assert.deepEqual(maskContact("Call ９８７６５４３２１０"), {
    text: "Call XXXXXXXX",
    masked: true,
  });
  assert.deepEqual(maskContact("9\u200b8\u200c7\u200d6\u20605\ufeff43210"), {
    text: "XXXXXXXX",
    masked: true,
  });
  assert.deepEqual(maskContact("ａｌｉｃｅ＠ｅｘａｍｐｌｅ．ｃｏｍ"), {
    text: "XXXXXXXX",
    masked: true,
  });
});

test("masks spelled English, Hindi and mixed phone digits", () => {
  for (const phone of [
    "nine eight seven six five four three two one zero",
    "NINE Eight 7 six 5 four 3 two 1 zero",
    "नौ आठ सात छह पांच चार तीन दो एक शून्य",
    "नौ आठ सात छः पाँच चार तीन दो एक शून्य",
  ])
    assert.deepEqual(
      maskContact(`Phone: ${phone}!`),
      { text: "Phone: XXXXXXXX!", masked: true },
      phone,
    );
});

test("masks email addresses and explicit at/dot obfuscation", () => {
  for (const address of [
    "alice+chat@example.co.in",
    "alice @ example . com",
    "alice[at]example[dot]com",
    "alice (at) example (dot) com",
    "alice at example dot com",
  ])
    assert.deepEqual(
      maskContact(`Email ${address}.`),
      { text: "Email XXXXXXXX.", masked: true },
      address,
    );
});

test("masks URLs and social handles while preserving sentence punctuation", () => {
  for (const value of [
    "https://example.com/path?user=alice",
    "http://example.invalid/contact",
    "www.example.com",
    "example.in/path",
    "t.me/alice",
    "@alice_123",
    "@राहुल",
  ])
    assert.deepEqual(
      maskContact(`Find me: ${value}.`),
      {
        text: `Find me: ${"X".repeat(Math.min(8, [...value].length))}.`,
        masked: true,
      },
      value,
    );
});

test("merges overlapping phone, email and URL matches without duplicate placeholders", () => {
  assert.deepEqual(
    maskContact("9876543210@example.com https://example.com/9876543210"),
    {
      text: "XXXXXXXX XXXXXXXX",
      masked: true,
    },
  );
});

test("preserves ordinary short numbers, counts, times and prose", () => {
  for (const text of [
    "I have 2 cats and 10 books.",
    "Prices: 10, 20, 30.",
    "Meet at 12:30; price 12.50.",
    "one two three",
    "Someone bought nineteen books.",
    "मेरे दो दोस्त हैं। हम तीन बजे मिलेंगे।",
    "ನನಗೆ ೨ ಪುಸ್ತಕಗಳು ಬೇಕು.",
    "எனக்கு ௨ புத்தகங்கள் தேவை.",
    "తెలుగులో మాట్లాడదాం 😊",
  ])
    assert.deepEqual(maskContact(text), { text, masked: false }, text);
});

test("preserves common ISO, slash and dotted dates including Unicode digits", () => {
  for (const text of [
    "Meet 2026-12-03 at 14:30.",
    "Birthday 03/12/2026.",
    "Date: 03.12.2026.",
    "Date: 03\t/\t12\t/\t2026.",
    "तारीख ०३/१२/२०२६ है।",
    "Dates 2026-12-03 and 2026-12-04.",
  ])
    assert.deepEqual(maskContact(text), { text, masked: false }, text);
});

test("keeps prose before a bare domain rather than treating ordinary at as an email separator", () => {
  assert.deepEqual(maskContact("Look at example.com please."), {
    text: "Look at XXXXXXXX please.",
    masked: true,
  });
});

test("redacts multiple contacts and leaves an already masked message stable", () => {
  const first = maskContact(
    "नमस्ते alice@example.com, कॉल 9876543210 या @alice पर।",
  );
  assert.deepEqual(first, {
    text: "नमस्ते XXXXXXXX, कॉल XXXXXXXX या XXXXXX पर।",
    masked: true,
  });
  assert.deepEqual(maskContact(first.text), {
    text: first.text,
    masked: false,
  });
});

test("normalization alone is not reported as contact masking", () => {
  assert.deepEqual(maskContact("Ｈｉ\u200b there"), {
    text: "Hi there",
    masked: false,
  });
  assert.deepEqual(maskContact(""), { text: "", masked: false });
});

test("short contact spans never expand a maximum-length message", () => {
  for (const token of ["@a", "a.io", "@राहुल"]) {
    const raw = (token + " ").repeat(Math.floor(2000 / (token.length + 1)));
    const result = maskContact(raw);
    assert(result.masked);
    assert([...result.text].length <= [...raw.normalize("NFKC")].length);
    assert(!result.text.includes(token));
  }
});
