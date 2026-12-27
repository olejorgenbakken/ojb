/** The movements that have no picture yet. Pictures nothing uses any more are removed. */
import { readdirSync, readFileSync, rmSync } from "node:fs";

const here = (path) => new URL(path, import.meta.url);
const file = (move) => `move-${move.toLowerCase().replaceAll(" ", "-")}`;

/** @param {{ move?: string }[]} exercises */
export function missing(exercises) {
  const taken = new Set(
    [...readdirSync(here("../stills")), ...readdirSync(here("../moves"))].map(
      (name) => name.replace(/\.\w+$/, ""),
    ),
  );
  const moves = new Set(exercises.map((one) => one.move).filter(Boolean));
  return [...moves].filter((move) => !taken.has(file(move)));
}

if (import.meta.main) {
  const exercises = JSON.parse(readFileSync(here("exercises.json"), "utf8"));
  const used = new Set(
    exercises.filter((one) => one.move).map((one) => `${file(one.move)}.heic`),
  );
  for (const name of readdirSync(here("../moves"))) {
    if (!used.has(name)) {
      rmSync(here(`../moves/${name}`));
    }
  }
  for (const move of missing(exercises)) {
    process.stdout.write(`${move}\n`);
  }
}
