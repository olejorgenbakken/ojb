// node sheet.js out.png scale cols dir1,dir2 KEY...  pictures without metal, one row for each folder
const { chromium } = require("/opt/node-tools/node_modules/playwright");
const [, , out, sc, cols, dirs, ...keys] = process.argv;
const cell = (dir, k) => {
  const q = (f) => require(__dirname + "/" + dir + "/" + f),
    { SPREAD } = q("places.js"),
    LAND = q("land.js"),
    H = { ...q("hero1.js"), ...q("hero2.js"), ...q("hero3.js") },
    T = LAND.tones(SPREAD[k]),
    f = (v) => (typeof v == "function" ? v(T) : v || ""),
    h = H[k],
    L = LAND(SPREAD[k], 3, {});
  return `<div><svg xmlns="http://www.w3.org/2000/svg" viewBox="-4 -12 208 92" width="${208 * sc}"><rect x="-16" y="-16" width="232" height="134" fill="#C9B9A8"/>${(f(h.back) + f(h.hero) + f(h.over)).replace(/#w([ab])/g, "#w$1" + dir.length).replace(/id="w([ab])"/g, 'id="w$1' + dir.length + '"')}</svg><b>${k}</b></div>`;
};
(async () => {
  const b = await chromium.launch(),
    p = await b.newPage();
  await p.setContent(
    `<style>body{margin:0;display:grid;grid-template-columns:repeat(${cols},max-content);gap:6px;width:max-content;font:11px sans-serif}svg{display:block}</style>` +
      (keys.length
        ? keys
        : require(__dirname + "/order.txt".replace(".txt", ".txt") && "fs")
            .readFileSync(__dirname + "/order.txt", "utf8")
            .trim()
            .split(/\s+/)
      )
        .map((k) =>
          dirs
            .split(",")
            .map((d) => cell(d, k))
            .join(""),
        )
        .join(""),
  );
  await (await p.$("body")).screenshot({ path: out });
  await b.close();
})();
