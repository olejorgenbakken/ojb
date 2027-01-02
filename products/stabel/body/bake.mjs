import { V, T, F, W, head, other as withTargets } from "./mesh.mjs";
import { writeFileSync } from "node:fs";
import { SKINS } from "./skins.mjs";
// node bake.mjs <skin> <folder> makes one of the skins being tried, and never the one in the app.
const [skinName, folder = "."] = process.argv.slice(2);
const look = skinName ? SKINS[skinName] : { grow: 1, seat: 1, hip: 1, line: 1 };
if (!look || (skinName && folder === ".")) {
  throw new Error(`node bake.mjs <${Object.keys(SKINS).join("|")}> <folder>`);
}
const sub = (a, b) => a.map((x, i) => x - b[i]),
  plus = (a, b) => a.map((x, i) => x + b[i]),
  mul = (a, k) => a.map((x) => x * k),
  dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross = (a, b) => [
    a[1] * b[2] - a[2] * b[1],
    a[2] * b[0] - a[0] * b[2],
    a[0] * b[1] - a[1] * b[0],
  ],
  len = (a) => Math.hypot(...a),
  norm = (a) => mul(a, 1 / (len(a) || 1));
// Bones, fewer than the source has.
const S = [
  ["hips", null, "spine05"],
  ["spine", "hips", "spine04"],
  ["chest", "spine", "spine02"],
  ["neck", "chest", "neck01"],
  ["head", "neck", "head"],
];
for (const s of ["L", "R"]) {
  S.push(
    ["clav" + s, "chest", "clavicle." + s],
    ["arm" + s, "clav" + s, "upperarm01." + s],
    ["fore" + s, "arm" + s, "lowerarm01." + s],
    ["twist" + s, "fore" + s, "lowerarm02." + s],
    ["hand" + s, "twist" + s, "wrist." + s],
    // Fingers from the thumb, which is 1, each with three joints, so a hand can close around a bar.
    ...[1, 2, 3, 4, 5].flatMap((finger) =>
      [1, 2, 3].map((joint) => [
        `finger${finger}${joint}${s}`,
        joint === 1 ? "hand" + s : `finger${finger}${joint - 1}${s}`,
        `finger${finger}-${joint}.${s}`,
      ]),
    ),
    ["thigh" + s, "hips", "upperleg01." + s],
    ["shin" + s, "thigh" + s, "lowerleg01." + s],
    ["foot" + s, "shin" + s, "foot." + s],
    ["toe" + s, "foot" + s, "toe1-1." + s],
  );
}
// Turns half as much as the joint it sits in, so skin that belongs to both sides keeps its
// thickness when the joint bends.
/** Puts the points of another body on the bones there are, as tall and with its soles as low. */
function wear({ targets, chest, narrow = 0, waist = 0, calm = 0 }) {
  const theirs = withTargets(targets);
  const high = (all) => {
    const line = [...F_BODY].map((i) => all[i][1]);
    return Math.max(...line) - Math.min(...line);
  };
  const scale = high(V) / high(theirs);
  const [from, to] = [theirs, V].map((all, i) =>
    Object.fromEntries(
      S.map((b) => [b[0], mul(head(b[2], all), i ? 1 : scale)]),
    ),
  );
  const next = { hips: "spine", spine: "chest", chest: "neck", neck: "head" };
  for (const [name, up] of S) {
    if (
      !/Half|Roll|Seat/.test(name) &&
      !/^(hips|chest|hand)/.test(up ?? "hips")
    ) {
      next[up] ??= name;
    }
  }
  const off = (name, p) => {
    const mine = sub(to[name], from[name]),
      then = next[name];
    if (!then) {
      return mine;
    }
    const t = share(p, from[name], from[then]);
    return plus(mul(mine, 1 - t), mul(sub(to[then], from[then]), t));
  };
  const sole = Math.min(...[...F_BODY].map((i) => V[i][1]));
  for (const i of F_BODY) {
    const p = mul(theirs[i], scale);
    const pulls = Object.entries(w[i]);
    const sum = pulls.reduce((all, [, pull]) => all + pull, 0) || 1;
    V[i] = pulls.reduce(
      (all, [bone, pull]) => plus(all, mul(off(S[bone][0], p), pull / sum)),
      p,
    );
  }
  const low = Math.min(...[...F_BODY].map((i) => V[i][1])),
    ankle = to.footL[1];
  for (const i of F_BODY) {
    const y = V[i][1];
    if (y < ankle) {
      V[i][1] = ankle + ((y - ankle) * (sole - ankle)) / (low - ankle);
    }
  }
  // Hips as wide as the bones carry them, evenly from the waist to the middle of the thigh.
  for (const i of F_BODY) {
    const [x, y] = V[i];
    if (Math.abs(x) < 2.6) {
      const less = narrow * hill(y, 0.4, 1.7) + waist * hill(y, 2.7, 1.1);
      V[i][0] = x * (1 - ramp(Math.abs(x), 0.4, 1.3) * less);
    }
  }
  for (const i of F_BODY) {
    const [, y, z] = V[i];
    V[i][2] = z * (1 - calm * hill(y, 0, 1.4) * ramp(-z, 0.2, 1));
  }
  if (chest) {
    smoothChest();
  }
}
function terms([x, y]) {
  const [a, b] = [(x / 1.75) ** 2, (y - 4.3) / 1.7];
  return [1, a, a * a, b, b * b, b ** 3, a * b, a * b * b];
}
/** A mannequin: one even surface over the chest, fitted to the points there, without any detail. */
function smoothChest() {
  const over = [...F_BODY].filter((i) => {
    const [x, y, z] = V[i];
    return z > 0.2 && y > 2.6 && y < 6 && Math.abs(x) < 1.75;
  });
  const rows = terms([0, 0]).map(() => Array.from({ length: 9 }, () => 0));
  for (const i of over) {
    const t = terms(V[i]);
    t.forEach((one, r) => {
      t.forEach((two, c) => (rows[r][c] += one * two));
      rows[r][8] += one * V[i][2];
    });
  }
  // Least squares, by elimination.
  rows.forEach((row, r) => {
    const by = row[r];
    row.forEach((x, c) => (row[c] = x / by));
    rows.forEach((far, k) => {
      const much = far[r];
      if (k !== r) {
        far.forEach((x, c) => (far[c] = x - much * row[c]));
      }
    });
  });
  for (const i of over) {
    const [x, y, z] = V[i];
    const even = terms(V[i]).reduce((sum, t, k) => sum + t * rows[k][8], 0);
    const much =
      (1 - ramp(Math.abs(x), 1.2, 1.7)) *
      ramp(y, 2.7, 3.5) *
      (1 - ramp(y, 5.1, 5.9));
    V[i][2] = z + (even - z) * much;
  }
}
const HALVES = ["arm", "fore", "thigh", "shin"].flatMap((n) => [
  n + "L",
  n + "R",
]);
for (const name of HALVES) {
  const [, up, source] = S.find((b) => b[0] === name);
  S.push([name.slice(0, -1) + "Half" + name.at(-1), up, source]);
}
// Turns a third as much about its own length as the upper arm does. The skin near the shoulder
// follows it, so an arm that turns out is not wrung in one place.
for (const s of ["L", "R"]) {
  S.push(["armRoll" + s, "clav" + s, "upperarm01." + s]);
}
// The seat has its own, which draws it in when the hip bends: see `solve`.
for (const s of ["L", "R"]) {
  S.push(["hipsSeat" + s, "hips", "upperleg01." + s]);
}
const id = Object.fromEntries(S.map((b, i) => [b[0], i]));
const map = (b) => {
  const s = b.endsWith(".L") ? "L" : "R",
    n = b.replace(/\.[LR]$/, "");
  if (/^(root|pelvis|spine05)$/.test(n)) {
    return "hips";
  }
  if (/^spine0[34]$/.test(n)) {
    return "spine";
  }
  if (/^(spine0[12]|breast)$/.test(n)) {
    return "chest";
  }
  if (n.startsWith("neck")) {
    return "neck";
  }
  if (/^(clavicle|shoulder01)$/.test(n)) {
    return "clav" + s;
  }
  if (n.startsWith("upperarm")) {
    return "arm" + s;
  }
  if (n === "lowerarm01") {
    return "fore" + s;
  }
  if (n === "lowerarm02") {
    return "twist" + s;
  }
  if (/^(wrist|metacarpal)/.test(n)) {
    return "hand" + s;
  }
  if (n.startsWith("finger")) {
    return n.replace("-", "") + s;
  }
  if (n.startsWith("upperleg")) {
    return "thigh" + s;
  }
  if (n.startsWith("lowerleg")) {
    return "shin" + s;
  }
  if (n === "foot") {
    return "foot" + s;
  }
  if (n.startsWith("toe")) {
    return "toe" + s;
  }
  return "head";
};
const F_BODY = new Set(F.flatMap((f) => f.map((q) => q[0])));
const w = V.map(() => ({}));
for (const [b, l] of Object.entries(W)) {
  const k = id[map(b)];
  if (k === undefined) {
    throw new Error(`No bone for ${b}`);
  }
  for (const [v, x] of l) {
    if (w[v]) {
      w[v][k] = (w[v][k] ?? 0) + x;
    }
  }
}
// The source has short upper arms and thighs for its height. Here they are as long as in de Leva
// 1996 (doi 10.1016/0021-9290(95)00178-6): 0.162 and 0.243 of the height. The knee moves down, so
// the height stays, and the arm takes the hand with it.
const heads = Object.fromEntries(S.map((b) => [b[0], head(b[2])]));
for (const s of ["L", "R"]) {
  heads["thigh" + s] = [1.05 * (s === "L" ? 1 : -1), 0.95, 0];
  heads[`thighHalf${s}`] = heads[`hipsSeat${s}`] = heads["thigh" + s];
}
if (look.targets) {
  wear(look);
}
const LONGER = { arm: 0.26, knee: 0.2 };
function share(p, a, b) {
  const d = sub(b, a);
  return Math.min(1, Math.max(0, dot(sub(p, a), d) / dot(d, d)));
}
const old = structuredClone(heads);
const moved = (bone, p) => {
  const s = bone.at(-1),
    limb = bone.replace(/(\d*|Half|Roll)[LR]$/, "");
  const at = (n) => old[n + s];
  if (/^(arm|fore|twist|hand|finger)$/.test(limb)) {
    const way = mul(norm(sub(at("fore"), at("arm"))), LONGER.arm);
    return mul(way, limb === "arm" ? share(p, at("arm"), at("fore")) : 1);
  }
  if (limb === "thigh" || limb === "shin") {
    const way = mul(norm(sub(at("shin"), at("thigh"))), LONGER.knee);
    return mul(
      way,
      limb === "thigh"
        ? share(p, at("thigh"), at("shin"))
        : 1 - share(p, at("shin"), at("foot")),
    );
  }
  return [0, 0, 0];
};
for (const [name, place] of Object.entries(old)) {
  heads[name] = plus(place, moved(name, place));
}
V.forEach((p, i) => {
  let by = [0, 0, 0];
  for (const [bone, pull] of Object.entries(w[i])) {
    by = plus(by, mul(moved(S[bone][0], p), pull));
  }
  V[i] = plus(p, by);
});
// The neck runs down into the shoulder in a slope, and the shoulder is round, not square.
function hill(x, middle, wide) {
  return Math.exp(-(((x - middle) / wide) ** 2));
}
function ramp(x, from, to) {
  const t = Math.min(1, Math.max(0, (x - from) / (to - from)));
  return t * t * (3 - 2 * t);
}
V.forEach((p, i) => {
  if (!F_BODY.has(i)) {
    return;
  }
  const x = Math.abs(p[0]);
  const high = ramp(p[1], 5.5, 6.3) * (1 - ramp(p[1], 6.9, 7.5));
  const up = 0.24 * hill(x, 0.85, 0.5) * high * hill(p[2], -0.1, 0.8);
  const off = ramp(x, 1.75, 2.5) * ramp(p[1], 5.7, 6.3);
  V[i] = plus(p, [-Math.sign(p[0]) * 0.06 * off, up - 0.08 * off, 0]);
});

