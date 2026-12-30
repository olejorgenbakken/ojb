// node cars.js   board-plates-cars.png, from before-cars.png (before) and m2.png (after), ten plates each
const { chromium } = require("/opt/node-tools/node_modules/playwright"),
  B = require("./bundle.js"),
  fs = require("fs"),
  im = (f) => "data:image/png;base64," + fs.readFileSync(f).toString("base64");
const N = [
  [
    "Hopscotch, was Bicycle",
    "No wheel is lost any more. A Trike with Lowrider leaps, and lands on one, two, one",
  ],
  ["Eagle", "The new car, in the same place"],
  ["Puzzle", "The last piece is the front of the cab"],
  ["Courier", "The crate stands on the bed"],
  ["Caravan", "Camper stands on the cab, and Trailer behind"],
  ["Soggy", "The Paper car of the game, bent by the rain"],
  ["Bubbles", "The Soapbox of the game"],
  ["Fleet", "The seven cars, each once"],
  ["Charter", "The Bus of the game"],
  ["Tiptoe", "The Monster of the game"],
];
(async () => {
  const b = await chromium.launch(),
    p = await b.newPage();
  const S = 572.4;
  await p.setContent(
    `<style>${B.fonts}body{margin:0;background:#F0C3AE;color:#2C2440;font:500 19px/1.4 Instrument;width:2520px}main{padding:60px;display:grid;grid-template-columns:1fr 1fr;gap:44px 60px}h1{font:400 44px Dela;margin:0}header{padding:60px 60px 0}h2{font:400 22px Dela;margin:0}p{margin:4px 0 12px}i{display:inline-block;background-size:584px auto;vertical-align:top}</style><header><h1>The new car on the plates</h1><p>Before to the left, after to the right. The poses are the same.</p></header><main>${N.map(([h, t], i) => `<div><h2>${h}</h2><p>${t}</p><i data-k="0" data-i="${i}"></i><i data-k="1" data-i="${i}"></i></div>`).join("")}</main>`,
  );
  await p.evaluate(async (src) => {
    const im = await Promise.all(
      src.map(async (s) => {
        const i = new Image();
        i.src = s;
        await i.decode();
        return i;
      }),
    );
    const n = 10;
    for (const e of document.querySelectorAll("i")) {
      const I = im[+e.dataset.k],
        pad = 12,
        h = (I.height - pad * 2 - pad * (n - 1)) / n;
      const c = document.createElement("canvas");
      c.width = I.width - pad * 2;
      c.height = h;
      c.style.width = "562px";
      c.getContext("2d").drawImage(
        I,
        pad,
        pad + (h + pad) * +e.dataset.i,
        c.width,
        h,
        0,
        0,
        c.width,
        h,
      );
      e.replaceWith(c);
    }
  }, ["before-cars.png", "m2.png"].map(im));
  await (await p.$("body")).screenshot({ path: "../board-plates-cars.png" });
  await b.close();
})();
