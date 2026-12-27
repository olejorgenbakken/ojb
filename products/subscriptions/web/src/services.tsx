import { serviceIcon } from "@ojb/tokens/data";
import { A, useSearchParams } from "@solidjs/router";
import {
  createEffect,
  createMemo,
  createSignal,
  For,
  Match,
  onCleanup,
  onMount,
  Show,
  Switch,
} from "solid-js";
import type { ParentProps } from "solid-js";

import type { Database } from "./database.types";
import { Icon, IconButton } from "./icon";
import { Alert, createLive, failed, Fetched } from "./live";
import { Pending } from "./pending";
import { SERVICES_PATH } from "./sections";
import { describe, supabase } from "./supabase";
import { Toggle } from "./toggle";

type Column = Database["public"]["Functions"]["services"]["Returns"][number];
type Nullable =
  | "connected_as"
  | "key_page"
  | "last_error"
  | "last_fetched_at"
  | "signs_in_with";
/** The generated types do not know that a column of a function can be empty. */
type Service = Omit<Column, Nullable> & Record<Nullable, string | null>;

type Failure = { message: string; code?: string | undefined };
type Act = (
  operation: string,
  request: () => PromiseLike<{ error: Failure | null }>,
) => Promise<boolean>;

const PROVIDERS: Readonly<Record<string, string>> = {
  google: "Google",
  spotify: "Spotify",
  steam: "Steam",
  tmdb: "TMDB",
  trakt: "Trakt",
};
const providerName = (provider: string) => PROVIDERS[provider] ?? provider;

/** Where Google and Trakt send him back, which they have to be told first. */
const CALLBACK = `${import.meta.env.VITE_SUPABASE_URL}/functions/v1/service-callback`;

const DAY = new Intl.DateTimeFormat("en-GB", {
  dateStyle: "long",
  timeStyle: "short",
});

/** What needs him comes first, and the rest as the database has them. */
const FIRST = ["Failing", "Not connected"];
function byNeed(services: ReadonlyArray<Service>) {
  const place = ({ status }: Service) => {
    const index = FIRST.indexOf(status);
    return index === -1 ? FIRST.length : index;
  };
  return services.toSorted((a, b) => place(a) - place(b));
}

async function readServices() {
  const { data, error } = await supabase
    .rpc("services")
    .overrideTypes<Array<Service>, { merge: false }>();
  return error ? failed("Read services", error) : { services: data };
}

/** Why the function said no, where it says so itself. */
async function reasonIn(response: Response | undefined) {
  const answer: unknown = await response?.json().catch(() => null);
  return typeof answer === "object" &&
    answer !== null &&
    "error" in answer &&
    typeof answer.error === "string"
    ? answer.error
    : "no answer from the server";
}

/** Starts at the service, in this tab, and ends here again. */
async function signIn(provider: string): Promise<{ error: Failure | null }> {
  const { data, response } = await supabase.functions.invoke<{
    address: string;
  }>("service-sign-in", {
    body: { provider, return_to: `${location.origin}${SERVICES_PATH}` },
  });
  if (data) {
    location.assign(data.address);
    return { error: null };
  }
  return {
    error: {
      message: await reasonIn(response),
      code: response && String(response.status),
    },
  };
}

/** One line to paste something in, which is never shown again. */
function Paste(
  props: ParentProps<{
    label: string;
    isSecret?: boolean;
    onSave: (value: string) => Promise<boolean>;
  }>,
) {
  const [value, setValue] = createSignal("");
  async function save() {
    if (await props.onSave(value().trim())) {
      setValue("");
    }
  }
  return (
    <form
      onSubmit={(event) => {
        event.preventDefault();
        void save();
      }}
    >
      <label>
        {props.label}{" "}
        <input
          type={props.isSecret === true ? "password" : "text"}
          required
          autocomplete="off"
          spellcheck={false}
          value={value()}
          onInput={(event) => {
            setValue(event.currentTarget.value);
          }}
        />
      </label>{" "}
      <button type="submit">Save</button>
      {props.children}
    </form>
  );
}

function Outside(props: { href: string; children: string }) {
  return (
    <a href={props.href} target="_blank" rel="noreferrer">
      {props.children} <Icon name="arrow-up-right" />
    </a>
  );
}

