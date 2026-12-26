import { For, Show } from "solid-js";

import { createLive, failed, Fetched } from "../live";
import { supabase } from "../supabase";
import { Title } from "../title";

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
    return failed("Read subscription_totals_nok", totals.error);
  }
  if (list.error) {
    return failed("Read subscriptions_nok", list.error);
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

export default function Subscriptions() {
  const live = createLive(
    ["subscriptions", "exchange_rates"],
    fetchSubscriptions,
  );

  return (
    <>
      <Title>Subscriptions</Title>
      <Fetched live={live} noun="subscriptions">
        {(value) => (
          <Show when={value().list.length} fallback={<p>No subscriptions</p>}>
            <table>
              <thead>
                <tr>
                  <th scope="col">Service</th>
                  <th scope="col" data-wide>
                    Plan
                  </th>
                  <th scope="col">Renews</th>
                  <th scope="col" data-wide>
                    Billed
                  </th>
                  <th scope="col">Price</th>
                </tr>
              </thead>
              <tbody>
                <For each={value().list}>
                  {(subscription) => (
                    <tr>
                      <th scope="row">{subscription.service}</th>
                      <td data-wide>{subscription.plan}</td>
                      <td>
                        <Show when={subscription.renewal_date}>
                          {(date) => (
                            <time datetime={date()}>{formatDay(date())}</time>
                          )}
                        </Show>
                      </td>
                      <td data-wide>
                        {formatPeriod(subscription.billing_period)}
                      </td>
                      <td>
                        {subscription.price_nok === null
                          ? "Unknown"
                          : kroner.format(subscription.price_nok)}
                      </td>
                    </tr>
                  )}
                </For>
              </tbody>
              <tfoot>
                <Total
                  label="Total per month"
                  nok={value().totals.monthly_price_nok}
                />
                <Total
                  label="Total per year"
                  nok={value().totals.yearly_price_nok}
                />
              </tfoot>
            </table>
            <Show when={value().totals.incomplete_count}>
              {(count) => (
                <p>
                  {count()} of {value().totals.subscription_count} not in the
                  total: price, currency, rate or billing period missing
                </p>
              )}
            </Show>
            <Show when={value().totals.rate_quoted_on}>
              {(date) => <p>Exchange rate from {formatDay(date())}</p>}
            </Show>
          </Show>
        )}
      </Fetched>
    </>
  );
}
