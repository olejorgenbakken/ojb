// The engine: turn paths into violations. Knows nothing about how it was
// invoked, so the CLI and the Claude Code hook share it rather than drifting.

import { glob, readFile, stat } from "node:fs/promises";

import { CHECKABLE, ESCAPE_HATCH, RULES } from "./rules.mjs";

const IGNORED = /node_modules|dist|target|\.moon\/cache/u;

/**
 * @typedef {object} Violation
 * @property {string} file
 * @property {number} line   1-indexed.
 * @property {string} id     Rule id.
 * @property {string} text   The offending line, trimmed.
 * @property {string} reason
 */

/**
 * Accepts directories to walk and individual files alike, so one engine serves
 * `check-taste.mjs` (directories) and the hooks (one path each). Paths that no
 * longer exist are skipped: a hook may be handed a file a later edit removed.
 *
 * @param {readonly string[]} paths
 * @returns {Promise<string[]>} Unique, checkable files.
 */
export async function collect(paths) {
  const found = new Set();

  for (const path of paths) {
    if (CHECKABLE.test(path)) {
      if (await exists(path)) {
        found.add(path);
      }
      continue;
    }
    for await (const entry of glob(`${path}/**/*.{css,ts,tsx}`, {
      exclude: (p) => IGNORED.test(p),
    })) {
      found.add(entry);
    }
  }

  return [...found];
}

/** @returns {Promise<boolean>} */
async function exists(path) {
  try {
    return (await stat(path)).isFile();
  } catch {
    return false;
  }
}

/**
 * @param {string} file
 * @param {string} source
 * @returns {Violation[]}
 */
export function inspect(file, source) {
  const lines = source.split("\n");
  /** @type {Violation[]} */
  const violations = [];

  for (const rule of RULES) {
    if (!rule.files.test(file)) {
      continue;
    }

    lines.forEach((text, index) => {
      if (rule.allowLine?.test(text) === true) {
        return;
      }
      if (text.includes(ESCAPE_HATCH)) {
        return;
      }
      if (text.match(rule.pattern) === null) {
        return;
      }

      violations.push({
        file,
        line: index + 1,
        id: rule.id,
        text: text.trim(),
        reason: rule.reason,
      });
    });
  }

  return violations;
}

/**
 * @param {readonly string[]} paths
 * @returns {Promise<{files: string[], violations: Violation[]}>}
 *   Violations ordered by position, so output is stable across runs.
 */
export async function check(paths) {
  const files = await collect(paths);
  /** @type {Violation[]} */
  const violations = [];

  for (const file of files) {
    violations.push(...inspect(file, await readFile(file, "utf8")));
  }

  violations.sort((a, b) => a.file.localeCompare(b.file) || a.line - b.line);

  return { files, violations };
}

/**
 * One violation, one line, plus the offending source indented beneath it.
 *
 * @param {readonly Violation[]} violations
 * @returns {string}
 */
export function format(violations) {
  return violations
    .map((v) => `${v.file}:${v.line} ${v.id}: ${v.reason}\n  ${v.text}`)
    .join("\n");
}