/** How to get an account in, by the way this service lets him. */
function Connect(props: { service: Service; act: Act }) {
  return (
    <Switch>
      <Match when={props.service.needs_app}>
        <p>
          Trakt wants an app of your own.{" "}
          <Outside href="https://app.trakt.tv/settings/apps/api/new">
            Create it
          </Outside>{" "}
          with this redirect address:
        </p>
        <p>
          <code>{CALLBACK}</code>
        </p>
        <Paste
          label="Client ID"
          onSave={(value) =>
            props.act("Save the client ID", () =>
              supabase.rpc("save_trakt_app", { client_id: value }),
            )
          }
        />
      </Match>
      <Match when={props.service.signs_in_with}>
        {(provider) => (
          <>
            <Show when={provider() === "google"}>
              <p>
                One sign-in covers YouTube, Gmail and Google Calendar.
                <Show when={!props.service.is_connected}>
                  {" "}
                  Google Cloud needs this redirect address first:
                </Show>
              </p>
              <Show when={!props.service.is_connected}>
                <p>
                  <code>{CALLBACK}</code>
                </p>
              </Show>
            </Show>
            <p>
              <button
                type="button"
                onClick={() =>
                  void props.act(
                    `Sign-in with ${providerName(provider())}`,
                    () => signIn(provider()),
                  )
                }
              >
                {props.service.is_connected
                  ? `Sign in with ${providerName(provider())} again`
                  : `Sign in with ${providerName(provider())}`}
              </button>
            </p>
          </>
        )}
      </Match>
      <Match when={props.service.asks_for_key}>
        <Paste
          label={props.service.is_connected ? "New key" : "Key"}
          isSecret
          onSave={(value) =>
            props.act("Save the key", () =>
              supabase.rpc("save_service_key", {
                service_key: props.service.source_key,
                new_key: value,
              }),
            )
          }
        >
          <Show when={props.service.key_page}>
            {(page) => (
              <>
                {" "}
                <Outside href={page()}>Get the key</Outside>
              </>
            )}
          </Show>
        </Paste>
      </Match>
    </Switch>
  );
}

const POLL = 5000;
const PATIENCE = 120_000;

function ServiceRow(props: { service: Service; refresh: () => void }) {
  const [error, setError] = createSignal<string>();
  const [isBusy, setIsBusy] = createSignal(false);
  // When it was last fetched, while a new fetch is waited for.
  const [since, setSince] = createSignal<{ date: string | null }>();
  const isFetching = createMemo(() => {
    const before = since();
    return (
      before !== undefined && before.date === props.service.last_fetched_at
    );
  });
  // A fetch is a job in a queue, so its end is not in the answer.
  createEffect(() => {
    if (isFetching()) {
      const again = setInterval(props.refresh, POLL);
      const enough = setTimeout(() => setSince(), PATIENCE);
      onCleanup(() => {
        clearInterval(again);
        clearTimeout(enough);
      });
    }
  });

  const act: Act = async (operation, request) => {
    setIsBusy(true);
    const { error: failure } = await request();
    setIsBusy(false);
    setError(failure ? describe(operation, failure) : undefined);
    props.refresh();
    return !failure;
  };

  async function fetchNow() {
    const before = { date: props.service.last_fetched_at };
    const isStarted = await act(`Fetch from ${props.service.name}`, () =>
      supabase.rpc("fetch_service", { service_key: props.service.source_key }),
    );
    if (isStarted) {
      setSince(before);
    }
  }

  const hasAccount = () =>
    props.service.signs_in_with !== null || props.service.asks_for_key;

  return (
    <li>
      <details>
        <summary>
          <Icon name={serviceIcon(props.service.status)} />
          <span>
            {props.service.name}
            <small>{isFetching() ? "Fetching" : props.service.status}</small>
          </span>
          <Icon name="chevron-down" />
        </summary>
        <div>
          <p>{props.service.brings}</p>
          <Show when={props.service.last_error}>
            {(cause) => (
              <Alert>
                {describe(`Fetch from ${props.service.name}`, {
                  message: cause(),
                })}
              </Alert>
            )}
          </Show>
          <Show when={props.service.connected_as}>
            {(account) => <p>Connected as {account()}</p>}
          </Show>
          <Show when={props.service.last_fetched_at}>
            {(date) => (
              <p>
                Fetched{" "}
                <A href={`/record/source/${props.service.source_id}`}>
                  <time datetime={date()}>{DAY.format(new Date(date()))}</time>
                </A>
              </p>
            )}
          </Show>
          <Show when={hasAccount()}>
            <Connect service={props.service} act={act} />
          </Show>
          <Show
            when={
              props.service.can_fetch ||
              (props.service.is_connected && hasAccount())
            }
          >
            <p>
              <Show when={props.service.can_fetch}>
                <IconButton
                  name="refresh-cw"
                  label={`Fetch from ${props.service.name} now`}
                  isDisabled={isBusy() || isFetching()}
                  onClick={() => void fetchNow()}
                />
              </Show>{" "}
              <Show when={props.service.is_connected && hasAccount()}>
                <IconButton
                  name="unplug"
                  label={`Disconnect ${props.service.name}. What it has fetched stays`}
                  isDisabled={isBusy()}
                  onClick={() =>
                    void act(`Disconnect ${props.service.name}`, () =>
                      supabase.rpc("disconnect_service", {
                        service_key: props.service.source_key,
                      }),
                    )
                  }
                />
              </Show>
            </p>
          </Show>
        </div>
      </details>
      <Show
        when={
          props.service.can_switch && props.service.status !== "Not connected"
        }
      >
        <Toggle
          isBare
          label={props.service.name}
          isOn={props.service.is_on}
          isDisabled={isBusy()}
          onChange={(isOn) =>
            void act(`Turn ${isOn ? "on" : "off"} ${props.service.name}`, () =>
              supabase.rpc("switch_service", {
                service_key: props.service.source_key,
                turn_on: isOn,
              }),
            )
          }
        />
      </Show>
      <Show when={error()}>{(message) => <Alert>{message()}</Alert>}</Show>
    </li>
  );
}

