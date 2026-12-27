import { lookOf, place, SHAPES, shareOf } from "@ojb/tokens/data";
import type { Picture as Shape, Row } from "@ojb/tokens/data";
import { createSignal, For, onCleanup, onMount, Show } from "solid-js";

import { Details } from "./details";
import { IconButton } from "./icon";
import type { List } from "./list";
import { Linked, Picture } from "./picture";
import { Ring } from "./ring";

/** For a pointer without a wheel that goes sideways. Not there when everything
    is on the screen. */
function Pages(props: { of: HTMLUListElement }) {
  const [room, setRoom] = createSignal({ before: false, after: false });
  onMount(() => {
    const { of: shelf } = props;
    const measure = () => {
      const end = shelf.scrollWidth - shelf.clientWidth;
      // Half a pixel is rounding, not more to see.
      setRoom({
        before: shelf.scrollLeft > 1,
        after: shelf.scrollLeft < end - 1,
      });
    };
    const observer = new ResizeObserver(measure);
    observer.observe(shelf);
    shelf.addEventListener("scroll", measure, { passive: true });
    onCleanup(() => {
      observer.disconnect();
      shelf.removeEventListener("scroll", measure);
    });
  });
  const turn = (direction: 1 | -1) => {
    props.of.scrollBy({ left: direction * props.of.clientWidth * 0.8 });
  };

  return (
    <Show when={room().before || room().after}>
      <span data-pages>
        <IconButton
          name="chevron-left"
          label="Previous"
          isDisabled={!room().before}
          onClick={() => {
            turn(-1);
          }}
        />
        <IconButton
          name="chevron-right"
          label="Next"
          isDisabled={!room().after}
          onClick={() => {
            turn(1);
          }}
        />
      </span>
    </Show>
  );
}

/** Rows as pictures with their names: one row to scroll, or a grid. */
export function Shelf(props: {
  list: List;
  rows: ReadonlyArray<Row>;
  shape: Shape;
  isWhole?: boolean;
}) {
  const [shelf, setShelf] = createSignal<HTMLUListElement>();
  return (
    <>
      <Show when={!props.isWhole && shelf()}>
        {(element) => <Pages of={element()} />}
      </Show>
      <ul
        ref={setShelf}
        data-shelf={props.shape}
        data-look={lookOf(props.list.title)}
        data-ranked={SHAPES[props.list.shape].isRanked ? "" : undefined}
        data-whole={props.isWhole === true ? "" : undefined}
      >
        <For each={props.rows}>
          {(row) => {
            const { name, caption } = place(props.list, row);
            const share = shareOf(props.list, row);
            return (
              <li>
                <Show when={props.list.columns[0]}>
                  {(column) => (
                    <Linked row={row} column={column()}>
                      <Picture row={row} shape={props.shape} />
                      <Show when={share !== undefined}>
                        <Ring
                          share={share ?? 0}
                          label={`${String(share)} percent`}
                        />
                      </Show>
                      <Show when={SHAPES[props.list.shape].isRanked}>
                        <span data-position>{String(row["position"])}</span>
                      </Show>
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
    </>
  );
}
