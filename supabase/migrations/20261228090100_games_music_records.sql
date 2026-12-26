-- Pictures, links and pages for Subscriptions, Music and Games.

create or replace view public.subscriptions_list
with (security_invoker = on) as
select
  row_number() over (order by service, id)::int as position,
  service,
  plan,
  renewal_date as renews_on,
  case billing_period
    when 'one_time' then 'once'
    else coalesce(billing_period, 'unknown')
  end as billed,
  price_nok,
  'subscription/' || id as service_link
from public.subscriptions_nok
-- The same rows the totals count.
where status in ('active', 'trial');

create view public.subscription_pages
with (security_invoker = on) as
select
  subscription.id,
  subscription.service,
  subscription.plan,
  subscription.category,
  subscription.status,
  case subscription.billing_period
    when 'one_time' then 'once'
    else coalesce(subscription.billing_period, 'unknown')
  end as billed,
  subscription.store as paid_through,
  subscription.start_date as started_on,
  subscription.renewal_date as renews_on,
  subscription.end_date as ends_on,
  converted.price_nok,
  subscription.notes as description
from public.subscriptions as subscription
join public.subscriptions_nok as converted using (id);

-- Music ---------------------------------------------------------------------

create or replace view public.listening_plays
with (security_invoker = on) as
select history.artist_id, history.track_id, history.played_at, history.album_id
from public.listening_history as history
where history.source is distinct from 'spotify'
  or not exists (
    select 1
    from public.listening_history as other
    join public.tracks as other_track on other_track.id = other.track_id
    where other.source = 'listenbrainz'
      and other.played_at between
        history.played_at
          - coalesce(history.ms_played, 0) * interval '1 millisecond'
          - interval '2 minutes'
        and history.played_at + interval '2 minutes'
      and lower(other_track.title) = (
        select lower(track.title)
        from public.tracks as track
        where track.id = history.track_id
      )
  );

create or replace view public.top_artists_by_period
with (security_invoker = on) as
select
  ranked.period,
  ranked.position,
  artist.name as artist,
  ranked.play_count,
  ranked.artist_id
from (
  select
    period,
    artist_id,
    count(*)::int as play_count,
    row_number() over (
      partition by period order by count(*) desc, artist_id
    )::int as position
  from public.listening_plays_by_period
  group by period, artist_id
) as ranked
join public.artists as artist on artist.id = ranked.artist_id
where ranked.position <= 10;

create or replace view public.top_tracks_by_period
with (security_invoker = on) as
select
  ranked.period,
  ranked.position,
  ranked.title,
  artist.name as artist,
  ranked.play_count,
  ranked.artist_id,
  ranked.track_id
from (
  select
    play.period,
    track.artist_id,
    min(track.title) as title,
    count(*)::int as play_count,
    row_number() over (
      partition by play.period
      order by count(*) desc, track.artist_id, lower(track.title)
    )::int as position,
    -- Any of its releases leads to the same page, one with a picture first.
    (array_agg(track.id order by track.image_url is null, track.id))[1]
      as track_id
  from public.listening_plays_by_period as play
  join public.tracks as track on track.id = play.track_id
  group by play.period, track.artist_id, lower(track.title)
) as ranked
join public.artists as artist on artist.id = ranked.artist_id
where ranked.position <= 10;

create or replace view public.top_artists_list
with (security_invoker = on) as
select
  top.position,
  top.period as choice,
  top.artist,
  top.play_count as plays,
  'artist/' || top.artist_id as artist_link,
  public.small_image(coalesce(artist.picture_url, artist.image_url))
    as square_image
from public.top_artists_by_period as top
join public.artists as artist on artist.id = top.artist_id;

create or replace view public.top_tracks_list
with (security_invoker = on) as
select
  top.position,
  top.period as choice,
  top.title as track,
  top.artist,
  top.play_count as plays,
  'track/' || top.track_id as track_link,
  'artist/' || top.artist_id as artist_link,
  public.small_image(track.image_url) as square_image
from public.top_tracks_by_period as top
join public.tracks as track on track.id = top.track_id;

create view public.artist_pages
with (security_invoker = on) as
select
  artist.id,
  artist.name as artist,
  artist.primary_genre as genre,
  played.first_played_on,
  played.last_played_on,
  played.plays,
  coalesce(artist.picture_url, artist.image_url) as square_image
from public.artists as artist
cross join lateral (
  select
    min(play.played_at at time zone 'Europe/Oslo')::date as first_played_on,
    max(play.played_at at time zone 'Europe/Oslo')::date as last_played_on,
    count(*)::int as plays
  from public.listening_plays as play
  where play.artist_id = artist.id
) as played;

