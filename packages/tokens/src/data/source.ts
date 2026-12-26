/**
 * What each kind of value and each shape of list means for the screen.
 *
 * The database says what something is, this says how it is treated, and each
 * platform draws it with its own controls. Swift is generated from this file.
 */

interface KindRules {
  /** Compared by size, so the digits line up at the end of a column. */
  readonly isAmount: boolean;
  /** Its unit says what it is, so it can end a row without a label. */
  readonly hasUnit: boolean;
  /** Needs its label when it stands in a line of details. */
  readonly needsLabel: boolean;
  /** The most decimals shown. */
  readonly decimals: number;
}

interface ShapeRules {
  /** The position is part of the answer, so it is shown and the order fixed. */
  readonly isRanked: boolean;
}

/** The proportions of a frame. A picture is fitted inside it, never cropped. */
interface PictureRules {
  readonly width: number;
  readonly height: number;
}

const word = { isAmount: false, hasUnit: false, decimals: 0 } as const;
const amount = { isAmount: true, needsLabel: true } as const;

export const KINDS = {
  text: { ...word, needsLabel: false },
  date: { ...word, needsLabel: true },
  number: { ...amount, hasUnit: false, decimals: 1 },
  percent: { ...amount, hasUnit: true, decimals: 0 },
  money: { ...amount, hasUnit: true, decimals: 0 },
} as const satisfies Record<string, KindRules>;

export const SHAPES = {
  list: { isRanked: false },
  ranking: { isRanked: true },
} as const satisfies Record<string, ShapeRules>;

export const PICTURES = {
  poster: { width: 2, height: 3 },
  square: { width: 1, height: 1 },
  wide: { width: 16, height: 9 },
} as const satisfies Record<string, PictureRules>;

export type Kind = keyof typeof KINDS;
export type Shape = keyof typeof SHAPES;
export type Picture = keyof typeof PICTURES;
