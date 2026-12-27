import { REALTIME_SUBSCRIBE_STATES } from "@supabase/supabase-js";
import {
  createEffect,
  createMemo,
  createSignal,
  createUniqueId,
  on,
  onCleanup,
  Show,
} from "solid-js";
import type { Accessor, JSX, ParentProps } from "solid-js";

import type { Database } from "./database.types";
import { Icon } from "./icon";
import { keep, recall } from "./kept";
import { describe, supabase } from "./supabase";

export type Table = keyof Database["public"]["Tables"];
type Failure = { error: string };

/** At least this long between two reads because of changes. */
const PAUSE = 10_000;

const MOMENT = new Intl.DateTimeFormat("en-GB", {
  dateStyle: "long",
  timeStyle: "short",
});

/** What `read` returns instead of a value. */
export function failed(...cause: Parameters<typeof describe>): Failure {
  return { error: describe(...cause) };
}

type State<Value> = {
  value?: Value | undefined;
  /** When `value` was fetched. */
  date?: string | undefined;
  error?: string | undefined;
  isLoading: boolean;
};

const isSame = (a: unknown, b: unknown) =>
  JSON.stringify(a) === JSON.stringify(b);

/**
 * An import changes one row at a time. The first change is read at once, and
 * those that follow are read together.
 */
function createPaused(read: () => void) {
  let pause: number | undefined;
  let hasChanged = false;
  const change = () => {
    if (pause !== undefined) {
      hasChanged = true;
      return;
    }
    read();
    pause = window.setTimeout(() => {
      pause = undefined;
      if (hasChanged) {
        hasChanged = false;
        change();
      }
    }, PAUSE);
  };
  onCleanup(() => {
    window.clearTimeout(pause);
  });
  return change;
}

/**
 * Shows what was kept from last time, reads, and reads again whenever one of the
 * tables changes or the key does. A view cannot be watched, so `tables` are the
 * ones behind the views that are read. `question` names the answer when kept.
 */
export function createLive<Value extends object>(
  question: string,
  tables: Array<Table>,
  read: (key: string) => Promise<Value | Failure>,
  key: Accessor<string> = () => "all",
) {
  const [state, setState] = createSignal<State<Value>>({ isLoading: true });
  const [liveError, setLiveError] = createSignal<string>();

  // Only the last read counts. The key it was for may have changed since.
  let latest = 0;
  let isStale = false;
  let shown: string | undefined;

  async function load(current: string) {
    latest += 1;
    const mine = latest;
    isStale = false;
    setState((previous) => ({ ...previous, isLoading: true }));

    const name = `${question}/${current}`;
    const reading = read(current);
    if (shown !== current) {
      const kept = await recall<Value>(name).catch(() => undefined);
      if (mine !== latest) {
        return;
      }
      if (kept) {
        shown = current;
        setState({ ...kept, isLoading: true });
      }
    }

    const next = await reading;
    if (mine !== latest) {
      return;
    }
    if ("error" in next) {
      // What was on screen stays there when a later read fails.
      setState(({ value, date }) => ({
        value,
        date,
        error: next.error,
        isLoading: false,
      }));
    } else {
      const date = new Date().toISOString();
      shown = current;
      setState(({ value }) => ({
        // The same answer is not drawn again.
        value: isSame(value, next) ? value : next,
        date,
        isLoading: false,
      }));
      // A full disk only means that the next visit starts empty.
      void keep(name, { value: next, date }).catch(() => undefined);
    }
    if (isStale) {
      void load(current);
    }
  }

  createEffect(
    on(key, (current) => {
      void load(current);
    }),
  );
  onCleanup(() => {
    latest += 1;
  });

  // A burst of changes is one read after the one that is running.
  const update = () => {
    if (state().isLoading) {
      isStale = true;
    } else {
      void load(key());
    }
  };

  const change = createPaused(update);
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
      change,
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

  return {
    value: createMemo(() => state().value),
    date: () => state().date,
    error: () => state().error,
    isLoading: () => state().isLoading,
    liveError,
    /** Reads again now. */
    refresh: update,
  };
}

/** Red is not the only thing that says it. */
export function Alert(props: ParentProps) {
  return (
    <p role="alert">
      <Icon name="triangle-exclamation-point" /> {props.children}
    </p>
  );
}

export function Fetched<Value extends object>(props: {
  live: ReturnType<typeof createLive<Value>>;
  /** What is shown until there is an answer. */
  pending: JSX.Element;
  children: (value: Accessor<Value>) => JSX.Element;
}) {
  return (
    <>
      <Show when={props.live.liveError()}>
        {(error) => <Alert>{error()}</Alert>}
      </Show>
      <Show when={props.live.error()}>
        {(error) => (
          <>
            <Alert>{error()}</Alert>
            <Show when={props.live.date()}>
              {(date) => (
                <p>
                  Fetched{" "}
                  <time datetime={date()}>
                    {MOMENT.format(new Date(date()))}
                  </time>
                </p>
              )}
            </Show>
          </>
        )}
      </Show>
      <Show
        when={props.live.value()}
        fallback={<Show when={!props.live.error()}>{props.pending}</Show>}
      >
        {(value) => props.children(value)}
      </Show>
    </>
  );
}
