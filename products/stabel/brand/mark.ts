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

/** Corner radius of the chosen icon, in the square of 100. */
export const STABEL_CORNER = 3.4;

/**
 * The middle plate lets a little of the fill through, as in the chosen icon.
 * Training and recovery stay solid.
 */
export const STABEL_LAYER = [
  { name: "training", opacity: 1 },
  { name: "food", opacity: 0.84 },
  { name: "recovery", opacity: 1 },
] as const;
