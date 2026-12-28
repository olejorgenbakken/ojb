-- Stores how many plays arrived each day instead of counting on every read.
--
-- The updates went through every play for one line of text, and the menu, the
-- overview and the notifications all read them.

create table public.listening_arrivals (
  day date primary key,
  play_count integer not null,
  latest_at timestamptz not null
);

alter table public.listening_arrivals enable row level security;

create policy listening_arrivals_read on public.listening_arrivals
  for select to authenticated using (true);

revoke all on public.listening_arrivals from anon, authenticated;
grant select on public.listening_arrivals to authenticated;

-- Writes only the days that changed, as the rankings do.
create function app_private.count_arrivals()
returns void
language sql
set search_path = ''
as $$
  merge into public.listening_arrivals as stored
  using (
    select
      (created_at at time zone 'Europe/Oslo')::date as day,
      count(*)::int as play_count,
      max(created_at) as latest_at
    from public.listening_history
    group by (created_at at time zone 'Europe/Oslo')::date
  ) as counted
  on stored.day = counted.day
  when matched and (stored.play_count, stored.latest_at)
    is distinct from (counted.play_count, counted.latest_at) then
    update set play_count = counted.play_count, latest_at = counted.latest_at
  when not matched then
    insert (day, play_count, latest_at)
    values (counted.day, counted.play_count, counted.latest_at)
  when not matched by source then delete;
$$;

revoke all on function app_private.count_arrivals()
  from public, anon, authenticated;

select app_private.count_arrivals();

create or replace view public.updates
with (security_invoker = on) as
with arrived as (
  select
    'watched/' || watched.id as id,
    'Watched' as what,
    'titles' as noun,
    coalesce(movie.title, series.title) as title,
    watched.created_at as happened_at,
    coalesce('film/' || movie.id, 'series/' || series.id) as title_link,
    coalesce(movie.image_url, series.image_url) as image
  from public.watch_history as watched
  left join public.movies as movie on movie.id = watched.movie_id
  left join public.tv_shows as series on series.id = watched.tv_show_id
  union all
  select
    'watchlist/' || wished.id,
    'Added to the watchlist',
    'titles',
    coalesce(movie.title, series.title),
    wished.created_at,
    coalesce('film/' || movie.id, 'series/' || series.id),
    coalesce(movie.image_url, series.image_url)
  from public.watchlist as wished
  left join public.movies as movie on movie.id = wished.movie_id
  left join public.tv_shows as series on series.id = wished.tv_show_id
  union all
  select
    'game/' || game.id,
    'Added to the library',
    'games',
    game.name,
    game.created_at,
    'game/' || game.game_title_id,
    coalesce(title.image_url, title.header_image)
  from public.games as game
  left join public.game_titles as title on title.id = game.game_title_id
  where game.status is distinct from 'cancelled'
  union all
  select
    'wishlist/' || wished.id,
    'Added to the wishlist',
    'games',
    title.title,
    wished.created_at,
    'game/' || title.id,
    coalesce(title.image_url, title.header_image)
  from public.game_wishlist as wished
  join public.game_titles as title on title.id = wished.game_title_id
  where wished.removed_at is null
  union all
  select
    'unlock/' || unlocked.id,
    'Achievement unlocked',
    'achievements',
    unlocked.achievement_name,
    unlocked.created_at,
    'achievement/' || unlocked.id,
    coalesce(title.image_url, title.header_image)
  from public.achievement_unlocks as unlocked
  left join public.game_titles as title on title.id = unlocked.game_title_id
  union all
  select
    'book/' || id,
    'Book added',
    'books',
    title,
    created_at,
    'book/' || id,
    coalesce(image_url, cover_url)
  from public.books
  union all
  select
    'subscription/' || id,
    'Subscription added',
    'subscriptions',
    service,
    created_at,
    'subscription/' || id,
    null
  from public.subscriptions
),
counted as (
  select
    arrived.*,
    (happened_at at time zone 'Europe/Oslo')::date as day,
    count(*) over (
      partition by what, (happened_at at time zone 'Europe/Oslo')::date
    ) as total
  from arrived
  where happened_at > now() - interval '60 days'
),
found as (
  select
    id, what, title, happened_at, false as is_urgent, title_link, image
  from counted
  where total <= 10
  union all
  -- An import of hundreds is one update.
  select
    noun || '/' || what || '/' || day,
    what,
    total || ' ' || noun,
    max(happened_at),
    false,
    null,
    null
  from counted
  where total > 10
  group by what, noun, day, total
  union all
  select
    'plays/' || day,
    'Listened to',
    play_count || case play_count when 1 then ' track' else ' tracks' end,
    latest_at,
    false,
    null,
    null
  from public.listening_arrivals
  where latest_at > now() - interval '60 days'
  union all
  select
    'event/' || id,
    'Event on ' || to_char(
      event_date at time zone 'Europe/Oslo', 'FMDD FMMonth, HH24:MI'
    ),
    title,
    event_date - interval '1 day',
    true,
    null,
    null
  from public.tickets_events
  where status is distinct from 'cancelled'
    and event_date - interval '1 day'
      between now() - interval '60 days' and now()
  union all
  select
    'renewal/' || id || '/' || renewal_date,
    'Renews on ' || to_char(renewal_date, 'FMDD FMMonth'),
    service,
    (renewal_date - 3 + time '09:00') at time zone 'Europe/Oslo',
    true,
    'subscription/' || id,
    null
  from public.subscriptions
  where status in ('active', 'trial')
    and (renewal_date - 3 + time '09:00') at time zone 'Europe/Oslo'
      between now() - interval '60 days' and now()
  union all
  select
    'price/' || price.id,
    'Price down to ' || round(price.price_nok) || ' kr',
    title.title,
    price.checked_at,
    true,
    'game/' || title.id,
    coalesce(title.image_url, title.header_image)
  from (
    select
      snapshot.*,
      lag(price_nok) over (partition by listing_id order by checked_at)
        as price_before
    from public.game_price_snapshots as snapshot
  ) as price
  join public.game_store_listings as listing on listing.id = price.listing_id
  join public.game_titles as title on title.id = listing.game_title_id
  where price.price_nok < price.price_before
    and price.checked_at > now() - interval '60 days'
  union all
  select
    'import/' || source_key || '/' || failed_since,
    'Import failing',
    name,
    failed_since,
    true,
    null,
    null
  from public.failing_imports()
)
select
  id,
  what,
  title,
  happened_at,
  is_urgent,
  title_link,
  public.small_image(image) as square_image
from found
where title is not null;

alter publication supabase_realtime add table public.listening_arrivals;

select cron.alter_job(
  jobid,
  command := 'select app_private.rank_listening(), app_private.count_arrivals()'
)
from cron.job
where jobname = 'rank-listening';
