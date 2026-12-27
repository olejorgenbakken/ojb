import { listIcon, sectionIcon } from "@ojb/tokens/data";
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

/** Where the app can be. Every other section is a kind of media. */
export const HOME = "home";
export const PROFILES = "profiles";
export const SERVICES_PATH = `/${PROFILES}/services`;
export const SETTINGS_PATH = `/${PROFILES}/settings`;
const PLACES = [
  { slug: HOME, title: "Home", path: "/" },
  { slug: "updates", title: "Updates", path: "/updates" },
  { slug: PROFILES, title: "Profile", path: `/${PROFILES}` },
];

export function isMedia(section: Section) {
  return PLACES.every((place) => place.slug !== section.slug);
}

/** The page of his profiles is about him, so it has a name of its own. */
function nameOf({ slug: name, title }: Section) {
  return PLACES.find((place) => place.slug === name)?.title ?? title;
}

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
  const live = createLive(
    "sections",
    ["section_lists", "settings"],
    fetchSections,
  );
  return <Context.Provider value={live}>{props.children}</Context.Provider>;
}

export function useSections() {
  const live = useContext(Context);
  if (!live) {
    throw new Error("useSections is called outside SectionsProvider");
  }
  return live;
}

export function slug(title: string) {
  return title.toLowerCase().replaceAll(" ", "-");
}

/** A section with one list is that list. */
export function pathTo({ slug: section, lists }: Section, list: string) {
  return lists.length === 1 ? `/${section}` : `/${section}/${slug(list)}`;
}

/** Known without asking the database, so there is always a way around. */
export function PlaceLinks() {
  return (
    <ul>
      <For each={PLACES}>
        {(place) => (
          <li>
            <A href={place.path} end>
              <Icon name={sectionIcon(place.slug)} />
              {place.title}
            </A>
          </li>
        )}
      </For>
    </ul>
  );
}

/** Says when the sections could not be read. The pages have nothing to say about
    it. */
export function SectionsError(props: { live: Live }) {
  return (
    <Fetched live={props.live} pending={undefined}>
      {() => undefined}
    </Fetched>
  );
}

function isIn({ slug: section }: Pick<Section, "slug">, pathname: string) {
  return `${pathname}/`.startsWith(`/${section}/`);
}

/** Every kind of media, with the one that is open marked. */
export function MediaLinks(props: { live: Live }) {
  const location = useLocation();
  return (
    <div data-media>
      <p id="media">Media</p>
      <Show
        when={props.live.value()}
        fallback={
          <Show when={!props.live.error()}>
            <Pending noun="sections" shape="links" />
          </Show>
        }
      >
        {(value) => (
          <ul aria-labelledby="media">
            <For each={value().sections.filter((section) => isMedia(section))}>
              {(section) => (
                <li
                  data-open={isIn(section, location.pathname) ? "" : undefined}
                >
                  <A href={`/${section.slug}`} end>
                    <Icon name={sectionIcon(section.slug)} />
                    {section.title}
                  </A>
                </li>
              )}
            </For>
          </ul>
        )}
      </Show>
    </div>
  );
}

/** The place that is open, or the way back to it from a list. A page about one
    thing belongs to no section, so there it is the way home. */
export function Here(props: { live: Live }) {
  const location = useLocation();
  const here = () =>
    [
      ...PLACES,
      ...(props.live.value()?.sections ?? []).map(({ slug: name, title }) => ({
        slug: name,
        title,
        path: `/${name}`,
      })),
    ].find((place) => isIn(place, location.pathname)) ?? PLACES[0];
  return (
    <Show when={here()}>
      {(place) => (
        <A href={place().path} end>
          <Icon name={sectionIcon(place().slug)} />
          {place().title}
        </A>
      )}
    </Show>
  );
}

/** The section that is open, when it has lists to choose between. */
function useOpen(live: Live) {
  const location = useLocation();
  return () =>
    live
      .value()
      ?.sections.find(
        (section) =>
          section.lists.length > 1 && isIn(section, location.pathname),
      );
}

/** The lists in the section that is open. One list is the section itself. */
export function ListLinks(props: { live: Live }) {
  const open = useOpen(props.live);
  return (
    <Show when={open()}>
      {(section) => (
        <ul data-lists aria-label={nameOf(section())}>
          <li>
            <A href={`/${section().slug}`} end>
              <Icon name={sectionIcon(section().slug)} />
              {nameOf(section())}
            </A>
          </li>
          <For each={section().lists}>
            {(list) => (
              <li>
                <A href={pathTo(section(), list)}>
                  <Icon name={listIcon(list)} />
                  {list}
                </A>
              </li>
            )}
          </For>
          <Show when={section().slug === PROFILES}>
            <li>
              <A href={SERVICES_PATH}>
                <Icon name="plug" />
                Services
              </A>
            </li>
            <li>
              <A href={SETTINGS_PATH}>
                <Icon name="settings" />
                Settings
              </A>
            </li>
          </Show>
        </ul>
      )}
    </Show>
  );
}
