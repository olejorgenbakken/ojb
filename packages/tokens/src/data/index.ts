/**
 * How data becomes text and takes its place in a row.
 *
 * `Records.swift` answers the same questions for Apple's platforms, and
 * `examples.json` is run against both, so they cannot drift apart.
 */

import { KINDS, SHAPES } from "./source.ts";
import type { Kind, Shape } from "./source.ts";

export { KINDS, SHAPES };
export type { Kind, Shape };

export type Value = string | number | null;
export type Row = Readonly<Record<string, Value>>;
export interface Column {
  readonly name: string;
  readonly label: string;
  readonly kind: Kind;
}
export interface Columns {
  readonly shape: Shape;
  readonly columns: ReadonlyArray<Column>;
}
export type Order = { readonly column: Column; readonly isDescending: boolean };

const number = numberFormat("number", {});
const percent = numberFormat("percent", { style: "percent" });
const money = numberFormat("money", { style: "currency", currency: "NOK" });
const day = new Intl.DateTimeFormat("en-GB", {
  dateStyle: "long",
  timeZone: "UTC",
});
const collator = new Intl.Collator("nb", { numeric: true });

function numberFormat(kind: Kind, options: Intl.NumberFormatOptions) {
  return new Intl.NumberFormat("nb-NO", {
    ...options,
    minimumFractionDigits: 0,
    maximumFractionDigits: KINDS[kind].decimals,
  });
}

/** Nothing when the value is missing. */
export function format(value: Value | undefined, kind: Kind): string {
  if (value === null || value === undefined) {
    return "";
  }
  switch (kind) {
    case "text":
      return String(value);
    case "date":
      return day.format(new Date(value));
    case "number":
      return number.format(Number(value));
    case "percent":
      return percent.format(Number(value) / 100);
    case "money":
      return money.format(Number(value));
  }
}

/** The last column, when it can end a row without a label. */
export function amountColumn({ shape, columns }: Columns): Column | undefined {
  const last = columns.length > 1 ? columns.at(-1) : undefined;
  return last && (KINDS[last.kind].hasUnit || SHAPES[shape].isRanked)
    ? last
    : undefined;
}

/** A row where there is no room for columns: a name, details and an amount. */
export function place(list: Columns, row: Row) {
  const amount = amountColumn(list);
  const [name, ...rest] = list.columns;
  return {
    name: (name && format(row[name.name], name.kind)) || "Unknown",
    details: rest
      .filter((column) => column !== amount)
      .flatMap((column) => {
        const text = format(row[column.name], column.kind);
        if (!text) {
          return [];
        }
        return KINDS[column.kind].needsLabel
          ? `${column.label.toLowerCase()} ${text}`
          : text;
      })
      .join(", "),
    amount: amount ? format(row[amount.name], amount.kind) : "",
  };
}

/** The rows with the text in any of their columns. */
export function search(
  { columns }: Columns,
  rows: ReadonlyArray<Row>,
  text: string,
): ReadonlyArray<Row> {
  const wanted = fold(text.trim());
  return wanted
    ? rows.filter((row) =>
        columns.some(({ name, kind }) =>
          fold(format(row[name], kind)).includes(wanted),
        ),
      )
    : rows;
}

/** Without case and accents, and with every space the same. */
function fold(text: string): string {
  return text
    .normalize("NFKD")
    .replaceAll(/\p{Mn}/gu, "")
    .toLowerCase();
}

/** Missing values are last in both directions. */
export function sort(
  rows: ReadonlyArray<Row>,
  { column, isDescending }: Order,
): ReadonlyArray<Row> {
  return rows.toSorted((first, second) => {
    const a = first[column.name] ?? null;
    const b = second[column.name] ?? null;
    if (a === null || b === null) {
      return Number(a === null) - Number(b === null);
    }
    const result =
      typeof a === "number" && typeof b === "number"
        ? a - b
        : collator.compare(String(a), String(b));
    return isDescending ? -result : result;
  });
}