function List(props: { of: ReadonlyArray<Service>; refresh: () => void }) {
  // By name, so a row that is open stays so when it is read again.
  const names = createMemo(
    () => props.of.map(({ source_key: key }) => key),
    [],
    { equals: (a, b) => a.join() === b.join() },
  );
  const find = (key: string) =>
    props.of.find((service) => service.source_key === key);
  return (
    <ul data-services>
      <For each={names()}>
        {(key) => (
          <Show when={find(key)}>
            {(service) => (
              <ServiceRow service={service()} refresh={props.refresh} />
            )}
          </Show>
        )}
      </For>
    </ul>
  );
}

const readAll = () => createLive("services", ["settings"], readServices);

/** Those that need him, and the way to the rest. */
export function ServicesShelf() {
  const live = readAll();
  return (
    <section>
      <h2>
        <A href={SERVICES_PATH}>
          <Icon name="plug" /> Services <Icon name="chevron-right" />
        </A>
      </h2>
      <Fetched live={live} pending={<Pending noun="services" shape="rows" />}>
        {(answer) => {
          const waiting = () =>
            answer().services.filter(({ status }) => FIRST.includes(status));
          return (
            <Show
              when={waiting().length > 0}
              fallback={<p>Every service works</p>}
            >
              <List of={byNeed(waiting())} refresh={live.refresh} />
            </Show>
          );
        }}
      </Fetched>
    </section>
  );
}

type Returned = { connected?: string; problem?: string };

/** Everything data comes from: how it goes, and how to connect or stop it. */
export function Services() {
  const live = readAll();
  const [returned, setReturned] = useSearchParams<Returned>();
  // Said once, and not again when the page is opened from the history.
  const { connected, problem } = returned;
  onMount(() => {
    setReturned(
      { connected: undefined, problem: undefined },
      { replace: true },
    );
    // Back from a service without having loaded the page again.
    window.addEventListener("pageshow", live.refresh);
    onCleanup(() => {
      window.removeEventListener("pageshow", live.refresh);
    });
  });

  return (
    <>
      <Show when={problem}>
        {(message) => (
          <Alert>{describe("Sign-in", { message: message() })}</Alert>
        )}
      </Show>
      <Show when={connected}>
        {(provider) => (
          <output>
            <Icon name="circle-check" /> {providerName(provider())} is connected
          </output>
        )}
      </Show>
      <Fetched live={live} pending={<Pending noun="services" shape="rows" />}>
        {(answer) => (
          <List of={byNeed(answer().services)} refresh={live.refresh} />
        )}
      </Fetched>
    </>
  );
}