create view public.artist_tracks
with (security_invoker = on) as
select
  ranked.record_id,
  ranked.position,
  ranked.track,
  ranked.plays,
  'track/' || ranked.track_id as track_link,
  public.small_image(track.image_url) as square_image
from (
  select
    play.artist_id as record_id,
    row_number() over (
      partition by play.artist_id order by count(*) desc, lower(track.title)
    )::int as position,
    min(track.title) as track,
    count(*)::int as plays,
    (array_agg(track.id order by track.image_url is null, track.id))[1]
      as track_id
  from public.listening_plays as play
  join public.tracks as track on track.id = play.track_id
  group by play.artist_id, lower(track.title)
) as ranked
join public.tracks as track on track.id = ranked.track_id
where ranked.position <= 20;

create view public.artist_albums
with (security_invoker = on) as
select
  played.artist_id as record_id,
  row_number() over (
    partition by played.artist_id order by played.plays desc, album.title
  )::int as position,
  album.title as album,
  coalesce(extract(year from album.release_date)::int, album.release_year)::text
    as release_year,
  played.plays,
  'album/' || album.id as album_link,
  public.small_image(coalesce(album.cover_url, album.image_url))
    as square_image
from (
  select artist_id, album_id, count(*)::int as plays
  from public.listening_plays
  group by artist_id, album_id
) as played
join public.albums as album on album.id = played.album_id;

create view public.artist_years
with (security_invoker = on) as
select
  play.artist_id as record_id,
  -extract(year from play.played_at at time zone 'Europe/Oslo')::int as position,
  extract(year from play.played_at at time zone 'Europe/Oslo')::int::text
    as played_year,
  count(*)::int as plays
from public.listening_plays as play
group by play.artist_id, 2, 3;

create view public.album_pages
with (security_invoker = on) as
select
  album.id,
  album.title as album,
  artist.name as artist,
  coalesce(extract(year from album.release_date)::int, album.release_year)::text
    as release_year,
  album.label,
  album.total_tracks as tracks,
  (
    select count(*)::int
    from public.listening_plays as play
    where play.album_id = album.id
  ) as plays,
  'artist/' || artist.id as artist_link,
  coalesce(album.cover_url, album.image_url) as square_image
from public.albums as album
join public.artists as artist on artist.id = album.artist_id;

create view public.album_tracks
with (security_invoker = on) as
select
  play.album_id as record_id,
  row_number() over (
    partition by play.album_id order by count(*) desc, track.title, track.id
  )::int as position,
  track.title as track,
  count(*)::int as plays,
  'track/' || track.id as track_link
from public.listening_plays as play
join public.tracks as track on track.id = play.track_id
group by play.album_id, track.id;

-- A song has one track row per release, and its page counts them all.
create view public.track_pages
with (security_invoker = on) as
select
  track.id,
  track.title as track,
  artist.name as artist,
  album.title as album,
  (track.duration_ms / 60000) || ':'
    || lpad((track.duration_ms / 1000 % 60)::text, 2, '0') as length,
  played.first_played_on,
  played.last_played_on,
  played.plays,
  'artist/' || artist.id as artist_link,
  'album/' || album.id as album_link,
  track.image_url as square_image
from public.tracks as track
join public.artists as artist on artist.id = track.artist_id
left join public.albums as album on album.id = track.album_id
cross join lateral (
  select
    min(play.played_at at time zone 'Europe/Oslo')::date as first_played_on,
    max(play.played_at at time zone 'Europe/Oslo')::date as last_played_on,
    count(*)::int as plays
  from public.tracks as release
  join public.listening_plays as play on play.track_id = release.id
  where release.artist_id = track.artist_id
    and lower(release.title) = lower(track.title)
) as played;

create view public.track_years
with (security_invoker = on) as
select
  track.id as record_id,
  -extract(year from play.played_at at time zone 'Europe/Oslo')::int as position,
  extract(year from play.played_at at time zone 'Europe/Oslo')::int::text
    as played_year,
  count(*)::int as plays
from public.tracks as track
join public.tracks as release
  on release.artist_id = track.artist_id
  and lower(release.title) = lower(track.title)
join public.listening_plays as play on play.track_id = release.id
group by track.id, 2, 3;

-- Games ---------------------------------------------------------------------

create or replace view public.games_list
with (security_invoker = on) as
select
  row_number() over (
    order by game.last_played_at desc nulls last,
      game.playtime_hours desc nulls last, game.name, game.id
  )::int as position,
  game.name as game,
  game.platform,
  game.genre,
  case game.ownership_status
    when 'owned' then 'Owned'
    when 'played_not_owned' then 'Not owned'
  end as ownership,
  game.last_played_at as last_played_on,
  game.completion_pct as achievements_pct,
  game.playtime_hours as hours_played,
  'game/' || game.game_title_id as game_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from public.games_library as game
