-- A page shows what the services know beyond its own view: facts, and links to
-- the same thing elsewhere. They follow the switch of the service they are from.

create function public.record_extras(type_name text, wanted uuid)
returns jsonb language sql stable security definer set search_path = '' as $$
  with facts as (
    select 1 as position, 'released_on' as name, 'Released' as label,
      'date' as kind, to_jsonb(game.release_date::date) as value,
      null as link, 'igdb' as source_key
    from public.game_titles as game
    where type_name = 'game' and game.id = wanted
    union all
    select 2, 'igdb_rating', 'IGDB rating', 'number',
      to_jsonb(round(game.igdb_rating)), null, 'igdb'
    from public.game_titles as game
    where type_name = 'game' and game.id = wanted
    union all
    select 3, 'igdb_critics', 'IGDB critics', 'number',
      to_jsonb(round(game.igdb_aggregated_rating)), null, 'igdb'
    from public.game_titles as game
    where type_name = 'game' and game.id = wanted
    union all
    select 4, 'runs_on', 'Runs on', 'text',
      to_jsonb(initcap(replace(game.steam_platforms, ';', ','))), null, 'steam'
    from public.game_titles as game
    where type_name = 'game' and game.id = wanted
    union all
    select 1, 'first_published', 'First published', 'text',
      to_jsonb(book.first_publish_year::text), null, 'open_library'
    from public.books as book
    where type_name = 'book' and book.id = wanted
    union all
    select 2, 'isbn', 'ISBN', 'text', to_jsonb(book.isbn13::text), null,
      'open_library'
    from public.books as book
    where type_name = 'book' and book.id = wanted
    union all
    select 1, 'released_on', 'Released', 'date',
      to_jsonb(album.release_date), null, 'deezer'
    from public.albums as album
    where type_name = 'album' and album.id = wanted
    union all
    select 2, 'format', 'Format', 'text',
      to_jsonb(case album.record_type
        when 'ep' then 'EP' else initcap(album.record_type) end),
      null, 'deezer'
    from public.albums as album
    where type_name = 'album' and album.id = wanted
    union all
    select 1, 'deezer_fans', 'Fans on Deezer', 'number',
      to_jsonb(artist.deezer_fans), null, 'deezer'
    from public.artists as artist
    where type_name = 'artist' and artist.id = wanted
    union all
    select 10 + provider.position, provider.name, provider.label, 'text',
      to_jsonb(regexp_replace(
        elsewhere.source_url, '^https?://(www\.)?([^/]+).*$', '\2'
      )),
      elsewhere.source_url, provider.name
    from (
      values
        (1, 'spotify', 'Spotify'), (2, 'apple_music', 'Apple Music'),
        (3, 'deezer', 'Deezer'), (4, 'musicbrainz', 'MusicBrainz'),
        (5, 'imdb', 'IMDb'), (6, 'tmdb', 'TMDB'), (7, 'steam', 'Steam'),
        (8, 'app_store', 'App Store'), (9, 'igdb', 'IGDB'),
        (10, 'retroachievements', 'RetroAchievements'),
        (11, 'open_library', 'Open Library'), (12, 'nrk_radio', 'NRK Radio')
    ) as provider (position, name, label)
    cross join lateral (
      select known.source_url
      from app_private.entity_external_ids as known
      where known.provider = provider.name
        and known.entity_id = wanted
        and known.entity_type = case type_name
          when 'film' then 'movie'
          when 'series' then 'tv_show'
          when 'game' then 'game_title'
          else type_name
        end
        and known.source_url ~ '^https://'
      order by known.is_primary desc, known.id_type = 'work_key' desc,
        known.source_url
      limit 1
    ) as elsewhere
  )
  select coalesce(jsonb_agg(
    jsonb_build_object(
      'name', name, 'label', label, 'kind', kind, 'value', value, 'link', link
    ) order by position
  ), '[]')
  from facts
  where public.is_owner()
    and value is not null
    and value not in ('""'::jsonb, 'null'::jsonb)
    and coalesce(app_private.is_on(source_key), true)
    and not exists (
      select 1 from public.settings
      where user_id = auth.uid() and not shows_details
    )
