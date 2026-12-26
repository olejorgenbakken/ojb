import type { Detail } from "@ojb/tokens/data";
import { For, Show } from "solid-js";

import { Icon } from "./icon";

/** What is known about a row, in one line. */
export function Details(props: { of: ReadonlyArray<Detail> }) {
  // An icon is separator enough.
  const separator = (index: number) =>
    index === 0
      ? ""
      : props.of[index - 1]?.mark || props.of[index]?.mark
        ? " "
        : ", ";
  return (
    <For each={props.of}>
      {({ text, mark }, index) => (
        <>
          {separator(index())}
          <span data-mark={mark?.icon} title={mark?.label}>
            <Show when={mark}>
              {(it) => (
                <>
                  <Icon name={it().icon} label={it().label} />
                  {text && " "}
                </>
              )}
            </Show>
            {text}
          </span>
        </>
      )}
    </For>
  );
}
