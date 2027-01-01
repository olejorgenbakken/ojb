import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { after, test } from "node:test";
import { fileURLToPath } from "node:url";

const hook = fileURLToPath(new URL("taste-post-edit.mjs", import.meta.url));
const place = mkdtempSync(join(tmpdir(), "taste-"));
after(() => {
  rmSync(place, { recursive: true });
});

const bad = join(place, "bad.css");
const good = join(place, "good.css");
writeFileSync(bad, "p { box-shadow: 0 0 1em; }\n");
writeFileSync(good, "p { color: inherit; }\n");

const run = (payload) =>
  spawnSync(process.execPath, [hook], {
    input: JSON.stringify(payload),
    encoding: "utf8",
  });

test("Claude gets a violation on stderr, with exit 2", () => {
  const { status, stderr } = run({ tool_input: { file_path: bad } });
  assert.equal(status, 2);
  assert.match(stderr, /bad\.css:1/u);
});

test("Copilot gets a violation as context, with exit 0", () => {
  const { status, stdout } = run({ toolName: "edit", toolArgs: { path: bad } });
  assert.equal(status, 0);
  assert.match(JSON.parse(stdout).additionalContext, /bad\.css:1/u);
});

test("Copilot may give the arguments as JSON in a string", () => {
  const toolArgs = JSON.stringify({ path: bad });
  const { status, stdout } = run({ toolName: "edit", toolArgs });
  assert.equal(status, 0);
  assert.match(JSON.parse(stdout).additionalContext, /bad\.css:1/u);
});

test("a clean file says nothing to Copilot", () => {
  const { status, stdout } = run({
    toolName: "create",
    toolArgs: { path: good },
  });
  assert.deepEqual([status, stdout], [0, ""]);
});

test("Grok Build gets a violation as context, with exit 0", () => {
  const { status, stdout } = run({
    tool_name: "Write",
    tool_input: { path: bad },
  });
  assert.equal(status, 0);
  assert.match(JSON.parse(stdout).additional_context, /bad\.css:1/u);
});

test("Grok Build may give the arguments as JSON in a string", () => {
  const { status, stdout } = run({
    tool_name: "Write",
    tool_input: JSON.stringify({ path: bad }),
  });
  assert.equal(status, 0);
  assert.match(JSON.parse(stdout).additional_context, /bad\.css:1/u);
});

test("Grok Build afterFileEdit reads the path at the top", () => {
  const { status, stdout } = run({ file_path: bad, edits: [] });
  assert.equal(status, 0);
  assert.match(JSON.parse(stdout).additional_context, /bad\.css:1/u);
});

test("a clean file says nothing to Grok Build", () => {
  const { status, stdout } = run({
    tool_name: "Write",
    tool_input: { path: good },
  });
  assert.deepEqual([status, stdout], [0, ""]);
});

test("a tool that wrote no file says nothing", () => {
  const { status, stdout, stderr } = run({
    tool_name: "Shell",
    tool_input: { command: "true" },
  });
  assert.deepEqual([status, stdout, stderr], [0, "", ""]);
});
