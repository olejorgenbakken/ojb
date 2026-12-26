import {
  amountColumn,
  format,
  KINDS,
  place,
  search,
  SHAPES,
  sort,
} from "@ojb/tokens/data";
import type {
  Column,
  Columns,
  Kind,
  Order,
  Picture as PictureShape,
  Row,
  Value,
} from "@ojb/tokens/data";
import { useLocation, useSearchParams } from "@solidjs/router";
import { createMemo, For, Show } from "solid-js";

import { Linked, Picture } from "./picture";

/** A list as the database describes it. */
export type List = Columns & {
  title: string;
  /** The proportions of the pictures. Missing when the list has none. */
  picture: PictureShape | null;
  rows: Array<Row>;
  /** One row, with a sum in each column. */
  totals: { columns: Array<Column>; rows: Array<Row> } | null;
  notes: Array<string>;
  choice: {
    label: string;
    value: string;
    options: Array<{ value: string; label: string }>;
  } | null;
};

/** The database answers with JSON of any kind. */
export function isList(value: unknown): value is List {
  return typeof value === "object" && value !== null && "columns" in value;
}

/** What the reader has asked for. In the address, so it can be bookmarked. */
export type Wanted = { q?: string; sort?: string; choice?: string };

const DIRECTIONS = ["ascending", "descending"] as const;

/** Lucide's arrow-up and arrow-down. */
function Direction(props: { isDescending: boolean }) {
  return (
    <svg
      aria-hidden="true"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      stroke-width="2"
      stroke-linecap="round"
      stroke-linejoin="round"
    >
      <path
        d={
          props.isDescending ? "M12 5v14m7-7-7 7-7-7" : "m5 12 7-7 7 7M12 19V5"
        }
      />
    </svg>
  );
}

function Heading(props: { column: Column; order: Order | undefined }) {
  const location = useLocation();
  const order = () =>
    props.order?.column === props.column ? props.order : undefined;
  const href = () => {
    const query = new URLSearchParams(location.search);
    const isAscending = order()?.isDescending === false;
    query.set("sort", `${isAscending ? "-" : ""}${props.column.name}`);
    return `${location.pathname}?${query.toString()}`;
  };

  return (
    <>
      <a href={href()} noScroll>
        {props.column.label}
      </a>
      <Show when={order()}>
        {(current) => (
          <>
            {" "}
            <Direction isDescending={current().isDescending} />
          </>
        )}
      </Show>
    </>
  );
}

export function Cell(props: { value: Value | undefined; kind: Kind }) {
  const text = () => format(props.value, props.kind);
  return (
    <Show when={props.kind === "date" && props.value} fallback={text()}>
      {(date) => <time datetime={String(date())}>{text()}</time>}
    </Show>
  );
}

/** What the row is, with the columns there is no room for on a phone. */
function Name(props: { list: List; row: Row }) {
  const placed = () => place(props.list, props.row);
  return (
    <div data-name>
      <Show when={props.list.picture}>
        {(shape) => <Picture row={props.row} shape={shape()} />}
      </Show>
      <div>
        <Show when={props.list.columns[0]} fallback={placed().name}>
          {(column) => (
            <Linked row={props.row} column={column()}>
              {placed().name}
            </Linked>
          )}
        </Show>
        <Show when={placed().details}>
          {(details) => <div data-narrow>{details()}</div>}
        </Show>
      </div>
    </div>
  );
}

export function Table(props: {
  list: List;
  rows: ReadonlyArray<Row>;
  order?: Order | undefined;
  hasTotals?: boolean;
  /** A table among others has headings that do not sort. */
  isFixed?: boolean;
}) {
  const isRanked = () => SHAPES[props.list.shape].isRanked;
  const amount = () => amountColumn(props.list);
  const rest = () => props.list.columns.slice(1);
  const marks = (column: Column) => ({
    "data-amount": KINDS[column.kind].isAmount || undefined,
    "data-wide":
      (column !== props.list.columns[0] && column !== amount()) || undefined,
  });

  return (
    <table>
      <thead>
        <tr>
          <Show when={isRanked()}>
            <th scope="col" data-amount>
              Position
            </th>
          </Show>
          <For each={props.list.columns}>
            {(column) => (
              <th
                scope="col"
                aria-sort={
                  props.order?.column === column
                    ? DIRECTIONS[Number(props.order.isDescending)]
                    : undefined
                }
                {...marks(column)}
              >
                <Show
                  when={!isRanked() && props.isFixed !== true}
                  fallback={column.label}
                >
                  <Heading column={column} order={props.order} />
                </Show>
              </th>
            )}
          </For>
        </tr>
      </thead>
      <tbody>
        <For each={props.rows}>
          {(row) => {
            return (
              <tr>
                <Show when={isRanked()}>
                  <td data-amount>{row["position"]}</td>
                </Show>
                <th scope="row">
                  <Name list={props.list} row={row} />
                </th>
                <For each={rest()}>
                  {(column) => (
                    <td {...marks(column)}>
                      <Linked row={row} column={column}>
                        <Cell value={row[column.name]} kind={column.kind} />
                      </Linked>
                    </td>
                  )}
                </For>
              </tr>
            );
          }}
        </For>
      </tbody>
      <Show when={props.hasTotals === true && props.list.totals}>
        {(totals) => (
          <tfoot>
            <For each={totals().columns}>
              {(column) => (
                <tr>
                  <th scope="row">{column.label}</th>
                  <td colspan={rest().length} data-amount>
                    {format(totals().rows[0]?.[column.name], column.kind)}
                  </td>
                </tr>
              )}
            </For>
          </tfoot>
        )}
      </Show>
    </table>
  );
}

export function ListView(props: { list: List }) {
  const [wanted, setWanted] = useSearchParams<Wanted>();
  const text = () => wanted.q ?? "";
  const order = createMemo((): Order | undefined => {
    const isDescending = wanted.sort?.startsWith("-") ?? false;
    const name = isDescending ? wanted.sort?.slice(1) : wanted.sort;
    const column = props.list.columns.find((it) => it.name === name);
    return column && !SHAPES[props.list.shape].isRanked
      ? { column, isDescending }
      : undefined;
  });
  const rows = createMemo(() => {
    const found = search(props.list, props.list.rows, text());
    const current = order();
    return current ? sort(found, current) : found;
  });
  const isWhole = () => !text().trim();

  return (
    <>
      <p>
        <label>
          Search{" "}
          <input
            type="search"
            value={text()}
            onInput={(event) => {
              setWanted({ q: event.currentTarget.value }, { replace: true });
            }}
          />
        </label>
      </p>
      <p>
        <output>
          {isWhole()
            ? `${String(rows().length)} rows`
            : `${String(rows().length)} of ${String(props.list.rows.length)} rows`}
        </output>
      </p>
      <Show when={rows().length}>
        <Table
          list={props.list}
          rows={rows()}
          order={order()}
          hasTotals={isWhole()}
        />
      </Show>
      <Show when={isWhole()}>
        <For each={props.list.notes}>{(note) => <p>{note}</p>}</For>
      </Show>
    </>
  );
}
