import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import { faults, files, repeated, sections } from "./release-notes.mjs";

const written = `# Release notes

## Next

### New

- A list of places

### Try first

1. Add a place

## 202601010000

### Fixed

- The timer stops
`;

test("the headings become plain text, and each build has its own", () => {
  const notes = sections(written);
  assert.deepEqual([...notes.keys()], ["Next", "202601010000"]);
  assert.equal(
    notes.get("Next"),
    "New\n\n- A list of places\n\nTry first\n\n1. Add a place",
  );
  assert.deepEqual(faults(notes.get("Next")), []);
});

test("what a reader cannot use is refused", () => {
  assert.equal(faults("News\n\n- One").length, 1);
  assert.equal(faults("New").length, 1);
  assert.equal(faults("Fixed\n\n- One\n\nNew\n\n- Two").length, 1);
  assert.equal(faults("New\n\n- One, see #12").length, 1);
  assert.equal(faults(`New\n\n- ${"a".repeat(4000)}`).length, 1);
});

test("a change is told about once, and what to try can be the same", () => {
  const before = "New\n\n- One\n\nTry first\n\n- Look";
  assert.deepEqual(repeated("New\n\n- One\n- Two", before), ["- One"]);
  assert.deepEqual(repeated("New\n\n- Two\n\nTry first\n\n- Look", before), []);
});

for (const [app, file] of Object.entries(files)) {
  test(`the notes of ${app} can be sent`, () => {
    const notes = sections(
      readFileSync(join(import.meta.dirname, "..", file), "utf8"),
    );
    assert.ok(notes.has("Next"));
    for (const text of notes.values()) {
      assert.deepEqual(faults(text), []);
    }
  });
}
