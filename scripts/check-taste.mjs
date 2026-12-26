#!/usr/bin/env node
// Enforces the rules in .claude/skills/taste that oxlint cannot see, because
// they live in CSS or in conventions no linter ships a rule for.
//
// Usage: node scripts/check-taste.mjs [path ...]
//        Paths may be directories or single files. Default: products packages scripts
// Exit:  0 clean, 1 violations found, 2 usage error

import { argv, exit } from "node:process";

import { check, format } from "./taste/check.mjs";

const args = argv.slice(2);

if (args.includes("--help") || args.includes("-h")) {
  console.error(
    "usage: check-taste.mjs [path ...]\n" +
      "  path  directory to walk or file to check (default: products packages scripts)",
  );
  exit(2);
}

const { files, violations } = await check(
  args.length > 0 ? args : ["products", "packages", "scripts"],
);

/** @param {number} n @param {string} noun */
const count = (n, noun) => `${n} ${noun}${n === 1 ? "" : "s"}`;

if (violations.length === 0) {
  console.log(`Taste check passed: ${count(files.length, "file")}`);
  exit(0);
}

console.error(format(violations));
console.error(
  `\n${count(violations.length, "violation")} in ${count(files.length, "file")}`,
);
exit(1);
