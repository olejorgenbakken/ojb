import { V, T, F, W, head } from "./mesh.mjs";
import { writeFileSync } from "node:fs";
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
    ["f1" + s, "hand" + s, "finger3-1." + s],
    ["f2" + s, "f1" + s, "finger3-2." + s],
    ["thumb" + s, "hand" + s, "finger1-2." + s],
    ["thigh" + s, "hips", "upperleg01." + s],
    ["shin" + s, "thigh" + s, "lowerleg01." + s],
    ["foot" + s, "shin" + s, "foot." + s],
    ["toe" + s, "foot" + s, "toe1-1." + s],
  );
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
  if (/^(wrist|metacarpal|finger1-1)/.test(n)) {
    return "hand" + s;
  }
  if (n.startsWith("finger1-")) {
    return "thumb" + s;
  }
  if (/^finger[2-5]-1/.test(n)) {
    return "f1" + s;
  }
  if (n.startsWith("finger")) {
    return "f2" + s;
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
const N = V.map(() => [0, 0, 0]);
for (const f of F) {
  const p = f.map((q) => V[q[0]]);
  const n = cross(sub(p[2], p[0]), sub(p[3] ?? p[1], p[1]));
  f.forEach((q) => {
    N[q[0]] = plus(N[q[0]], n);
  });
}
N.forEach((n, i) => (N[i] = norm(n)));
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
const top4 = (v) => {
  let a = Object.entries(w[v])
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
const fl = [],
  bi = [];
for (const [v] of vs) {
  fl.push(...V[v]);
}
for (const [v] of vs) {
  fl.push(...N[v]);
}
for (const q of vs) {
  fl.push(T[q[1]][0], 1 - T[q[1]][1]);
}
for (const [v] of vs) {
  const a = top4(v);
  a.forEach((x) => fl.push(x[1]));
  a.forEach((x) => bi.push(x[0]));
}
const out = Buffer.concat([
  Buffer.from(new Int32Array([vs.length, tri.length]).buffer),
  Buffer.from(new Float32Array(fl).buffer),
  Buffer.from(new Uint8Array(bi)),
  Buffer.from(new Uint8Array((4 - (bi.length % 4)) % 4)),
  Buffer.from(new Uint32Array(tri).buffer),
]);
writeFileSync("body.bin", out);
const heads = Object.fromEntries(S.map((b) => [b[0], head(b[2])]));
for (const s of ["L", "R"]) {
  heads["thigh" + s] = head("upperleg02." + s);
  heads["thigh" + s][1] = 0.95;
  heads["thigh" + s][2] = 0.0;
  heads["thigh" + s][0] = 1.05 * (s === "L" ? 1 : -1);
}
writeFileSync(
  "bones.txt",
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
    [0.09, 5.6],
    [0.7, 5.85],
    [1.7, 5.75],
    [2.2, 5.3],
    [2.0, 4.75],
    [1.5, 4.25],
    [0.75, 4.12],
    [0.09, 4.35],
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
    [0.5, 4.25],
    [1.0, 5.1],
    [1.6, 5.55],
    [2.1, 5.1],
    [1.95, 4.2],
    [1.55, 3.3],
    [0.85, 2.6],
    [0.3, 2.4],
  ]),
  low: curve([
    [0.07, 3.0],
    [0.3, 2.4],
    [0.62, 2.2],
    [0.68, 1.75],
    [0.4, 1.4],
    [0.07, 1.15],
  ]),
  glute: curve([
    [0.08, 0.75],
    [0.6, 1.35],
    [1.4, 1.3],
    [1.85, 0.6],
    [1.75, -0.2],
    [1.1, -0.65],
    [0.4, -0.6],
    [0.08, -0.2],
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
const blob = (t, a, t0, a0, dt, da, e = 2.3) => {
  const d = ((a - a0 + 540) % 360) - 180;
  return Math.pow(Math.abs(t - t0) / dt, e) + Math.pow(Math.abs(d) / da, e) < 1;
};
const obl = curve([
  [1.0, 3.85],
  [1.6, 3.95],
  [2.3, 3.7],
  [2.3, 1.9],
  [1.9, 1.3],
  [1.35, 1.15],
  [0.98, 1.7],
  [0.93, 2.8],
]);
function muscle(p, n, b) {
  const x = Math.abs(p[0]),
    y = p[1],
    z = p[2],
    q = [x, y, z],
    nz = n[2];
  const bone = S[b][0].replace(/[LR]$/, "");
  if (/^(head|hand|f1|f2|thumb|foot|toe)$/.test(bone)) {
    return 0;
  }
  if (/fore|twist/.test(bone)) {
    const [t, a] = cyl(R, q);
    return blob(t, a, 0.32, 10, 0.33, 72) || blob(t, a, 0.32, 185, 0.31, 78)
      ? M.forearm
      : 0;
  }
  const arm = bone === "arm" || (y > 4.4 && x > 1.72 + 0.24 * (6.3 - y));
  if (arm) {
    const [t, a] = cyl(A, q);
    if (
      blob(t, a, 0.14, 80, 0.42, 40, 2) ||
      blob(t, a, 0.1, 28, 0.3, 42, 2) ||
      blob(t, a, 0.1, 132, 0.3, 42, 2)
    ) {
      const g = [54, 106].some((k) => Math.abs(a - k) < 2.6 - t * 4 && t > 0.1);
      return g ? 0 : M.deltoids;
    }
    if (blob(t, a, 0.66, 2, 0.3, 56)) {
      return M.biceps;
    }
    if (blob(t, a, 0.55, 150, 0.34, 33) || blob(t, a, 0.58, 214, 0.34, 28)) {
      return M.triceps;
    }
    return 0;
  }
  if (nz > 0.25 && ((x - 1.5) / 0.46) ** 2 + ((y + 3.05) / 0.5) ** 2 < 1) {
    return M.knees;
  }
  if (nz < 0.15 && z < 0 && inside(Z.glute, x, y)) {
    return M.gluteal;
  }
  if (y < -0.25 + 0.8 * x && /thigh|hips|shin/.test(bone) && y > -3.2) {
    const [t, a] = cyl(TH, q);
    if (blob(t, a, 0.47, 12, 0.4, 22, 2.4)) {
      return M.quadriceps;
    }
    if (blob(t, a, 0.52, 62, 0.38, 25, 2.4)) {
      return M.quadriceps;
    }
    if (blob(t, a, 0.7, -34, 0.22, 21, 2)) {
      return M.quadriceps;
    }
    if (blob(t, a, 0.24, -82, 0.3, 38, 2)) {
      return M.adductors;
    }
    if (
      blob(t, a, 0.58, 146, 0.34, 29, 2.4) ||
      blob(t, a, 0.58, 207, 0.34, 27, 2.4)
    ) {
      return M.hamstring;
    }
    return 0;
  }
  if (bone === "shin") {
    const [t, a] = cyl(SH, q);
    if (blob(t, a, 0.0, 0, 0.075, 48, 2)) {
      return M.knees;
    }
    if (
      blob(t, a, 0.27, 132, 0.25, 46, 2.1) ||
      blob(t, a, 0.29, 228, 0.27, 46, 2.1)
    ) {
      return M.calves;
    }
    if (blob(t, a, 0.42, 36, 0.33, 24, 2.1)) {
      return M.tibialis;
    }
    return 0;
  }
  if (nz <= 0.12 || (y > 5.95 && z < 0.35)) {
    if (inside(Z.trap, x, y)) {
      return M.trapezius;
    }
  }
  if (bone === "neck" && y > 6.35) {
    return M.neck;
  }
  if (nz > -0.1 && z > 0 && inside(Z.chest, x, y)) {
    return M.chest;
  }
  if (
    nz > 0.2 &&
    x > 0.06 &&
    y > 0.35 &&
    y < 3.98 &&
    x < Math.min(0.84, 0.35 + 0.36 * (y - 0.2))
  ) {
    for (const g of [3.3, 2.66, 2.03]) {
      if (Math.abs(y - g + 0.04 * x) < 0.045) {
        return 0;
      }
    }
    return M.abs;
  }
  if (nz <= 0.1) {
    if (inside(Z.lat, x, y)) {
      return M["upper-back"];
    }
    if (inside(Z.low, x, y)) {
      return M["lower-back"];
    }
  }
  if (z > -0.9 && inside(obl, x, y) && !(nz < 0 && x < 1.25)) {
    return M.obliques;
  }
  return 0;
}
const Q = 2048,
  img = new Uint8Array(Q * Q);
const dom = (v) => top4(v)[0][0];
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
      );
      if (inn || m) {
        img[y * Q + x] = m && mix(V)[0] > 0 ? m | 64 : m;
      }
    }
  }
}
writeFileSync("muscles.bin", img);
writeFileSync("muscles.txt", names.join("\n"));
