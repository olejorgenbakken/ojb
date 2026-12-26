import { place } from "@ojb/tokens/data";
import { A } from "@solidjs/router";
import { createSignal, For, Show } from "solid-js";

import { isList } from "../list";
import type { List } from "../list";
import { createLive, failed, Fetched } from "../live";
import { Linked, Picture } from "../picture";
import { pathTo, useSections } from "../sections";
import type { Section } from "../sections";
import { Sums } from "../sums";
import { describe, supabase } from "../supabase";
import { Title } from "../title";

/** The first things in a list. All of it is behind the heading. */
function Shelf(props: { list: List }) {
  return (
    <Show when={props.list.picture} fallback={<Sums list={props.list} />}>
      {(shape) => (
        <ul data-shelf={shape()}>
          <For each={props.list.rows}>
            {(row) => {
              const { name, caption } = place(props.list, row);
              return (
                <li>
                  <Show when={props.list.columns[0]}>
                    {(column) => (
                      <Linked row={row} column={column()}>
                        <Picture row={row} shape={shape()} />
                        {name}
                      </Linked>
                    )}
                  </Show>
                  <Show when={caption}>
                    <small>{caption}</small>
                  </Show>
                </li>
              );
            }}
          </For>
        </ul>
      )}
    </Show>
  );
}

function onlyLists(values: ReadonlyArray<unknown>) {
  return values.filter((value) => isList(value));
}

function Shelves(props: { section: Section }) {
  // Read once: a section that changes is a new component.
  const { section } = props;
  const live = createLive(section.tables, async () => {
    const { data, error } = await supabase.rpc("read_shelves", {
      section_slug: section.slug,
    });
    return error
      ? failed(`Read ${section.title}`, error)
      : { lists: Array.isArray(data) ? onlyLists(data) : [] };
  });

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
      <Fetched live={live} noun={section.title.toLowerCase()}>
        {(value) => (
          <For each={value().lists}>
            {(list) => (
              <>
                <Show when={section.lists.length > 1}>
                  <h3>
                    <A href={pathTo(section, list.title)}>{list.title}</A>
                  </h3>
                </Show>
                <Shelf list={list} />
              </>
            )}
          </For>
        )}
      </Fetched>
    </section>
  );
}

export default function Home() {
  const [error, setError] = createSignal<string>();
  const live = useSections();

  async function signOut() {
    const { error: failure } = await supabase.auth.signOut({ scope: "local" });
    if (failure) {
      setError(describe("Sign-out", failure));
    }
  }

  return (
    <>
      <Title>Overview</Title>
      <Fetched live={live} noun="sections">
        {(value) => (
          <For each={value().sections}>
            {(section) => <Shelves section={section} />}
          </For>
        )}
      </Fetched>
      <Show when={error()}>{(message) => <p role="alert">{message()}</p>}</Show>
      <p>
        <button type="button" onClick={() => void signOut()}>
          Sign out
        </button>
      </p>
    </>
  );
}
