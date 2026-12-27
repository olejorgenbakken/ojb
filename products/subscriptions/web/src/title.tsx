import { createEffect } from "solid-js";

/** The heading of a page, which is also its name in the browser unless the page
    has another there. */
export function Title(props: { children: string; page?: string }) {
  createEffect(() => {
    document
      .querySelector("title")
      ?.replaceChildren(props.page ?? props.children);
  });
  return <h1>{props.children}</h1>;
}
