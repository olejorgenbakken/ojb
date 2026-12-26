import {
  createClient,
  isAuthImplicitGrantRedirectError,
  REALTIME_SUBSCRIBE_STATES,
} from "@supabase/supabase-js";
import type { Provider, Session } from "@supabase/supabase-js";
import {
  createResource,
  createSignal,
  createUniqueId,
  For,
  Match,
  onCleanup,
  Show,
  Suspense,
  Switch,
} from "solid-js";

import type { Database } from "../database.types";

declare global {
  interface ImportMetaEnv {
    readonly VITE_SUPABASE_URL: string;
    readonly VITE_SUPABASE_ANON_KEY: string;
  }
}

const supabase = createClient<Database>(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_ANON_KEY,
  { auth: { flowType: "pkce" } },
);

const kroner = new Intl.NumberFormat("nb-NO", {
  style: "currency",
  currency: "NOK",
  maximumFractionDigits: 0,
});
const dayAndMonth = new Intl.DateTimeFormat("en-GB", {
  day: "numeric",
  month: "long",
  timeZone: "UTC",
});

function formatDay(date: string) {
  return dayAndMonth.format(new Date(date));
}

function describe(
  operation: string,
  error: { code?: string | undefined; message: string },
) {
  return `${operation} failed: ${error.message} (${error.code ?? "no code"})`;
}

async function fetchSubscriptions() {
  const [totals, list] = await Promise.all([
    supabase.from("subscription_totals_nok").select().single(),
    supabase
      .from("subscriptions_nok")
      .select("id, service, plan, billing_period, renewal_date, price_nok")
      // The same rows the totals view counts.
      .in("status", ["active", "trial"])
      .order("service"),
  ]);
  if (totals.error) {
    return { error: describe("Read subscription_totals_nok", totals.error) };
  }
  if (list.error) {
    return { error: describe("Read subscriptions_nok", list.error) };
  }
  return { totals: totals.data, list: list.data };
}

function formatPeriod(period: string | null) {
  return period === "one_time" ? "once" : (period ?? "Unknown");
}

function Total(props: { label: string; nok: number | null }) {
  return (
    <tr>
      <th scope="row">{props.label}</th>
      <td colspan="4">{kroner.format(props.nok ?? 0)}</td>
    </tr>
  );
}

function Subscriptions() {
  const [result, { refetch }] = createResource(fetchSubscriptions);
  const [liveError, setLiveError] = createSignal<string>();

  const table = { event: "*", schema: "public" } as const;
  const update = () => void refetch();
  const channel = supabase
    // A name of its own, because removing the last one takes a round trip.
    .channel(createUniqueId(), {
      // Without `wait` it reports subscribed before changes are delivered.
      config: { postgres_changes_options: { wait: true } },
    })
    // The views cannot be watched, so these are the tables behind them.
    .on("postgres_changes", { ...table, table: "subscriptions" }, update)
    .on("postgres_changes", { ...table, table: "exchange_rates" }, update)
    .subscribe((status, error) => {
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

  // `latest`, because a read of `result()` shows the fallback on every refetch.
  return (
    <Suspense fallback={<p>Fetched 0 subscriptions</p>}>
      <Show when={liveError()}>{(error) => <p role="alert">{error()}</p>}</Show>
      <Show when={result.latest?.error}>
        {(error) => <p role="alert">{error()}</p>}
      </Show>
      <Show when={result.latest?.list}>
        {(list) => (
          <Show when={list().length} fallback={<p>No subscriptions</p>}>
            <table>
              <thead>
                <tr>
                  <th scope="col">Service</th>
                  <th scope="col">Plan</th>
                  <th scope="col">Renews</th>
                  <th scope="col">Billed</th>
                  <th scope="col">Price</th>
                </tr>
              </thead>
              <tbody>
                <For each={list()}>
                  {(subscription) => (
                    <tr>
                      <th scope="row">{subscription.service}</th>
                      <td>{subscription.plan}</td>
                      <td>
                        <Show when={subscription.renewal_date}>
                          {(date) => (
                            <time datetime={date()}>{formatDay(date())}</time>
                          )}
                        </Show>
                      </td>
                      <td>{formatPeriod(subscription.billing_period)}</td>
                      <td>
                        {subscription.price_nok === null
                          ? "Unknown"
                          : kroner.format(subscription.price_nok)}
                      </td>
                    </tr>
                  )}
                </For>
              </tbody>
              <Show when={result.latest?.totals}>
                {(totals) => (
                  <tfoot>
                    <Total
                      label="Total per month"
                      nok={totals().monthly_price_nok}
                    />
                    <Total
                      label="Total per year"
                      nok={totals().yearly_price_nok}
                    />
                  </tfoot>
                )}
              </Show>
            </table>
            <Show when={result.latest?.totals?.incomplete_count}>
              {(count) => (
                <p>
                  {count()} of {result.latest?.totals?.subscription_count} not
                  in the total: price, currency, rate or billing period missing
                </p>
              )}
            </Show>
            <Show when={result.latest?.totals?.rate_quoted_on}>
              {(date) => <p>Exchange rate from {formatDay(date())}</p>}
            </Show>
          </Show>
        )}
      </Show>
    </Suspense>
  );
}

export default function Home() {
  const [session, setSession] = createSignal<Session | null>();
  const [authError, setAuthError] = createSignal<string>();

  const { data } = supabase.auth.onAuthStateChange((_event, next) => {
    setSession(next);
  });
  onCleanup(() => {
    data.subscription.unsubscribe();
  });

  // Resolves once the redirect back from a provider has been handled, and is
  // the only place a refused sign-in is reported.
  async function reportRedirectError() {
    const { error } = await supabase.auth.initialize();
    if (!error) {
      return;
    }
    const code = isAuthImplicitGrantRedirectError(error)
      ? error.details?.code
      : error.code;
    setAuthError(describe("Sign-in", { code, message: error.message }));
  }
  void reportRedirectError();

  async function signIn(provider: Provider) {
    const { error } = await supabase.auth.signInWithOAuth({
      provider,
      options: { redirectTo: location.origin },
    });
    if (error) {
      setAuthError(describe("Sign-in", error));
    }
  }

  async function signOut() {
    const { error } = await supabase.auth.signOut({ scope: "local" });
    if (error) {
      setAuthError(describe("Sign-out", error));
    }
  }

  return (
    <main>
      <h1>Subscriptions</h1>
      <Show when={authError()}>{(error) => <p role="alert">{error()}</p>}</Show>
      <Switch>
        <Match when={session() === null}>
          <p>
            <button type="button" onClick={() => void signIn("github")}>
              Sign in with GitHub
            </button>{" "}
            <button type="button" onClick={() => void signIn("google")}>
              Sign in with Google
            </button>
          </p>
        </Match>
        <Match when={session()?.user.id}>
          <Subscriptions />
          <p>
            <button type="button" onClick={() => void signOut()}>
              Sign out
            </button>
          </p>
        </Match>
      </Switch>
    </main>
  );
}
