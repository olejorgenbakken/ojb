import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const read = (path) =>
  readFileSync(
    new URL(`../products/backrow/ios/${path}`, import.meta.url),
    "utf8",
  );

test("the app has Backrow's privacy text itself, and not a copy", () => {
  assert.match(
    read("Backrow.xcodeproj/project.pbxproj"),
    /membershipExceptions = \(\s*privacy\.md,/u,
  );
});

test("each place in Backrow that the privacy text opens is there", () => {
  const app =
    read("Sources/Settings/PrivacyPage.swift") +
    read("Sources/Settings/SettingsPage.swift").replaceAll(".id(", "== ");
  const links = [...read("store/privacy.md").matchAll(/\((backrow:\w+)\)/gu)];
  assert.ok(links.length > 0);
  for (const [, link] of links) {
    assert.ok(app.includes(`== "${link}"`), `Nothing opens ${link}`);
  }
});
