import { useBeforeLeave } from "@solidjs/router";
import { createSignal } from "solid-js";

/** The picture that was pressed, and what the page it leads to is about. */
type Thing = { path: string; name: string; address: string; shape: string };

// A page that takes longer is shown as it comes.
const AT_MOST = 500;

const [thing, setThing] = createSignal<Thing>();
let onArrival: (() => void) | undefined;

/** What is known about the page that is opening, before it has been read. */
export function arriving(path: string) {
  const current = thing();
  return current?.path === path ? current : undefined;
}

/** The page has its picture in place, so it can be moved to. */
export function arrive() {
  onArrival?.();
}

function pressed(path: string) {
  return [...document.querySelectorAll<HTMLAnchorElement>("main a")].find(
    (link) =>
      link.getAttribute("href") === path && link.matches(":hover, :focus"),
  );
}

/** Lets a picture in a list move to its place on the page about it. */
export function useGlide() {
  useBeforeLeave((leaving) => {
    const path = String(leaving.to);
    const link = pressed(path);
    const image = link
      ?.closest("li, tr")
      ?.querySelector<HTMLImageElement>("[data-picture] img");
    if (!link || !image?.complete || !path.startsWith("/record/")) {
      return;
    }
    setThing({
      path,
      name: link.textContent.trim(),
      address: image.src,
      shape: image.parentElement?.dataset["picture"] ?? "square",
    });
    if (
      !("startViewTransition" in document) ||
      matchMedia("(prefers-reduced-motion: reduce)").matches
    ) {
      return;
    }

    leaving.preventDefault();
    image.dataset["moving"] = "";
    document.startViewTransition(async () => {
      delete image.dataset["moving"];
      const { promise, resolve } = Promise.withResolvers<void>();
      onArrival = resolve;
      setTimeout(resolve, AT_MOST);
      leaving.retry(true);
      await promise;
      onArrival = undefined;
    });
  });
}
