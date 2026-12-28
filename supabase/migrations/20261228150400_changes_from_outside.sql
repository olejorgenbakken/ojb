-- Changes made to the database from outside this repo on 27 December, written
-- down as they are. The one difference is that `failing_imports` asks
-- `is_owner()`, where the database repeats the address.

create or replace function public.failing_imports()
returns table (source_key text, name text, failed_since timestamptz)
language sql stable security definer set search_path = '' as $$
  select source.source_key, source.display_name, min(run.started_at)
  from app_private.sync_sources as source
  join app_private.sync_runs as run on run.source_key = source.source_key
  where public.is_owner()
    and source.enabled
    and run.status = 'failed'
    and run.started_at > coalesce(
      (
        select max(worked.started_at)
        from app_private.sync_runs as worked
        where worked.source_key = source.source_key
          and worked.status = 'succeeded'
      ),
      '-infinity'::timestamptz
    )
  group by source.source_key, source.display_name
  having count(*) >= 3
$$;

create or replace function app_private.artist_tracks_for(p_artist_id uuid)
returns table (
  "position" integer, track text, plays integer, track_link text,
  square_image text
)
language sql stable security definer set search_path = '' as $function$
  with grouped as (
    select lower(known.title) as title_key,
      min(known.title) as track,
      count(*)::integer as plays,
      (array_agg(known.id order by (known.image_url is null), known.id))[1] as track_id
    from public.listening_history as play
    join public.tracks as known on known.id = play.track_id
    where app_private.may_read_plays()
      and play.artist_id = p_artist_id
      and (
        play.source is distinct from 'spotify'
        or not exists (
          select from app_private.listenbrainz_title_plays_cache as other
          where other.title_key = lower(known.title)
            and other.played_at between
              play.played_at - coalesce(play.ms_played, 0) * interval '1 millisecond' - interval '2 minutes'
              and play.played_at + interval '2 minutes'
        )
      )
    group by lower(known.title)
  ),
  ranked as (
    select row_number() over (order by grouped.plays desc, grouped.title_key)::integer as pos,
      grouped.track, grouped.plays, grouped.track_id
    from grouped
  )
  select ranked.pos, ranked.track, ranked.plays,
    'track/' || ranked.track_id::text,
    public.small_image(known.image_url)
  from ranked
  join public.tracks as known on known.id = ranked.track_id
  where ranked.pos <= 20
$function$;
revoke execute on function app_private.artist_tracks_for(uuid) from public;
grant execute on function app_private.artist_tracks_for(uuid)
  to authenticated, service_role;

create or replace function public.read_record(type_name text, id uuid)
returns jsonb language plpgsql stable set search_path = '' as $function$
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
    if type_name = 'artist' and list.view_name = 'artist_tracks' then
      execute
        'select jsonb_agg(to_jsonb(item) order by item.position)
         from app_private.artist_tracks_for($1) as item'
      into rows using id;
    else
      execute format(
        'select jsonb_agg(to_jsonb(item) - ''record_id'' order by item.position)
         from public.%I as item where item.record_id = $1',
        list.view_name
      ) into rows using id;
    end if;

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
$function$;

