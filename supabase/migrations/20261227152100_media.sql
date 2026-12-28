-- The profile gathers its numbers by medium, and the services are gathered the
-- same way, so both have to say where they belong.

-- Where each number is listed, as section or section/list.
create or replace view public.collection_list
with (security_invoker = on) as
select thing.position, thing.name, thing.amount, thing.section_link
from (
  select 1 as position, 'Plays' as name,
    (select count(*) from public.listening_history) as amount,
    'music/tracks' as section_link
  union all
  select 2, 'Artists',
    (select count(*) from public.artists),
    'music/artists'
  union all
  select 3, 'Games',
    (select count(*) from public.games_list),
    'games/library'
  union all
  select 4, 'Achievements',
    (select sum(achievements_unlocked) from public.game_achievements),
    'games/achievements'
  union all
  select 5, 'Films',
    (select count(*) from public.films_list),
    'film-and-tv/films'
  union all
  select 6, 'Series',
    (select count(*) from public.series_list),
    'film-and-tv/series'
  union all
  select 7, 'Books',
    (select count(*) from public.books_list),
    'books'
  union all
  select 8, 'Videos',
    (select count(*) from public.videos_list),
    'youtube/videos'
  union all
  select 9, 'Channels',
    (select count(*) from public.channels_list),
    'youtube/channels'
  union all
  select 10, 'Podcasts',
    (select count(*) from public.podcasts_list),
    'podcasts'
) as thing
where thing.amount > 0
order by thing.position;

alter table app_private.services add column medium text;
update app_private.services as service
set medium = belongs.medium
from (values
  ('Music', array['spotify', 'listenbrainz', 'discogs', 'setlistfm', 'deezer']),
  ('Film and TV', array['trakt', 'tmdb', 'letterboxd', 'tvmaze']),
  ('YouTube', array['youtube_data_api', 'tubealfred_youtube']),
  ('Podcasts', array['itunes_podcasts']),
  ('Games', array[
    'steam', 'retroachievements', 'igdb', 'app_store', 'steam_prices',
    'app_store_prices', 'wikidata'
  ]),
  ('Books', array['hardcover', 'open_library']),
  ('Mail and calendar', array['gmail', 'google_calendar'])
) as belongs (medium, source_keys)
where service.source_key = any (belongs.source_keys);
alter table app_private.services alter column medium set not null;

drop function public.services();
create function public.services()
returns table (
  source_key text,
  source_id uuid,
  name text,
  brings text,
  status text,
  is_on boolean,
  is_connected boolean,
  connected_as text,
  signs_in_with text,
  needs_app boolean,
  asks_for_key boolean,
  key_page text,
  can_switch boolean,
  can_fetch boolean,
  last_fetched_at timestamptz,
  last_error text,
  medium text
)
language sql stable security definer set search_path = '' as $$
  select
    service.source_key,
    source.id,
    service.name,
    service.brings,
    case
      when service.needs_account and not has.account then 'Not connected'
      when not switched.is_on then 'Off'
      when failing.source_key is not null
        or source.credential_status in ('expired', 'error') then 'Failing'
      when source.last_succeeded_at is null then 'On'
      else 'Working'
    end,
    switched.is_on,
    has.account,
    source.config ->> 'connected_as',
    service.signs_in_with,
    service.signs_in_with is not distinct from 'trakt' and not exists (
      select 1 from vault.secrets as secret
      where secret.name = 'trakt_client_id'
    ),
    service.asks_for_key,
    service.key_page,
    service.can_switch,
    switched.is_on and (
      jsonb_array_length(service.jobs) > 0
      or service.source_key in ('steam_prices', 'app_store_prices')
      or service.reads_account and has.account
    ),
    source.last_succeeded_at,
    case when failing.source_key is not null
      or source.credential_status in ('expired', 'error')
      then left(source.last_error, 200) end,
    service.medium
  from app_private.services as service
  join app_private.sync_sources as source using (source_key)
  left join public.failing_imports() as failing using (source_key)
  cross join lateral (
    select app_private.is_on(service.source_key) as is_on
  ) as switched
  cross join lateral (
    select coalesce(
      case when service.signs_in_with = 'steam'
        then source.config ? 'steam_id'
        else exists (
          select 1 from vault.secrets as secret
          where secret.name = service.secret_name
        )
      end,
      false
    ) as account
  ) as has
  where public.is_owner()
  order by service.position
$$;
revoke all on function public.services() from public, anon, authenticated;
grant execute on function public.services() to authenticated;
