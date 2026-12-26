import { place } from "@ojb/tokens/data";
import type { Picture as Shape, Row } from "@ojb/tokens/data";
import { For, Show } from "solid-js";

import { Details } from "./details";
import type { List } from "./list";
import { Linked, Picture } from "./picture";

/** Rows as pictures with their names: a few to swipe through, or all in a grid. */
export function Shelf(props: {
  list: List;
  rows: ReadonlyArray<Row>;
  shape: Shape;
  isWhole?: boolean;
}) {
  return (
    <ul
      data-shelf={props.shape}
      data-whole={props.isWhole === true ? "" : undefined}
    >
      <For each={props.rows}>
        {(row) => {
          const { name, caption } = place(props.list, row);
          return (
            <li>
              <Show when={props.list.columns[0]}>
                {(column) => (
                  <Linked row={row} column={column()}>
                    <Picture row={row} shape={props.shape} />
                    {name}
                  </Linked>
                )}
              </Show>
              <Show when={caption}>
                {(detail) => (
                  <small>
                    <Details of={[detail()]} />
                  </small>
                )}
              </Show>
            </li>
          );
        }}
      </For>
    </ul>
  );
}
