// node svg.js   writes ../svg/hero (the 79 pictures, in the colours of the place in list `places.js`) and ../svg/land (the six landscapes)
const fs = require("fs"),
  K = require("./kit.js"),
  LAND = require("./land.js"),
  { SPREAD, SIX } = require("./places.js"),
  H = {
    ...require("./hero1.js"),
    ...require("./hero2.js"),
    ...require("./hero3.js"),
  },
  out = __dirname + "/../svg/";
fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(out + "hero", { recursive: true });
fs.mkdirSync(out + "land");
const wrap = (b) =>
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-16 -16 232 134">${b}</svg>`,
  layer = (n, b) => `<g id="${n}">${b}</g>`;
for (const k in SPREAD) {
  const T = LAND.tones(SPREAD[k]),
    f = (v) => (typeof v == "function" ? v(T) : v || ""),
    h = H[k];
  fs.writeFileSync(
    out + "hero/" + k.toLowerCase() + ".svg",
    wrap(
      layer("back", f(h.back)) +
        layer("hero", f(h.hero)) +
        layer("over", f(h.over)),
    ),
  );
}
for (const p of SIX) {
  const L = LAND(p, 3, {});
  fs.writeFileSync(
    out + "land/" + p + ".svg",
    wrap(
      `<defs><linearGradient id="s" x1="0" y1="0" x2="0" y2="1"><stop stop-color="${L.pair[0]}"/><stop offset="1" stop-color="${L.pair[1]}"/></linearGradient></defs><rect id="sky" x="-16" y="-16" width="232" height="134" fill="url(#s)"/>` +
        layer("far", L.far) +
        layer("mid", L.mid) +
        layer("front", L.front),
    ),
  );
}
console.log(
  fs.readdirSync(out + "hero").length,
  fs.readdirSync(out + "land").length,
);
