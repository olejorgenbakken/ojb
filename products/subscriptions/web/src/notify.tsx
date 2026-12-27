import { useNavigate } from "@solidjs/router";
import {
  createEffect,
  createMemo,
  createSignal,
  onCleanup,
  Show,
} from "solid-js";

import { Alert, createLive, failed } from "./live";
import type { Table } from "./live";
import { useSections } from "./sections";
import { useSettings } from "./settings";
import type { Settings } from "./settings";
import { describe, supabase } from "./supabase";
import { Toggle } from "./toggle";

/** One line in the log of what is new. */
type Update = {
  id: string;
  what: string;
  title: string;
  happened_at: string;
  is_urgent: boolean;
  title_link: string | null;
};

type Notice = { id: string; title: string; body: string; path: string };

/** What has been told already, and the day of the last summary. */
type Told = { ids: Array<string>; summary: string };

const HOUR = 3_600_000;
const IN_SUMMARY = 3;

const dayOf = (now: Date) => now.toLocaleDateString("en-CA");

/**
 * What to say now. Something urgent is said at once while it is less than a day
 * old, and the rest once a day. Everything there is the first time is old news,
 * and so is what he does not want to hear of.
 */
function decide(
  updates: ReadonlyArray<Update>,
  told: Told | undefined,
  now: Date,
  { muted, summary_hour: summaryHour }: Settings,
): { notices: Array<Notice>; told: Told } {
  const today = dayOf(now);
  if (!told) {
    return {
      notices: [],
      told: { ids: updates.map(({ id }) => id), summary: today },
    };
  }

  const known = new Set(told.ids);
  const fresh = updates.filter(
    ({ id }) => !known.has(id) && !muted.includes(id.split("/")[0] ?? ""),
  );
  const isAtOnce = (update: Update) =>
    update.is_urgent &&
    now.getTime() - Date.parse(update.happened_at) < 24 * HOUR;
  const notices = fresh.flatMap((update): Array<Notice> => {
    const { id, title, what: body, title_link: link } = update;
    const path = link ? `/record/${link}` : "/updates";
    return isAtOnce(update) ? [{ id, title, body, path }] : [];
  });
  const rest = fresh.filter((update) => !isAtOnce(update));
  const isDue =
    summaryHour !== null &&
    now.getHours() >= summaryHour &&
    told.summary !== today;

  if (isDue && rest.length > 0) {
    notices.push({
      id: `summary/${today}`,
      title: rest.length === 1 ? "1 update" : `${String(rest.length)} updates`,
      body: rest
        .slice(0, IN_SUMMARY)
        .map(({ what, title }) => `${what}: ${title}`)
        .join("\n"),
      path: "/updates",
    });
  }
  const waiting = new Set(
    isDue || summaryHour === null ? [] : rest.map(({ id }) => id),
  );
  return {
    notices,
    told: {
      // What has left the log is forgotten here too.
      ids: updates.flatMap(({ id }) => (waiting.has(id) ? [] : [id])),
      summary: isDue ? today : told.summary,
    },
  };
}

const CHOICE = "notifications";
const TOLD = "notified";

function isTold(value: unknown): value is Told {
  return (
    typeof value === "object" &&
    value !== null &&
    "ids" in value &&
    Array.isArray(value.ids) &&
    "summary" in value
  );
}

function readTold(): Told | undefined {
  const kept: unknown = JSON.parse(localStorage.getItem(TOLD) ?? "null");
  return isTold(kept) ? kept : undefined;
}

/** What comes after the next sign-in is compared with what is there then. */
export function forgetTold() {
  localStorage.removeItem(TOLD);
}

// A phone browser has no notifications from an open page.
const isAvailable = "Notification" in globalThis;

// Shared, because the choice is shown in two places.
const [isOn, setIsOn] = createSignal(
  isAvailable &&
    Notification.permission === "granted" &&
    localStorage.getItem(CHOICE) === "on",
);
const [error, setError] = createSignal<string>();

function turnOff() {
  localStorage.removeItem(CHOICE);
  forgetTold();
  setIsOn(false);
}

async function turnOn() {
  const permission = await Notification.requestPermission();
  if (permission !== "granted") {
    setError(
      describe("Notifications", {
        message: "not allowed in the browser's settings for this site",
        code: permission,
      }),
    );
    return;
  }
  setError();
  localStorage.setItem(CHOICE, "on");
  setIsOn(true);
}

async function readUpdates() {
  const { data, error: failure } = await supabase
    .from("updates")
    .select("id, what, title, happened_at, is_urgent, title_link")
    .order("happened_at", { ascending: false })
    .overrideTypes<Array<Update>, { merge: false }>();
  return failure ? failed("Read updates", failure) : { updates: data };
}

function Watch(props: { tables: Array<Table> }) {
  const navigate = useNavigate();
  // Read once: other tables are a new component.
  const settings = useSettings();
  const live = createLive("updates", props.tables, readUpdates);

  function show({ id, title, body, path }: Notice) {
    // The same tag in another tab replaces the notification.
    const notification = new Notification(title, { body, tag: id });
    notification.addEventListener("click", () => {
      window.focus();
      navigate(path);
      notification.close();
    });
  }

  createEffect(() => {
    // Every read has a date of its own, also when the answer is the same.
    if (
      !settings.isRead() ||
      live.isLoading() ||
      !live.date() ||
      live.error()
    ) {
      return;
    }
    const { notices, told } = decide(
      live.value()?.updates ?? [],
      readTold(),
      new Date(),
      settings.value(),
    );
    localStorage.setItem(TOLD, JSON.stringify(told));
    try {
      notices.forEach(show);
    } catch (error_) {
      turnOff();
      setError(describe("Notifications", { message: String(error_) }));
    }
  });

  // An event comes closer without a row changing.
  const timer = setInterval(live.refresh, HOUR);
  onCleanup(() => {
    clearInterval(timer);
  });
  return null;
}

/** Tells what is new for as long as the page is open. */
export function Notifier() {
  const sections = useSections();
  const tables = createMemo(
    () =>
      sections.value()?.sections.find(({ slug }) => slug === "updates")?.tables,
  );
  return (
    <Show when={isOn() && tables()} keyed>
      {(watched) => <Watch tables={watched} />}
    </Show>
  );
}

export function NotificationChoice() {
  return (
    <Show when={isAvailable}>
      <Show when={error()}>{(message) => <Alert>{message()}</Alert>}</Show>
      <Toggle
        label="Notify in this browser"
        note="While a page is open"
        isOn={isOn()}
        onChange={(next) => {
          if (next) {
            void turnOn();
          } else {
            turnOff();
          }
        }}
      />
    </Show>
  );
}
