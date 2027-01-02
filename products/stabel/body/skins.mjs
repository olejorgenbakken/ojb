// The skins being tried for issue 508, all on the bones of today's body. The files in source/ are CC0, from
// github.com/makehumancommunity/makehuman at a8bc2d5, and each says so in its first lines.
// `grow` is how far the muscles stand out and `seat` how full the seat is, both of today's body.
// `line` is how deep the borders between the muscles are.
const [woman, man] = ["female", "male"].map((sex) => (ideal, max) => ({
  [`caucasian-${sex}-young`]: 1,
  [`universal-${sex}-young-maxmuscle-averageweight`]: max,
  [`${sex}-young-averagemuscle-averageweight-idealproportions`]: ideal - max,
  [`${sex}-young-maxmuscle-averageweight-idealproportions`]: max,
}));
// `calm`, `narrow` and `waist` are how much of the seat, the hips and the waist of the source is taken away.
const flat = {
  "female-young-averagemuscle-averageweight-mincup-averagefirmness": 1,
};
export const SKINS = {
  "man-1": {
    targets: man(0.6, 0.3),
    grow: 0.5,
    seat: 0.4,
    hip: 0.7,
    line: 0.85,
    calm: 0.05,
  },
  "man-2": {
    targets: man(0.35, 0),
    grow: 0.2,
    seat: 0.25,
    hip: 0.5,
    line: 0.6,
    calm: 0.08,
  },
  "woman-1": {
    targets: { ...woman(0.5, 0.35), ...flat },
    grow: 0.4,
    seat: 0.3,
    hip: 0,
    line: 0.8,
    narrow: 0.08,
    waist: 0.13,
    calm: 0.18,
    chest: true,
  },
  "woman-2": {
    targets: { ...woman(0.5, 0), ...flat },
    grow: 0.2,
    seat: 0.15,
    hip: 0,
    line: 0.55,
    narrow: 0.08,
    waist: 0.13,
    calm: 0.18,
    chest: true,
  },
};
