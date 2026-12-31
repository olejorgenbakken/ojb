/**
 * The colours of Stabel. The app, the watch, the icon and the website are made
 * from these by `pnpm generate:tokens`. `colours.md` says what each is for.
 *
 * It is one sharp yellow on black, white and plain greys. Yellow cannot be read
 * as text on a white page, and darkened until it can, it is brown. So the brand is
 * the same in both modes and only ever a fill, with near black on it. What has to
 * be read or drawn as a line is dark by day, and the yellow by night.
 */

import type { ColourToken } from "../../../packages/tokens/src/colour/index.ts";

export const STABEL_PALETTE = [
  {
    kind: "literal",
    name: "bg",
    light: { l: 0.99, c: 0.002, h: 110 },
    dark: { l: 0.15, c: 0.004, h: 110 },
    note: "Plain, so that the yellow is the only colour of the brand.",
  },
  {
    kind: "literal",
    name: "fg",
    light: { l: 0.2, c: 0.008, h: 110 },
    dark: { l: 0.96, c: 0.004, h: 110 },
    note: "",
  },
  {
    kind: "literal",
    name: "surface",
    light: { l: 0.965, c: 0.003, h: 110 },
    dark: { l: 0.205, c: 0.005, h: 110 },
    note: "",
  },
  {
    kind: "literal",
    name: "surface-2",
    light: { l: 0.94, c: 0.004, h: 110 },
    dark: { l: 0.25, c: 0.006, h: 110 },
    note: "",
  },
  {
    kind: "literal",
    name: "fg-muted",
    light: { l: 0.4, c: 0.008, h: 110 },
    dark: { l: 0.78, c: 0.006, h: 110 },
    note: "",
  },
  {
    kind: "literal",
    name: "brand",
    light: { l: 0.93, c: 0.195, h: 106 },
    dark: { l: 0.93, c: 0.195, h: 106 },
    note: "Yellow. Training, and whatever can be pressed. A fill, never text.",
  },
  {
    kind: "literal",
    name: "on-brand",
    light: { l: 0.17, c: 0.012, h: 110 },
    dark: { l: 0.17, c: 0.012, h: 110 },
    note: "What stands on --brand and on --near.",
  },
  {
    kind: "literal",
    name: "brand-text",
    light: { l: 0.17, c: 0.012, h: 110 },
    dark: { l: 0.93, c: 0.195, h: 106 },
    note: "The brand as text, a symbol or a line on a page.",
  },
  {
    kind: "literal",
    name: "on-area",
    light: { l: 0.98, c: 0.004, h: 110 },
    dark: { l: 0.17, c: 0.012, h: 110 },
    note: "What stands on an area colour and on --danger.",
  },
  {
    kind: "literal",
    name: "area-food",
    light: { l: 0.405, c: 0.13, h: 140 },
    dark: { l: 0.745, c: 0.15, h: 140 },
    note: "An area colour says what something is about, never how it went.",
  },
  {
    kind: "literal",
    name: "area-recovery",
    light: { l: 0.435, c: 0.16, h: 285 },
    dark: { l: 0.765, c: 0.124, h: 285 },
    note: "",
  },
  {
    kind: "literal",
    name: "area-heart",
    light: { l: 0.44, c: 0.17, h: 355 },
    dark: { l: 0.775, c: 0.15, h: 355 },
    note: "",
  },
  {
    kind: "literal",
    name: "area-weight",
    light: { l: 0.41, c: 0.074, h: 220 },
    dark: { l: 0.745, c: 0.134, h: 220 },
    note: "",
  },
  {
    kind: "literal",
    name: "macro-protein",
    light: { l: 0.45, c: 0.13, h: 140 },
    dark: { l: 0.7, c: 0.15, h: 142 },
    note: "A part of a chart, beside its name. Never text.",
  },
  {
    kind: "literal",
    name: "macro-carbs",
    light: { l: 0.67, c: 0.165, h: 55 },
    dark: { l: 0.62, c: 0.16, h: 50 },
    note: "",
  },
  {
    kind: "literal",
    name: "macro-fat",
    light: { l: 0.55, c: 0.2, h: 330 },
    dark: { l: 0.7, c: 0.17, h: 330 },
    note: "",
  },
  {
    kind: "literal",
    name: "near",
    light: { l: 0.77, c: 0.155, h: 55 },
    dark: { l: 0.77, c: 0.155, h: 55 },
    note: "Orange. Not there yet. A fill, with a shape or a word as well.",
  },
] as const satisfies ReadonlyArray<ColourToken>;
