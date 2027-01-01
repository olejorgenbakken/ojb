/**
 * The mark: a square, a disc and a slanted plate, in a square of 24. Kept as
 * drawn. The disc is already round. The square and the plate take the corners
 * of the chosen icon. Nothing is added, and the shapes stay whole.
 */
export const BACKROW_SQUARE = [
  [1.2, 1.2],
  [11.028, 1.2],
  [11.028, 12.497],
  [1.2, 14.462],
] as const;

export const BACKROW_PLATE = [
  [1.2, 16.45],
  [22.8, 12.13],
  [22.8, 22.8],
  [1.2, 22.8],
] as const;

export const BACKROW_DISC =
  "M12.972 6.114A4.914 4.914 0 1 1 22.8 6.114A4.914 4.914 0 1 1 12.972 6.114Z";

/** Corner radius of the chosen icon, in the square of 24. */
export const BACKROW_CORNER = 0.85;

/**
 * The disc lets a little of the fill through, as in the chosen icon.
 * The square and the plate stay solid.
 */
export const BACKROW_LAYER = [
  { name: "square", opacity: 1 },
  { name: "plate", opacity: 1 },
  { name: "disc", opacity: 0.82 },
] as const;
