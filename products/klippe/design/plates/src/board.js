// node board.js final|all|places|open   the boards, drawn by the same code as try-it.html
const fs = require("fs"),
  B = require("./bundle.js"),
  { order } = require("./page.js"),
  { chromium } = require("/opt/node-tools/node_modules/playwright");
const uri = (p, t = "image/png") =>
  `data:${t};base64,${fs.readFileSync(p).toString("base64")}`;
const { SPREAD } = require("./places.js");
const c = (k, w, o = {}) =>
  `<canvas data-w="${w}" data-p='${JSON.stringify({ key: k, ...o })}'></canvas>`;
const css = `${B.fonts}*{box-sizing:border-box}body{margin:0;padding:44px;background:#fff;color:#2C2440;font:17px/1.45 Instrument}h1,h2,h3{font-family:Dela;font-weight:400;margin:0}h1{font-size:38px}h2{font-size:28px}h3{font-size:16px;margin:0 0 6px}p{margin:6px 0 0;max-width:1100px}
canvas{display:block}.row{display:flex;gap:10px;align-items:flex-start}.wrap{display:grid;gap:14px}.day{background:#F3CBB8;border-radius:12px;padding:14px}.night{background:#322A48;color:#F3E7D6;border-radius:12px;padding:14px}.gray{filter:grayscale(1)}.pale{background:#F0C3AE;border-radius:12px;padding:18px}
.phone{position:relative;width:393px;height:852px;border-radius:54px;overflow:hidden;flex:none;background:#F0C3AE}.phone img{display:block;width:100%;height:100%;object-fit:cover}`;
const E8 = "SQUIRREL CAT CAMEL AURORA EAGLE DRAGON HOMESICK STUBBORN".split(
  " ",
);
const pages = {
  final() {
    const u = (k, b = "front", s = "up") => uri(`s-${k}-${b}-${s}.png`),
      ph = (k, b, t = "") =>
        `<figure><img src="${u(k, b)}" style="width:393px;border-radius:54px">${t ? `<figcaption>${t}</figcaption>` : ""}</figure>`,
      si = (k, b) =>
        `<figure><img src="${u(k, b, "side")}" style="width:100%;border-radius:40px"></figure>`;
    return {
      w: 2590,
      scale: 1.6,
      html: `<style>figure{margin:0}figure img{display:block}figcaption{margin-top:10px;font-weight:600}h2{margin:44px 0 14px}</style><h1>Open, front and back</h1><p>On the plate: the place, the picture and the name. Under it: what it is for, and how rare it is. The sticker is from the place, with the month punched out. The ticket is from the track, and its code starts the same run again.</p>
  <div class="row" style="gap:24px;margin-top:22px">${ph("SQUIRREL", "front", "Common") + ph("SQUIRREL", "back") + ph("EAGLE", "front", "Rare") + ph("EAGLE", "back") + ph("HOMESICK", "front", "Legendary") + ph("HOMESICK", "back")}</div>
  <h2>On its side</h2><div style="display:grid;grid-template-columns:repeat(4,1fr);gap:24px">${si("EAGLE", "front") + si("EAGLE", "back") + si("HOMESICK", "front") + si("HOMESICK", "back")}</div>
  <h2>Before it is found, and an old find</h2><div class="row" style="gap:24px">${ph("CAMEL", "front", "Not found: the sentence is the same") + ph("CHARTER", "front", "Not found, with a hint") + ph("BARGAIN", "front", "Hidden: only the metal and the rarity") + ph("THUNDER", "front", "Found before the place was saved") + ph("THUNDER", "back", "Its sticker and ticket fell off")}</div>`,
    };
  },
  all() {
    const P = ["canyon", "desert", "forest", "peaks", "sea", "roofs"],
      deg = ["common", "uncommon", "rare", "legendary"],
      L = B.list
        .map((a) => ({
          k: a.key,
          p: P.indexOf(SPREAD[a.key]),
          d: deg.indexOf(a.degree),
        }))
        .sort((a, b) => a.p - b.p || a.d - b.d);
    return {
      w: 2100,
      scale: 1.7,
      html: `<h1>All 79, where one player found them</h1><p>The picture is always the same. The word on top, the landscape, the hour and the hidden pattern are those of the place. For another player most of these stand somewhere else. Under each: what it is for, as it stands under the plate when it is opened. On the wall there are only plates.</p><div style="display:grid;grid-template-columns:repeat(5,1fr);gap:14px 14px;margin-top:22px" class="day">${L.map((a) => `<div style="text-align:center">${c(a.k, 382, { shadow: 1, soft: 0, drop: 2.6, tilt: [0.1, 0.08] })}<div style="font-weight:600;font-size:17px;line-height:1.35;text-wrap:balance;margin:4px 10px 0;min-height:46px">${B.list.find((q) => q.key == a.k).text}</div></div>`).join("")}</div>`,
    };
  },
  places() {
    const P = ["canyon", "desert", "forest", "peaks", "sea", "roofs"];
    return {
      w: 2500,
      scale: 1.6,
      html: `<h1>Eight pictures in all six places</h1><p>Two of each rarity. A rarity never changes its metal, so the common ones take their sky from the place, and on the others the sky is the metal. Below: what is seen when the place is not known, and before it is found.</p><div class="day" style="display:grid;grid-template-columns:repeat(6,1fr);gap:12px;margin-top:22px">${"HOVER EXCUSE POLITE DONOR DRAGON MONDAY SKIPSTONE MINT"
        .split(" ")
        .flatMap((k) =>
          P.map((place) =>
            c(k, 385, {
              place,
              shadow: 1,
              soft: 0,
              drop: 2.6,
              tilt: [0.1, 0.08],
            }),
          ),
        )
        .join("")}</div>
  <div class="row" style="margin-top:18px"><div class="day" style="flex:3"><h3>The only five that can have been found before the place was saved</h3><div style="display:grid;grid-template-columns:repeat(5,1fr);gap:10px;margin-top:8px">${"THUNDER DUSTSTORM MUDRAIN ICE SKIPSTONE"
    .split(" ")
    .map((k) => c(k, 270, { place: "none", shadow: 1, soft: 0, drop: 2.6 }))
    .join(
      "",
    )}</div></div><div class="day" style="flex:2"><h3>Before it is found: nothing on top, on the wall and open</h3><div style="display:grid;grid-template-columns:repeat(3,1fr);gap:10px;margin-top:8px">${c("POLITE", 270, { state: 2, open: 0, shadow: 1 }) + c("DRAGON", 270, { state: 1, open: 0, shadow: 1 }) + c("POLITE", 270, { state: 2, ink: "#F3E7D6" })}</div></div></div>`,
    };
  },
  open() {
    const phone = (f) => `<div class="phone"><img src="${uri(f)}"></div>`,
      cap = (t, b) => `<div><h3>${t}</h3>${b}</div>`;
    const end = (
      k,
      ph,
      pic,
    ) => `<div class="phone" style="background:url(${pic}) center/cover;color:#F3E7D6"><div style="position:absolute;top:60px;left:20px;font:62px/1 Dela;color:#2C2440">8/8</div><div style="position:absolute;left:8px;top:250px;transform:rotate(${ph == 0 ? -7 : 0}deg)">${c(k, 377, { shadow: 1, drop: ph == 0 ? 26 : 4, soft: ph == 0 ? 1 : 0, tilt: ph == 0 ? [-0.5, 0.3] : [0.15, 0.1], holo: ph == 0 ? 0.8 : 0, turn: ph == 1 ? 0.9 : 0, run: ph == 1 ? 0.12 : -1 })}</div>
   <div style="position:absolute;left:8px;top:462px;display:flex;gap:4px;visibility:${ph == 0 ? "hidden" : "visible"}">${c("DOWNHILL", 122, { open: 0, shadow: 1, drop: 2.2 })}${c("CAT", 122, { open: 0, shadow: 1, drop: 2.2 })}</div>
   <div style="position:absolute;left:16px;right:16px;bottom:40px;display:flex;gap:8px;font:17px Dela;color:#2C2440"><div style="flex:1;height:54px;border-radius:12px;background:#F3E7D6;display:grid;place-items:center">Endless</div><div style="flex:1;height:54px;border-radius:12px;background:#C9D24A;border:2px solid #2C2440;display:grid;place-items:center">New run</div></div></div>`;
    const pic = uri("../../ui/proposal/r4/W0.png"),
      big = (k, o) => c(k, 850, { shadow: 1, drop: 10, thick: 8, ...o });
    return {
      w: 1840,
      scale: 1.6,
      html: `<h1>Open, and close up</h1><div class="night" style="display:grid;grid-template-columns:1fr 1fr;gap:26px 24px;margin-top:20px;background:#1D1730;padding:26px">${big("EAGLE", { tilt: [0.45, 0.3], yaw: -0.14, pitch: -0.07, holo: 0.9 })}${big("HOMESICK", { tilt: [-0.3, 0.2], yaw: 0.1, pitch: -0.05, holo: 0.6, run: 0.1 })}${big("CAMEL", { tilt: [0.1, 0.1] })}${big("SQUIRREL", { tilt: [0.5, 0.2], yaw: -0.15, pitch: -0.05, holo: 0.95 })}${big("EAGLE", { yaw: Math.PI + 0.12, tilt: [0.1, 0.1] })}${big("STUBBORN", { tilt: [0.05, 0.05] })}</div>
  <h2 style="margin-top:40px">What the light finds</h2><p>Each place has its own pattern, seen only when the plate leans.</p><div class="night" style="display:grid;grid-template-columns:repeat(6,1fr);gap:12px;margin-top:12px;background:#1D1730">${"HOMESICK MIRAGE SQUIRREL GOAT DUCK CAT"
    .split(" ")
    .map((k) => c(k, 276, { tilt: [0.32, 0.1], holo: 1, yaw: -0.08 }))
    .join("")}</div>
  <h2 style="margin-top:40px">How it comes forward and turns</h2><div class="row" style="margin-top:12px;gap:14px">${[24, 28, 33, 75, 165].map((n) => phoneF("fr-EAGLE/" + String(n).padStart(4, "0") + ".jpg")).join("")}</div>
  <h2 style="margin-top:40px">The garage door</h2><div class="row" style="margin-top:12px;gap:18px"><div class="phone">${`<img src="${uri("w1.png")}">`}</div><div class="phone"><img src="${uri("w2.png")}"></div><div style="display:grid;gap:18px"><img style="width:852px;border-radius:44px;display:block" src="${uri("w3.png")}"><img style="width:700px;border-radius:12px;display:block" src="${uri("w5.png")}"></div></div>
  <div class="row" style="margin-top:24px;gap:18px"><div style="flex:none"><h2>iPad</h2><img style="width:560px;border-radius:20px;display:block;margin-top:12px" src="${uri("w4.png")}"></div><div><h2>A new one at the end of a run</h2><div class="row" style="margin-top:12px;gap:18px">${end("HOMESICK", 0, pic)}${end("HOMESICK", 1, pic)}</div></div></div>`,
    };
    function phoneF(f) {
      return `<img style="width:338px;border-radius:46px;display:block" src="${uri(f, "image/jpeg")}">`;
    }
  },
};
(async () => {
  const name = process.argv[2],
    g = pages[name]();
  const b = await chromium.launch({
    args: [
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader",
      "--ignore-gpu-blocklist",
    ],
  });
  const p = await b.newPage({
    viewport: { width: g.w, height: 900 },
    deviceScaleFactor: g.scale,
  });
  p.on("pageerror", (e) => console.log("ERR", e.message));
  await p.setContent(
    `<style>${css}</style>${g.html}<i style="font:600 1px Instrument;opacity:0">a</i>`,
  );
  await p.addScriptTag({
    content:
      "(()=>{" +
      B.script +
      ";window.makePlates=makePlates;window.findOf=findOf})()",
  });
  await p.evaluate(async (S) => {
    await document.fonts.ready;
    await Promise.all(
      [
        "25px Dela",
        "600 9px Instrument",
        "500 9px Instrument",
        "700 9px Instrument",
      ].map((f) => document.fonts.load(f)),
    );
    const g = document.createElement("canvas"),
      P = makePlates(g);
    for (const e of document.querySelectorAll("canvas[data-p]")) {
      const { key, place, lost, ...o } = JSON.parse(e.dataset.p),
        f = findOf(key),
        w = +e.dataset.w,
        W = Math.round(w * S),
        H = Math.round(w * (o.yaw && Math.abs(o.yaw) < 3 ? 0.56 : 0.545) * S);
      const q = await P.load(key, {
        k: Math.min(10, Math.max(2, (W / 200) * 1.15)),
        state: o.state || 0,
        place: place || f.place,
        found: lost ? null : f,
      });
      P.clear(W, H);
      P.draw(q, {
        x: W / 2,
        y: H * 0.485,
        w: W * (Math.abs(o.yaw) > 0.3 ? 0.95 : o.yaw && w > 500 ? 0.93 : 0.955),
        ...o,
      });
      e.width = W;
      e.height = H;
      e.style.width = w + "px";
      e.getContext("2d").drawImage(g, 0, 0);
      P.free(q);
    }
  }, g.scale);
  const h = await p.evaluate(() => [
    document.body.scrollWidth,
    document.body.scrollHeight,
  ]);
  console.log(
    name,
    h.map((v) => v * g.scale),
  );
  await p.screenshot({ path: `../board-plates-${name}.png`, fullPage: true });
  await b.close();
})();