left join public.game_titles as title on title.id = game.game_title_id
where game.status is distinct from 'cancelled';

create or replace view public.game_wishlist_list
with (security_invoker = on) as
select
  row_number() over (order by wished.title, wished.id)::int as position,
  wished.title as game,
  case wished.store
    when 'app_store' then 'App Store'
    when 'steam' then 'Steam'
    else wished.store
  end as store,
  wished.discount_pct,
  (wished.last_checked_at at time zone 'Europe/Oslo')::date as price_checked_on,
  wished.price_nok,
  'game/' || wished.game_title_id as game_link,
  wished.store_url as store_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from public.game_wishlist_full as wished
left join public.game_titles as title on title.id = wished.game_title_id
where wished.removed_at is null;

create or replace view public.game_opinions_list
with (security_invoker = on) as
select
  row_number() over (order by preference.verdict <> 'favorite', title.title)::int
    as position,
  title.title as game,
  case preference.verdict
    when 'favorite' then 'Favourite'
    when 'disliked' then 'Disliked'
    when 'do_not_recommend' then 'Not again'
    else preference.verdict
  end as verdict,
  preference.reason,
  'game/' || title.id as game_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from public.game_preferences as preference
join public.game_titles as title on title.id = preference.game_title_id;

create or replace view public.game_achievements_list
with (security_invoker = on) as
select
  row_number() over (
    order by achieved.completion_pct desc nulls last, achieved.game_name,
      achieved.id
  )::int as position,
  achieved.game_name as game,
  achieved.platform,
  achieved.achievements_unlocked as unlocked,
  achieved.achievements_total as total,
  achieved.completion_pct as complete_pct,
  'game/' || achieved.game_title_id as game_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from public.game_achievements as achieved
left join public.game_titles as title on title.id = achieved.game_title_id;

create or replace view public.achievement_unlocks_list
with (security_invoker = on) as
select
  row_number() over (
    order by unlocked.unlocked_at desc nulls last, unlocked.achievement_name,
      unlocked.id
  )::int as position,
  unlocked.achievement_name as achievement,
  unlocked.game_name as game,
  unlocked.platform,
  unlocked.unlocked_at as unlocked_on,
  unlocked.points,
  'achievement/' || unlocked.id as achievement_link,
  'game/' || unlocked.game_title_id as game_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from public.achievement_unlocks as unlocked
left join public.game_titles as title on title.id = unlocked.game_title_id;

create or replace view public.achievement_profiles_list
with (security_invoker = on) as
select
  row_number() over (order by source, username)::int as position,
  username as profile,
  case source
    when 'psn' then 'PlayStation'
    when 'retroachievements' then 'RetroAchievements'
    when 'steam' then 'Steam'
    when 'trueachievements' then 'TrueAchievements'
    when 'xbox' then 'Xbox'
    else source
  end as service,
  games_played,
  games_completed,
  completion_pct as complete_pct,
  'profile/' || id as profile_link
from public.achievement_profiles;

create view public.game_pages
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
  coalesce(title.image_url, title.header_image) as wide_image
from public.game_titles as title
left join public.companies as developer on developer.id = title.developer_id
left join public.companies as publisher on publisher.id = title.publisher_id
left join public.game_preferences as preference
  on preference.game_title_id = title.id;

create view public.game_copies
with (security_invoker = on) as
select
  game_title_id as record_id,
  row_number() over (
    partition by game_title_id order by last_played_at desc nulls last, id
  )::int as position,
  platform,
  case ownership_status
    when 'owned' then 'Owned'
    when 'played_not_owned' then 'Not owned'
  end as ownership,
  retailer as bought_from,
  purchase_date as bought_on,
  last_played_at as last_played_on,
  playtime_hours as hours_played
from public.games_library
where status is distinct from 'cancelled';

create view public.game_prices
with (security_invoker = on) as
select
  game_title_id as record_id,
  row_number() over (partition by game_title_id order by store, id)::int
    as position,
  case store
    when 'app_store' then 'App Store'
    when 'steam' then 'Steam'
    else store
  end as store,
  discount_pct,
  regular_price_nok as full_price_nok,
  price_nok,
  store_url as store_link
from public.game_wishlist_full
where removed_at is null;

create view public.game_progress
with (security_invoker = on) as
select
  achieved.game_title_id as record_id,
  row_number() over (
    partition by achieved.game_title_id
    order by achieved.completion_pct desc nulls last, achieved.id
  )::int as position,
  achieved.platform,
  achieved.username as profile,
  achieved.achievements_unlocked as unlocked,
  achieved.achievements_total as total,
  achieved.completion_pct as complete_pct,
  'profile/' || achieved.achievement_profile_id as profile_link
