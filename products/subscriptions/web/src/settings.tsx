import {
  createContext,
  createEffect,
  createSignal,
  on,
  useContext,
} from "solid-js";
import type { ParentProps } from "solid-js";

import { createLive, failed } from "./live";
import { describe, supabase } from "./supabase";

/** What he has chosen, the same on every device. */
export type Settings = {
  hidden_sections: Array<string>;
  shows_details: boolean;
  fetches_details: boolean;
  /** The kinds of news not to be notified of, by the start of their id. */
  muted: Array<string>;
  /** No hour is no summary. */
  summary_hour: number | null;
};

/** The same as in the database, for as long as nothing has been chosen. */
const DEFAULTS: Settings = {
  hidden_sections: [],
  shows_details: true,
  fetches_details: true,
  muted: [],
  summary_hour: 18,
};

async function readSettings() {
  const { data, error } = await supabase
    .from("settings")
    .select(
      "hidden_sections, shows_details, fetches_details, muted, summary_hour",
    )
    .limit(1);
  return error
    ? failed("Read settings", error)
    : { settings: data[0] ?? DEFAULTS };
}

function createSettings() {
  const live = createLive("settings", ["settings"], readSettings);
  // What was just chosen is shown at once, and until it has been read back.
  const [chosen, setChosen] = createSignal<Partial<Settings>>({});
  const [error, setError] = createSignal<string>();
  let saving = 0;
  let last: Promise<void> = Promise.resolve();

  createEffect(
    on(live.date, () => {
      if (saving === 0) {
        setChosen({});
      }
    }),
  );

  async function write(change: Partial<Settings>) {
    const { error: failure } = await supabase.from("settings").upsert(change);
    saving -= 1;
    if (failure) {
      setChosen({});
    }
    setError(failure ? describe("Save settings", failure) : undefined);
    live.refresh();
  }

  return {
    value: (): Settings => ({
      ...DEFAULTS,
      ...live.value()?.settings,
      ...chosen(),
    }),
    /** Whether `value` is his, and not what holds until it is read. */
    isRead: () => live.value() !== undefined,
    error: () => error() ?? live.error() ?? live.liveError(),
    save(change: Partial<Settings>) {
      saving += 1;
      setChosen((previous) => ({ ...previous, ...change }));
      // In the order they were chosen.
      last = last.then(() => write(change));
    },
  };
}

const Context = createContext<ReturnType<typeof createSettings>>();

export function SettingsProvider(props: ParentProps) {
  const settings = createSettings();
  return <Context.Provider value={settings}>{props.children}</Context.Provider>;
}

export function useSettings() {
  const settings = useContext(Context);
  if (!settings) {
    throw new Error("useSettings is called outside SettingsProvider");
  }
  return settings;
}
