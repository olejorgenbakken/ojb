/**
 * The voice module's only legal import path, inside this package. It is not
 * exported from it, since the colours are read from the products.
 *
 * Exports the source model, because that is what a generator needs and nothing
 * else consumes it. No `var()` map: a stylesheet writes `var(--radius)` and the
 * taste check reads it. See `../colour/index.ts` for the same reasoning.
 */

export type { DisplayFont, Motion, Voice, VoiceName } from "./source.ts";
export { STILL, VOICES } from "./source.ts";
