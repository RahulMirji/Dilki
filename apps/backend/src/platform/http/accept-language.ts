/** Choose the highest-weight supported language, preserving header order for equal weights. */
export function preferredLanguage<T extends string>(
  header: string | undefined,
  supported: readonly T[],
  fallback: T,
): T {
  const choices = (header ?? '').split(',').map((entry, index) => {
    const [tag, ...parameters] = entry.trim().split(';');
    const quality = parameters.map((part) => part.trim()).find((part) => /^q=/i.test(part));
    const raw = quality?.slice(2) ?? '1';
    const weight = /^(?:0(?:\.\d{0,3})?|1(?:\.0{0,3})?)$/.test(raw) ? Number(raw) : 0;
    const language = tag?.trim().toLowerCase().split(/[-_]/)[0];
    return { language, weight, index };
  });
  choices.sort((a, b) => b.weight - a.weight || a.index - b.index);
  for (const choice of choices) {
    if (choice.weight <= 0) continue;
    if (choice.language === '*') return fallback;
    const match = supported.find((language) => language === choice.language);
    if (match) return match;
  }
  return fallback;
}
