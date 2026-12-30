// All of the drawing in one script for a browser, with the list and the two typefaces.
const fs = require("fs"),
  path = require("path"),
  here = __dirname,
  root = path.join(
    here,
    "../../workshop-tree/products/klippe/Sources/Klippe/Fonts/",
  );
const { texts, NAMES } = require("./texts.js");
const list = require("../../achievements/list2.js").map(
  ({ key, name, degree, state }) => ({
    key,
    name: NAMES[key] || name,
    degree,
    state,
    ...texts[key],
  }),
);
const strip = (f) =>
  fs
    .readFileSync(path.join(here, f), "utf8")
    .split("\n")
    .filter((l) => !/^if\(typeof/.test(l))
    .join("\n");
const b64 = (f) => fs.readFileSync(f).toString("base64");
exports.list = list;
exports.fonts = `@font-face{font-family:Dela;src:url(data:font/ttf;base64,${b64(root + "DelaGothicOne-Regular.ttf")})}@font-face{font-family:Instrument;font-weight:400 700;src:url(data:font/ttf;base64,${b64(fs.existsSync(here + "/instrument-latin.ttf") ? here + "/instrument-latin.ttf" : fs.realpathSync(root + "InstrumentSans.ttf"))})}`;
exports.script =
  `const LIST=${JSON.stringify(list)};\n` +
  [
    "kit.js",
    "land.js",
    "hero1.js",
    "hero2.js",
    "hero3.js",
    "places.js",
    "shader.js",
    "back.js",
    "engine.js",
  ]
    .map(strip)
    .join("\n");
