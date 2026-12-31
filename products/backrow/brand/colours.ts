/**
 * The colours only Backrow has: its coral, and what is read on it and beside it.
 * The greys are the shared ones. The app, the icon and the website are made from
 * these by `pnpm generate:tokens`. `colours.md` says what each is for.
 *
 * Coral is 2.6:1 on white, so it is a fill and never text, and white never
 * stands on it.
 */

import type { ColourToken } from "../../../packages/tokens/src/colour/index.ts";

export const BACKROW_PALETTE = [
  {
    kind: "literal",
    name: "brand",
    light: { l: 0.727, c: 0.171, h: 36 },
    dark: { l: 0.727, c: 0.171, h: 36 },
    note: "Coral, the same in both modes. A fill, never text.",
  },
  {
    kind: "literal",
    name: "on-brand",
    light: { l: 0.18, c: 0, h: 0 },
    dark: { l: 0.18, c: 0, h: 0 },
    note: "What stands on --brand.",
  },
  {
    kind: "grey",
    name: "brand-text",
    anchor: "fg",
    offset: 0,
    note: "The text colour, since coral that can be read by night is almost the red of --danger.",
  },
] as const satisfies ReadonlyArray<ColourToken>;
