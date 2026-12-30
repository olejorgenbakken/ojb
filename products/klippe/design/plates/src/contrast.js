// node contrast.js 0   and 1 to 5: a sixth at a time, since all at once is too much for the browser
const B = require("./bundle.js"),
  { chromium } = require("/opt/node-tools/node_modules/playwright");
(async () => {
  const b = await chromium.launch({
    args: [
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader",
      "--ignore-gpu-blocklist",
    ],
  });
  const p = await b.newPage();
  p.on("pageerror", (e) => console.log("ERR", e.message));
  await p.setContent(
    `<style>${B.fonts}</style><i style="font-family:Dela">a</i><i style="font-family:Instrument;font-weight:600">a</i>`,
  );
  await p.addScriptTag({
    content:
      B.script +
      ";window.makePlates=makePlates;window.LIST=LIST;window.findOf=findOf;window.SPREAD=SPREAD;window.placesOf=placesOf",
  });
  const r = await p.evaluate(async (part) => {
    await document.fonts.ready;
    await Promise.all(
      ["25px Dela", "600 9px Instrument"].map((f) => document.fonts.load(f)),
    );
    const W = 1000,
      H = 500,
      c = document.createElement("canvas"),
      P = makePlates(c),
      o = document.createElement("canvas");
    o.width = W;
    o.height = H;
    const x = o.getContext("2d", { willReadFrequently: true });
    const shot = async (key, opt) => {
      const q = await P.load(key, {
        k: 5,
        state: opt.state || 0,
        blind: opt.blind || 0,
        place: opt.place || SPREAD[key],
      });
      P.clear(W, H);
      P.draw(q, { x: W / 2, y: H / 2, w: W, ...opt });
      x.clearRect(0, 0, W, H);
      x.drawImage(c, 0, 0);
      const d = x.getImageData(0, 0, W, H).data;
      P.free(q);
      return d;
    };
    const lin = (v) => {
        v /= 255;
        return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
      },
      L = (d, i) =>
        0.2126 * lin(d[i]) + 0.7152 * lin(d[i + 1]) + 0.0722 * lin(d[i + 2]),
      cr = (a, b) => (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05);
    const out = [];
    const J = [
      ...LIST.map((a) => [a.key, SPREAD[a.key]]),
      ..."HOVER EXCUSE POLITE DONOR DRAGON MONDAY SKIPSTONE MINT"
        .split(" ")
        .flatMap((k) => placesOf(k).map((p) => [k, p])),
    ];
    for (const [key, place] of J.filter((j, i) => i % 6 == part))
      for (const [night, tilt] of [
        [0, [0, 0]],
        [1, [0, 0]],
        [0, [0.6, 0.4]],
        [0, [-0.6, -0.3]],
      ]) {
        const a = { key, degree: place };
        const opt = {
          place,
          night,
          tilt,
          open: 1,
          holo: Math.hypot(...tilt) > 0.1 ? 0.95 : 0,
        };
        const t = await shot(a.key, opt),
          e = await shot(a.key, { ...opt, blind: 2 });
        // name: the letters against the outline, by the darkest third of letter pixels
        const NT = [],
          NB = [];
        for (let y = 315; y < 460; y++)
          for (let X = 75; X < 925; X++) {
            const i = (y * W + X) * 4;
            const l = L(t, i),
              df =
                Math.abs(t[i] - e[i]) +
                Math.abs(t[i + 1] - e[i + 1]) +
                Math.abs(t[i + 2] - e[i + 2]);
            if (df > 12) {
              if (l > 0.16) NT.push(l);
              else NB.push(l);
            }
          }
        NT.sort((a, b) => a - b);
        NB.sort((a, b) => a - b);
        out.push([
          a.key,
          a.degree,
          night,
          tilt[0],
          +cr(NT[(NT.length * 0.2) | 0], NB[(NB.length * 0.5) | 0]).toFixed(1),
        ]);
      }
    // the place word on its tab
    const tab = [];
    for (const k of ["SQUIRREL", "CAMEL", "EAGLE", "HOMESICK"])
      for (const [night, tilt] of [
        [0, [0, 0]],
        [1, [0, 0]],
        [1, [0.6, 0.4]],
        [1, [-0.6, -0.4]],
      ]) {
        const d = await shot(k, { night, tilt, open: 1 });
        const l = [];
        for (let y = 25; y < 48; y++)
          for (let X = 430; X < 570; X++) l.push(L(d, (y * W + X) * 4));
        l.sort((a, b) => a - b);
        tab.push([
          k,
          night,
          tilt[0],
          +cr(l[(l.length * 0.02) | 0], l[(l.length * 0.75) | 0]).toFixed(1),
        ]);
      }
    // The ticket: ink on paper, and the code on its button.
    const rear = [];
    for (const key of LIST.map((a) => a.key).filter(
      (k, i) => i % 18 == part * 3,
    ))
      for (const [night, tilt] of [
        [0, [0, 0]],
        [1, [0, 0]],
        [1, [0.6, 0.4]],
        [0, [-0.6, -0.4]],
      ]) {
        const q = await P.load(key, {
          k: 5,
          place: SPREAD[key],
          found: findOf(key),
        });
        P.clear(W, H);
        P.draw(q, {
          x: W / 2,
          y: H / 2,
          w: W,
          yaw: Math.PI,
          night,
          tilt,
          open: 1,
          holo: tilt[0] ? 0.95 : 0,
        });
        x.clearRect(0, 0, W, H);
        x.drawImage(c, 0, 0);
        const d = x.getImageData(0, 0, W, H).data;
        const v = document.createElement("canvas");
        v.width = W;
        v.height = H;
        const y = v.getContext("2d", { willReadFrequently: true });
        y.drawImage(q.ink, 0, 0, W, H);
        const m = y.getImageData(0, 0, W, H).data;
        P.free(q);
        for (const [what, x0, x1, y0, y1, pale] of [
          ["ticket", 600, 860, 268, 345, 0],
          ["code", 620, 850, 365, 430, 1],
        ]) {
          const T = [],
            Bg = [];
          for (let Y = y0; Y < y1; Y++)
            for (let X = x0; X < x1; X++) {
              const i = (Y * W + X) * 4,
                at =
                  (Math.round((Y - 250) * 1.005 + 250) * W +
                    Math.round((X - 500) * 1.005 + 500)) *
                  4,
                v = m[i];
              if (m[i + 3] < 250) continue;
              const dark = v < 70,
                light = v > 200;
              if (pale ? light : dark) T.push(L(d, at));
              else if (pale ? dark : light) Bg.push(L(d, at));
            }
          T.sort((a, b) => a - b);
          Bg.sort((a, b) => a - b);
          rear.push([
            key,
            what,
            night,
            tilt[0],
            +(
              pale
                ? cr(T[(T.length * 0.4) | 0], Bg[(Bg.length * 0.9) | 0])
                : cr(T[(T.length * 0.6) | 0], Bg[(Bg.length * 0.1) | 0])
            ).toFixed(1),
          ]);
        }
      }
    return { out, tab, rear };
  }, +process.argv[2] || 0);
  const low = (a, i) =>
    a
      .slice()
      .sort((a, b) => a[i] - b[i])
      .slice(0, 5)
      .map((x) => x.join(" "))
      .join("\n");
  console.log(
    "name\n" +
      low(r.out, 4) +
      "\nplace\n" +
      low(r.tab, 3) +
      "\nticket\n" +
      low(
        r.rear.filter((q) => q[1] == "ticket"),
        4,
      ) +
      "\ncode\n" +
      low(
        r.rear.filter((q) => q[1] == "code"),
        4,
      ),
  );
  // Under the plate: against the lightest the wall can be behind the dark.
  const lin = (v) => {
      v /= 255;
      return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    },
    Y = (c) => 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2]),
    bg = [29, 23, 48].map((v) => v * 0.93 + 255 * 0.07);
  for (const [n, c] of [
    ["sentence", [243, 231, 214]],
    ["rarity", [207, 192, 216]],
  ])
    console.log(n, ((Y(c) + 0.05) / (Y(bg) + 0.05)).toFixed(1));
  await b.close();
})();
