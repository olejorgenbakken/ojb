import { readFileSync } from "node:fs";
const V = [],
  T = [],
  F = [];
let g = "";
for (const l of readFileSync("source/base.obj", "utf8").split("\n")) {
  const p = l.trim().split(/\s+/);
  if (p[0] === "v") {
    V.push(p.slice(1, 4).map(Number));
  } else if (p[0] === "vt") {
    T.push(p.slice(1, 3).map(Number));
  } else if (p[0] === "g") {
    g = p[1];
  } else if (p[0] === "f" && g === "body") {
    F.push(p.slice(1).map((q) => q.split("/").map((n) => +n - 1)));
  }
}
const add = (f, k) => {
  for (const l of readFileSync(f, "utf8").split("\n")) {
    if (!l || l[0] === "#") {
      continue;
    }
    const [i, x, y, z] = l.trim().split(/\s+/).map(Number);
    if (!V[i]) {
      continue;
    }
    V[i][0] += k * x;
    V[i][1] += k * y;
    V[i][2] += k * z;
  }
};
add("source/caucasian-male-young.target", 1);
add("source/universal-male-young-maxmuscle-averageweight.target", 0.85);
add("source/male-young-maxmuscle-averageweight-idealproportions.target", 0.7);
const rig = JSON.parse(readFileSync("source/default.mhskel", "utf8"));
const W = JSON.parse(
  readFileSync("source/default_weights.mhw", "utf8"),
).weights;
const joint = (n) => {
  const a = rig.joints[n];
  const s = [0, 0, 0];
  a.forEach((i) => V[i].forEach((c, k) => (s[k] += c / a.length)));
  return s;
};
export const head = (b) => joint(rig.bones[b].head),
  tail = (b) => joint(rig.bones[b].tail);
export { V, T, F, W, rig };
