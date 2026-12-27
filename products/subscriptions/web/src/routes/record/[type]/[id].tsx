import { facts, place } from "@ojb/tokens/data";
import type { Column, Picture as Shape, Row } from "@ojb/tokens/data";
import { useParams } from "@solidjs/router";
import { createMemo, For, onMount, Show } from "solid-js";

import { Details } from "../../../details";
import { arrive, arriving } from "../../../glide";
import { Icon } from "../../../icon";
import { Cell, Table } from "../../../list";
import type { List } from "../../../list";
import { createLive, failed, Fetched } from "../../../live";
import { Pending } from "../../../pending";
import { NotFound } from "../../../not-found";
import { Linked, Picture } from "../../../picture";
import { useSections } from "../../../sections";
import type { RecordType } from "../../../sections";
import { supabase } from "../../../supabase";
import { Title } from "../../../title";

/** One thing, and the lists that belong to it. */
type Detail = {
  picture: Shape | null;
  columns: Array<Column>;
  row: Row;
  lists: Array<List>;
};

function isDetail(value: unknown): value is Detail {
  return typeof value === "object" && value !== null && "lists" in value;
}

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
        {(shape) => <Picture row={props.detail.row} shape={shape()} isFirst />}
      </Show>
      <div>
        <Title>{name()}</Title>
        <Show when={said().length}>
          <p data-said>
            <Details of={said()} />
          </p>
        </Show>
        <Show when={description()}>{(text) => <p>{text()}</p>}</Show>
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
  const live = createLive(
    `record/${type.name}/${id}`,
    type.tables,
    async () => {
      const { data, error } = await supabase.rpc("read_record", {
        type_name: type.name,
        id,
      });
      return error
        ? failed(`Read ${type.name}`, error)
        : { detail: isDetail(data) ? data : null };
    },
  );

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
