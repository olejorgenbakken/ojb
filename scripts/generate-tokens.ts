#!/usr/bin/env node
/**
 * Write the generated token files from their single source.
 *
 * `--check` writes nothing and exits 1 when a generated file has drifted from
 * the source. That is the mechanism Law 4 needs: without it "one source" is a
 * convention, and a convention is something a hurried edit walks past.
 *
 * This script knows how to write files and compare them, and nothing about any
 * platform's format — each emitter says what it produces and where it goes.
 * Formatting is left to Prettier for the formats it supports; `pnpm format` in
 * the same npm script makes those legible.
 */

import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname } from "node:path";
import { argv, exit, stderr, stdout } from "node:process";
import { fileURLToPath } from "node:url";

import { EMITTERS } from "../packages/tokens/src/emit/index.ts";

const root = fileURLToPath(new URL("..", import.meta.url));

const files = EMITTERS.flatMap((emit) => emit());
const isCheck = argv.includes("--check");
const stale: Array<string> = [];

for (const file of files) {
  const absolute = `${root}${file.path}`;

  if (!isCheck) {
    await mkdir(dirname(absolute), { recursive: true });
    await writeFile(absolute, file.text, "utf8");
    continue;
  }

  // Compared after Prettier has run on the committed file, so the emitted text
  // is normalised the same way before the comparison.
  const current = await readFile(absolute, "utf8").catch(() => "");
  if (normalise(current) !== normalise(file.text)) {
    stale.push(file.path);
  }
}

if (stale.length > 0) {
  stderr.write(
    `Generated files are stale:\n${stale.map((path) => `  ${path}`).join("\n")}\n\nRun: pnpm generate:tokens\n`,
  );
  exit(1);
}

stdout.write(
  isCheck
    ? `Generated files are current: ${String(files.length)}\n`
    : `Wrote ${String(files.length)} generated files.\n`,
);

/** Collapse whitespace, so a Prettier reflow is not reported as drift. */
function normalise(source: string): string {
  return source.replaceAll(/\s+/gu, " ").trim();
}
