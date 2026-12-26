import { A } from "@solidjs/router";
import { For, Show } from "solid-js";

import { isList } from "../list";
import { createLive, failed, Fetched } from "../live";
import { Pending } from "../pending";
import { pathTo, useSections } from "../sections";
import type { Section } from "../sections";
import { Shelf } from "../shelf";
import { SignOut } from "../sign-out";
import { Sums } from "../sums";
import { supabase } from "../supabase";
import { Title } from "../title";

function onlyLists(values: ReadonlyArray<unknown>) {
  return values.filter((value) => isList(value));
}

function Shelves(props: { section: Section }) {
  // Read once: a section that changes is a new component.
  const { section } = props;
  const live = createLive(
    `shelves/${section.slug}`,
    section.tables,
    async () => {
      const { data, error } = await supabase.rpc("read_shelves", {
        section_slug: section.slug,
      });
      return error
        ? failed(`Read ${section.title}`, error)
        : { lists: Array.isArray(data) ? onlyLists(data) : [] };
    },
  );

  return (
    <section>
      <Show
        when={section.lists.length > 1}
        fallback={
          <h2>
            <A href={`/${section.slug}`}>{section.title}</A>
          </h2>
        }
      >
        <h2>{section.title}</h2>
      </Show>
      <Fetched
        live={live}
        pending={<Pending noun={section.title.toLowerCase()} shape="square" />}
      >
        {(value) => (
          <For each={value().lists}>
            {(list) => (
              <>
                <Show when={section.lists.length > 1}>
                  <h3>
                    <A href={pathTo(section, list.title)}>{list.title}</A>
                  </h3>
                </Show>
                <Show when={list.picture} fallback={<Sums list={list} />}>
                  {(shape) => (
                    <Shelf list={list} rows={list.rows} shape={shape()} />
                  )}
                </Show>
              </>
            )}
          </For>
        )}
      </Fetched>
    </section>
  );
}

export default function Home() {
  const live = useSections();

  return (
    <>
      <Title>Overview</Title>
      <Fetched live={live} pending={<Pending noun="sections" shape="square" />}>
        {(value) => (
          <For each={value().sections}>
            {(section) => <Shelves section={section} />}
          </For>
        )}
      </Fetched>
      <SignOut />
    </>
  );
}
