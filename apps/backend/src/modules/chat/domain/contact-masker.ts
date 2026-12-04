const replacement = "XXXXXXXX";
const indicZeroes = [
  0x0660, 0x06f0, 0x0966, 0x09e6, 0x0a66, 0x0ae6, 0x0b66, 0x0be6, 0x0c66,
  0x0ce6, 0x0d66, 0x0de6,
];
const digitWords = new Map([
  ["zero", "0"],
  ["oh", "0"],
  ["one", "1"],
  ["two", "2"],
  ["three", "3"],
  ["four", "4"],
  ["five", "5"],
  ["six", "6"],
  ["seven", "7"],
  ["eight", "8"],
  ["nine", "9"],
  ["शून्य", "0"],
  ["सिफर", "0"],
  ["सिफ़र", "0"],
  ["एक", "1"],
  ["दो", "2"],
  ["तीन", "3"],
  ["चार", "4"],
  ["पांच", "5"],
  ["पाँच", "5"],
  ["छह", "6"],
  ["छः", "6"],
  ["सात", "7"],
  ["आठ", "8"],
  ["नौ", "9"],
]);
type Span = { start: number; end: number };
const letterOrNumber = /[\p{L}\p{M}\p{N}]/u;
const label = "[\\p{L}\\p{N}](?:[\\p{L}\\p{N}-]{0,61}[\\p{L}\\p{N}])?";
const dot =
  "[ \\t]*(?:\\.|\\[[ \\t]*dot[ \\t]*\\]|\\([ \\t]*dot[ \\t]*\\)|\\bdot\\b)[ \\t]*";
const localPart = "[\\p{L}\\p{N}._%+-]+";
const domain = `${label}(?:${dot}${label})*${dot}[\\p{L}]{2,24}`;
const email = new RegExp(
  `(?<![\\p{L}\\p{N}._%+-])${localPart}[ \\t]*(?:@|\\[[ \\t]*at[ \\t]*\\]|\\([ \\t]*at[ \\t]*\\))[ \\t]*${domain}(?![\\p{L}\\p{N}-])`,
  "giu",
);
const spokenEmail = new RegExp(
  `(?<![\\p{L}\\p{N}._%+-])${localPart}[ \\t]+at[ \\t]+${label}(?:${dot}${label})*[ \\t]+dot[ \\t]+[\\p{L}]{2,24}(?![\\p{L}\\p{N}-])`,
  "giu",
);
const url =
  /(?:https?|ftp):\/\/[^\s<>"']+|(?<![\p{L}\p{N}._@-])www\.[^\s<>"']+|(?<![\p{L}\p{N}._@-])(?:[\p{L}\p{N}](?:[\p{L}\p{N}-]{0,61}[\p{L}\p{N}])?\.)+(?:com|org|net|in|io|co|me|app|dev|info|xyz|edu|gov|biz|ai|social|online|site|link|chat|gg|ly|be)(?![\p{L}\p{N}-])(?:[/?#][^\s<>"']*)?/giu;
const handle =
  /(?<![\p{L}\p{M}\p{N}._%+-])@[\p{L}\p{N}_][\p{L}\p{M}\p{N}_.-]{0,63}/gu;
const numberToken = new RegExp(
  `[0-9]+|${[...digitWords.keys()].sort((a, b) => b.length - a.length).join("|")}`,
  "giu",
);

function dateSpans(text: string): Span[] {
  const spans: Span[] = [];
  const dates =
    /(?<![0-9])(?:[12][0-9]{3}[ \t]*([./-])[ \t]*[0-9]{1,2}[ \t]*\1[ \t]*[0-9]{1,2}|[0-9]{1,2}[ \t]*([./-])[ \t]*[0-9]{1,2}[ \t]*\2[ \t]*[12][0-9]{3})(?![0-9])/g;
  for (const match of text.matchAll(dates)) {
    const parts = match[0].split(/[./-]/).map(Number);
    const [year, month, day] =
      parts[0]! >= 1000 ? parts : [parts[2]!, parts[1]!, parts[0]!];
    const date = new Date(Date.UTC(year!, month! - 1, day));
    if (
      date.getUTCFullYear() === year &&
      date.getUTCMonth() === month! - 1 &&
      date.getUTCDate() === day
    )
      spans.push({ start: match.index, end: match.index + match[0].length });
  }
  return spans;
}

function phoneSpans(text: string): Span[] {
  const shadow = text.replace(
    /[\u0660-\u0669\u06f0-\u06f9\u0966-\u096f\u09e6-\u09ef\u0a66-\u0a6f\u0ae6-\u0aef\u0b66-\u0b6f\u0be6-\u0bef\u0c66-\u0c6f\u0ce6-\u0cef\u0d66-\u0d6f\u0de6-\u0def]/g,
    (digit) => {
      const code = digit.charCodeAt(0);
      return String(
        code - indicZeroes.find((zero) => code >= zero && code <= zero + 9)!,
      );
    },
  );
  const dates = dateSpans(shadow);
  const spans: Span[] = [];
  let group: (Span & { digits: number }) | undefined;
  const flush = () => {
    if (group && group.digits >= 7) {
      const prefix = shadow
        .slice(0, group.start)
        .match(/(?:\+[ \t]*\(?[ \t]*|\([ \t]*)$/);
      if (prefix) group.start -= prefix[0].length;
      if (
        shadow[group.end] === ")" &&
        shadow.slice(group.start, group.end).includes("(")
      )
        group.end++;
      spans.push({ start: group.start, end: group.end });
    }
    group = undefined;
  };
  for (const match of shadow.matchAll(numberToken)) {
    const start = match.index,
      end = start + match[0].length;
    const word = digitWords.get(match[0].toLowerCase());
    if (
      word !== undefined &&
      (letterOrNumber.test(shadow[start - 1] ?? "") ||
        letterOrNumber.test(shadow[end] ?? ""))
    )
      continue;
    if (dates.some((date) => start >= date.start && end <= date.end)) {
      flush();
      continue;
    }
    const digits = word === undefined ? match[0].length : 1;
    if (!group || !/^[\s().+/‐‑‒–—-]*$/.test(shadow.slice(group.end, start))) {
      flush();
      group = { start, end, digits };
    } else {
      group.end = end;
      group.digits += digits;
    }
  }
  flush();
  return spans;
}

/** Deterministic contact redaction; this does not claim ML detection of every obfuscation. */
export function maskContact(input: string): { text: string; masked: boolean } {
  // Keep normalization separate from digit detection so ordinary Indic numerals stay readable.
  const text = input
    .normalize("NFKC")
    .replace(/[\u200b-\u200d\u2060\ufeff]/g, "");
  const spans = phoneSpans(text);
  for (const pattern of [email, spokenEmail, url, handle]) {
    for (const match of text.matchAll(pattern)) {
      const content = match[0].replace(/[.,!?;:)\]}]+$/, "");
      spans.push({ start: match.index, end: match.index + content.length });
    }
  }
  spans.sort((a, b) => a.start - b.start || b.end - a.end);
  const merged: Span[] = [];
  for (const span of spans) {
    const previous = merged.at(-1);
    if (previous && span.start <= previous.end)
      previous.end = Math.max(previous.end, span.end);
    else merged.push({ ...span });
  }
  let output = "",
    position = 0;
  for (const span of merged) {
    // Short handles/domains must not expand a valid message beyond the storage limit.
    const width = [...text.slice(span.start, span.end)].length;
    output += text.slice(position, span.start) + replacement.slice(0, width);
    position = span.end;
  }
  return { text: output + text.slice(position), masked: merged.length > 0 };
}
