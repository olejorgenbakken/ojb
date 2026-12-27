import {
  Navigate,
  useLocation,
  useParams,
  useSearchParams,
} from "@solidjs/router";
import { createMemo, Match, Show, Switch } from "solid-js";

import { isList, ListView } from "../../list";
import type { List, Wanted } from "../../list";
import { createLive, failed, Fetched } from "../../live";
import { Pending } from "../../pending";
import { NotFound } from "../../not-found";
import { HOME, pathTo, PROFILES, useSections } from "../../sections";
import type { Section } from "../../sections";
import { SectionShelves } from "../../shelves";
import { ServicesShelf } from "../../services";
import { supabase } from "../../supabase";
import { Title } from "../../title";
import { You } from "../../you";

/** The shape is not known yet, only whether pictures were asked for. */
function PendingList() {
  const [wanted] = useSearchParams<Wanted>();
  return (
    <Pending
      noun="rows"
      shape={wanted.view === "pictures" ? "square" : "rows"}
    />
  );
}

function ListPage(props: { section: Section; title: string }) {
  const [wanted] = useSearchParams<Wanted>();
  // Read once: a section that changes is a new component.
  const { section, title } = props;
  const live = createLive(
    `list/${section.slug}/${title}`,
    section.tables,
    async () => {
      const { data, error } = await supabase.rpc("read_list", {
        section_slug: section.slug,
        list_title: title,
        ...(wanted.choice === undefined ? null : { chosen: wanted.choice }),
      });
      return error
        ? failed(`Read ${title}`, error)
        : { list: isList(data) ? data : null };
    },
    () => wanted.choice ?? "default",
  );
  // An answer to an earlier choice is not shown under the new one.
  const isCurrent = ({ choice }: List) =>
    !choice ||
    choice.value === (wanted.choice ?? choice.options[0]?.value ?? "");

  return (
    <>
      <Title>{title}</Title>
      <Fetched live={live} pending={<PendingList />}>
        {(value) => (
          <Show when={value().list} fallback={<p>No rows</p>}>
            {(list) => (
              <ListView
                list={list()}
                isPending={!isCurrent(list()) && live.isLoading()}
                isCurrent={isCurrent(list())}
              />
            )}
          </Show>
        )}
      </Fetched>
    </>
  );
}

/** Any section or list the database describes. */
export default function Page() {
  const params = useParams<{ section: string; list?: string }>();
  const location = useLocation();
  const live = useSections();
  const section = createMemo(
    () => live.value()?.sections.find(({ slug }) => slug === params.section),
    undefined,
    // A read that brings the same answer must not start the page over.
    { equals: (a, b) => JSON.stringify(a) === JSON.stringify(b) },
  );

  return (
    <Show
      keyed
      when={section()}
      fallback={
        <Show
          when={live.value()}
          fallback={
            <Show when={!live.error()}>
              <PendingList />
            </Show>
          }
        >
          <NotFound />
        </Show>
      }
    >
      {(found) => {
        const title = () =>
          found.lists.find((list) => pathTo(found, list) === location.pathname);
        return (
          <Switch fallback={<NotFound />}>
            <Match when={found.slug === HOME}>
              <Navigate href="/" />
            </Match>
            <Match keyed when={title()}>
              {(list) => <ListPage section={found} title={list} />}
            </Match>
            <Match when={params.list === undefined}>
              <Title>{found.title}</Title>
              <Show when={found.slug === PROFILES}>
                <You />
                <ServicesShelf />
              </Show>
              <SectionShelves section={found} />
            </Match>
          </Switch>
        );
      }}
    </Show>
  );
}
