-- A wide picture without a title in it, for the top of the page of a game.
alter table public.game_titles add column hero_image text;

create or replace view public.game_pages
with (security_invoker = on) as
select
  title.id,
  title.title as game,
  title.genre,
  developer.name as developer,
  publisher.name as publisher,
  title.release_year::text as release_year,
  case preference.verdict
    when 'favorite' then 'Favourite'
    when 'disliked' then 'Disliked'
    when 'do_not_recommend' then 'Not again'
    else preference.verdict
  end as verdict,
  preference.reason,
  title.metacritic_score as metacritic,
  title.short_description as description,
  'company/' || developer.id as developer_link,
  'company/' || publisher.id as publisher_link,
  title.metacritic_url as metacritic_link,
  coalesce(title.cover_url, title.image_url, title.header_image)
    as poster_image,
  title.hero_image as backdrop_link
from public.game_titles as title
left join public.companies as developer on developer.id = title.developer_id
left join public.companies as publisher on publisher.id = title.publisher_id
left join public.game_preferences as preference
  on preference.game_title_id = title.id;

-- An update that stands for many things shows up to four of them.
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
    id, what, title, happened_at, false as is_urgent, title_link, image,
    null::text[] as images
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
    null,
    (array_agg(
      public.small_image(image) order by happened_at desc, id
    ) filter (where image is not null))[1:4]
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
    null,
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
    coalesce(title.image_url, title.header_image),
    null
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
    null,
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
  public.small_image(image) as square_image,
  images
from found
where title is not null;

create or replace view public.updates_list
with (security_invoker = on) as
select
  (row_number() over (order by happened_at desc, title, id))::integer
    as position,
  title,
  what,
  (happened_at at time zone 'Europe/Oslo')::date as noticed_on,
  title_link,
  square_image,
  images
from public.updates;

-- The same as before, but the pictures of an update are not a column to read.
create or replace function public.list_columns(view_name text) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select jsonb_agg(
    jsonb_build_object(
      'name', attribute.attname,
      'label', upper(left(words, 1)) || substr(words, 2),
      'kind', case
        when attribute.attname ~ '_nok$' then 'money'
        when attribute.attname ~ '_pct$' then 'percent'
        when attribute.attname ~ '_year$' then 'text'
        when type.typcategory = 'N' then 'number'
        when type.typname = 'date' then 'date'
        else 'text'
      end
    )
    order by attribute.attnum
  )
  from pg_catalog.pg_attribute as attribute
  join pg_catalog.pg_type as type on type.oid = attribute.atttypid
  cross join lateral replace(
    regexp_replace(attribute.attname, '_(nok|pct|on)$', ''), '_', ' '
  ) as words
  where attribute.attrelid = format('public.%I', view_name)::regclass
    and attribute.attnum > 0
    and attribute.attname !~ '_(link|image)$'
    and attribute.attname not in (
      'position', 'choice', 'id', 'record_id', 'description',
      'images'
    )
$$;