from public.game_achievements as achieved;

create view public.game_unlocks
with (security_invoker = on) as
select
  game_title_id as record_id,
  row_number() over (
    partition by game_title_id order by unlocked_at desc nulls last, id
  )::int as position,
  achievement_name as achievement,
  unlocked_at as unlocked_on,
  points,
  'achievement/' || id as achievement_link
from public.achievement_unlocks;

create view public.achievement_pages
with (security_invoker = on) as
select
  unlocked.id,
  unlocked.achievement_name as achievement,
  unlocked.game_name as game,
  unlocked.username as profile,
  unlocked.platform,
  unlocked.unlocked_at as unlocked_on,
  unlocked.points,
  unlocked.rarity_pct,
  unlocked.description,
  'game/' || unlocked.game_title_id as game_link,
  'profile/' || unlocked.achievement_profile_id as profile_link,
  coalesce(title.image_url, title.header_image) as wide_image
from public.achievement_unlocks as unlocked
left join public.game_titles as title on title.id = unlocked.game_title_id;

create view public.profile_pages
with (security_invoker = on) as
select
  profile.id,
  list.profile,
  list.service,
  list.games_played,
  list.games_completed,
  list.complete_pct
from public.achievement_profiles as profile
join public.achievement_profiles_list as list
  on list.profile_link = 'profile/' || profile.id;

create view public.profile_games
with (security_invoker = on) as
select
  achieved.achievement_profile_id as record_id,
  row_number() over (
    partition by achieved.achievement_profile_id
    order by achieved.completion_pct desc nulls last, achieved.game_name,
      achieved.id
  )::int as position,
  achieved.game_name as game,
  achieved.platform,
  achieved.achievements_unlocked as unlocked,
  achieved.achievements_total as total,
  achieved.completion_pct as complete_pct,
  'game/' || achieved.game_title_id as game_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from public.game_achievements as achieved
left join public.game_titles as title on title.id = achieved.game_title_id;

create view public.company_pages
with (security_invoker = on) as
select
  company.id,
  company.name as company,
  (
    select count(*)::int from public.game_titles as title
    where company.id in (title.developer_id, title.publisher_id)
  ) as games
from public.companies as company;

create view public.company_games
with (security_invoker = on) as
select
  company.id as record_id,
  row_number() over (
    partition by company.id order by title.release_year desc nulls last,
      title.title
  )::int as position,
  title.title as game,
  concat_ws(
    ', ',
    case when title.developer_id = company.id then 'Developer' end,
    case when title.publisher_id = company.id then 'Publisher' end
  ) as part,
  title.release_year::text as release_year,
  'game/' || title.id as game_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from public.companies as company
join public.game_titles as title
  on company.id in (title.developer_id, title.publisher_id);

insert into public.record_types (name, view_name) values
  ('subscription', 'subscription_pages'),
  ('artist', 'artist_pages'),
  ('album', 'album_pages'),
  ('track', 'track_pages'),
  ('game', 'game_pages'),
  ('achievement', 'achievement_pages'),
  ('profile', 'profile_pages'),
  ('company', 'company_pages');

insert into public.record_lists (record_type, position, title, shape, view_name)
values
  ('artist', 1, 'Albums', 'ranking', 'artist_albums'),
  ('artist', 2, 'Most played tracks', 'ranking', 'artist_tracks'),
  ('artist', 3, 'Plays per year', 'list', 'artist_years'),
  ('album', 1, 'Tracks', 'ranking', 'album_tracks'),
  ('track', 1, 'Plays per year', 'list', 'track_years'),
  ('game', 1, 'Copies', 'list', 'game_copies'),
  ('game', 2, 'Prices', 'list', 'game_prices'),
  ('game', 3, 'Achievements', 'list', 'game_progress'),
  ('game', 4, 'Latest unlocks', 'list', 'game_unlocks'),
  ('profile', 1, 'Games', 'list', 'profile_games'),
  ('company', 1, 'Games', 'list', 'company_games');

grant select on
  public.albums,
  public.companies,
  public.subscription_pages,
  public.artist_pages,
  public.artist_tracks,
  public.artist_albums,
  public.artist_years,
  public.album_pages,
  public.album_tracks,
  public.track_pages,
  public.track_years,
  public.game_pages,
  public.game_copies,
  public.game_prices,
  public.game_progress,
  public.game_unlocks,
  public.achievement_pages,
  public.profile_pages,
  public.profile_games,
  public.company_pages,
  public.company_games
to authenticated;
