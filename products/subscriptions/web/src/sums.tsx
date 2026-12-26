import { format } from "@ojb/tokens/data";
import { For, Show } from "solid-js";

import type { List } from "./list";

/** What a list without pictures comes to. Nothing when it has no sums. */
export function Sums(props: { list: List }) {
  return (
    <Show when={props.list.totals}>
      {(totals) => (
        <dl>
          <For each={totals().columns}>
            {(column) => (
              <div>
                <dt>{column.label}</dt>
                <dd>{format(totals().rows[0]?.[column.name], column.kind)}</dd>
              </div>
            )}
          </For>
        </dl>
      )}
    </Show>
  );
}