$$;
revoke execute on function public.record_extras(text, uuid) from public, anon;
grant execute on function public.record_extras(text, uuid) to authenticated;

create or replace function public.read_record(type_name text, id uuid)
returns jsonb language plpgsql stable set search_path = '' as $$
declare
  page_view text;
  page jsonb;
  columns jsonb;
  extra jsonb;
  list public.record_lists;
  rows jsonb;
  lists jsonb := '[]';
begin
  select type.view_name into page_view
  from public.record_types as type
  where type.name = type_name;
  if not found then
    return null;
  end if;

  execute format(
    'select to_jsonb(item) - ''id'' from public.%I as item where item.id = $1',
    page_view
  ) into page using id;
  if page is null then
    return null;
  end if;

  columns := public.list_columns(page_view);
  for extra in
    select value from jsonb_array_elements(public.record_extras(type_name, id))
  loop
    -- What the page says itself comes first.
    continue when page ->> (extra ->> 'name') is not null;
    if not page ? (extra ->> 'name') then
      columns := columns || jsonb_build_array(extra - 'value' - 'link');
    end if;
    page := page
      || jsonb_build_object(extra ->> 'name', extra -> 'value')
      || case when extra ->> 'link' is null then '{}'
        else jsonb_build_object((extra ->> 'name') || '_link', extra -> 'link')
      end;
  end loop;

  for list in
    select * from public.record_lists as candidate
    where candidate.record_type = type_name
    order by candidate.position
  loop
    execute format(
      'select jsonb_agg(to_jsonb(item) - ''record_id'' order by item.position)
       from public.%I as item where item.record_id = $1',
      list.view_name
    ) into rows using id;
    if rows is not null then
      lists := lists || jsonb_build_object(
        'title', list.title,
        'shape', list.shape,
        'picture', public.list_picture(list.view_name),
        'columns', public.list_columns(list.view_name),
        'rows', rows,
        'totals', null,
        'notes', '[]'::jsonb,
        'choice', null
      );
    end if;
  end loop;

  return jsonb_build_object(
    'picture', public.list_picture(page_view),
    'columns', columns,
    'row', page || jsonb_build_object('position', 1),
    'lists', lists
  );
end;
$$;

grant select on public.podcast_episodes, public.achievement_definitions
  to authenticated;

create view public.podcast_episode_list
with (security_invoker = on) as
select
  podcast_id as record_id,
  row_number() over (
    partition by podcast_id order by published_at desc nulls last, id
  )::int as position,
  title as episode,
  (published_at at time zone 'Europe/Oslo')::date as published_on,
  greatest(1, round(duration_ms / 60000.0))::int as minutes,
  public.small_image(image_url) as square_image
from public.podcast_episodes;

-- Every achievement in a game, the rarest last. The same one may be known from
-- several platforms.
create view public.game_achievement_list
with (security_invoker = on) as
select
  game_title_id as record_id,
  row_number() over (
    partition by game_title_id order by rarity_pct desc nulls last, name
  )::int as position,
  name as achievement,
  case when hidden then 'Hidden' else description end as how,
  points,
  rarity_pct as players_pct,
  icon_url as square_image
from (
  select distinct on (game_title_id, name) *
  from public.achievement_definitions
  where game_title_id is not null
  order by game_title_id, name, icon_url nulls last, id
) as known;

revoke all on public.podcast_episode_list, public.game_achievement_list
  from anon, authenticated;
grant select on public.podcast_episode_list, public.game_achievement_list
  to authenticated;

insert into public.record_lists (record_type, position, title, view_name, shape)
values
  ('podcast', 1, 'Episodes', 'podcast_episode_list', 'list'),
  ('game', 5, 'All achievements', 'game_achievement_list', 'list');

-- One set of names, and a page for every service, also one that is off.
create or replace function public.import_sources()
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
    service.name,
    service.brings,
    app_private.is_on(source.source_key),
    upper(left(source.cadence, 1)) || substr(source.cadence, 2),
    source.last_succeeded_at,
    left(source.last_error, 200)
  from app_private.sync_sources as source
  join app_private.services as service using (source_key)
  where public.is_owner()
$$;
