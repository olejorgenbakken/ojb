-- Exchange rates, so an amount in any currency can be shown in NOK.
--
-- Rates come from Norges Bank, which publishes once per business day and needs
-- no key or account. One row per currency per published date, never
-- overwritten, so a figure shown last week can be recomputed exactly as it was.
--
-- The column names follow the schema's own vocabulary: `currency` rather than
-- `currency_code`, `numeric` rather than integer minor units, `created_at` on
-- every table (references/data.md).

create table public.exchange_rates (
  id uuid not null default gen_random_uuid(),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  quoted_on date not null,
  -- NOK per one unit of `currency`. Norges Bank quotes some currencies per 100
  -- units; normalising to one unit is the ingestion's job, so that every reader
  -- of this table can multiply without knowing which.
  rate_nok numeric not null check (rate_nok > 0),
  created_at timestamp with time zone default now(),
  constraint exchange_rates_pkey primary key (id),
  constraint exchange_rates_currency_quoted_on_key unique (currency, quoted_on)
);

alter table public.exchange_rates enable row level security;

-- A published exchange rate is a public fact, not anyone's data.
create policy exchange_rates_read on public.exchange_rates
  for select to authenticated using (true);

-- NOK against itself, so a NOK-priced row needs no special case in any query.
-- Dated far in the past because it was never quoted: it is a definition.
insert into public.exchange_rates (currency, quoted_on, rate_nok)
values ('NOK', date '1970-01-01', 1)
on conflict (currency, quoted_on) do nothing;
