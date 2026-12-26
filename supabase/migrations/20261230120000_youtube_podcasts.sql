-- Two new sections, YouTube and Podcasts, and what is new in them in the log.

create view public.videos_list
with (security_invoker = on) as
select
  row_number() over (
    order by video.published_at desc nulls last, video.id
  )::int as position,
  video.title as video,
  channel.title as channel,
  (video.published_at at time zone 'Europe/Oslo')::date as published_on,
  greatest(1, round(video.duration_sec / 60.0))::int as minutes,
  video.view_count as views,
  -- To YouTube, because there is nothing more to show here.
  video.url as video_link,
  'channel/' || channel.id as channel_link,
  public.small_image(video.image_url) as wide_image
from public.youtube_videos as video
join public.youtube_channels as channel on channel.id = video.channel_id;

create view public.videos_notes
with (security_invoker = on) as
select
  1 as position,
  'YouTube only says how long ago a video came out, so older dates are estimates.'
    as note;

create view public.channels_list
with (security_invoker = on) as
select
  row_number() over (order by lower(channel.title), channel.id)::int
    as position,
  channel.title as channel,
  category.name as category,
  (
    select max(video.published_at at time zone 'Europe/Oslo')::date
    from public.youtube_videos as video
    where video.channel_id = channel.id
  ) as latest_video_on,
  channel.subscriber_count as subscribers,
  'channel/' || channel.id as channel_link,
  public.small_image(channel.image_url) as square_image
from public.youtube_channels as channel
left join public.youtube_categories as category
  on category.id = channel.category_id
where channel.is_subscribed;

create view public.suggested_channels_list
with (security_invoker = on) as
select
  row_number() over (order by lower(channel.title), channel.id)::int
    as position,
  channel.title as channel,
  category.name as category,
  channel.recommendation_reason as why,
  channel.subscriber_count as subscribers,
  'channel/' || channel.id as channel_link,
  public.small_image(channel.image_url) as square_image
from public.youtube_channels as channel
left join public.youtube_categories as category
  on category.id = channel.category_id
where channel.relationship_status = 'recommended';

create view public.podcasts_list
with (security_invoker = on) as
select
  row_number() over (order by lower(title), id)::int as position,
  title as podcast,
  publisher,
  genre,
  'podcast/' || id as podcast_link,
  public.small_image(image_url) as square_image
from public.podcasts
where is_active;

create view public.channel_pages
with (security_invoker = on) as
select
  channel.id,
  channel.title as channel,
  category.name as category,
  channel.relationship_status as status,
  channel.recommendation_reason as why,
  channel.country,
  channel.subscriber_count as subscribers,
  channel.video_count as videos,
  channel.joined_date as started_on,
  'youtube.com' as website,
  channel.description,
  channel.url as website_link,
  channel.image_url as square_image
from public.youtube_channels as channel
left join public.youtube_categories as category
  on category.id = channel.category_id;

create view public.channel_videos
with (security_invoker = on) as
select
  channel_id as record_id,
  row_number() over (
    partition by channel_id order by published_at desc nulls last, id
  )::int as position,
  title as video,
  (published_at at time zone 'Europe/Oslo')::date as published_on,
  greatest(1, round(duration_sec / 60.0))::int as minutes,
  view_count as views,
  url as video_link,
  public.small_image(image_url) as wide_image
from public.youtube_videos;

create view public.podcast_pages
with (security_invoker = on) as
select
  id,
  title as podcast,
  publisher,
  genre,
  case when apple_id is not null then 'podcasts.apple.com' end
    as apple_podcasts,
  case when spotify_id is not null then 'open.spotify.com' end as spotify,
  description,
  'https://podcasts.apple.com/podcast/id' || apple_id as apple_podcasts_link,
  'https://open.spotify.com/show/' || spotify_id as spotify_link,
  image_url as square_image
from public.podcasts;

insert into public.section_lists
  (position, section, title, view_name, notes_view)
values
  (401, 'YouTube', 'Videos', 'videos_list', 'videos_notes'),
  (402, 'YouTube', 'Channels', 'channels_list', null),
  (403, 'YouTube', 'Suggested channels', 'suggested_channels_list', null),
  (501, 'Podcasts', 'Podcasts', 'podcasts_list', null);

insert into public.record_types (name, view_name) values
  ('channel', 'channel_pages'),
  ('podcast', 'podcast_pages');

insert into public.record_lists (record_type, position, title, view_name) values
  ('channel', 1, 'Videos', 'channel_videos');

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

grant select on
  public.youtube_channels,
  public.youtube_videos,
  public.youtube_categories,
  public.podcasts,
  public.videos_list,
  public.videos_notes,
  public.channels_list,
  public.suggested_channels_list,
  public.podcasts_list,
  public.channel_pages,
  public.channel_videos,
  public.podcast_pages
to authenticated;

alter publication supabase_realtime add table
  public.youtube_channels,
  public.youtube_videos,
  public.youtube_categories,
  public.podcasts;
