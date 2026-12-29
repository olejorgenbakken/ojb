/**
 * The voice module's only legal import path.
 *
 * Exports the source model, because that is what a generator needs and nothing
 * else consumes it. No `var()` map: a stylesheet writes `var(--radius)` and the
 * taste check reads it. See `../colour/index.ts` for the same reasoning.
 */

export type { DisplayFont, Motion, Voice, VoiceName } from "./source.ts";
export { BACKROW_PALETTE, STILL, VOICES } from "./source.ts";
export { STABEL_ICON, STABEL_MARK, STABEL_PALETTE } from "./stabel.ts";
