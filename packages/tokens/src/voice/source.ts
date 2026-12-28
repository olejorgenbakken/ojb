/**
 * The voices. A voice is the part of the taste a product owns.
 *
 * Everything else in this package is the same in every product: the type scale,
 * the measure, the space ratios, the contrast floors, the language. A voice
 * holds only what a quiz is allowed to do differently from a dashboard.
 *
 * It is a **closed set**, and that is the load-bearing decision. A product
 * picks a voice; it does not pick values. The reason is testable exhaustiveness
 * — every voice can be checked against every contrast target in both modes,
 * which a free range of values can never be — and the second reason is that an
 * agreed look stays in one readable file instead of being spread across twelve
 * products, each of which chose a number nobody reviewed.
 *
 * See `.claude/skills/taste/references/voices.md`.
 */

import type { ColourToken } from "../colour/index.ts";
import { STABEL_PALETTE } from "./stabel.ts";

/**
 * How long something takes and how it gets there, as a CSS shorthand fragment:
 * `transition: background-color var(--motion)`. Duration and easing travel
 * together because they are never chosen apart.
 */
export interface Motion {
  /** CSS time, with its unit. `0s` means the voice does not move. */
  readonly duration: string;
  readonly easing: string;
}

/** A font the voice adds for the largest headings and the name. */
export interface DisplayFont {
  /** What the stylesheet imports, or `""` when the shared font is enough. */
  readonly source: string;
  readonly family: string;
  readonly weight: string;
}

/** The one set of letters every greyscale voice uses. */
export const NO_DISPLAY: DisplayFont = {
  source: "",
  family: "var(--font-sans)",
  weight: "var(--weight-emphasis)",
};

/** A voice: the four axes a product owns, and nothing else. */
export interface Voice {
  /** The CSS file name and the import path, e.g. `@ojb/tokens/quiet.css`. */
  readonly name: string;
  /** Why this voice exists, and what kind of product it is for. */
  readonly note: string;
  /**
   * The colours that differ from the shared greys, and the ones only this voice
   * has. Empty means greyscale, where `--brand` is the text colour.
   */
  readonly palette: ReadonlyArray<ColourToken>;
  readonly display: DisplayFont;
  /** Corner radius for surfaces, and for controls, in that order. */
  readonly radius: { readonly surface: string; readonly control: string };
  /** A state change. Everything that is not a celebration. */
  readonly motion: Motion;
  /** A moment worth marking. Allowed to overshoot. */
  readonly celebration: Motion;
}

/** No movement at all, which is what `0s` has to say in a shorthand. */
export const STILL: Motion = { duration: "0s", easing: "linear" };

/**
 * What only Backrow has: its coral, and what is read on it and beside it. The
 * greys are the shared ones. Coral is 2.3:1 on white, so it is a fill and never
 * text, and white never stands on it.
 */
export const BACKROW_PALETTE = [
  {
    kind: "literal",
    name: "brand",
    light: { l: 0.755, c: 0.149, h: 35.7 },
    dark: { l: 0.755, c: 0.149, h: 35.7 },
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

/**
 * Every voice.
 *
 * The playful voice's hue and display font are not chosen, and this package
 * does not invent a taste, so it is grey until they are. See `voices.md`.
 */
export const VOICES = [
  {
    name: "quiet",
    note: "The stated taste, unchanged. A dashboard, a tool, anything whose job is to be read rather than enjoyed.",
    palette: [],
    display: NO_DISPLAY,
    radius: { surface: "0", control: "0" },
    motion: STILL,
    celebration: STILL,
  },
  {
    name: "soft",
    note: "An app that is opened every day and is mostly pictures and lists. As grey as quiet, with round corners, and it answers when it is pointed at.",
    palette: [],
    display: NO_DISPLAY,
    // The surface is one step rounder than what sits on it, so a control near
    // the corner of a panel follows the curve instead of cutting it.
    radius: { surface: "var(--space-sm)", control: "var(--space-xs)" },
    motion: { duration: "150ms", easing: "cubic-bezier(0.2, 0, 0, 1)" },
    // Nothing in it is won.
    celebration: STILL,
  },
  {
    name: "playful",
    note: "A quiz, a game, anything that should feel like it is pleased to see you. Rounder, and allowed to move.",
    palette: [],
    display: NO_DISPLAY,
    // One and two steps of the space scale, rather than two new numbers: a
    // radius that tracks the type size is the same idea the space scale already
    // commits to, and it means a control in small type is not over-rounded.
    radius: { surface: "var(--space-2xs)", control: "var(--space-xs)" },
    motion: { duration: "150ms", easing: "cubic-bezier(0.2, 0, 0, 1)" },
    // Overshoot. The one thing no other voice wants, and therefore the clearest
    // justification for the whole mechanism existing.
    celebration: {
      duration: "420ms",
      easing: "cubic-bezier(0.34, 1.56, 0.64, 1)",
    },
  },
  {
    name: "stabel",
    note: "Stabel, the app for building muscle, on every surface it has. One sharp yellow on black and white. Precise and calm: things settle into place, and nothing bounces.",
    palette: STABEL_PALETTE,
    display: NO_DISPLAY,
    radius: { surface: "var(--space-sm)", control: "var(--space-xs)" },
    motion: { duration: "150ms", easing: "cubic-bezier(0.2, 0, 0, 1)" },
    // The three plates of the mark being laid down. It slows and stops.
    celebration: { duration: "420ms", easing: "cubic-bezier(0.2, 0, 0, 1)" },
  },
  {
    name: "backrow",
    note: "Backrow, the app for films, series and games. The soft voice with coral.",
    palette: BACKROW_PALETTE,
    display: NO_DISPLAY,
    radius: { surface: "var(--space-sm)", control: "var(--space-xs)" },
    motion: { duration: "150ms", easing: "cubic-bezier(0.2, 0, 0, 1)" },
    celebration: STILL,
  },
] as const satisfies ReadonlyArray<Voice>;

/** A voice's name, as written in its import path. */
export type VoiceName = (typeof VOICES)[number]["name"];
