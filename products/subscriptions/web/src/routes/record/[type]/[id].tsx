import { facts, place } from "@ojb/tokens/data";
import { useParams } from "@solidjs/router";
import { createMemo, For, onMount, Show } from "solid-js";

import { Details } from "../../../details";
import { createDetail } from "../../../detail";
import type { Detail } from "../../../detail";
import { arrive, arriving } from "../../../glide";
import { Icon } from "../../../icon";
import { Cell, Table } from "../../../list";
import { Fetched } from "../../../live";
import { Pending } from "../../../pending";
import { NotFound } from "../../../not-found";
import { Behind, Linked, Picture } from "../../../picture";
import { useSections } from "../../../sections";
import type { RecordType } from "../../../sections";
import { Title } from "../../../title";

function Facts(props: { detail: Detail }) {
  onMount(arrive);
  const name = () =>
    place({ shape: "list", columns: props.detail.columns }, props.detail.row)
      .name;
  const all = () => facts(props.detail.columns, props.detail.row);
  const known = () => all().filter(({ said }) => !said);
  const said = () => all().flatMap((fact) => fact.said ?? []);
  const description = () => props.detail.row["description"];

  return (
    <article>
      <Show when={props.detail.picture}>
        {(shape) => <Behind row={props.detail.row} shape={shape()} />}
      </Show>
      <Show when={props.detail.picture}>
        {(shape) => <Picture row={props.detail.row} shape={shape()} isFirst />}
      </Show>
      <div>
        <Title>{name()}</Title>
        <Show when={said().length}>
          <p data-said>
            <Details of={said()} />
          </p>
        </Show>
        <Show when={description()}>{(text) => <p>{String(text())}</p>}</Show>
        <Show when={known().length}>
          <dl>
            <For each={known()}>
              {({ column, link }) => (
                <div>
                  <dt>{column.label}</dt>
                  <dd>
                    <Linked row={props.detail.row} column={column}>
                      <Cell
                        value={props.detail.row[column.name]}
                        kind={column.kind}
                      />
                      <Show when={link && "address" in link}>
                        {" "}
                        <Icon name="arrow-up-right" label="on another site" />
                      </Show>
                    </Linked>
                  </dd>
                </div>
              )}
            </For>
          </dl>
        </Show>
      </div>
    </article>
  );
}

/** What the list already knew, in its place until the rest is here. */
function PendingFacts() {
  const params = useParams<{ type: string; id: string }>();
  onMount(arrive);
  return (
    <Show
      when={arriving(`/record/${params.type}/${params.id}`)}
      fallback={<Pending noun="facts" shape="facts" />}
    >
      {(thing) => (
        <article>
          <span data-tone>
            <img src={thing().address} alt="" />
          </span>
          <span data-picture={thing().shape}>
            <img src={thing().address} alt="" />
          </span>
          <div>
            <Title>{thing().name}</Title>
            <Pending noun="facts" shape="lines" />
          </div>
        </article>
      )}
    </Show>
  );
}

function DetailPage(props: { type: RecordType; id: string }) {
  // Read once: another thing is a new component.
  const { type, id } = props;
  const live = createDetail(type, id);

  return (
    <Fetched live={live} pending={<PendingFacts />}>
      {(value) => (
        <Show when={value().detail} fallback={<NotFound />}>
          {(detail) => (
            <>
              <Facts detail={detail()} />
              <For each={detail().lists}>
                {(list) => (
                  <section>
                    <h2>{list.title}</h2>
                    <Table list={list} rows={list.rows} isFixed />
                  </section>
                )}
              </For>
            </>
          )}
        </Show>
      )}
    </Fetched>
  );
}

/** The page of anything the database has one for. */
export default function Page() {
  const params = useParams<{ type: string; id: string }>();
  const live = useSections();
  const wanted = createMemo(
    () => {
      const type = live.value()?.types.find(({ name }) => name === params.type);
      return type && { type, id: params.id };
    },
    undefined,
    // A read that brings the same answer must not start the page over.
    { equals: (a, b) => JSON.stringify(a) === JSON.stringify(b) },
  );

  return (
    <Show
      keyed
      when={wanted()}
      fallback={
        <Show
          when={live.value()}
          fallback={
            <Show when={!live.error()}>
              <PendingFacts />
            </Show>
          }
        >
          <NotFound />
        </Show>
      }
    >
      {({ type, id }) => <DetailPage type={type} id={id} />}
    </Show>
  );
}
