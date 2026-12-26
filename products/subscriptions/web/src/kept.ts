/**
 * The last answer to every question, so a page opens on what it showed last.
 * It is personal data, and is deleted at sign-out.
 */
// A new name when the shape of an answer changes, so no page gets an old one.
const NAME = "answers";

export type Kept<Value> = { value: Value; date: string };

function isKept<Value>(kept: unknown): kept is Kept<Value> {
  return (
    typeof kept === "object" &&
    kept !== null &&
    "value" in kept &&
    "date" in kept
  );
}

const addressOf = (question: string) =>
  `/answers/${encodeURIComponent(question)}`;

// A browser has no cache on an address without https. The page works without.
const isAvailable = "caches" in globalThis;

export async function recall<Value>(
  question: string,
): Promise<Kept<Value> | undefined> {
  if (!isAvailable) {
    return undefined;
  }
  const cache = await caches.open(NAME);
  const response = await cache.match(addressOf(question));
  const kept: unknown = await response?.json();
  return isKept<Value>(kept) ? kept : undefined;
}

export async function keep<Value>(question: string, kept: Kept<Value>) {
  if (!isAvailable) {
    return;
  }
  const cache = await caches.open(NAME);
  await cache.put(addressOf(question), Response.json(kept));
}

export async function forget() {
  if (isAvailable) {
    const names = await caches.keys();
    await Promise.all(names.map((name) => caches.delete(name)));
  }
}
