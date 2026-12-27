import {
  amountColumn,
  days,
  format,
  KINDS,
  lookOf,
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
} from "@ojb/tokens/data";
import { useLocation, useSearchParams } from "@solidjs/router";
import { createMemo, For, Show } from "solid-js";
import type { ParentProps } from "solid-js";

import { Details } from "./details";
import { Icon } from "./icon";
import { Pending } from "./pending";
import { Linked, Picture } from "./picture";
import { Ring } from "./ring";
import { Shelf } from "./shelf";
import { Sums } from "./sums";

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
export type Wanted = {
  q?: string;
  sort?: string;
  choice?: string;
  view?: string;
};

const DIRECTIONS = ["ascending", "descending"] as const;

/** This page with one thing changed. */
function useAddress() {
  const location = useLocation();
  return (name: keyof Wanted, value: string) => {
    const query = new URLSearchParams(location.search);
    query.set(name, value);
    return `${location.pathname}?${query.toString()}`;
  };
}

function Heading(props: { column: Column; order: Order | undefined }) {
  const address = useAddress();
  const order = () =>
    props.order?.column === props.column ? props.order : undefined;
  const href = () => {
    const isAscending = order()?.isDescending === false;
    return address("sort", `${isAscending ? "-" : ""}${props.column.name}`);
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
            <Icon name={current().isDescending ? "arrow-down" : "arrow-up"} />
          </>
        )}
      </Show>
    </>
  );
}

export function Cell(props: { value: Row[string] | undefined; kind: Kind }) {
  const text = () => format(props.value, props.kind);
  if (props.kind === "percent" && typeof props.value === "number") {
    return (
      <>
        {text()} <Ring share={props.value} />
      </>
    );
  }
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
        <Show when={placed().details.length}>
          <div data-narrow>
            <Details of={placed().details} />
          </div>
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
  /** The date is the heading of its rows, until they are sorted another way. */
  const isDiary = () =>
    lookOf(props.list.title) === "diary" && props.order === undefined;
  const columns = () =>
    isDiary()
      ? props.list.columns.filter(({ kind }) => kind !== "date")
      : props.list.columns;
  const rest = () => columns().slice(1);
  const groups = () =>
    isDiary() ? days(props.list, props.rows) : [{ day: "", rows: props.rows }];
  const marks = (column: Column) => ({
    "data-amount": KINDS[column.kind].isAmount || undefined,
    "data-wide":
      (column !== props.list.columns[0] && column !== amount()) || undefined,
  });

  return (
    <table data-look={lookOf(props.list.title)}>
      <thead>
        <tr>
          <Show when={isRanked()}>
            <th scope="col" data-amount>
              Position
            </th>
          </Show>
          <For each={columns()}>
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
      <For each={groups()}>
        {(group) => (
          <tbody>
            <Show when={group.day}>
              <tr data-day>
                <th scope="rowgroup" colspan={columns().length}>
                  {group.day}
                </th>
              </tr>
            </Show>
            <For each={group.rows}>
              {(row) => {
                return (
                  <tr>
                    <Show when={isRanked()}>
                      <td data-position>{String(row["position"])}</td>
                    </Show>
                    <th scope="row">
                      <Name
                        list={{ ...props.list, columns: columns() }}
                        row={row}
                      />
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
        )}
      </For>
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

/** What changes the list, in one row under its title. */
function Controls(props: ParentProps<{ list: List; isPictures: boolean }>) {
  const [wanted, setWanted] = useSearchParams<Wanted>();
  const address = useAddress();
  const views = () =>
    [
      { name: "list", icon: "list", label: "List", isShown: !props.isPictures },
      {
        name: "pictures",
        icon: "layout-grid",
        label: "Pictures",
        isShown: props.isPictures,
      },
    ] as const;

  return (
    <search>
      <label title="Search">
        <Icon name="search" />{" "}
        <input
          aria-label="Search"
          type="search"
          placeholder="Search"
          value={wanted.q ?? ""}
          onInput={(event) => {
            setWanted({ q: event.currentTarget.value }, { replace: true });
          }}
        />
      </label>
      <Show when={props.list.choice}>
        {(choice) => (
          <label title={choice().label}>
            <Icon name="list-filter" />{" "}
            <select
              aria-label={choice().label}
              onChange={(event) => {
                setWanted({ choice: event.currentTarget.value });
              }}
            >
              <For each={choice().options}>
                {(option) => (
                  <option
                    value={option.value}
                    selected={
                      option.value === (wanted.choice ?? choice().value)
                    }
                  >
                    {option.label}
                  </option>
                )}
              </For>
            </select>
            <Icon name="chevron-down" />
          </label>
        )}
      </Show>
      {/* Pictures have no headings to sort by. */}
      <Show when={props.isPictures && !SHAPES[props.list.shape].isRanked}>
        <label title="Sort by">
          <Icon name="arrow-up-down" />{" "}
          <select
            aria-label="Sort by"
            onChange={(event) => {
              setWanted({ sort: event.currentTarget.value });
            }}
          >
            <option value="">Default</option>
            <For each={props.list.columns}>
              {(column) => (
                <For each={["", "-"]}>
                  {(sign) => (
                    <option
                      value={sign + column.name}
                      selected={wanted.sort === sign + column.name}
                    >
                      {column.label}, {DIRECTIONS[Number(sign === "-")]}
                    </option>
                  )}
                </For>
              )}
            </For>
          </select>
        </label>
      </Show>
      {props.children}
      <Show when={props.list.picture}>
        <span data-views>
          <For each={views()}>
            {(view) => (
              <a
                href={address("view", view.name)}
                aria-current={view.isShown ? "true" : undefined}
                aria-label={view.label}
                title={view.label}
                noScroll
              >
                <Icon name={view.icon} />
              </a>
            )}
          </For>
        </span>
      </Show>
    </search>
  );
}

export function ListView(props: {
  list: List;
  /** False for the answer to an earlier choice. Its rows are not shown. */
  isCurrent: boolean;
  isPending: boolean;
}) {
  const [wanted] = useSearchParams<Wanted>();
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
  const pictures = () =>
    wanted.view === "pictures" ? props.list.picture : null;

  return (
    <>
      <Controls list={props.list} isPictures={pictures() !== null}>
        <Show when={props.isCurrent}>
          <output>
            {isWhole()
              ? `${String(rows().length)} rows`
              : `${String(rows().length)} of ${String(props.list.rows.length)} rows`}
          </output>
        </Show>
      </Controls>
      <Show when={props.isPending}>
        <Pending noun="rows" shape={pictures() ?? "rows"} />
      </Show>
      <Show when={props.isCurrent}>
        <Show when={rows().length}>
          <Show
            when={pictures()}
            fallback={
              <Table
                list={props.list}
                rows={rows()}
                order={order()}
                hasTotals={isWhole()}
              />
            }
          >
            {(shape) => (
              <>
                <Shelf
                  list={props.list}
                  rows={rows()}
                  shape={shape()}
                  isWhole
                />
                <Show when={isWhole()}>
                  <Sums list={props.list} />
                </Show>
              </>
            )}
          </Show>
        </Show>
        <Show when={isWhole()}>
          <For each={props.list.notes}>{(note) => <p>{note}</p>}</For>
        </Show>
      </Show>
    </>
  );
}
