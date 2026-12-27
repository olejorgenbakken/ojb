import type { Picture } from "@ojb/tokens/data";
import { For } from "solid-js";

type Shape = "rows" | "facts" | "lines" | "links" | "strip" | Picture;

const COUNTS = { rows: 12, facts: 5, lines: 4, links: 8, strip: 8 };

function isPicture(shape: Shape): shape is Picture {
  return !(shape in COUNTS);
}

/** Still shapes where something will be. The label says the same in words. */
export function Pending(props: { noun: string; shape: Shape }) {
  const count = () => (isPicture(props.shape) ? 6 : COUNTS[props.shape]);
  return (
    <ul
      aria-label={`Fetched 0 ${props.noun}`}
      data-pending={isPicture(props.shape) ? "pictures" : props.shape}
      data-shelf={isPicture(props.shape) ? props.shape : undefined}
    >
      <For each={Array.from({ length: count() })}>
        {() => (
          <li aria-hidden="true">
            <span
              data-picture={isPicture(props.shape) ? props.shape : undefined}
            />
          </li>
        )}
      </For>
    </ul>
  );
}
