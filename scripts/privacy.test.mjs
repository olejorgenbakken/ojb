import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const read = (path) =>
  readFileSync(new URL(`../products/stabel/${path}`, import.meta.url), "utf8");

test("every icon in Stabel's privacy text has a symbol in the app", () => {
  const symbols = read("phone/PrivacyPage.swift");
  const icons = read("store/privacy.md").matchAll(/\{([a-z0-9-]+)\}/gu);
  const missing = [...icons].filter(
    ([, icon]) => !symbols.includes(`"${icon}": "`),
  );
  assert.deepEqual(
    missing.map(([, icon]) => icon),
    [],
  );
});
