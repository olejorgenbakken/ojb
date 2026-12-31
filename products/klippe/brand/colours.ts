/**
 * The colours of Klippe outside the places. The menus and the icon are made from
 * these by `pnpm generate:tokens`. `colours.md` says what each is for.
 *
 * The rock, the sky and the ground of each place are in `Palette.swift`, since
 * the light of the hour changes them.
 */
export const KLIPPE_COLOURS = [
  { name: "deepWater", hex: "2C2440", title: "Deep water" },
  { name: "paleStone", hex: "F3E7D6", title: "Pale stone" },
  { name: "evening", hex: "F0C3AE", title: "Evening" },
  { name: "lichen", hex: "C9D24A", title: "Lichen" },
  { name: "rock", hex: "A9637A", title: "Rock" },
  { name: "brass", hex: "E3A733", title: "Brass" },
  { name: "night", hex: "1D1629", title: "Night, behind the icon" },
] as const;
