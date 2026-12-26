import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";

import { format, place, search, sort } from "./index.ts";
import type { Columns, Kind, Row, Value } from "./index.ts";

interface Examples {
  format: Array<{ kind: Kind; value: Value; text: string }>;
  place: Array<
    Columns & { row: Row; name: string; details: string; amount: string }
  >;
  sort: Array<{
    kind: Kind;
    values: Array<Value>;
    ascending: Array<Value>;
    descending: Array<Value>;
  }>;
  search: Array<{ kind: Kind; value: Value; text: string; found: boolean }>;
}

function isExamples(value: unknown): value is Examples {
  return typeof value === "object" && value !== null && "format" in value;
}

const examples: unknown = JSON.parse(
  await readFile(new URL("examples.json", import.meta.url), "utf8"),
);
assert(isExamples(examples));

/** The formatters put no-break spaces between digits. */
function plain(text: string) {
  return text.replaceAll(/\s/gu, " ");
}

test("a value becomes the same text on every platform", () => {
  for (const { kind, value, text } of examples.format) {
    assert.equal(plain(format(value, kind)), text);
  }
});

test("a row is placed the same way on every platform", () => {
  for (const { row, name, details, amount, ...list } of examples.place) {
    const placed = place(list, row);
    assert.equal(placed.name, name);
    assert.equal(plain(placed.details), details);
    assert.equal(plain(placed.amount), amount);
  }
});

test("rows are sorted the same way on every platform", () => {
  for (const { kind, values, ascending, descending } of examples.sort) {
    const column = { name: "it", label: "It", kind };
    const rows = values.map((it) => ({ it }));
    for (const [isDescending, expected] of [
      [false, ascending],
      [true, descending],
    ] as const) {
      const sorted = sort(rows, { column, isDescending });
      assert.deepEqual(
        sorted.map((row) => row["it"]),
        expected,
      );
    }
  }
});

test("a search finds the same rows on every platform", () => {
  for (const { kind, value, text, found } of examples.search) {
    const columns = [{ name: "it", label: "It", kind }];
    const rows = search({ shape: "list", columns }, [{ it: value }], text);
    assert.equal(rows.length === 1, found, text);
  }
});