const N = V.map(() => [0, 0, 0]);
for (const f of F) {
  const p = f.map((q) => V[q[0]]);
  const n = cross(sub(p[2], p[0]), sub(p[3] ?? p[1], p[1]));
  f.forEach((q) => {
    N[q[0]] = plus(N[q[0]], n);
  });
}
N.forEach((n, i) => (N[i] = norm(n)));
// The figure has a head but no face: it shows a movement, not a person. Every point of the
// measured head is moved out to one smooth shape, a skull that narrows to a chin.
const middle = [0, 8.2, 0.52];
// Below one is inside. A brain case that is longest from front to back, cheeks, and a jaw that
// ends in a chin, melted together.
const egg = ([x, y, z], [mx, my, mz], [rx, ry, rz], e = 2) =>
  (Math.abs((x - mx) / rx) ** e +
    Math.abs((y - my) / ry) ** e +
    Math.abs((z - mz) / rz) ** e) **
  (1 / e);
const skull = (p) => {
  const parts = [
    egg(p, [0, 0.27, -0.1], [0.76, 0.84, 0.98]),
    egg(p, [0, -0.12, 0.26], [0.68, 0.8, 0.64], 2.2),
    egg(p, [0, -0.6, 0.27], [0.57, 0.54, 0.57], 2.2),
  ];
  const k = 7;
  return (
    -Math.log(parts.reduce((sum, d) => sum + Math.exp(-k * d), 0)) / k + 0.05
  );
};
const headed = V.map((_, i) => {
  const k = Math.min(1, Math.max(0, ((w[i][id.head] ?? 0) - 0.25) / 0.6));
  return k * k * (3 - 2 * k);
});
const smooth = V.map((p, i) => {
  if (!headed[i]) {
    return p;
  }
  const d = norm(sub(p, middle));
  let near = 0,
    far = 3;
  for (let n = 0; n < 30; n++) {
    const half = (near + far) / 2;
    if (skull(mul(d, half)) < 1) {
      near = half;
    } else {
      far = half;
    }
  }
  return plus(
    mul(p, 1 - headed[i]),
    mul(plus(middle, mul(d, near)), headed[i]),
  );
});
const key = new Map(),
  vs = [],
  tri = [];
