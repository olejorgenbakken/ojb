/**
 * What only Stabel has: its colours and its mark.
 *
 * The app, the watch, the icon and the website all read these. The hues are
 * from the brand brief: sand, dark earth and burnt copper. The lightness is
 * measured, not picked. The copper in the brief is 5.96:1 on the grey page of an
 * iPhone, so it could fill an icon but not be read as text. This one is the
 * lightest that can do both, in both modes.
 */

import type { ColourToken } from "../colour/index.ts";

export const STABEL_PALETTE = [
  {
    kind: "literal",
    name: "bg",
    light: { l: 0.98, c: 0.01, h: 80 },
    dark: { l: 0.18, c: 0.014, h: 50 },
    note: "Sand by day, dark earth by night.",
  },
  {
    kind: "literal",
    name: "fg",
    light: { l: 0.29, c: 0.032, h: 50 },
    dark: { l: 0.93, c: 0.028, h: 80 },
    note: "",
  },
  {
    kind: "literal",
    name: "surface",
    light: { l: 0.96, c: 0.016, h: 80 },
    dark: { l: 0.225, c: 0.018, h: 50 },
    note: "",
  },
  {
    kind: "literal",
    name: "surface-2",
    light: { l: 0.94, c: 0.022, h: 80 },
    dark: { l: 0.265, c: 0.022, h: 50 },
    note: "",
  },
  {
    kind: "literal",
    name: "fg-muted",
    light: { l: 0.41, c: 0.035, h: 50 },
    dark: { l: 0.78, c: 0.03, h: 70 },
    note: "",
  },
  {
    kind: "literal",
    name: "brand",
    light: { l: 0.43, c: 0.105, h: 50 },
    dark: { l: 0.77, c: 0.13, h: 50 },
    note: "Copper. Training, and whatever can be pressed. Text, icons and fills.",
  },
  {
    kind: "literal",
    name: "on-brand",
    light: { l: 0.97, c: 0.014, h: 80 },
    dark: { l: 0.2, c: 0.03, h: 50 },
    note: "What stands on --brand, on any area colour and on --near.",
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
    name: "near",
    light: { l: 0.425, c: 0.088, h: 75 },
    dark: { l: 0.79, c: 0.15, h: 88 },
    note: "Not there yet. Always with a shape or a word as well.",
  },
] as const satisfies ReadonlyArray<ColourToken>;

/**
 * The mark: three offset plates in a square of 100, one for each of training,
 * food and recovery. Kept as drawn. The gaps, the slope and the order do not
 * change, and nothing is added to it.
 */
export const STABEL_MARK = [
  [
    [0, 0],
    [70, 0],
    [70, 23],
    [0, 37],
  ],
  [
    [0, 46],
    [100, 26],
    [100, 54],
    [0, 74],
  ],
  [
    [100, 100],
    [30, 100],
    [30, 77],
    [100, 63],
  ],
] as const satisfies ReadonlyArray<ReadonlyArray<readonly [number, number]>>;

/** The square the mark sits in on an icon, with room for a watch to cut it round. */
export const STABEL_ICON = { origin: -42.5, side: 185 } as const;
