-- What the subscriptions app reads: prices in NOK, and the totals.
--
-- The arithmetic is here rather than in a client because three clients are
-- planned — web, iOS and macOS — and the day two of them disagree about a total
-- is the day you learn they were ever different (references/data.md).
--
-- `security_invoker` so the caller's row-level security applies to the base
-- table. Without it a view is a hole straight through RLS.

create or replace view public.subscriptions_nok
with (security_invoker = on) as
select
  s.id,
  s.service,
  s.plan,
  s.provider,
  s.category_id,
  s.account_id,
  s.status,
  s.billing_period,
  s.price,
  s.currency,
  s.renewal_date,
  -- Null, not a guess, when the price or the currency is missing or no rate has
  -- been fetched yet. A missing number is visible on screen; a wrong one is not.
  round(s.price * r.rate_nok, 2) as price_nok,
  r.quoted_on as rate_quoted_on
from public.subscriptions s
left join lateral (
  select e.rate_nok, e.quoted_on
  from public.exchange_rates e
  where e.currency = s.currency
  order by e.quoted_on desc
  limit 1
) r on true;

create or replace view public.subscription_totals_nok
with (security_invoker = on) as
with recurring as (
  select
    price_nok,
    rate_quoted_on,
    -- How many times a year this is charged. `one_time` is not recurring and a
    -- null period is unknown, so both are null here and fall out of the sums
    -- below rather than being guessed at.
    case billing_period
      when 'weekly' then 52
      when 'monthly' then 12
      when 'quarterly' then 4
      when 'yearly' then 1
    end as charges_per_year
  from public.subscriptions_nok
  -- Only what is actually being paid for. `expired`, `cancelled`, `paused` and
  -- `unknown` are excluded; `trial` is included because it renews into a real
  -- charge unless cancelled.
  where status in ('active', 'trial')
)
select
  round(sum(price_nok * charges_per_year) / 12, 2) as monthly_price_nok,
  round(sum(price_nok * charges_per_year), 2) as yearly_price_nok,
  -- The oldest rate behind either figure: the honest "as of" for the whole
  -- total, since a total is only as current as its stalest input.
  min(rate_quoted_on) as rate_quoted_on,
  -- sum() ignores nulls, so a subscription with no price, no currency, no rate
  -- or no billing period is silently absent from both figures above. This count
  -- is how a client knows the total is incomplete and can say so, instead of
  -- showing a number that is quietly too low.
  count(*) filter (
    where price_nok is null or charges_per_year is null
  ) as incomplete_count,
  count(*) as subscription_count
from recurring;
