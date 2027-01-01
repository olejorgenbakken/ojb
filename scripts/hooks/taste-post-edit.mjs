#!/usr/bin/env node
// The hook after an edit, for Claude Code and GitHub Copilot. Feeds any taste
// violation straight back to the model, so the breach is corrected in the
// same turn instead of surfacing at commit time.
//
// Stdin:  the hook payload, JSON on one stream.
// Exit:   0 clean or not applicable, 2 violations (stderr goes back to Claude).
//
// Exit 2 is the only code Claude Code treats as a blocking error; 1 would be
// shown to the user and ignored by the model, which is the wrong audience.
// Copilot shows both to the user only, and gives the model `additionalContext`
// from stdout, with exit 0.

import { stdin, exit } from "node:process";

import { check, format } from "../taste/check.mjs";

/** @returns {Promise<unknown>} */
async function readPayload() {
  const chunks = [];
  for await (const chunk of stdin) {
    chunks.push(chunk);
  }
  const raw = Buffer.concat(chunks).toString("utf8").trim();
  return raw === "" ? {} : JSON.parse(raw);
}

/**
 * Only the written file is checked, not the whole repo: a hook that reports
 * pre-existing violations elsewhere trains the model to ignore it.
 *
 * @param {any} payload
 * @returns {string | undefined}
 */
function editedFile(payload) {
  const args = payload?.toolArgs;
  // Copilot gives the arguments as JSON in a string, or as an object.
  const copilot = typeof args === "string" ? JSON.parse(args) : args;
  const path = payload?.tool_input?.file_path ?? copilot?.path;
  return typeof path === "string" ? path : undefined;
}

let payload;
let file;
try {
  payload = await readPayload();
  file = editedFile(payload);
} catch {
  // A malformed payload is the harness's problem, not a taste failure.
  exit(0);
}

if (file === undefined) {
  exit(0);
}

const { violations } = await check([file]);
if (violations.length === 0) {
  exit(0);
}

const message =
  `Taste violations in ${file}. These are rules the owner stated; fix the\n` +
  `code, and do not relax the rule. Read the cited reference under\n` +
  `.claude/skills/taste/references/ before changing anything.\n\n` +
  `${format(violations)}\n\n` +
  `If a breach is genuinely correct, it needs a "taste-allow" comment on the\n` +
  `line with a reason — and the owner has to agree to it first.`;

if (payload.toolArgs === undefined) {
  console.error(message);
  exit(2);
}
console.log(JSON.stringify({ additionalContext: message }));
