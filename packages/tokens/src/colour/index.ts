/**
 * The colour module's only legal import path.
 *
 * What this exports is the source model, not a second spelling of it. The
 * `colour["fg-muted"] === "var(--fg-muted)"` map that used to live here was
 * deleted: nothing imported it, and nothing could — `css-authoring.md` forbids
 * inline styles, so a stylesheet writes `var(--fg)` and the taste check reads
 * it. A typed map of names no caller can use is code that buys nothing. It
 * comes back the day something actually needs to name a token in TypeScript.
 *
 * There is deliberately no accent, success, warning or info token — the palette
 * is greyscale and `danger` is the only colour. See
 * `.claude/skills/taste/references/colour.md`.
 */

export type { Anchor, ColourToken, Mode, Seeds } from "./source.ts";
export { alphaOf, COLOUR_TOKENS, resolve, SEEDS } from "./source.ts";
