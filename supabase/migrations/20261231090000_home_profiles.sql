-- Three places to go: Home with the latest, the log, and Profiles with where the
-- data comes from. Everything else is a kind of media.

create view public.latest_list
with (security_invoker = on) as
with played as (
  select artist_id, max(played_at) as happened_at
  from (
    -- The newest only: the whole history is slow to read.
    select artist_id, played_at
    from public.listening_history
    where artist_id is not null
    order by played_at desc
    limit 300
  ) as recent
  group by artist_id
  order by happened_at desc
  limit 4
),
watched as (
  select movie_id, tv_show_id, max(watched_at) as happened_at
  from public.watch_history
  where watched_at is not null
  group by movie_id, tv_show_id
  order by happened_at desc
  limit 4
),
gamed as (
  select game_title_id, max(last_played_at) as happened_at
  from public.games_library
  where last_played_at is not null and game_title_id is not null
  group by game_title_id
  order by happened_at desc
  limit 4
),
-- As many of each, so that a day of music does not push out a film.
found as (
  select
    artist.name as title,
    'Listened to' as what,
    (played.happened_at at time zone 'Europe/Oslo')::date as happened_on,
    'artist/' || artist.id as title_link,
    artist.image_url as image
  from played
  join public.artists as artist on artist.id = played.artist_id
  union all
  select
    coalesce(movie.title, series.title),
    'Watched',
    (watched.happened_at at time zone 'UTC')::date,
    coalesce('film/' || movie.id, 'series/' || series.id),
    coalesce(movie.image_url, series.image_url)
  from watched
  left join public.movies as movie on movie.id = watched.movie_id
  left join public.tv_shows as series on series.id = watched.tv_show_id
  union all
  select
    title.title,
    'Played',
    gamed.happened_at,
    'game/' || title.id,
    coalesce(title.image_url, title.header_image)
  from gamed
  join public.game_titles as title on title.id = gamed.game_title_id
)
select
  row_number() over (order by happened_on desc, title, title_link)::int
    as position,
  title,
  what,
  happened_on,
  title_link,
  public.small_image(image) as square_image
from found
where title is not null;

-- The bookkeeping of the imports is private. These two show what a page needs of
-- it, and only to him.
create function public.import_sources()
returns table (
  id uuid,
  source_key text,
  name text,
  brings text,
  is_on boolean,
  how_often text,
  last_fetched_at timestamptz,
  last_error text
)
language sql stable security definer set search_path = '' as $$
  select
    source.id,
    source.source_key,
    case source.source_key
      when 'gmail' then 'Gmail'
      when 'google_calendar' then 'Google Calendar'
      when 'itunes_podcasts' then 'Apple Podcasts'
      when 'tubealfred_youtube' then 'YouTube'
      else source.display_name
    end,
    case source.domain
      when 'film_tv' then 'Film and TV'
      when 'youtube' then 'YouTube'
      when 'calendar' then 'Events'
      when 'gmail' then 'Events and orders'
      when 'apps.apple.com' then 'Apps'
      when 'cross_domain' then 'Details'
      else upper(left(source.domain, 1)) || replace(substr(source.domain, 2), '_', ' ')
    end,
    source.enabled,
    upper(left(source.cadence, 1)) || substr(source.cadence, 2),
    source.last_succeeded_at,
    left(source.last_error, 200)
  from app_private.sync_sources as source
  where auth.uid() is not null
    and lower(coalesce(auth.jwt() ->> 'email', '')) = 'olejorgenbakken@gmail.com'
    -- One that is off and has never brought anything is only a plan.
    and (source.enabled or source.last_succeeded_at is not null)
$$;

create function public.import_runs()
returns table (
  id uuid,
  source_id uuid,
  started_at timestamptz,
  status text,
  error text
)
language sql stable security definer set search_path = '' as $$
  select run.id, source.id, run.started_at, run.status, left(run.error, 200)
  from app_private.sync_sources as source
  cross join lateral (
    select * from app_private.sync_runs as candidate
    where candidate.source_key = source.source_key
    order by candidate.started_at desc
    limit 20
  ) as run
  where auth.uid() is not null
    and lower(coalesce(auth.jwt() ->> 'email', '')) = 'olejorgenbakken@gmail.com'
$$;

revoke execute on function public.import_sources(), public.import_runs()
from public, anon;
grant execute on function public.import_sources(), public.import_runs()
to authenticated;

create view public.sources_list
with (security_invoker = on) as
select
  row_number() over (
    order by failing.source_key is null, not source.is_on, source.name, source.id
  )::int as position,
  source.name as source,
  source.brings,
  case
    when failing.source_key is not null then 'Failing'
    when not source.is_on then 'Off'
    -- Some bring data without keeping a record of it.
    when source.last_fetched_at is null then 'Not reported'
    else 'Working'
  end as status,
  (source.last_fetched_at at time zone 'Europe/Oslo')::date as last_fetched_on,
  source.how_often,
  'source/' || source.id as source_link
from public.import_sources() as source
left join public.failing_imports() as failing
  on failing.source_key = source.source_key;

create view public.source_pages
with (security_invoker = on) as
select
  source.id,
  list.source,
  list.status,
  list.brings,
  list.last_fetched_on,
  list.how_often,
  case when list.status = 'Failing' then source.last_error end as last_error
from public.import_sources() as source
join public.sources_list as list on list.source_link = 'source/' || source.id;

create view public.source_runs
with (security_invoker = on) as
select
  run.source_id as record_id,
  row_number() over (
    partition by run.source_id order by run.started_at desc, run.id
  )::int as position,
  to_char(run.started_at at time zone 'Europe/Oslo', 'FMDD Mon, HH24:MI')
    as started,
  case run.status
    when 'succeeded' then 'Worked'
    when 'failed' then 'Failed'
    else upper(left(run.status, 1)) || substr(run.status, 2)
  end as result,
  run.error
from public.import_runs() as run;

insert into public.section_lists (position, section, title, view_name) values
  (-1, 'Home', 'Latest', 'latest_list'),
  (901, 'Profiles', 'Sources', 'sources_list');
update public.section_lists
set position = 902, section = 'Profiles', title = 'Game profiles'
where view_name = 'achievement_profiles_list';
-- Last, until it moves to a product of its own.
update public.section_lists
set position = 801
where view_name = 'subscriptions_list';

insert into public.record_types (name, view_name) values
  ('source', 'source_pages');
insert into public.record_lists (record_type, position, title, view_name) values
  ('source', 1, 'Latest fetches', 'source_runs');

-- The same as before, but a failing import leads to its source.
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
  union all
  select
    'video/' || id,
    'New video',
    'videos',
    title,
    created_at,
    'channel/' || channel_id,
    image_url
  from public.youtube_videos
  union all
  select
    'channel/' || id,
    case when is_subscribed then 'Channel added' else 'Channel suggested' end,
    'channels',
    title,
    created_at,
    'channel/' || id,
    image_url
  from public.youtube_channels
  union all
  select
    'podcast/' || id,
    'Podcast added',
    'podcasts',
    title,
    created_at,
    'podcast/' || id,
    image_url
  from public.podcasts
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
    'import/' || failing.source_key || '/' || failing.failed_since,
    'Import failing',
    source.name,
    failing.failed_since,
    true,
    'source/' || source.id,
    null
  from public.failing_imports() as failing
  join public.import_sources() as source
    on source.source_key = failing.source_key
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

grant select on
  public.latest_list,
  public.sources_list,
  public.source_pages,
  public.source_runs
to authenticated;
