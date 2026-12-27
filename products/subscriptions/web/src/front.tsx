import { linkOf, pictureOf, place } from "@ojb/tokens/data";
import type { Picture as Shape, Row } from "@ojb/tokens/data";
import { A } from "@solidjs/router";
import { For, Show } from "solid-js";

import { createDetail } from "./detail";
import { Icon } from "./icon";
import type { List } from "./list";
import { Behind, Linked, pathOf, Picture } from "./picture";
import type { RecordType } from "./sections";

// The first is as large as four, so these fill two rows of six.
const AT_MOST = 9;

/** The first thing with a page and a picture, which leads the front. */
export function leadOf(list: List, types: ReadonlyArray<RecordType>) {
  const [column] = list.columns;
  const { picture } = list;
  if (!column || !picture) {
    return undefined;
  }
  for (const row of list.rows) {
    const link = linkOf(row, column);
    const type =
      link && "type" in link
        ? types.find(({ name }) => name === link.type)
        : undefined;
    if (link && "id" in link && type && pictureOf(row, picture)) {
      return { row, type, id: link.id, path: pathOf(link), picture };
    }
  }
  return undefined;
}

/** What happened is on the picture, when an icon can say it. The name is in one
    line, so that the pictures in a row end at the same height. */
function Caption(props: { list: List; row: Row }) {
  const placed = () => place(props.list, props.row);
  return (
    <>
      <Show when={placed().caption?.mark}>
        {(mark) => (
          <span data-badge title={mark().label}>
            <Icon name={mark().icon} label={mark().label} />
          </span>
        )}
      </Show>
      <span title={placed().name}>{placed().name}</span>
    </>
  );
}

type Subject = NonNullable<ReturnType<typeof leadOf>>;

/** The list has a small picture of it, which is shown until the page about it
    has answered with the large one. */
function Lead(props: { list: List; of: Subject }) {
  // Read once: another thing is a new component.
  const { type, id, path, picture, row: small } = props.of;
  const live = createDetail(type, id);
  const detail = () => live.value()?.detail;
  const row = (): Row => detail()?.row ?? small;
  const shape = (): Shape => detail()?.picture ?? picture;
  return (
    <li>
      <A href={path}>
        <Picture row={row()} shape={shape()} isFirst />
        <Caption list={props.list} row={small} />
      </A>
    </li>
  );
}

/** What is newest, close together: one large and the rest around it. */
export function Front(props: { list: List; lead: Subject }) {
  const rest = () =>
    props.list.rows
      .filter(({ position }) => position !== props.lead.row["position"])
      .slice(0, AT_MOST - 1);
  return (
    <>
      <Behind row={props.lead.row} shape={props.lead.picture} />
      <ul data-front>
        <Show keyed when={props.lead}>
          {(lead) => <Lead list={props.list} of={lead} />}
        </Show>
        <For each={rest()}>
          {(row) => (
            <li>
              <Show when={props.list.columns[0]}>
                {(column) => (
                  <Linked row={row} column={column()}>
                    <Picture row={row} shape={props.lead.picture} />
                    <Caption list={props.list} row={row} />
                  </Linked>
                )}
              </Show>
            </li>
          )}
        </For>
      </ul>
    </>
  );
}

/** As high as the real one, so that nothing moves when it comes. */
export function PendingFront() {
  return (
    <ul data-front aria-hidden="true">
      <For each={Array.from({ length: AT_MOST })}>
        {() => (
          <li>
            <span data-picture="poster" />
            <span>&nbsp;</span>
          </li>
        )}
      </For>
    </ul>
  );
}
