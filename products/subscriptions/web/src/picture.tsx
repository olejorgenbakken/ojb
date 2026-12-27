import {
  backdropOf,
  linkOf,
  pictureOf,
  PICTURES,
  picturesOf,
} from "@ojb/tokens/data";
import type { Column, Link, Picture as Shape, Row } from "@ojb/tokens/data";
import { A } from "@solidjs/router";
import { For, Show } from "solid-js";
import type { ParentProps } from "solid-js";

import { hasTone } from "./device";

/** Four in a square, or two beside each other. Never an empty corner. */
function several(row: Row) {
  const all = picturesOf(row);
  return all.slice(0, all.length < 4 ? 2 : 4);
}

/** The name is always beside it, so the picture has no text of its own. */
export function Picture(props: { row: Row; shape: Shape; isFirst?: boolean }) {
  return (
    <span
      data-picture={props.shape}
      data-several={several(props.row).length || undefined}
    >
      <For each={several(props.row)}>
        {(address) => (
          <img src={address} alt="" loading="lazy" decoding="async" />
        )}
      </For>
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

/** What is behind the page about one thing: its colour, and its wide picture
    when it has one. */
export function Behind(props: { row: Row; shape: Shape }) {
  const colour = () =>
    backdropOf(props.row) ?? pictureOf(props.row, props.shape);
  return (
    <>
      <Show when={hasTone() && colour()}>
        {(address) => (
          <span data-tone>
            <img src={address()} alt="" />
          </span>
        )}
      </Show>
      <Show when={backdropOf(props.row)}>
        {(address) => (
          <span data-backdrop>
            <img src={address()} alt="" />
          </span>
        )}
      </Show>
    </>
  );
}

export function pathOf(link: Link) {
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
