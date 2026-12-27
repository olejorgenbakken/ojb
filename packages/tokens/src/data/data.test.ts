import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { test } from "node:test";

import {
  facts,
  format,
  linkOf,
  pictureOf,
  place,
  search,
  sort,
  days,
  picturesOf,
} from "./index.ts";
import type { Columns, Detail, Kind, Picture, Row, Value } from "./index.ts";

interface Examples {
  format: Array<{ kind: Kind; value: Value; text: string }>;
  place: Array<
    Columns & {
      row: Row;
      name: string;
      details: string;
      amount: string;
      caption: string;
    }
  >;
  link: Array<{ value: Value; type?: string; id?: string; address?: string }>;
  picture: Array<{ picture: Picture; value: Value; address?: string }>;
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

/** An icon is written as `[eye] 12`. */
function written({ text, mark }: Detail) {
  return plain(mark ? `[${mark.icon}] ${text}`.trim() : text);
}

test("a value becomes the same text on every platform", () => {
  for (const { kind, value, text } of examples.format) {
    assert.equal(plain(format(value, kind)), text);
  }
});

test("a row is placed the same way on every platform", () => {
  for (const {
    row,
    name,
    details,
    amount,
    caption,
    ...list
  } of examples.place) {
    const placed = place(list, row);
    assert.equal(placed.name, name);
    assert.equal(placed.details.map(written).join(", "), details);
    assert.equal(plain(placed.amount), amount);
    assert.equal(placed.caption ? written(placed.caption) : "", caption);
  }
});

test("a value leads to the same place on every platform", () => {
  const column = { name: "it", label: "It", kind: "text" } as const;
  for (const { value, ...link } of examples.link) {
    assert.deepEqual(linkOf({ it_link: value }, column) ?? {}, link);
  }
});

test("a row has the same picture on every platform", () => {
  for (const { picture, value, address } of examples.picture) {
    assert.equal(pictureOf({ [`${picture}_image`]: value }, picture), address);
  }
});

test("a row that stands for many has their pictures", () => {
  assert.deepEqual(
    picturesOf({ images: ["https://a.test/1", "javascript:x"] }),
    ["https://a.test/1"],
  );
  assert.deepEqual(picturesOf({ images: null }), []);
});

test("the rows of a day are together", () => {
  const columns = [{ name: "on", label: "On", kind: "date" }] as const;
  const rows = [{ on: "2026-12-24" }, { on: "2026-12-24" }, { on: null }];
  assert.deepEqual(
    days({ shape: "list", columns }, rows).map((it) => [
      it.day,
      it.rows.length,
    ]),
    [
      ["24 December 2026", 2],
      ["", 1],
    ],
  );
});

test("facts leave out the name and what is missing", () => {
  const columns = [
    { name: "film", label: "Film", kind: "text" },
    { name: "director", label: "Director", kind: "text" },
    { name: "minutes", label: "Minutes", kind: "number" },
  ] as const;
  const found = facts(columns, { film: "A", director: null, minutes: 90 });
  assert.deepEqual(
    found.map(({ text }) => text),
    ["90"],
  );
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
