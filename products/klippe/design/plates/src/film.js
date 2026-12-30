// node film.js KEY out.mp4 night|day   a scripted hand: touch, forward, tilt, turn round, back
const { chromium } = require("/opt/node-tools/node_modules/playwright"),
  { execFileSync } = require("child_process"),
  fs = require("fs");
const [, , KEY, out, mode] = process.argv,
  FPS = 30;
const clamp = (x) => Math.max(0, Math.min(1, x)),
  ease = (x) => {
    x = clamp(x);
    return x * x * (3 - 2 * x);
  },
  out3 = (x) => 1 - Math.pow(1 - clamp(x), 3),
  back = (x) => {
    x = clamp(x);
    const c = 1.25;
    return 1 + (c + 1) * Math.pow(x - 1, 3) + c * Math.pow(x - 1, 2);
  };
const LEG = KEY == "HOMESICK" || KEY == "STUBBORN",
  T = 8;
const pose = (t) => {
  const o = {};
  o.turn = clamp((t - 0.75) / 0.16) * 1.57;
  o.u = t < 0.88 ? 0 : back((t - 0.88) / 0.5);
  const a = ease((t - 1.5) / 0.5) * (1 - ease((t - 4.3) / 0.4)),
    w = t - 1.5;
  o.tilt = [a * 0.85 * Math.sin(w * 2.15), a * 0.62 * Math.sin(w * 1.5 + 0.35)];
  const s = ease((t - 4.35) / 0.62);
  o.spin = s * Math.PI + ease((t - 6.65) / 0.6) * Math.PI;
  if (t > 5 && t < 6.7) {
    const q = ease((t - 5) / 0.4) * (1 - ease((t - 6.35) / 0.3));
    o.tilt = [0.55 * q * Math.sin((t - 5) * 3.4), 0.22 * q];
  }
  o.run = LEG && t > 1.35 && t < 2.6 ? (t - 1.35) / 1.25 - 0.25 : -1;
  if (t > 7.32) {
    const q = out3((t - 7.32) / 0.34);
    o.u = 1 - q;
    o.turn = (1 - clamp((t - 7.64) / 0.14)) * 1.57;
    o.spin = 0;
  }
  return o;
};
(async () => {
  const b = await chromium.launch({
    args: [
      "--use-angle=swiftshader",
      "--enable-unsafe-swiftshader",
      "--ignore-gpu-blocklist",
    ],
  });
  const p = await b.newPage({
    viewport: { width: 393, height: 852 },
    deviceScaleFactor: 2,
  });
  p.on("pageerror", (e) => console.log("ERR", e.message));
  await p.goto("file://" + __dirname + "/../try-it.html");
  await p.evaluate(() => {
    document.querySelector("header div").style.visibility = "hidden";
  });
  await p.evaluate((k) => {
    if (!film.FOUND.includes(k)) film.FOUND.push(k);
    film.night = k == "HOMESICK";
    document.querySelector("header div").style.visibility = "hidden";
  }, KEY);
  await p.evaluate((k) => {
    const m = document.querySelector("main"),
      el = [...m.children].find((b) => b.k == k),
      r = el.getBoundingClientRect();
    window.scrollTo(0, r.top + scrollY - 330);
    const d = document.createElement("u");
    d.style =
      "position:fixed;width:46px;height:46px;border-radius:50%;background:#F3E7D6;border:2px solid #2C2440;opacity:0;z-index:9";
    document.body.append(d);
    window.dot = d;
  }, KEY);
  await p.evaluate(() => {
    window.painted = false;
  });
  await p.waitForTimeout(9000);
  await p.evaluate((k) => film.open(k, true), KEY);
  const dir = __dirname + "/fr-" + KEY;
  fs.rmSync(dir, { recursive: true, force: true });
  fs.mkdirSync(dir);
  const N = Math.round(T * FPS);
  for (let i = 0; i < N; i++) {
    const t = i / FPS,
      o = pose(t);
    await p.evaluate(
      ({ o, t }) => {
        Object.assign(film.now, o);
        if (o.u == 0 && t > 7.15) {
        }
        film.show(film.now);
        const dlg = document.querySelector("dialog"),
          r = film.now.rect;
        dlg.append(dot);
        const a =
          t < 0.35
            ? 0
            : t < 0.55
              ? (t - 0.35) / 0.2
              : t < 0.8
                ? 1
                : Math.max(0, 1 - (t - 0.8) / 0.15);
        const press = t > 0.6 && t < 0.8 ? 0.82 : 1;
        dot.style.left = r.left + r.width * 0.62 - 23 + "px";
        dot.style.top = r.top + r.height * 0.55 - 23 + "px";
        dot.style.opacity = 0.75 * a;
        dot.style.transform = "scale(" + press * (1.3 - 0.3 * a) + ")";
      },
      { o, t },
    );
    await p.screenshot({
      path: `${dir}/${String(i).padStart(4, "0")}.jpg`,
      type: "jpeg",
      quality: 95,
    });
  }
  await b.close();
  execFileSync("ffmpeg", [
    "-y",
    "-loglevel",
    "error",
    "-framerate",
    "" + FPS,
    "-i",
    dir + "/%04d.jpg",
    "-c:v",
    "libx264",
    "-crf",
    "17",
    "-preset",
    "slow",
    "-pix_fmt",
    "yuv420p",
    "-movflags",
    "+faststart",
    out,
  ]);
  console.log(out, N);
})();
