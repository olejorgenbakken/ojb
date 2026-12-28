-- Reads the prices of the wishlist twice a day, so a sale is noticed.
--
-- Each shop answers for every game in one request. pg_net answers later, so one
-- job asks and another reads, as for the exchange rates. The runs are kept with
-- the other imports, so a shop that stops answering shows up in the update log.

insert into app_private.sync_sources
  (source_key, display_name, domain, enabled, cadence)
values
  ('steam_prices', 'Steam prices', 'games', true, 'daily'),
  ('app_store_prices', 'App Store prices', 'games', true, 'daily');

create function app_private.request_game_prices()
returns void
language plpgsql
set search_path = ''
as $$
declare
  shop record;
begin
  for shop in
    select
      store,
      case store
        when 'steam' then
          'https://store.steampowered.com/api/appdetails'
          || '?cc=no&filters=price_overview&appids='
        else 'https://itunes.apple.com/lookup?country=no&id='
      end || string_agg(distinct store_item_id, ',') as url
    from public.game_wishlist_full
    where removed_at is null and listing_id is not null
    group by store
  loop
    insert into app_private.sync_runs (source_key, entity_type, details)
    values (
      shop.store || '_prices',
      'game_store_listings',
      jsonb_build_object(
        'request_id',
        net.http_get(shop.url, timeout_milliseconds := 60000)
      )
    );
    update app_private.sync_sources
    set last_started_at = now(), updated_at = now()
    where source_key = shop.store || '_prices';
  end loop;
end;
$$;

create function app_private.collect_game_prices()
returns void
language plpgsql
set search_path = ''
as $$
declare
  run record;
  answer record;
  seen integer;
  changed integer;
  problem text;
begin
  for run in
    select id, source_key, started_at, (details ->> 'request_id')::bigint as request_id
    from app_private.sync_runs
    where source_key in ('steam_prices', 'app_store_prices')
      and status = 'running'
    order by started_at
  loop
    problem := null;
    seen := 0;
    changed := 0;
    -- Each shop fails alone.
    begin
      select status_code, content, error_msg into answer
      from net._http_response
      where id = run.request_id;

      if not found then
        if run.started_at > now() - interval '1 hour' then
          continue;
        end if;
        raise exception 'No answer within an hour';
      elsif answer.status_code is distinct from 200 then
        raise exception 'The shop answered %',
          coalesce(answer.status_code::text, answer.error_msg, 'nothing');
      end if;

      with quoted as (
        -- Steam counts in øre. A game without a price has no price_overview.
        select
          'steam' as store,
          app.key as item,
          app.value #>> '{data,price_overview,currency}' as currency,
          (app.value #>> '{data,price_overview,final}')::numeric / 100 as price,
          (app.value #>> '{data,price_overview,initial}')::numeric / 100
            as full_price
        from jsonb_each(
          case run.source_key when 'steam_prices'
            then answer.content::jsonb else '{}' end
        ) as app
        union all
        select
          'app_store',
          app ->> 'trackId',
          app ->> 'currency',
          (app ->> 'price')::numeric,
          null
        from jsonb_array_elements(
          case run.source_key when 'app_store_prices'
            then answer.content::jsonb -> 'results' else '[]' end
        ) as app
      ),
      before as (
        select
          listing.id,
          listing.price_nok,
          listing.regular_price_nok,
          listing.on_geforce_now,
          trim_scale(quoted.price) as price,
          -- The App Store only says what a game costs now, so its full price is
          -- what it cost before it went down.
          trim_scale(case
            when quoted.store = 'steam' then quoted.full_price
            when quoted.price < greatest(
              listing.regular_price_nok, listing.price_nok
            ) then greatest(listing.regular_price_nok, listing.price_nok)
          end) as full_price
        from quoted
        join public.game_store_listings as listing
          on listing.store = quoted.store
          and listing.store_item_id = quoted.item
          and listing.country = 'NO'
        where quoted.currency = 'NOK' and quoted.price is not null
      ),
      checked as (
        update public.game_store_listings as listing
        set
          price_nok = before.price,
          regular_price_nok = before.full_price,
          discount_pct = round(100 * (1 - before.price / nullif(before.full_price, 0))),
          is_free = before.price = 0,
          is_coming_soon = false,
          last_checked_at = now(),
          last_error = null
        from before
        where listing.id = before.id
        returning listing.id, listing.discount_pct
      ),
      kept as (
        insert into public.game_price_snapshots (
          listing_id, checked_at, price_nok, regular_price_nok, discount_pct,
          on_geforce_now
        )
        select
          id, now(), before.price, before.full_price, checked.discount_pct,
          before.on_geforce_now
        from before
        join checked using (id)
        where before.price is distinct from before.price_nok
        returning 1
      )
      select (select count(*) from checked), (select count(*) from kept)
      into seen, changed;

      if seen = 0 then
        raise exception 'The answer had no prices in it';
      end if;
    exception when others then
      problem := sqlerrm;
    end;

    update app_private.sync_runs
    set
      status = case when problem is null then 'succeeded' else 'failed' end,
      finished_at = now(),
      items_seen = seen,
      rows_updated = changed,
      error_count = case when problem is null then 0 else 1 end,
      error = problem
    where id = run.id;
    update app_private.sync_sources
    set
      last_succeeded_at =
        case when problem is null then now() else last_succeeded_at end,
      last_error = problem,
      updated_at = now()
    where source_key = run.source_key;
  end loop;
end;
$$;

revoke execute on function
  app_private.request_game_prices(),
  app_private.collect_game_prices()
from public, anon, authenticated;

-- In UTC. Steam changes its prices at 17 or 18, depending on summer time.
select cron.schedule(
  'request-game-prices', '10 6,18 * * *',
  'select app_private.request_game_prices()'
);
select cron.schedule(
  'collect-game-prices', '15 6,18 * * *',
  'select app_private.collect_game_prices()'
);
