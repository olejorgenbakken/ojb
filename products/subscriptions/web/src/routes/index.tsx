import { For, Show } from "solid-js";

import { Pending } from "../pending";
import { HOME, isMedia, useSections } from "../sections";
import { SectionShelf } from "../shelves";
import { Title } from "../title";

/** What is new, and one shelf for each kind of media. */
export default function Home() {
  const live = useSections();

  return (
    <>
      <Title>Home</Title>
      <Show
        when={live.value()}
        fallback={
          <Show when={!live.error()}>
            <Pending noun="sections" shape="square" />
          </Show>
        }
      >
        {(value) => (
          <>
            <Show when={value().sections.find(({ slug }) => slug === HOME)}>
              {(section) => <SectionShelf section={section()} />}
            </Show>
            <For each={value().sections.filter((section) => isMedia(section))}>
              {(section) => <SectionShelf section={section} isLink />}
            </For>
          </>
        )}
      </Show>
    </>
  );
}
