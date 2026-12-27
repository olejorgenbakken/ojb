import type { Ask } from "./ask.ts";

/** Stands in for the services in a test. */
export function answersWith(answer: (url: string) => object): Ask {
  return async <Body>(url: string) =>
    // oxlint-disable-next-line typescript/no-unsafe-type-assertion
    (await Promise.resolve(answer(url))) as Body;
}
