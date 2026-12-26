/**
 * @ojb/tokens — the single technical source for every value the taste skill
 * states.
 *
 * The values themselves are CSS: a product imports one voice —
 * `@ojb/tokens/quiet.css` or `@ojb/tokens/playful.css` — and optionally
 * `base.css` after it. This entry point exports only what a *generator* needs,
 * because that is the only consumer TypeScript has. Typed `var()` maps for type
 * and space were deleted for the same reason: no caller could use them. See
 * `colour/index.ts`.
 */

export * from "./colour/index.ts";
export * from "./oklch/index.ts";
export * from "./voice/index.ts";
