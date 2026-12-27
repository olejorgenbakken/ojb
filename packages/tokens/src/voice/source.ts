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

/** A voice: the four axes a product owns, and nothing else. */
export interface Voice {
  /** The CSS file name and the import path, e.g. `@ojb/tokens/quiet.css`. */
  readonly name: string;
  /** Why this voice exists, and what kind of product it is for. */
  readonly note: string;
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
 * Every voice.
 *
 * **Colour and type are missing on purpose.** Both axes are product-owned —
 * that is decided — but the playful voice's hue and its display font are not,
 * and this package does not invent a taste. Until they are named, every
 * voice shares one palette and one type scale, and `voices.md` lists them as open.
 */
export const VOICES = [
  {
    name: "quiet",
    note: "The stated taste, unchanged. A dashboard, a tool, anything whose job is to be read rather than enjoyed.",
    radius: { surface: "0", control: "0" },
    motion: STILL,
    celebration: STILL,
  },
  {
    name: "soft",
    note: "An app that is opened every day and is mostly pictures and lists. As grey as quiet, with round corners, and it answers when it is pointed at.",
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
] as const satisfies ReadonlyArray<Voice>;

/** A voice's name, as written in its import path. */
export type VoiceName = (typeof VOICES)[number]["name"];
