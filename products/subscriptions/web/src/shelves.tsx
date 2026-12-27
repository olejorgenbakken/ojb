import { listIcon, sectionIcon } from "@ojb/tokens/data";
import { A } from "@solidjs/router";
import { createMemo, For, Match, Show, Switch } from "solid-js";

import { Front, leadOf, PendingFront } from "./front";
import { Icon } from "./icon";
import { isList, Table } from "./list";
import type { List } from "./list";
import { createLive, failed, Fetched } from "./live";
import { Pending } from "./pending";
import { pathTo } from "./sections";
import type { RecordType, Section } from "./sections";
import { Shelf } from "./shelf";
import { Sums } from "./sums";
import { supabase } from "./supabase";

const AT_MOST = 12;

function onlyLists(values: ReadonlyArray<unknown>) {
  return values.filter((value) => isList(value));
}

/** The start of a list: its pictures, or its sums, or its first rows. */
function Start(props: { list: List }) {
  return (
    <Switch
      fallback={<Table list={props.list} rows={props.list.rows} isFixed />}
    >
      <Match when={props.list.picture}>
        {(shape) => (
          <Shelf list={props.list} rows={props.list.rows} shape={shape()} />
        )}
      </Match>
      <Match when={props.list.totals}>
        <Sums list={props.list} />
      </Match>
    </Switch>
  );
}

function createFirst(section: Section) {
  const [first = ""] = section.lists;
  return createLive(`first/${section.slug}`, section.tables, async () => {
    const { data, error } = await supabase.rpc("read_list", {
      section_slug: section.slug,
      list_title: first,
      at_most: AT_MOST,
    });
    const list: List | null = isList(data) ? data : null;
    return error ? failed(`Read ${section.title}`, error) : { list };
  });
}

/** What is newest, first on the front page. */
export function Newest(props: {
  section: Section;
  types: ReadonlyArray<RecordType>;
}) {
  // Read once: a section that changes is a new component.
  const live = createFirst(props.section);
  const list = () => live.value()?.list;
  const lead = createMemo(
    () => {
      const value = list();
      return value ? leadOf(value, props.types) : undefined;
    },
    undefined,
    { equals: (a, b) => JSON.stringify(a) === JSON.stringify(b) },
  );
  const [title = ""] = props.section.lists;
  return (
    <section>
      <h2>
        <Icon name={listIcon(title)} /> {title}
      </h2>
      <Fetched live={live} pending={<PendingFront />}>
        {(value) => (
          <Show when={value().list} fallback={<p>No rows</p>}>
            {(newest) => (
              <Show when={lead()} fallback={<Start list={newest()} />}>
                {(first) => <Front list={newest()} lead={first()} />}
              </Show>
            )}
          </Show>
        )}
      </Fetched>
    </section>
  );
}

/** The first list in a section, which stands for all of it on the front page. */
export function SectionShelf(props: { section: Section }) {
  // Read once: a section that changes is a new component.
  const { section } = props;
  const live = createFirst(section);

  return (
    <section>
      <h2>
        <A href={`/${section.slug}`}>
          <Icon name={sectionIcon(section.slug)} /> {section.title}{" "}
          <Icon name="chevron-right" />
        </A>
      </h2>
      <Fetched
        live={live}
        pending={<Pending noun={section.title.toLowerCase()} shape="square" />}
      >
        {(value) => (
          <Show when={value().list} fallback={<p>No rows</p>}>
            {(list) => <Start list={list()} />}
          </Show>
        )}
      </Fetched>
    </section>
  );
}

/** Every list in a section, each leading to the whole of it. */
export function SectionShelves(props: { section: Section }) {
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
    <Fetched
      live={live}
      pending={<Pending noun={section.title.toLowerCase()} shape="square" />}
    >
      {(value) => (
        <For each={value().lists}>
          {(list) => (
            <section>
              <h2>
                <A href={pathTo(section, list.title)}>
                  <Icon name={listIcon(list.title)} /> {list.title}{" "}
                  <Icon name="chevron-right" />
                </A>
              </h2>
              <Start list={list} />
            </section>
          )}
        </For>
      )}
    </Fetched>
  );
}
