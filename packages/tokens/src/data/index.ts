/**
 * How data becomes text and takes its place in a row.
 *
 * `Records.swift` answers the same questions for Apple's platforms, and
 * `examples.json` is run against both, so they cannot drift apart.
 */

import {
  COLUMN_MARKS,
  KINDS,
  PICTURES,
  LIST_ICONS,
  LIST_LOOKS,
  SECTION_ICONS,
  SERVICE_ICONS,
  SHAPES,
  VALUE_MARKS,
} from "./source.ts";
import type { Icon, Kind, Look, Picture, Shape } from "./source.ts";

export { KINDS, PICTURES, SHAPES };
export type { Icon, Kind, Look, Picture, Shape };

export type Value = string | number | null;
/** Several values are only ever pictures. */
export type Row = Readonly<Record<string, Value | ReadonlyArray<string>>>;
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
export function format(value: Row[string] | undefined, kind: Kind): string {
  if (value === null || value === undefined || typeof value === "object") {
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

/** Where the value in a column leads: a page about it, or another site. */
export type Link =
  { readonly type: string; readonly id: string } | { readonly address: string };

/** Nothing for a value that is neither, so no other address becomes a link. */
export function linkOf(row: Row, { name }: Column): Link | undefined {
  const value = String(row[`${name}_link`] ?? "");
  if (value.startsWith("https://")) {
    return { address: value };
  }
  const [, type, id] = /^([a-z_]+)\/([0-9a-f-]+)$/u.exec(value) ?? [];
  return type && id ? { type, id } : undefined;
}

/** The address of the picture of a row. */
export function pictureOf(
  row: Row,
  picture: Picture | null,
): string | undefined {
  const value = picture && row[`${picture}_image`];
  return typeof value === "string" && value.startsWith("https://")
    ? value
    : undefined;
}

/** The pictures of what a row stands for, when it stands for several things. */
export function picturesOf(row: Row): ReadonlyArray<string> {
  const { images } = row;
  return typeof images === "object" && images !== null
    ? images.filter((it) => it.startsWith("https://"))
    : [];
}

/** A wide picture without a name in it, for the top of a page. */
export function backdropOf(row: Row): string | undefined {
  const value = row["backdrop_link"];
  return typeof value === "string" && value.startsWith("https://")
    ? value
    : undefined;
}

/** How much of the whole a row has, from 0 to 100, drawn as a ring. */
export function shareOf({ columns }: Columns, row: Row): number | undefined {
  const column = columns.find(({ kind }) => kind === "percent");
  const value = column && row[column.name];
  return typeof value === "number" ? value : undefined;
}

const LOOKS: Readonly<Record<string, Look>> = LIST_LOOKS;

/** The form a list has of its own, by its title in the database. */
export function lookOf(title: string): Look | undefined {
  return LOOKS[title];
}

/** The rows of each day, in the order they came. */
export function days({ columns }: Columns, rows: ReadonlyArray<Row>) {
  const column = columns.find(({ kind }) => kind === "date");
  const found: Array<{ day: string; rows: Array<Row> }> = [];
  for (const row of rows) {
    const date = column ? format(row[column.name], "date") : "";
    const last = found.at(-1);
    if (last?.day === date) {
      last.rows.push(row);
    } else {
      found.push({ day: date, rows: [row] });
    }
  }
  return found;
}

/** What a section is known by, beside its name or instead of it. */
export function sectionIcon(slug: string): Icon {
  return SECTION_ICONS[slug] ?? "list";
}

/** What a list is known by, among the others in its section. */
export function listIcon(title: string): Icon {
  return LIST_ICONS[title] ?? "list";
}

/** How it goes with a service. A status that is new is as good as on. */
export function serviceIcon(status: string): Icon {
  return SERVICE_ICONS[status] ?? "clock";
}

/**
 * One thing said about a row. The label is what its icon stands for, and the
 * text is empty when the icon says it all.
 */
export interface Detail {
  readonly text: string;
  readonly mark?: { readonly icon: Icon; readonly label: string };
}

/** The value, with an icon or its label in front when it says too little alone. */
function detail(row: Row, { name, label, kind }: Column): Detail | undefined {
  const text = format(row[name], kind);
  const icon = VALUE_MARKS[name]?.[text];
  if (icon) {
    return { text: "", mark: { icon, label: text } };
  }
  if (!text || !KINDS[kind].needsLabel) {
    return text ? { text } : undefined;
  }
  const word = label.toLowerCase();
  const mark = COLUMN_MARKS[name];
  return mark
    ? {
        text: mark.unit === undefined ? text : `${text}\u00A0${mark.unit}`,
        mark: { icon: mark.icon, label: word },
      }
    : { text: `${word} ${text}` };
}

/**
 * A row where there is no room for columns: a name, details and an amount. The
 * caption is the one thing said under a picture.
 */
export function place(list: Columns, row: Row) {
  const amount = amountColumn(list);
  const [name, ...rest] = list.columns;
  const details = (columns: ReadonlyArray<Column>) =>
    columns.flatMap((column) => detail(row, column) || []);
  const said = details(rest.filter((column) => column !== amount));
  return {
    name: (name && format(row[name.name], name.kind)) || "Unknown",
    // An icon in the middle would break up the sentence.
    details: [
      ...said.filter(({ mark }) => !mark),
      ...said.filter(({ mark }) => mark),
    ],
    amount: amount ? format(row[amount.name], amount.kind) : "",
    caption: details(rest)[0],
  };
}

/**
 * What is known about one thing, after its name. Missing values are left out.
 * One with a mark can be said in a line under the name.
 */
export function facts(columns: ReadonlyArray<Column>, row: Row) {
  return columns.slice(1).flatMap((column) => {
    const text = format(row[column.name], column.kind);
    const link = linkOf(row, column);
    const said = detail(row, column);
    return text
      ? { column, text, link, said: said?.mark && !link ? said : undefined }
      : [];
  });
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
