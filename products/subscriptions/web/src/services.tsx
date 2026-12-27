import { sectionIcon } from "@ojb/tokens/data";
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
import { Icon } from "./icon";
import type { Name } from "./icon";
import { Alert, createLive, failed, Fetched } from "./live";
import { NotFound } from "./not-found";
import { Pending } from "./pending";
import { SERVICES_PATH, slug } from "./sections";
import { describe, supabase } from "./supabase";
import { Title } from "./title";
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

const WAITING = ["Failing", "Not connected"];
export const needsHim = ({ status }: Pick<Service, "status">) =>
  WAITING.includes(status);

/** Every kind of media, in the order the services have, and its services. */
function byMedium(services: ReadonlyArray<Service>) {
  return [...new Set(services.map(({ medium }) => medium))].map((medium) => ({
    medium,
    services: services.filter((service) => service.medium === medium),
  }));
}

const mediumPath = (medium: string) => `${SERVICES_PATH}/${slug(medium)}`;
const pathOf = ({ medium, source_key: key }: Service) =>
  `${mediumPath(medium)}/${key}`;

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

/** Runs what is asked of a service, and reads it again after. */
function createAct(refresh: () => void) {
  const [error, setError] = createSignal<string>();
  const [isBusy, setIsBusy] = createSignal(false);
  const act: Act = async (operation, request) => {
    setIsBusy(true);
    const { error: failure } = await request();
    setIsBusy(false);
    setError(failure ? describe(operation, failure) : undefined);
    refresh();
    return !failure;
  };
  return { act, error, isBusy };
}

const POLL = 5000;
const PATIENCE = 120_000;

/** A fetch is a job in a queue, so its end is not in the answer. It is over when
    the date is another. */
function createFetching(service: () => Service, refresh: () => void) {
  const [since, setSince] = createSignal<{ date: string | null }>();
  const isFetching = createMemo(() => {
    const before = since();
    return before !== undefined && before.date === service().last_fetched_at;
  });
  createEffect(() => {
    if (isFetching()) {
      const again = setInterval(refresh, POLL);
      const enough = setTimeout(() => setSince(), PATIENCE);
      onCleanup(() => {
        clearInterval(again);
        clearTimeout(enough);
      });
    }
  });
  return { isFetching, setSince };
}

function Facts(props: { service: Service; isFetching: boolean }) {
  return (
    <dl>
      <Show when={props.service.connected_as}>
        {(account) => (
          <div>
            <dt>Account</dt>
            <dd>{account()}</dd>
          </div>
        )}
      </Show>
      <Show when={props.isFetching || props.service.last_fetched_at}>
        <div>
          <dt>Fetched</dt>
          <dd>
            <Show
              when={!props.isFetching && props.service.last_fetched_at}
              fallback="Fetching"
            >
              {(date) => (
                <A href={`/record/source/${props.service.source_id}`}>
                  <time datetime={date()}>{DAY.format(new Date(date()))}</time>
                </A>
              )}
            </Show>
          </dd>
        </div>
      </Show>
    </dl>
  );
}

/** What it brings, how it goes, and everything that can be done with it. */
function Everything(props: { service: Service; refresh: () => void }) {
  const refresh = () => {
    props.refresh();
  };
  const { act, error, isBusy } = createAct(refresh);
  const { isFetching, setSince } = createFetching(() => props.service, refresh);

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
  const canDisconnect = () => props.service.is_connected && hasAccount();

  return (
    <>
      <p>{props.service.brings}</p>
      <Show when={error()}>{(message) => <Alert>{message()}</Alert>}</Show>
      <Show when={props.service.last_error}>
        {(cause) => (
          <Alert>
            {describe(`Fetch from ${props.service.name}`, { message: cause() })}
          </Alert>
        )}
      </Show>
      <Show
        when={
          props.service.can_switch && props.service.status !== "Not connected"
        }
      >
        <Toggle
          label={`Use ${props.service.name}`}
          note="Off means that nothing is fetched. What it has fetched stays"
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
      <Facts service={props.service} isFetching={isFetching()} />
      <Show when={hasAccount()}>
        <Connect service={props.service} act={act} />
      </Show>
      <Show when={props.service.can_fetch || canDisconnect()}>
        <p>
          <Show when={props.service.can_fetch}>
            <button
              type="button"
              disabled={isBusy() || isFetching()}
              onClick={() => void fetchNow()}
            >
              <Icon name="refresh-cw" /> Fetch now
            </button>
          </Show>
          <Show when={canDisconnect()}>
            <button
              type="button"
              disabled={isBusy()}
              onClick={() =>
                void act(`Disconnect ${props.service.name}`, () =>
                  supabase.rpc("disconnect_service", {
                    service_key: props.service.source_key,
                  }),
                )
              }
            >
              <Icon name="unplug" /> Disconnect
            </button>
          </Show>
        </p>
      </Show>
    </>
  );
}

export const createServices = () =>
  createLive("services", ["settings"], readServices);

/** The way back, where the menu does not have it. */
function Back(props: { href: string; children: string }) {
  return (
    <p data-back>
      <A href={props.href}>
        <Icon name="chevron-left" /> {props.children}
      </A>
    </p>
  );
}

