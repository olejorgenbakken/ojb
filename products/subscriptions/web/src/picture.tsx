import { linkOf, pictureOf, PICTURES } from "@ojb/tokens/data";
import type { Column, Link, Picture as Shape, Row } from "@ojb/tokens/data";
import { A } from "@solidjs/router";
import { Show } from "solid-js";
import type { ParentProps } from "solid-js";

/** The name is always beside it, so the picture has no text of its own. */
export function Picture(props: { row: Row; shape: Shape; isFirst?: boolean }) {
  return (
    <span data-picture={props.shape}>
      <Show when={pictureOf(props.row, props.shape)}>
        {(address) => (
          <img
            src={address()}
            alt=""
            loading={props.isFirst === true ? "eager" : "lazy"}
            decoding="async"
            width={PICTURES[props.shape].width}
            height={PICTURES[props.shape].height}
          />
        )}
      </Show>
    </span>
  );
}

function pathOf(link: Link) {
  return "address" in link ? link.address : `/record/${link.type}/${link.id}`;
}

/** Plain text when the value leads nowhere. */
export function Linked(props: ParentProps<{ row: Row; column: Column }>) {
  return (
    <Show when={linkOf(props.row, props.column)} fallback={props.children}>
      {(link) => <A href={pathOf(link())}>{props.children}</A>}
    </Show>
  );
}