const at = (q) => {
  const k = q.join();
  if (!key.has(k)) {
    key.set(k, vs.length);
    vs.push(q);
  }
  return key.get(k);
};
for (const f of F) {
  const a = f.map(at);
  tri.push(a[0], a[1], a[2]);
  if (a.length > 3) {
    tri.push(a[0], a[2], a[3]);
  }
}
const next = V.map(() => new Set());
for (const f of F) {
  f.forEach((q, i) => {
    const other = f[(i + 1) % f.length][0];
    next[q[0]].add(other);
    next[other].add(q[0]);
  });
}
// A number or a place for each point, drawn towards those around it.
const spread = (all, rounds) => {
  for (let round = 0; round < rounds; round++) {
    all = all.map((own, i) => {
      const near = [...next[i]];
      return near.length === 0
        ? own
        : own.map(
            (x, k) =>
              x / 2 +
              near.reduce((sum, j) => sum + all[j][k], 0) / near.length / 2,
          );
    });
  }
  return all;
};
// The source is flat from the hip joint down. Here the seat reaches a round line from the small of
// the back to the fold over the thigh, and this is how far each point moves, and which way.
const away = spread(N, 8).map(norm);
const fuller = spread(
  smooth.map(([x, y, z], i) => {
    const up = (y - 0.7) / (y > 0.7 ? 1.5 : 1.2);
    const left = Math.max(0, 1 - up * up);
    if (!F_BODY.has(i) || left === 0) {
      return [0];
    }
    const line = -0.45 - 0.11 * (y + 0.65) - 0.69 * left ** (up > 0 ? 1 : 0.65);
    const gap = z - line;
    return [
      ((gap + Math.hypot(gap, 0.1)) / 2) *
        Math.min(1, 4 * left) *
        hill(Math.abs(x), 0.8, 0.68) *
        ramp(-away[i][2], 0, 0.75),
    ];
  }),
  4,
).map(([much], i) =>
  mul(
    norm([0.55 * away[i][0], 0.2 * away[i][1], away[i][2]]),
    much * look.seat,
  ),
);
const parts = w.map((own, i) => {
  const all = { ...own };
  for (const name of HALVES) {
    const me = id[name],
      half = id[name.slice(0, -1) + "Half" + name.at(-1)];
    const up = S.findIndex((b) => b[0] === S[me][1]);
    // What both sides pull at goes to the bone between them.
    const both = 2 * Math.min(all[me] ?? 0, all[up] ?? 0);
    if (both > 0) {
      all[me] -= both / 2;
      all[up] -= both / 2;
      all[half] = both;
    }
  }
  for (const s of ["L", "R"]) {
    const mine = all[id["arm" + s]] ?? 0;
    const down = ramp(
      share(V[i], heads["arm" + s], heads["fore" + s]),
      0.1,
      0.9,
    );
    if (mine > 0) {
      all[id["armRoll" + s]] = mine * (1 - down);
      all[id["arm" + s]] = mine * down;
    }
  }
  const p = V[i];
  // How far the seat bone draws the point in when the hip is bent all the way, of 1.5: see `solve`.
  // It is what was filled out and a little more, and the most on both sides of each half, so each
  // of them is round from behind.
  const x = Math.abs(p[0]);
  const sides =
    0.95 *
    (1 - hill(x, 0.8, 0.55)) *
    hill(p[1], -0.1, 0.9) *
    ramp(-away[i][2], -0.2, 0.6) *
    (F_BODY.has(i) ? 1 - ramp(x, 1.8, 2.3) : 0);
  const seated = Math.min(
    0.95,
    (1.25 * Math.hypot(...fuller[i]) + sides) / 1.5,
  );
  if (seated > 0) {
    const sum = Object.values(all).reduce((one, two) => one + two, 0);
    for (const bone of Object.keys(all)) {
      all[bone] *= 1 - seated;
    }
    // In the middle both sides draw at it.
    const left = ramp(p[0], -0.4, 0.4);
    all[id.hipsSeatL] = seated * sum * left;
    all[id.hipsSeatR] = seated * sum * (1 - left);
  }
  return all;
});
const top4 = (v, from = parts) => {
  let a = Object.entries(from[v])
    .map(([k, x]) => [+k, x])
    .toSorted((one, two) => two[1] - one[1])
    .slice(0, 4);
  const s = a.reduce((t, x) => t + x[1], 0);
  a = a.map((x) => [x[0], x[1] / s]);
  if (a.length === 0) {
    a = [[id.head, 1]];
  }
  while (a.length < 4) {
    a.push([0, 0]);
  }
  return a;
};
writeFileSync(
  `${folder}/bones.txt`,
  S.map((b) =>
    [b[0], b[1] ?? "-", ...heads[b[0]].map((x) => x.toFixed(4))].join(" "),
  ).join("\n"),
);
// Muscles
export const names = [
  "none",
  "chest",
  "abs",
  "obliques",
  "deltoids",
  "biceps",
  "triceps",
  "forearm",
  "trapezius",
  "upper-back",
  "lower-back",
  "gluteal",
  "quadriceps",
  "hamstring",
  "adductors",
  "calves",
  "tibialis",
  "knees",
  "neck",
];
const M = Object.fromEntries(names.map((n, i) => [n, i]));
const inside = (P, x, y) => {
  let c = false;
  for (let i = 0, j = P.length - 1; i < P.length; j = i++) {
    if (
      P[i][1] > y !== P[j][1] > y &&
      x < ((P[j][0] - P[i][0]) * (y - P[i][1])) / (P[j][1] - P[i][1]) + P[i][0]
    ) {
      c = !c;
    }
  }
  return c;
};
// Rounded outlines from a few points.
const curve = (P) => {
  const o = [];
  for (let i = 0; i < P.length; i++) {
    const [p0, p1, p2, p3] = [-1, 0, 1, 2].map(
      (k) => P[(i + k + P.length) % P.length],
    );
    for (let t = 0; t < 1; t += 0.125) {
      o.push(
        [0, 1].map(
          (k) =>
            0.5 *
            (2 * p1[k] +
              (p2[k] - p0[k]) * t +
              (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t +
              (3 * p1[k] - p0[k] - 3 * p2[k] + p3[k]) * t * t * t),
        ),
      );
    }
  }
  return o;
};
const Z = {
  chest: curve([
    [0.07, 5.6],
    [0.7, 5.88],
    [1.7, 5.8],
    [2.2, 5.35],
    [2.02, 4.78],
    [1.5, 4.25],
    [0.75, 4.08],
    [0.07, 4.3],
  ]),
  trap: curve([
    [0.04, 7.1],
    [0.45, 6.9],
    [0.8, 6.5],
    [1.75, 6.2],
    [1.5, 5.75],
    [0.85, 5.2],
    [0.35, 4.3],
    [0.04, 3.7],
  ]),
  lat: curve([
    [0.12, 3.35],
    [0.45, 4.1],
    [0.95, 4.65],
    [1.55, 4.95],
    [2.05, 5.0],
    [1.95, 4.2],
    [1.55, 3.3],
    [0.85, 2.6],
    [0.3, 2.4],
  ]),
  // The blade, and the muscle under it that runs out into the arm.
  blade: curve([
    [0.55, 4.45],
    [0.95, 5.15],
    [1.5, 5.7],
    [2.1, 5.55],
    [1.75, 5.12],
    [1.1, 4.75],
  ]),
  teres: curve([
    [1.0, 4.65],
    [1.7, 5.1],
    [2.2, 5.35],
    [2.2, 5.0],
    [1.6, 4.9],
  ]),
  low: curve([
    [0.07, 3.4],
    [0.3, 2.9],
    [0.62, 2.3],
    [0.68, 1.75],
    [0.4, 1.4],
    [0.07, 1.15],
  ]),
};
const frame = (a, b) => {
  const ax = norm(sub(b, a)),
    f = norm(sub([0, 0, 1], mul(ax, ax[2])));
  return { a, ax, l: len(sub(b, a)), f, o: norm(cross(f, ax)) };
};
const H = (n) => heads[n + "L"];
const A = frame(H("arm"), H("fore")),
  R = frame(H("fore"), H("hand")),
  TH = frame(H("thigh"), H("shin")),
  SH = frame(H("shin"), H("foot"));
for (const f of [A, R, TH, SH]) {
  if (f.o[0] < 0) {
    f.o = mul(f.o, -1);
  }
}
const cyl = (f, p) => {
  const d = sub(p, f.a),
    t = dot(d, f.ax) / f.l;
  return [t, (Math.atan2(dot(d, f.o), dot(d, f.f)) * 180) / Math.PI];
};
// Which head of which muscle a point on a limb belongs to: the nearest one, so neighbours share one
// border instead of each having its own. A place is where the middle is, along the limb and around
// it, and how far it reaches.
const nearest = (t, a, places, reach) => {
  const [first] = places
    .map(([part, t0, a0, dt, da]) => {
      const d = ((a - a0 + 540) % 360) - 180;
      return [(Math.abs(t - t0) / dt) ** 2.2 + (Math.abs(d) / da) ** 2.2, part];
    })
    .toSorted((one, two) => one[0] - two[0]);
  return first[0] < reach ? first[1] : 0;
};
// A muscle and one of its heads, in one number.
const part = (name, which = 0) => M[name] * 8 + which;
const LIMBS = {
  arm: [
    [part("deltoids", 0), 0.08, 84, 0.45, 36],
    [part("deltoids", 1), 0.06, 28, 0.4, 40],
    [part("deltoids", 2), 0.06, 140, 0.38, 40],
    [part("biceps", 0), 0.62, -2, 0.36, 52],
    // The brachialis, which shows between the two others on the outside.
    [part("biceps", 1), 0.74, 62, 0.26, 22],
    [part("triceps", 0), 0.5, 128, 0.42, 46],
    [part("triceps", 1), 0.5, 206, 0.44, 50],
  ],
  fore: [
    [part("forearm", 0), 0.24, 30, 0.36, 44],
    [part("forearm", 1), 0.34, 100, 0.42, 40],
    [part("forearm", 2), 0.36, 180, 0.4, 44],
    [part("forearm", 3), 0.28, 285, 0.38, 62],
  ],
  thigh: [
    [part("quadriceps", 0), 0.45, 10, 0.42, 28],
    [part("quadriceps", 1), 0.52, 62, 0.42, 40],
    [part("quadriceps", 2), 0.74, -38, 0.25, 34],
    [part("adductors"), 0.24, -82, 0.34, 42],
    [part("hamstring", 0), 0.56, 146, 0.38, 38],
    [part("hamstring", 1), 0.56, 212, 0.38, 38],
  ],
  shin: [
    [part("calves", 0), 0.25, 140, 0.24, 48],
    [part("calves", 1), 0.28, 222, 0.27, 50],
    // The soleus, on each side under the two heads of the calf.
    [part("calves", 2), 0.52, 112, 0.26, 20],
    [part("calves", 3), 0.54, 256, 0.26, 20],
    [part("tibialis"), 0.4, 40, 0.38, 28],
  ],
};
// The seat curves round the hip, where an outline drawn from behind would tear. So it is measured
// around the body, and evened out over the skin. Above nought is inside.
let seat = V.map(([side, y, z]) => {
  const x = Math.abs(side),
    around = (Math.atan2(x, 0.1 - z) * 180) / Math.PI,
    high = y - 0.88 - 0.14 * (x - 0.9);
  return (
    1 -
    (Math.abs((around - 43) / 46) ** 2.4 + Math.abs(high / 1.02) ** 2.4) **
      (1 / 2.4)
  );
});
for (let round = 0; round < 5; round++) {
  seat = seat.map((own, i) => {
    const near = [...next[i]];
    return near.length
      ? own / 2 + near.reduce((sum, j) => sum + seat[j], 0) / near.length / 2
      : own;
  });
}
const obl = curve([
  [1.0, 3.2],
  [1.5, 3.3],
  [2.3, 3.3],
  [2.3, 1.9],
  [1.9, 1.3],
  [1.35, 1.15],
  [0.98, 1.7],
  [0.93, 2.8],
]);
function muscle(p, n, b, seated) {
  const x = Math.abs(p[0]),
    y = p[1],
    z = p[2],
    q = [x, y, z],
    nz = n[2];
  const bone = S[b][0].replace(/[LR]$/, "");
  if (/^(head|hand|finger\d\d|foot|toe)$/.test(bone)) {
    return 0;
  }
  if (/fore|twist/.test(bone)) {
    const [t, a] = cyl(R, q);
    return nearest(t, a, LIMBS.fore, 1.3);
  }
  const arm = y > 4.4 ? x > 1.72 + 0.24 * (6.3 - y) : bone === "arm";
  if (arm) {
    const [t, a] = cyl(A, q);
    return nearest(t, a, LIMBS.arm, 1.6);
  }
  if (
    nz > 0.25 &&
    ((x - 1.5) / 0.44) ** 2 + ((y + 3.05 + LONGER.knee) / 0.42) ** 2 < 1
  ) {
    return part("knees");
  }
  if (seated > 0) {
    return part("gluteal");
  }
  if (
    y < -0.25 + 0.8 * x &&
    /thigh|hips|shin/.test(bone) &&
    y > -3.2 - LONGER.knee
  ) {
    const [t, a] = cyl(TH, q);
    // The front and the inside meet along a line from the outer hip to the inner knee.
    const front = a > -150 && a < 12 - 130 * t;
    const across = part(front ? "quadriceps" : "adductors") >> 3;
    const places =
      a > 60 || a < -150
        ? LIMBS.thigh
        : LIMBS.thigh.filter(([m]) => m >> 3 !== across);
    return nearest(t, a, places, 1.4);
  }
  if (bone === "shin") {
    const [t, a] = cyl(SH, q);
    if ((t / 0.075) ** 2 + (a / 48) ** 2 < 1) {
      return part("knees");
    }
    return nearest(t, a, LIMBS.shin, 1.3);
  }
  if (nz <= 0.12 || (y > 5.95 && z < 0.35)) {
    if (inside(Z.trap, x, y)) {
      return part("trapezius");
    }
  }
  if (bone === "neck" && y > 6.35) {
    return part("neck");
  }
  if (nz > -0.1 && z > 0 && inside(Z.chest, x, y)) {
    return part("chest", y > 5.62 - 0.2 * x ? 1 : 0);
  }
  if (
    nz > 0.2 &&
    y > 0.35 &&
    y < 3.98 &&
    x < Math.min(0.84, 0.35 + 0.36 * (y - 0.2))
  ) {
    return part(
      "abs",
      [3.3, 2.66, 2.03].filter((g) => y + 0.04 * x < g).length,
    );
  }
  if (nz <= 0.1) {
    if (inside(Z.teres, x, y)) {
      return part("upper-back", 2);
    }
    if (inside(Z.blade, x, y)) {
      return part("upper-back", 1);
    }
    if (inside(Z.low, x, y)) {
      return part("lower-back");
    }
    if (inside(Z.lat, x, y)) {
      return part("upper-back");
    }
  }
  // Four fingers on the ribs, slanting down and forward.
  const finger = y - (x - 1.2) * 0.55;
  if (
    z > -0.35 &&
    nz > -0.35 &&
    x > 1 + 0.12 * (4.2 - y) &&
    x < 2.1 &&
    finger > 3.05 &&
    finger < 4.45
  ) {
    return part(
      "obliques",
      1 + Math.min(3, Math.floor((4.45 - finger) / 0.35)),
    );
  }
  if (z > -0.9 && inside(obl, x, y) && !(nz < 0 && x < 1.25)) {
    return part("obliques");
  }
  return 0;
}
const Q = 2048,
  img = new Uint8Array(Q * Q),
  headOf = new Uint8Array(Q * Q),
  skin = new Uint8Array(Q * Q);
const dom = (v) => top4(v, w)[0][0];
for (let i = 0; i < tri.length; i += 3) {
  const c = [0, 1, 2].map((k) => vs[tri[i + k]]),
    u = c.map((q) => [T[q[1]][0] * Q, (1 - T[q[1]][1]) * Q]);
  const D =
    (u[1][0] - u[0][0]) * (u[2][1] - u[0][1]) -
    (u[2][0] - u[0][0]) * (u[1][1] - u[0][1]);
  if (!D) {
    continue;
  }
  const x0 = Math.max(0, Math.floor(Math.min(...u.map((a) => a[0])) - 2)),
    x1 = Math.min(Q - 1, Math.ceil(Math.max(...u.map((a) => a[0])) + 2)),
    y0 = Math.max(0, Math.floor(Math.min(...u.map((a) => a[1])) - 2)),
    y1 = Math.min(Q - 1, Math.ceil(Math.max(...u.map((a) => a[1])) + 2));
  const pad = 2 / Math.sqrt(Math.abs(D));
  for (let y = y0; y <= y1; y++) {
    for (let x = x0; x <= x1; x++) {
      const px = x + 0.5 - u[0][0],
        py = y + 0.5 - u[0][1];
      const b = (px * (u[2][1] - u[0][1]) - (u[2][0] - u[0][0]) * py) / D,
        g = ((u[1][0] - u[0][0]) * py - px * (u[1][1] - u[0][1])) / D,
        a = 1 - b - g;
      if (Math.min(a, b, g) < -pad) {
        continue;
      }
      const inn = Math.min(a, b, g) >= 0;
      skin[y * Q + x] = 1;
      if (!inn && img[y * Q + x]) {
        continue;
      }
      const mix = (L) =>
        [0, 1, 2].map(
          (k) => a * L[c[0][0]][k] + b * L[c[1][0]][k] + g * L[c[2][0]][k],
        );
      const m = muscle(
        mix(V),
        norm(mix(N)),
        dom(c[a > b && a > g ? 0 : b > g ? 1 : 2][0]),
        a * seat[c[0][0]] + b * seat[c[1][0]] + g * seat[c[2][0]],
      );
      if (inn || m) {
        const spot = y * Q + x;
        img[spot] = m && mix(V)[0] > 0 ? (m >> 3) | 64 : m >> 3;
        headOf[spot] = m & 7;
      }
    }
  }
}
writeFileSync(`${folder}/muscles.bin`, img);
writeFileSync(`${folder}/muscles.txt`, names.join("\n"));

// How far it is to the nearest border, which gives every muscle its swell and its furrow. Where one
// of its heads meets another, or where it ends without a neighbour, the skin dips less: that border
// counts as already this many points away.
const TENDON = 3,
  HEAD = 4;
// The seat is one round mass that runs into the hip and the lower back. Only under it is a fold.
const ROUND = 13,
  FOLD = 6;
const HALF = 1024,
  label = (x, y) => img[(y * Q + x) * 2],
  headAt = (x, y) => headOf[(y * Q + x) * 2],
  covered = (x, y) => skin[(y * Q + x) * 2];
// The skin is cut into pieces to lie flat. For every point just past the edge of a piece, this is
// where that point really is, on the piece at the other side of the cut.
const cuts = [];
const go = (p, way, k) => [p[0] + way[0] * k, p[1] + way[1] * k];
{
  const place = (t) => [T[t][0] * HALF, (1 - T[t][1]) * HALF];
  const index = (p) => {
    const [x, y] = p.map((q) => Math.min(HALF - 2, Math.max(1, Math.floor(q))));
    return y * HALF + x;
  };
  const seen = new Map();
  for (const f of F) {
    f.forEach((one, i) => {
      const two = f[(i + 1) % f.length];
      const [a, b] = (one[0] < two[0] ? [one, two] : [two, one]).map((q) =>
        place(q[1]),
      );
      // Straight in from the edge, towards the rest of this face.
      const along = [b[0] - a[0], b[1] - a[1]],
        long = Math.hypot(...along) || 1,
        third = place(f[(i + 2) % f.length][1]);
      let into = [-along[1] / long, along[0] / long];
      if ((third[0] - a[0]) * into[0] + (third[1] - a[1]) * into[1] < 0) {
        into = [-into[0], -into[1]];
      }
      const here = { a, b, along, long, into },
        name = [one[0], two[0]].toSorted((x, y) => x - y).join(" "),
        there = seen.get(name);
      if (!there) {
        seen.set(name, here);
        return;
      }
      if (
        Math.hypot(
          a[0] - there.a[0],
          a[1] - there.a[1],
          b[0] - there.b[0],
          b[1] - there.b[1],
        ) < 0.01
      ) {
        return;
      }
      for (const [me, you] of [
        [here, there],
        [there, here],
      ]) {
        const steps = Math.ceil(me.long * 2);
        for (let n = 0; n <= steps; n++) {
          const mine = go(me.a, me.along, n / steps),
            yours = go(you.a, you.along, n / steps);
          for (let k = 0.5; k < 7; k += 0.5) {
            const past = index(go(mine, me.into, -k));
            if (!skin[Math.floor(past / HALF) * 2 * Q + (past % HALF) * 2]) {
              cuts.push([
                past,
                index(go(yours, you.into, (k * you.long) / me.long)),
              ]);
            }
          }
        }
      }
    });
  }
}
const distances = (border) => {
  const far = new Float32Array(HALF * HALF).fill(1e3);
  for (let y = 1; y < HALF - 1; y++) {
    for (let x = 1; x < HALF - 1; x++) {
      for (const [i, j] of [
        [1, 0],
        [-1, 0],
        [0, 1],
        [0, -1],
      ]) {
        if (covered(x, y) && covered(x + i, y + j)) {
          far[y * HALF + x] = Math.min(
            far[y * HALF + x],
            border(x, y, x + i, y + j),
          );
        }
      }
    }
  }
  const pass = (from, to, step) => {
    for (let y = from; y !== to; y += step) {
      for (let x = from; x !== to; x += step) {
        const spot = y * HALF + x;
        far[spot] = Math.min(
          far[spot],
          far[spot - step] + 1,
          far[spot - step * HALF] + 1,
          far[spot - step * HALF - step] + Math.SQRT2,
          far[spot - step * HALF + step] + Math.SQRT2,
        );
      }
    }
  };
  for (let round = 0; round < 4; round++) {
    pass(1, HALF - 1, 1);
    pass(HALF - 2, 0, -1);
    for (const [a, b] of cuts) {
      far[a] = far[b];
    }
  }
  return far;
};
const far = distances((x, y, i, j) => {
  const [one, two] = [label(x, y), label(i, j)];
  if ((one & 63) !== (two & 63)) {
    const both = new Set([names[one & 63], names[two & 63]]);
    if (both.has("gluteal")) {
      return both.has("hamstring") ? FOLD : ROUND;
    }
    // The neck runs into the shoulders without an edge.
    if (both.has("neck")) {
      return 1e3;
    }
    return one && two ? 0.5 : TENDON;
  }
  return one === two && headAt(x, y) === headAt(i, j) ? 1e3 : HEAD;
});
// Each part rises steeply from its border and is round on top, however wide it is. How wide is
// measured: nine in ten of its points lie nearer the border than this.
const partAt = (i) =>
  img[((i / HALF) | 0) * 2 * Q + (i % HALF) * 2] * 8 +
  headOf[((i / HALF) | 0) * 2 * Q + (i % HALF) * 2];
const depths = new Map();
far.forEach((d, i) => {
  if (d < 1e3) {
    const own = partAt(i);
    (depths.get(own) ?? depths.set(own, []).get(own)).push(d);
  }
});
const wide = new Map(
  [...depths].map(([own, all]) => {
    const line = all.toSorted((a, b) => a - b);
    // Between the muscles, and on the neck, the skin is flat.
    const isFlat = ["none", "neck"].includes(names[(own >> 3) & 63]);
    return [
      own,
      isFlat ? 10 : Math.max(8, line[Math.floor(line.length * 0.9)]),
    ];
  }),
);
let swell = far.map((d, i) => {
  const t = 1 - Math.min(1, d / (wide.get(partAt(i)) ?? 1));
  return Math.sqrt(1 - t * t);
});
const known = Uint8Array.from({ length: HALF * HALF }, (_, i) =>
  covered(i % HALF, Math.floor(i / HALF)) ? 1 : 0,
);
for (const [past] of cuts) {
  known[past] = 1;
}
const join = (from) => {
  for (const [past, there] of cuts) {
    from[past] = from[there];
  }
  return from;
};
swell = join(swell);
// Rounds off the ridges, without letting what is outside the skin in.
const soften = (from, step) => {
  const to = new Float32Array(from);
  for (let i = 4 * HALF; i < known.length - 4 * HALF; i++) {
    if (!known[i]) {
      continue;
    }
    let sum = 0,
      count = 0;
    for (let k = -3; k <= 3; k++) {
      if (known[i + k * step]) {
        sum += from[i + k * step];
        count++;
      }
    }
    to[i] = sum / count;
  }
  return to;
};
for (let round = 0; round < 1; round++) {
  swell = join(soften(join(soften(swell, 1)), HALF));
}
// How far in from where its muscle ends every point is, for the edge of the colour. What another
// muscle has counts as below nought, so evening it out takes the steps of the points away.
const belongs = Uint8Array.from(known, (_, i) =>
  label(i % HALF, Math.floor(i / HALF)),
);
let edge = distances((x, y, i, j) => (label(x, y) === label(i, j) ? 1e3 : 0.5));
edge = join(edge.map((d) => Math.min(d, 20)));
join(belongs);
for (let round = 0; round < 3; round++) {
  for (const step of [1, HALF]) {
    const from = edge;
    edge = join(
      from.map((d, i) => {
        if (!known[i]) {
          return d;
        }
        let sum = 0,
          count = 0;
        for (let k = -3; k <= 3; k++) {
          const j = i + k * step;
          if (known[j]) {
            sum += belongs[j] === belongs[i] ? from[j] : -from[j];
            count++;
          }
        }
        return sum / count;
      }),
    );
  }
}
// Carries on past the edge of each piece of skin, so no seam shows where two pieces meet.
for (let round = 0; round < 8; round++) {
  const found = [];
  for (let i = HALF; i < known.length - HALF; i++) {
    const near = known[i]
      ? []
      : [i - 1, i + 1, i - HALF, i + HALF].filter((j) => known[j]);
    if (near.length > 0) {
      found.push([i, near.reduce((sum, j) => sum + swell[j], 0) / near.length]);
    }
  }
  for (const [i, value] of found) {
    swell[i] = value;
    known[i] = 1;
  }
}
writeFileSync(
  `${folder}/swell.bin`,
  Uint8Array.from([
    ...swell.map((v) => 255 * (1 - look.line * (1 - v))),
    ...edge.map((d) => 255 * Math.min(1, Math.max(0, (d + 4) / 20))),
  ]),
);

// The source is a man of ordinary build. Each muscle grows outwards along its own swell, in
// decimetres, so the edges between them show in the outline too. The bones stay where they are.
const growth = {
  chest: 0.17,
  abs: 0.05,
  obliques: 0.05,
  deltoids: 0.4,
  biceps: 0.26,
  triceps: 0.2,
  forearm: 0.07,
  trapezius: 0.14,
  "upper-back": 0.2,
  "lower-back": 0.05,
  gluteal: 0.03,
  quadriceps: 0.13,
  hamstring: 0.06,
  adductors: 0.03,
  calves: 0.17,
  tibialis: 0.06,
};
const amount = V.map(() => [0, 0]);
for (const [v, t] of vs) {
  const x = Math.min(HALF - 1, Math.floor(T[t][0] * HALF)),
    y = Math.min(HALF - 1, Math.floor((1 - T[t][1]) * HALF));
  amount[v][0] += (growth[names[label(x, y) & 63]] ?? 0) * swell[y * HALF + x];
  amount[v][1]++;
}
let more = amount.map(([sum, count]) => (count ? sum / count : 0));
for (let round = 0; round < 4; round++) {
  more = more.map((own, i) => {
    const near = [...next[i]];
    return near.length === 0
      ? own
      : own / 2 + near.reduce((sum, j) => sum + more[j], 0) / near.length / 2;
  });
}
let grown = smooth.map((p, i) =>
  plus(plus(p, mul(N[i], more[i] * look.grow)), fuller[i]),
);
grown = grown.map((p, i) => {
  if (!F_BODY.has(i) || p[2] > 0.1) {
    return p;
  }
  const x = Math.abs(p[0]);
  const behind = ramp(-p[2], -0.1, 0.35);
  const inward = 0.16 * hill(p[1], 0.45, 0.8) * behind * hill(x, 0.35, 0.25);
  // The waist runs into the hip in one line, without a step above the thigh.
  const hip = 0.16 * look.hip * hill(p[1], 1.25, 0.6) * ramp(x, 0.9, 1.5);
  return plus(p, [Math.sign(p[0]) * (hip - inward), 0, 0]);
});
// Takes the folds of the throat away, and the edge where the head meets it.
const throat = grown.map(
  (p, i) =>
    (1 - ramp(Math.abs(p[0]), 0.8, 1.3)) *
    ramp(p[1], 5.9, 6.4) *
    (1 - ramp(headed[i], 0.5, 1)),
);
for (let round = 0; round < 14; round++) {
  grown = grown.map((p, i) => {
    const near = [...next[i]];
    if (!throat[i] || near.length === 0) {
      return p;
    }
    const mean = mul(
      near.reduce((sum, j) => plus(sum, grown[j]), [0, 0, 0]),
      1 / near.length,
    );
    return plus(p, mul(sub(mean, p), 0.6 * throat[i]));
  });
}
// Hands that hold weights and feet that carry them: fuller on the back of the hand, where nothing
// is held, and broader feet with round toes. The sole stays where it is.
const pulled = (bones) =>
  V.map((_, i) => bones.reduce((sum, n) => sum + (w[i][id[n]] ?? 0), 0));
for (const s of ["L", "R"]) {
  const hand = pulled(["hand" + s]),
    toes = pulled(["toe" + s]),
    foot = pulled(["foot" + s, "toe" + s]);
  const knuckles = norm(sub(heads["finger51" + s], heads["finger21" + s])),
    reach = sub(heads["finger31" + s], heads["hand" + s]);
  const palm = mul(norm(cross(knuckles, reach)), s === "L" ? 1 : -1);
  const ankle = heads["foot" + s][0];
  for (let round = 0; round < 3; round++) {
    grown = grown.map((p, i) => {
      const near = [...next[i]];
      if (toes[i] < 0.5 || near.length === 0) {
        return p;
      }
      const mean = mul(
        near.reduce((sum, j) => plus(sum, grown[j]), [0, 0, 0]),
        1 / near.length,
      );
      return plus(p, mul(sub(mean, p), 0.35));
    });
  }
  grown = grown.map((p, i) => {
    const back = ramp(-dot(N[i], palm), 0.5, 0.95);
    const full = plus(p, mul(N[i], 0.03 * hand[i] * back));
    full[0] += (full[0] - ankle) * 0.05 * foot[i] * ramp(-p[1], 7.3, 7.7);
    // Nothing goes lower than the sole does already.
    full[1] = Math.max(full[1], foot[i] > 0.5 ? Math.min(p[1], -8.18) : -9);
    return full;
  });
}
const facing = V.map(() => [0, 0, 0]);
for (const f of F) {
  const p = f.map((q) => grown[q[0]]);
  const n = cross(sub(p[2], p[0]), sub(p[3] ?? p[1], p[1]));
  f.forEach((q) => {
    facing[q[0]] = plus(facing[q[0]], n);
  });
}
const normal = V.map((_, i) => {
  if (!headed[i]) {
    return norm(facing[i]);
  }
  const d = sub(grown[i], middle);
  const slope = [0, 1, 2].map((k) => {
    const e = [0, 0, 0];
    e[k] = 0.01;
    return skull(plus(d, e)) - skull(sub(d, e));
  });
  return norm(
    plus(mul(norm(facing[i]), 1 - headed[i]), mul(norm(slope), headed[i])),
  );
});
const fl = [],
  bi = [];
for (const [v] of vs) {
  fl.push(...grown[v]);
}
for (const [v] of vs) {
  fl.push(...normal[v]);
}
for (const q of vs) {
  fl.push(T[q[1]][0], 1 - T[q[1]][1]);
}
for (const [v] of vs) {
  const a = top4(v);
  a.forEach((x) => fl.push(x[1]));
  a.forEach((x) => bi.push(x[0]));
}
// Lids, lips and ears fold over when they are smoothed out. What faces inwards is left out.
const shown = [];
for (let i = 0; i < tri.length; i += 3) {
  const [a, b, c] = [0, 1, 2].map((k) => vs[tri[i + k]][0]);
  const n = cross(sub(grown[b], grown[a]), sub(grown[c], grown[a]));
  if (headed[a] + headed[b] + headed[c] < 2.4 || dot(n, normal[a]) > 0) {
    shown.push(tri[i], tri[i + 1], tri[i + 2]);
  }
}
const out = Buffer.concat([
  Buffer.from(new Int32Array([vs.length, shown.length]).buffer),
  Buffer.from(new Float32Array(fl).buffer),
  Buffer.from(new Uint8Array(bi)),
  Buffer.from(new Uint8Array((4 - (bi.length % 4)) % 4)),
  Buffer.from(new Uint32Array(shown).buffer),
]);
writeFileSync(`${folder}/body.bin`, out);
