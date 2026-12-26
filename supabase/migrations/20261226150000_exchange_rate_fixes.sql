-- Corrections to the four migrations before this one, which had already been run
-- when these were found. Safe to run more than once.
--
-- 1. collect_exchange_rates() raised "operator does not exist: jsonb ->> bigint"
--    on every call, so no rate was ever stored.
-- 2. One malformed response blocked every fetch behind it, and a gap in the
--    rates was never filled.
-- 3. A NOK subscription dated the whole total 1 January 1970.
-- 4. Access depended on the project's default grants, and anyone holding the
--    anon key could call both functions.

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
  -- Null for NOK: its rate is a definition, and the placeholder date it is
  -- stored under would otherwise surface as "rate 1 January 1970".
  case when s.currency <> 'NOK' then r.quoted_on end as rate_quoted_on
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
  -- total, since a total is only as current as its stalest input. Only rows
  -- that reach the sums count, and it is null when no conversion was needed.
  min(rate_quoted_on) filter (
    where price_nok is not null and charges_per_year is not null
  ) as rate_quoted_on,
  -- sum() ignores nulls, so a subscription with no price, no currency, no rate
  -- or no billing period is silently absent from both figures above. This count
  -- is how a client knows the total is incomplete and can say so, instead of
  -- showing a number that is quietly too low.
  count(*) filter (
    where price_nok is null or charges_per_year is null
  ) as incomplete_count,
  count(*) as subscription_count
from recurring;

revoke all on table public.subscriptions_nok, public.subscription_totals_nok
  from anon, authenticated;
grant select on table public.subscriptions_nok, public.subscription_totals_nok
  to authenticated;

-- Supabase no longer grants new tables to the API roles by default, and older
-- projects grant them everything. Stating it gives both the same result.
revoke all on table public.exchange_rates, public.exchange_rate_fetches
  from anon, authenticated;
grant select on table public.exchange_rates, public.exchange_rate_fetches
  to authenticated;

-- Ask Norges Bank for every currency the subscriptions actually use. NOK is
-- excluded because its rate is a definition, not a quote. Extending this to the
-- other tables that carry a currency is one `union` away.
--
-- Ten observations rather than one, so an outage of up to two weeks fills its
-- own gaps on the next run. The ones already stored are ignored on insert.
create or replace function public.request_exchange_rates()
returns bigint
language plpgsql
set search_path = ''
as $$
declare
  currencies text;
  request_id bigint;
begin
  select string_agg(distinct currency, '+' order by currency)
  into currencies
  from public.subscriptions
  where currency is not null and currency <> 'NOK';

  if currencies is null then
    return null;
  end if;

  select net.http_get(
    format(
      'https://data.norges-bank.no/api/data/EXR/B.%s.NOK.SP?format=sdmx-json&lastNObservations=10',
      currencies
    )
  ) into request_id;

  insert into public.exchange_rate_fetches (request_id, currencies)
  values (request_id, currencies);

  return request_id;
end;
$$;

-- Read whatever has arrived and write one rate per currency per quoted date.
--
-- SDMX-JSON keeps almost nothing where it is used. A series is keyed
-- "0:0:1:0" — four *indices* into structure.dimensions.series — so the currency
-- has to be looked up by position, and an observation keyed "0" is an index
-- into structure.dimensions.observation, which is where the date lives.
create or replace function public.collect_exchange_rates()
returns integer
language plpgsql
set search_path = ''
as $$
declare
  f record;
  content text;
  doc jsonb;
  written integer;
  total integer := 0;
begin
  for f in
    select * from public.exchange_rate_fetches
    where collected_at is null
    order by requested_at
  loop
    -- Each fetch fails alone: without this, one malformed response would raise
    -- on every run and block the good ones queued behind it.
    begin
      select r.status_code, nullif(r.content, '')
      into f.status_code, content
      from net._http_response r
      where r.id = f.request_id;

      -- Not arrived yet. pg_net keeps a response for six hours, so past that it
      -- is not coming.
      if not found then
        if f.requested_at < now() - interval '6 hours' then
          update public.exchange_rate_fetches
          set collected_at = now(), error = 'No response within 6 hours'
          where id = f.id;
        end if;
        continue;
      end if;

      if f.status_code is distinct from 200 or content is null then
        update public.exchange_rate_fetches
        set collected_at = now(),
            status_code = f.status_code,
            error = format('Norges Bank returned %s', coalesce(f.status_code::text, 'no status'))
        where id = f.id;
        continue;
      end if;

      -- Parsed only once the status is known to be good, so an HTML error page
      -- is recorded as its status rather than as invalid JSON.
      doc := content::jsonb;

      with d as (
        select doc->'data' as body
      ),
      dims as (
        select (ord - 1)::int as position, dim->>'id' as dimension, dim->'values' as values
        from d, jsonb_array_elements(body->'structure'->'dimensions'->'series')
          with ordinality as t(dim, ord)
      ),
      periods as (
        select obs->'values' as values
        from d, jsonb_array_elements(body->'structure'->'dimensions'->'observation') as t(obs)
        where obs->>'id' = 'TIME_PERIOD'
      ),
      attributes as (
        select (ord - 1)::int as position, a->>'id' as attribute, a->'values' as values
        from d, jsonb_array_elements(body->'structure'->'attributes'->'series')
          with ordinality as t(a, ord)
      ),
      series as (
        select key as series_key, value as series
        from d, jsonb_each(body->'dataSets'->0->'series')
      ),
      observations as (
        select
          -- The currency, resolved through the dimension it belongs to rather
          -- than through a hardcoded position in the key.
          (
            select dims.values
              -> (string_to_array(s.series_key, ':'))[dims.position + 1]::int
              ->> 'id'
            from dims where dims.dimension = 'BASE_CUR'
          ) as currency,
          (
            select values -> o.key::int ->> 'id' from periods
          )::date as quoted_on,
          (o.value ->> 0)::numeric as observed,
          -- UNIT_MULT: how many units of the base currency the quote covers, as a
          -- power of ten. USD is 0 (per one dollar); SEK and JPY are 2 (per
          -- hundred). The SDMX description says to *multiply* the observation by
          -- 10^UNIT_MULT, which is the wrong direction and would make one yen
          -- worth six hundred kroner. Verified against live data 2026-12-26:
          -- divide. Do not "fix" this back.
          (
            select attributes.values
              -> (s.series->'attributes'->>attributes.position)::int
              ->> 'id'
            from attributes where attributes.attribute = 'UNIT_MULT'
          )::int as unit_mult
        from series s, jsonb_each(s.series->'observations') as o(key, value)
      ),
      written_rows as (
        insert into public.exchange_rates (currency, quoted_on, rate_nok)
        select currency, quoted_on, trim_scale(observed / power(10::numeric, unit_mult))
        from observations
        where currency is not null and quoted_on is not null
        on conflict (currency, quoted_on) do nothing
        returning 1
      )
      select count(*) into written from written_rows;

      update public.exchange_rate_fetches
      set collected_at = now(), status_code = 200, rows_written = written
      where id = f.id;

      total := total + written;
    exception when others then
      update public.exchange_rate_fetches
      set collected_at = now(), status_code = f.status_code, error = sqlerrm
      where id = f.id;
    end;
  end loop;

  return total;
end;
$$;

-- Only the cron jobs call these. A function in public is otherwise an RPC
-- endpoint anyone holding the anon key can invoke.
revoke execute on function public.request_exchange_rates() from public, anon, authenticated;
revoke execute on function public.collect_exchange_rates() from public, anon, authenticated;
