-- Keeping the exchange rates current, from inside Postgres.
--
-- `pg_net` is asynchronous: http_get returns a request id immediately and the
-- response arrives later in net._http_response. So this is two jobs — one that
-- asks, one that reads the answer — and a small table remembering which request
-- was ours, because net._http_response does not record the URL it came from.

create extension if not exists pg_net with schema extensions;
create extension if not exists pg_cron;

create table public.exchange_rate_fetches (
  id bigint not null generated always as identity,
  request_id bigint not null,
  currencies text not null,
  requested_at timestamp with time zone not null default now(),
  collected_at timestamp with time zone,
  status_code integer,
  rows_written integer,
  error text,
  constraint exchange_rate_fetches_pkey primary key (id),
  constraint exchange_rate_fetches_request_id_key unique (request_id)
);

alter table public.exchange_rate_fetches enable row level security;

create policy exchange_rate_fetches_read on public.exchange_rate_fetches
  for select to authenticated using (true);

-- Ask Norges Bank for every currency the subscriptions actually use. NOK is
-- excluded because its rate is a definition, not a quote. Extending this to the
-- other tables that carry a currency is one `union` away.
create or replace function public.request_exchange_rates()
returns bigint
language plpgsql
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
      'https://data.norges-bank.no/api/data/EXR/B.%s.NOK.SP?format=sdmx-json&lastNObservations=1',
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
as $$
declare
  f record;
  doc jsonb;
  written integer;
  total integer := 0;
begin
  for f in
    select * from public.exchange_rate_fetches
    where collected_at is null
    order by requested_at
  loop
    select r.status_code, nullif(r.content, '')::jsonb
    into f.status_code, doc
    from net._http_response r
    where r.id = f.request_id;

    -- Not arrived yet, or already expired out of pg_net's response table.
    if not found then
      continue;
    end if;

    if f.status_code <> 200 or doc is null then
      update public.exchange_rate_fetches
      set collected_at = now(),
          status_code = f.status_code,
          error = format('Norges Bank returned %s', coalesce(f.status_code::text, 'no status'))
      where id = f.id;
      continue;
    end if;

    with d as (
      select doc->'data' as body
    ),
    dims as (
      select ord - 1 as position, dim->>'id' as dimension, dim->'values' as values
      from d, jsonb_array_elements(body->'structure'->'dimensions'->'series')
        with ordinality as t(dim, ord)
    ),
    periods as (
      select obs->'values' as values
      from d, jsonb_array_elements(body->'structure'->'dimensions'->'observation') as t(obs)
      where obs->>'id' = 'TIME_PERIOD'
    ),
    attributes as (
      select ord - 1 as position, a->>'id' as attribute, a->'values' as values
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
      select currency, quoted_on, observed / power(10, unit_mult)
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
  end loop;

  return total;
end;
$$;

-- Norges Bank publishes once per business day, in the afternoon. Rather than
-- reason about when that is in UTC across daylight saving, ask every hour over
-- the window it could land in: the insert is idempotent on (currency,
-- quoted_on), so a repeat costs one query and writes nothing.
select cron.schedule(
  'request-exchange-rates',
  '0 15-20 * * 1-5',
  'select public.request_exchange_rates()'
);

select cron.schedule(
  'collect-exchange-rates',
  '15 15-20 * * 1-5',
  'select public.collect_exchange_rates()'
);
