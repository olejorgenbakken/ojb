import {
  Navigate,
  useLocation,
  useParams,
  useSearchParams,
} from "@solidjs/router";
import { createMemo, For, Match, Show, Switch } from "solid-js";

import { isList, ListView } from "../../list";
import type { List, Wanted } from "../../list";
import { createLive, failed, Fetched } from "../../live";
import { pathTo, useSections } from "../../sections";
import type { Section } from "../../sections";
import { supabase } from "../../supabase";
import { Title } from "../../title";

function ListPage(props: { section: Section; title: string }) {
  const [wanted, setWanted] = useSearchParams<Wanted>();
  // Read once: a section that changes is a new component.
  const { section, title } = props;
  const live = createLive(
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
      <Fetched live={live} noun="rows">
        {(value) => (
          <Show when={value().list} fallback={<p>No rows</p>}>
            {(list) => (
              <>
                <Show when={list().choice}>
                  {(choice) => (
                    <p>
                      <label>
                        {choice().label}{" "}
                        <select
                          onChange={(event) => {
                            setWanted({ choice: event.currentTarget.value });
                          }}
                        >
                          <For each={choice().options}>
                            {(option) => (
                              <option
                                value={option.value}
                                selected={
                                  option.value ===
                                  (wanted.choice ?? choice().value)
                                }
                              >
                                {option.label}
                              </option>
                            )}
                          </For>
                        </select>
                      </label>
                    </p>
                  )}
                </Show>
                <Switch>
                  <Match when={isCurrent(list())}>
                    <ListView list={list()} />
                  </Match>
                  <Match when={live.result.loading}>
                    <p>Fetched 0 rows</p>
                  </Match>
                </Switch>
              </>
            )}
          </Show>
        )}
      </Fetched>
    </>
  );
}

/** Any list the database describes. */
export default function Page() {
  const params = useParams<{ section: string; list?: string }>();
  const location = useLocation();
  const live = useSections();
  const section = createMemo(
    () =>
      live.result.latest?.value?.sections.find(
        ({ slug }) => slug === params.section,
      ),
    undefined,
    // A read that brings the same answer must not start the page over.
    { equals: (a, b) => JSON.stringify(a) === JSON.stringify(b) },
  );

  return (
    <Show
      keyed
      when={section()}
      fallback={
        <Show when={live.result.latest?.value}>
          <NotFound path={location.pathname} />
        </Show>
      }
    >
      {(found) => {
        const title = () =>
          found.lists.find((list) => pathTo(found, list) === location.pathname);
        const first = found.lists[0];
        return (
          <Show
            keyed
            when={title()}
            fallback={
              params.list !== undefined || first === undefined ? (
                <NotFound path={location.pathname} />
              ) : (
                <Navigate href={pathTo(found, first)} />
              )
            }
          >
            {(list) => <ListPage section={found} title={list} />}
          </Show>
        );
      }}
    </Show>
  );
}

function NotFound(props: { path: string }) {
  return (
    <>
      <Title>Not found</Title>
      <p>Nothing is at {props.path}</p>
    </>
  );
}
