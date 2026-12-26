import { sectionIcon } from "@ojb/tokens/data";
import { A, useLocation } from "@solidjs/router";
import { createContext, For, Show, useContext } from "solid-js";
import type { ParentProps } from "solid-js";

import { Icon } from "./icon";
import { createLive, failed, Fetched } from "./live";
import type { Table } from "./live";
import { Pending } from "./pending";
import { supabase } from "./supabase";

/** A section of the site, as the database describes it. */
export type Section = {
  slug: string;
  title: string;
  lists: Array<string>;
  /** What to watch to know that a list has changed. */
  tables: Array<Table>;
};

/** A kind of thing with a page, and what to watch while one is open. */
export type RecordType = { name: string; tables: Array<Table> };

async function fetchSections() {
  const [sections, types] = await Promise.all([
    supabase
      .from("sections")
      .select("slug, title, lists, tables")
      .order("position")
      .overrideTypes<Array<Section>, { merge: false }>(),
    supabase
      .from("record_pages")
      .select("name, tables")
      .overrideTypes<Array<RecordType>, { merge: false }>(),
  ]);
  if (sections.error) {
    return failed("Read sections", sections.error);
  }
  return types.error
    ? failed("Read record_pages", types.error)
    : { sections: sections.data, types: types.data };
}

type Live = ReturnType<
  typeof createLive<{ sections: Array<Section>; types: Array<RecordType> }>
>;

const Context = createContext<Live>();

export function SectionsProvider(props: ParentProps) {
  const live = createLive("sections", ["section_lists"], fetchSections);
  return <Context.Provider value={live}>{props.children}</Context.Provider>;
}

export function useSections() {
  const live = useContext(Context);
  if (!live) {
    throw new Error("useSections is called outside SectionsProvider");
  }
  return live;
}

function slug(title: string) {
  return title.toLowerCase().replaceAll(" ", "-");
}

/** A section with one list is that list. */
export function pathTo({ slug: section, lists }: Section, list: string) {
  return lists.length === 1 ? `/${section}` : `/${section}/${slug(list)}`;
}

/** Every section, and the lists in the one that is open. */
export function SectionLinks(props: { live: Live }) {
  const location = useLocation();
  const isOpen = ({ slug: section, lists }: Section) =>
    lists.length > 1 && location.pathname.startsWith(`/${section}/`);
  return (
    <Fetched
      live={props.live}
      pending={<Pending noun="sections" shape="links" />}
    >
      {(value) => (
        <ul>
          <For each={value().sections}>
            {(section) => (
              <li>
                <A href={`/${section.slug}`} end>
                  <Icon name={sectionIcon(section.slug)} />
                  {section.title}
                </A>
                <Show when={isOpen(section)}>
                  <ul>
                    <For each={section.lists}>
                      {(list) => (
                        <li>
                          <A href={pathTo(section, list)}>{list}</A>
                        </li>
                      )}
                    </For>
                  </ul>
                </Show>
              </li>
            )}
          </For>
        </ul>
      )}
    </Fetched>
  );
}
