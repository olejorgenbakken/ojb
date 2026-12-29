import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";

const stabel = join(import.meta.dirname, "../products/stabel");
const read = (file) => readFileSync(join(stabel, file), "utf8");
const release = read("release.sh");

/** The lines that a build without OWN reads. Only `#if OWN` and `#if !OWN` are understood. */
const forOthers = (text) => {
  const open = [];
  return text
    .split("\n")
    .filter((line) => {
      const word = line.trim();
      if (word.startsWith("#if")) {
        if (word.includes("OWN")) {
          assert.match(word, /^#if !?OWN$/u);
        }
        open.push(
          word === "#if OWN" ? false : word === "#if !OWN" ? true : null,
        );
        return false;
      }
      if (word.startsWith("#else") && open.at(-1) !== null) {
        open.push(!open.pop());
        return false;
      }
      if (word.startsWith("#endif")) {
        open.pop();
        return false;
      }
      return !open.includes(false);
    })
    .join("\n");
};

test("OWN is in no build that can reach others", () => {
  const project = read("Stabel.xcodeproj/project.pbxproj");
  for (const [, body, name] of project.matchAll(
    /isa = XCBuildConfiguration;([\s\S]*?)name = (\w+);/gu,
  )) {
    assert.ok(name === "Debug" || !body.includes("OWN"), `${name} has OWN`);
  }
  const [preview, archive] = release
    .split("\n")
    .filter((line) => line.includes("CONDITIONS="));
  assert.match(preview, /CONDITIONS=DEBUG build/u);
  assert.match(archive, /CONDITIONS="\\\$\(inherited\) \$own"/u);
  assert.deepEqual(release.match(/^.*\bown=.*$/gmu), [
    "own=",
    '[ "$to-$product" != testflight-Stabel ] || own=OWN',
  ]);
  // Every build but one for the store is kept inside the team, and it is said to Apple.
  assert.match(
    release,
    /\[ "\$to" = store \] \|\| plutil -insert testFlightInternalTestingOnly -bool true/u,
  );
});

test("a build for others has none of the questions about pain", () => {
  const own =
    /PainAnswers|PainWords|PainFollowUp|PainWarning|PainWhich|PainInSet|PainNote|PainSigns|painToAsk|liftToAsk|\banswers\b.*[Pp]ain|toldAt|levelAt|Did it hurt|since last time\?/u;
  const files = [
    "phone",
    "watch",
    "shared",
    "widgets",
    "widgets-place",
    "widget-data",
    "core/Sources",
  ]
    .flatMap((folder) =>
      readdirSync(join(stabel, folder), { recursive: true }).map((file) =>
        join(folder, file),
      ),
    )
    .filter((file) => file.endsWith(".swift"));
  let count = 0;
  for (const file of files) {
    const text = read(file);
    count += own.test(text) ? 1 : 0;
    assert.doesNotMatch(forOthers(text), own, file);
  }
  assert.ok(count >= 5);
});

test("the sentence that release.sh looks for is in the app", () => {
  const [, sentence] = release.match(/grep -aqF "([^"]+)"/u);
  assert.ok(read("shared/PainWords.swift").includes(sentence));
});
