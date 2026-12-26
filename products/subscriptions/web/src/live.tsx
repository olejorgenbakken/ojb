import { REALTIME_SUBSCRIBE_STATES } from "@supabase/supabase-js";
import {
  createEffect,
  createResource,
  createSignal,
  createUniqueId,
  onCleanup,
  Show,
  Suspense,
} from "solid-js";
import type { Accessor, JSX } from "solid-js";

import type { Database } from "./database.types";
import { describe, supabase } from "./supabase";

export type Table = keyof Database["public"]["Tables"];
type Failure = { error: string };

/** What `read` returns instead of a value. */
export function failed(...cause: Parameters<typeof describe>): Failure {
  return { error: describe(...cause) };
}

/**
 * Reads again whenever one of the tables changes, or the key does. A view
 * cannot be watched, so `tables` are the ones behind the views that are read.
 */
export function createLive<Value extends object>(
  tables: Array<Table>,
  read: (key: string) => Promise<Value | Failure>,
  key: Accessor<string> = () => "all",
) {
  const [result, { refetch }] = createResource<
    { value?: Value | undefined; error?: string },
    string
  >(key, async (current, { value: previous }) => {
    const next = await read(current);
    // What was on screen stays there when a later read fails.
    return "error" in next
      ? { value: previous?.value, error: next.error }
      : { value: next };
  });
  const [liveError, setLiveError] = createSignal<string>();

  // A burst of changes is one read after the one that is running.
  let stale = false;
  const update = () => {
    if (result.loading) {
      stale = true;
    } else {
      void refetch();
    }
  };
  createEffect(() => {
    if (!result.loading && stale) {
      stale = false;
      void refetch();
    }
  });

  const channel = supabase
    // A name of its own, because removing the last one takes a round trip.
    .channel(createUniqueId(), {
      // Without `wait` it reports subscribed before changes are delivered.
      config: { postgres_changes_options: { wait: true } },
    });
  for (const table of tables) {
    channel.on(
      "postgres_changes",
      { event: "*", schema: "public", table },
      update,
    );
  }
  channel.subscribe((status, error) => {
    if (status === REALTIME_SUBSCRIBE_STATES.SUBSCRIBED) {
      setLiveError();
      // Changes made while disconnected are never sent.
      update();
    } else if (status !== REALTIME_SUBSCRIBE_STATES.CLOSED) {
      setLiveError(
        describe("Live updates", { message: error?.message ?? status }),
      );
    }
  });
  onCleanup(() => void supabase.removeChannel(channel));

  return { result, liveError };
}

export function Fetched<Value extends object>(props: {
  live: ReturnType<typeof createLive<Value>>;
  /** What is being fetched, in the plural. */
  noun: string;
  children: (value: Accessor<Value>) => JSX.Element;
}) {
  // `latest`, because a read of `result()` shows the fallback on every refetch.
  return (
    <Suspense fallback={<p>Fetched 0 {props.noun}</p>}>
      <Show when={props.live.liveError()}>
        {(error) => <p role="alert">{error()}</p>}
      </Show>
      <Show when={props.live.result.latest?.error}>
        {(error) => <p role="alert">{error()}</p>}
      </Show>
      <Show when={props.live.result.latest?.value}>
        {(value) => props.children(value)}
      </Show>
    </Suspense>
  );
}
