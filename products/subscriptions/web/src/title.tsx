import { createEffect } from "solid-js";

/** The heading of a page, which is also its name in the browser. */
export function Title(props: { children: string }) {
  createEffect(() => {
    document.querySelector("title")?.replaceChildren(props.children);
  });
  return <h1>{props.children}</h1>;
}