create or replace function app_private.enrich_tick()
returns void language plpgsql set search_path = '' as $function$
declare p record; v_sent int; v_left int;
begin
  if not pg_try_advisory_xact_lock(hashtext('app_private.enrich_tick')) then return; end if;
  perform app_private.enrich_throttle();
  perform app_private.enrich_apply_ids();
  perform app_private.enrich_music_external_ids();
  perform app_private.enrich_apply();
  if exists (select 1 from public.settings where not fetches_details) then
    return;
  end if;
  for p in
    select provider.* from app_private.enrich_providers as provider
    where (paused_until is null or paused_until <= now())
      and (last_sent_at is null or last_sent_at <= now() - interval '55 seconds')
      and not exists (
        select 1 from app_private.sync_sources as source
        where not source.enabled and source.source_key = case provider.provider
          when 'itunes' then 'itunes_podcasts' else provider.provider end
      )
  loop
    if p.provider = 'deezer' then
      v_sent := app_private.enrich_request_ids(p.per_minute);
      v_left := p.per_minute - v_sent;
      v_sent := v_sent + app_private.enrich_request('album', v_left / 2) + app_private.enrich_request('artist', v_left - v_left / 2);
    else
      v_sent := app_private.enrich_request(case p.provider when 'tvmaze' then 'tv' when 'itunes' then 'podcast' else 'domain' end, p.per_minute);
    end if;
    if v_sent > 0 then
      update app_private.enrich_providers set last_sent_at = now() where provider = p.provider;
    end if;
  end loop;
end
$function$;

-- Counted from the tables, without what the lists work out for each row.
create or replace view public.collection_list
with (security_invoker = on) as
select "position", name, amount, section_link
from (
  select 1 as "position", 'Plays'::text as name,
    (select count(*) from public.listening_history) as amount,
    'music/tracks'::text as section_link
  union all
  select 2, 'Artists', (select count(*) from public.artists), 'music/artists'
  union all
  select 3, 'Games',
    (
      select count(*) from public.games_library
      where status is distinct from 'cancelled'
    ) + (
      select count(*) from public.game_preferences as preference
      where not exists (
        select 1 from public.games_library as game
        where game.game_title_id = preference.game_title_id
          and game.status is distinct from 'cancelled'
      )
    ),
    'games/library'
  union all
  select 4, 'Achievements',
    (
      select coalesce(sum(achievements_unlocked), 0)
      from public.game_achievements
    ),
    'games/achievements'
  union all
  select 5, 'Films',
    (
      select count(*) from public.movies as movie
      join public.films_described as described using (id)
    ),
    'film-and-tv/films'
  union all
  select 6, 'Series', (select count(*) from public.tv_shows),
    'film-and-tv/series'
  union all
  select 7, 'Books', (select count(*) from public.books), 'books'
  union all
  select 8, 'Videos',
    (
      select count(*) from public.youtube_videos as video
      join public.youtube_channels as channel on channel.id = video.channel_id
    ),
    'youtube/videos'
  union all
  select 9, 'Channels',
    (select count(*) from public.youtube_channels where is_subscribed),
    'youtube/channels'
  union all
  select 10, 'Podcasts',
    (select count(*) from public.podcasts where is_active), 'podcasts'
) as thing
where amount > 0
order by "position";

create or replace view public.films_by_same_director
with (security_invoker = true) as
with movie_directors as (
  select m.id as movie_id, d.director_name
  from public.movies as m
  cross join lateral unnest(string_to_array(m.director, '; ')) as d (director_name)
  where m.director is not null
), pairs as (
  select distinct md.movie_id, od.movie_id as other_id
  from movie_directors as md
  join movie_directors as od using (director_name)
  where md.movie_id <> od.movie_id
)
select
  movie.id as record_id,
  row_number() over (
    partition by movie.id order by other.release_year desc nulls last,
      other.title, other.id
  )::int as "position",
  other.title as film,
  described.status,
  other.release_year::text as release_year,
  'film/' || other.id as film_link,
  public.small_image(other.image_url) as poster_image
from pairs
join public.movies as movie on movie.id = pairs.movie_id
join public.movies as other on other.id = pairs.other_id
join public.films_described as described on described.id = other.id;

select cron.alter_job(job.jobid, schedule => moved.schedule)
from (values
  ('refresh-top-artists-cache', '11 */6 * * *'),
  ('refresh-top-tracks-cache', '26 */6 * * *'),
  ('refresh-listenbrainz-title-cache', '41 */6 * * *'),
  ('refresh-inventory-table-counts', '56 */12 * * *')
) as moved (name, schedule)
join cron.job as job on job.jobname = moved.name;
