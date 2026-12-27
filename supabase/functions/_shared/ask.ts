// Says who answered and with what, never the address: it can hold a key.
export async function ask<Answer>(
  url: string,
  init?: RequestInit,
): Promise<Answer> {
  const response = await fetch(url, {
    ...init,
    signal: AbortSignal.timeout(20_000),
  });
  if (!response.ok) {
    const { hostname } = new URL(url);
    throw new Error(`${hostname} answered ${response.status}`);
  }
  // What each service answers is known from its documentation.
  // oxlint-disable-next-line typescript/no-unsafe-type-assertion
  return (await response.json()) as Answer;
}

export type Ask = typeof ask;