/** One row that leads on. What is said at its end is only what is unusual. */
function Leading(props: {
  href: string;
  icon?: Name;
  name: string;
  about: string;
  unusual?: string | undefined;
}) {
  return (
    <li>
      <A href={props.href}>
        <Show when={props.icon}>{(name) => <Icon name={name()} />}</Show>
        <span>
          {props.name}
          <small>{props.about}</small>
        </span>
        <Show when={props.unusual}>{(what) => <small>{what()}</small>}</Show>
        <Icon name="chevron-right" />
      </A>
    </li>
  );
}

/** One that needs him: what he misses, and the way to do something about it. */
function Waiting(props: { service: Service }) {
  const verb = () => (props.service.status === "Failing" ? "Fix" : "Connect");
  return (
    <li>
      <Icon name={sectionIcon(slug(props.service.medium))} />
      <span>
        {props.service.name}
        <small>{props.service.brings}</small>
        <Show when={props.service.last_error}>
          {(cause) => <small data-wrong>{cause()}</small>}
        </Show>
      </span>
      <A
        href={pathOf(props.service)}
        data-button="first"
        aria-label={`${verb()} ${props.service.name}`}
      >
        {verb()}
      </A>
    </li>
  );
}

/** What needs him, and then one row for each kind of media. */
function Overview(props: { services: ReadonlyArray<Service> }) {
  const waiting = () => props.services.filter((service) => needsHim(service));
  const rest = () =>
    byMedium(props.services.filter((service) => !needsHim(service)));
  // One service is the page of its kind.
  const href = ({ medium, services }: ReturnType<typeof rest>[number]) => {
    const [only] = services;
    const all = props.services.filter((service) => service.medium === medium);
    return only && all.length === 1 ? pathOf(only) : mediumPath(medium);
  };
  const off = (services: ReadonlyArray<Service>) => {
    const count = services.filter(({ is_on: isOn }) => !isOn).length;
    return count > 0 ? `${String(count)} off` : undefined;
  };
  return (
    <>
      <Show when={waiting().length > 0}>
        <section>
          <h2>Needs you</h2>
          <ul data-services="waiting">
            <For each={waiting()}>
              {(service) => <Waiting service={service} />}
            </For>
          </ul>
        </section>
      </Show>
      <section>
        <Show when={waiting().length > 0}>
          <h2>Everything else</h2>
        </Show>
        <ul data-services>
          <For each={rest()}>
            {(group) => (
              <Leading
                href={href(group)}
                icon={sectionIcon(slug(group.medium))}
                name={group.medium}
                about={group.services.map(({ name }) => name).join(", ")}
                unusual={off(group.services)}
              />
            )}
          </For>
        </ul>
      </section>
    </>
  );
}

type Returned = { connected?: string; problem?: string };

/** Everything data comes from. A sign-in at a service ends here. */
export function Services() {
  const live = createServices();
  const [returned, setReturned] = useSearchParams<Returned>();
  // Said once, and not again when the page is opened from the history.
  const { connected, problem } = returned;
  onMount(() => {
    setReturned(
      { connected: undefined, problem: undefined },
      { replace: true },
    );
  });

  return (
    <>
      <Title>Services</Title>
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
        {(answer) => <Overview services={answer().services} />}
      </Fetched>
    </>
  );
}

const UNUSUAL = [...WAITING, "Off"];

/** The services for one kind of media. */
export function MediumServices(props: { medium: string }) {
  const live = createServices();
  return (
    <>
      <Back href={SERVICES_PATH}>Services</Back>
      <Fetched live={live} pending={<Pending noun="services" shape="rows" />}>
        {(answer) => {
          const group = () =>
            byMedium(answer().services).find(
              ({ medium }) => slug(medium) === props.medium,
            );
          return (
            <Show when={group()} fallback={<NotFound />}>
              {(found) => (
                <>
                  <Title>{found().medium}</Title>
                  <ul data-services>
                    <For each={found().services}>
                      {(service) => (
                        <Leading
                          href={pathOf(service)}
                          name={service.name}
                          about={service.brings}
                          unusual={UNUSUAL.find(
                            (status) => status === service.status,
                          )}
                        />
                      )}
                    </For>
                  </ul>
                </>
              )}
            </Show>
          );
        }}
      </Fetched>
    </>
  );
}

/** One service, by its name in the database. */
export function ServicePage(props: { name: string }) {
  const live = createServices();
  onMount(() => {
    // Back from a service without having loaded the page again.
    window.addEventListener("pageshow", live.refresh);
    onCleanup(() => {
      window.removeEventListener("pageshow", live.refresh);
    });
  });
  return (
    <Fetched live={live} pending={<Pending noun="services" shape="facts" />}>
      {(answer) => {
        const service = () =>
          answer().services.find(({ source_key: key }) => key === props.name);
        const isAlone = ({ medium }: Service) =>
          answer().services.filter((other) => other.medium === medium)
            .length === 1;
        return (
          <Show when={service()} fallback={<NotFound />}>
            {(found) => (
              <div data-service>
                <Show
                  when={isAlone(found())}
                  fallback={
                    <Back href={mediumPath(found().medium)}>
                      {found().medium}
                    </Back>
                  }
                >
                  <Back href={SERVICES_PATH}>Services</Back>
                </Show>
                <Title>{found().name}</Title>
                <Everything service={found()} refresh={live.refresh} />
              </div>
            )}
          </Show>
        );
      }}
    </Fetched>
  );
}
