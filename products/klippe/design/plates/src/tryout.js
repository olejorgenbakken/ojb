// node tryout.js out.png '<json options>' width columns KEY ...
const B = require("./bundle.js"),
  { chromium } = require("/opt/node-tools/node_modules/playwright");
const [, , out, opt, w, cols, ...keys] = process.argv;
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
  p.on("console", (m) => /Driver/.test(m.text()) || console.log(m.text()));
  await p.setContent(
    `<style>${B.fonts}body{margin:0;background:${JSON.parse(opt).bg || "#E9B49C"};padding:12px;display:grid;grid-template-columns:repeat(${cols},max-content);gap:12px;width:max-content}</style><i style="font-family:Dela;position:absolute;opacity:0">a</i><i style="font-family:Instrument;font-weight:600;position:absolute;opacity:0">a</i>`,
  );
  await p.addScriptTag({
    content:
      B.script +
      ";window.makePlates=makePlates;window.LIST=LIST;window.findOf=findOf;window.SPREAD=SPREAD",
  });
  const t = Date.now();
  await p.evaluate(
    async ({ opt, w, keys }) => {
      await document.fonts.ready;
      await Promise.all(
        [
          "25px Dela",
          "600 9px Instrument",
          "500 9px Instrument",
          "700 9px Instrument",
        ].map((f) => document.fonts.load(f)),
      );
      const c = document.createElement("canvas"),
        P = makePlates(c);
      for (const key of keys.length ? keys : LIST.map((a) => a.key)) {
        const q = await P.load(key.split(":")[0], {
          k: opt.k || 6,
          state: opt.state || 0,
          blind: opt.blind || 0,
          place: key.split(":")[1] || opt.place || SPREAD[key.split(":")[0]],
          found:
            opt.found !== undefined ? opt.found : findOf(key.split(":")[0]),
        });
        P.clear(w, (w / 2) * 1.04);
        P.draw(q, {
          x: w / 2,
          y: (w / 4) * 1.04,
          w: w * 0.97,
          shadow: 0,
          ...opt,
        });
        const o = document.createElement("canvas");
        o.width = c.width;
        o.height = c.height;
        o.getContext("2d").drawImage(c, 0, 0);
        document.body.append(o);
        P.free(q);
      }
    },
    { opt: JSON.parse(opt), w: +w, keys },
  );
  console.log(Date.now() - t, "ms");
  if (JSON.parse(opt).grey)
    await p.addStyleTag({ content: "body{filter:grayscale(1)}" });
  await (await p.$("body")).screenshot({ path: out });
  await b.close();
})();
