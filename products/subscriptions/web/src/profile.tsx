import {
  format,
  listIcon,
  place,
  sectionIcon,
  shareOf,
} from "@ojb/tokens/data";
import type { Row } from "@ojb/tokens/data";
import { A } from "@solidjs/router";
import { createMemo, For, Show } from "solid-js";

import { Details } from "./details";
import { Icon } from "./icon";
import type { List } from "./list";
import { Alert, Fetched } from "./live";
import { Pending } from "./pending";
import { Linked } from "./picture";
import { Ring } from "./ring";
import { pathTo, SERVICES_PATH, SETTINGS_PATH, useSections } from "./sections";
import type { Section } from "./sections";
import { createServices, needsHim } from "./services";
import { createShelves, Strip } from "./shelves";
import { You } from "./you";

/** Said only when there is something for him to do. */
function Needs() {
  const live = createServices();
  const count = () =>
    (live.value()?.services ?? []).filter((service) => needsHim(service))
      .length;
  return (
    <>
      <Show when={live.error()}>{(error) => <Alert>{error()}</Alert>}</Show>
      <Show when={count() > 0}>
        <A href={SERVICES_PATH} data-needs>
          <Icon name="plug" />
          <span>
            {count() === 1
              ? "1 service needs you"
              : `${String(count())} services need you`}
          </span>
          <Icon name="chevron-right" />
        </A>
      </Show>
    </>
  );
}

/** The section what is counted belongs to: `music/tracks` is in music. */
function sectionOf(row: Row) {
  const link = row["section_link"];
  return typeof link === "string" ? link.split("/")[0] : undefined;
}

function countIn({ columns: [name, amount] }: List, row: Row) {
  return name && amount
    ? `${format(row[amount.name], amount.kind)} ${format(row[name.name], name.kind).toLowerCase()}`
    : "";
}

/** How much he has of one kind of media, over the pictures of it. */
function Medium(props: { section: Section; list: List }) {
  // Read once: a section that changes is a new component.
  const { section } = props;
  const counts = () =>
    props.list.rows.filter((row) => sectionOf(row) === section.slug);
  return (
    <section>
      <header>
        <h2>
          <A href={`/${section.slug}`}>
            <Icon name={sectionIcon(section.slug)} /> {section.title}
          </A>
        </h2>
        <p>
          <For each={counts()}>
            {(row, index) => {
              const path = String(row["section_link"]);
              return (
                <>
                  {index() > 0 && ", "}
                  <Show
                    when={path !== section.slug}
                    fallback={countIn(props.list, row)}
                  >
                    <A href={`/${path}`}>{countIn(props.list, row)}</A>
                  </Show>
                </>
              );
            }}
          </For>
        </p>
      </header>
      <Strip section={section} />
    </section>
  );
}

/** Every kind of media he has something in, in the order they are counted. */
function Media(props: { list: List }) {
  const live = useSections();
  const slugs = createMemo(
    () => [...new Set(props.list.rows.map((row) => sectionOf(row)))],
    [],
    { equals: (a, b) => a.join() === b.join() },
  );
  const find = (slug: string | undefined) =>
    live.value()?.sections.find((section) => section.slug === slug);
  return (
    <div data-media>
      <For each={slugs()}>
        {(slug) => (
          // One that is hidden is not among the sections.
          <Show when={find(slug)}>
            {(section) => <Medium section={section()} list={props.list} />}
          </Show>
        )}
      </For>
    </div>
  );
}

/** Rows without pictures, each with how much of the whole there is. */
function Cards(props: { section: Section; list: List }) {
  return (
    <section>
      <h2>
        <A href={pathTo(props.section, props.list.title)}>
          <Icon name={listIcon(props.list.title)} /> {props.list.title}{" "}
          <Icon name="chevron-right" />
        </A>
      </h2>
      <ul data-cards>
        <For each={props.list.rows}>
          {(row) => {
            const { name, caption } = place(props.list, row);
            const share = shareOf(props.list, row);
            const column = props.list.columns[0];
            return (
              <li>
                <Show when={share !== undefined}>
                  <span data-share>
                    <Ring share={share ?? 0} />
                    {format(share, "percent")}
                  </span>
                </Show>
                <div>
                  <Show when={column}>
                    {(first) => (
                      <Linked row={row} column={first()}>
                        {name}
                      </Linked>
                    )}
                  </Show>
                  <Show when={caption}>
                    {(detail) => (
                      <small>
                        <Details of={[detail()]} />
                      </small>
                    )}
                  </Show>
                </div>
              </li>
            );
          }}
        </For>
      </ul>
    </section>
  );
}

const isCounts = ({ rows }: List) =>
  rows.some((row) => sectionOf(row) !== undefined);

/** Who he is, what needs him, and what he has. */
export function Profile(props: { section: Section }) {
  // Read once: a section that changes is a new component.
  const { section } = props;
  const live = createShelves(section);
  return (
    <>
      <div data-you>
        <You />
        <Needs />
        <A
          href={SETTINGS_PATH}
          data-button
          aria-label="Settings"
          title="Settings"
        >
          <Icon name="settings" />
        </A>
      </div>
      <Fetched live={live} pending={<Pending noun="media" shape="rows" />}>
        {(value) => (
          <For each={value().lists}>
            {(list) => (
              <Show
                when={isCounts(list)}
                fallback={<Cards section={section} list={list} />}
              >
                <Media list={list} />
              </Show>
            )}
          </For>
        )}
      </Fetched>
    </>
  );
}
