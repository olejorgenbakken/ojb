-- Stores the most played artists and tracks instead of counting on every read.
--
-- Every read counted 150,000 plays for every period to show ten rows of one. The
-- plays arrive once a day, so counting them four times a day is enough.

create table public.artist_rankings (
  period text not null,
  position integer not null,
  artist_id uuid not null references public.artists (id) on delete cascade,
  play_count integer not null,
  primary key (period, position)
);

create table public.track_rankings (
  period text not null,
  position integer not null,
  artist_id uuid not null references public.artists (id) on delete cascade,
  track_id uuid not null references public.tracks (id) on delete cascade,
  title text not null,
  play_count integer not null,
  primary key (period, position)
);

create index on public.artist_rankings (artist_id);
create index on public.track_rankings (artist_id);
create index on public.track_rankings (track_id);

alter table public.artist_rankings enable row level security;
alter table public.track_rankings enable row level security;

create policy artist_rankings_read on public.artist_rankings
  for select to authenticated using (true);
create policy track_rankings_read on public.track_rankings
  for select to authenticated using (true);

revoke all on public.artist_rankings, public.track_rankings
  from anon, authenticated;
grant select on public.artist_rankings, public.track_rankings to authenticated;

-- Counts each play once and writes only the positions that changed, so nothing
-- is read again on a screen when the ranking is the same.
create function app_private.rank_listening()
returns void
language plpgsql
set search_path = ''
as $$
begin
  create temporary table period_plays on commit drop as
  with plays as materialized (
    select
      play.artist_id,
      play.track_id,
      extract(year from play.played_at at time zone 'Europe/Oslo')::int::text
        as year,
      case when play.played_at >= now() - interval '30 days'
        then 'last_30_days'
      end as recent
    from public.listening_plays as play
  )
  select period.name as period, play.artist_id, play.track_id,
    count(*)::int as play_count
  from plays as play
  cross join lateral (values ('all_time'), (play.year), (play.recent))
    as period (name)
  where period.name is not null
  group by period.name, play.artist_id, play.track_id;

  merge into public.artist_rankings as stored
  using (
    select *
    from (
      select
        period,
        artist_id,
        sum(play_count)::int as play_count,
        row_number() over (
          partition by period order by sum(play_count) desc, artist_id
        )::int as position
      from pg_temp.period_plays
      where artist_id is not null
      group by period, artist_id
    ) as ranked
    where ranked.position <= 10
  ) as counted
  on stored.period = counted.period and stored.position = counted.position
  when matched and (stored.artist_id, stored.play_count)
    is distinct from (counted.artist_id, counted.play_count) then
    update set artist_id = counted.artist_id, play_count = counted.play_count
  when not matched then
    insert (period, position, artist_id, play_count)
    values (
      counted.period, counted.position, counted.artist_id, counted.play_count
    )
  when not matched by source then delete;

  -- By title and not by track, because a song has one track row per release.
  merge into public.track_rankings as stored
  using (
    select *
    from (
      select
        play.period,
        track.artist_id,
        min(track.title) as title,
        sum(play.play_count)::int as play_count,
        row_number() over (
          partition by play.period
          order by sum(play.play_count) desc, track.artist_id, lower(track.title)
        )::int as position,
        -- Any of its releases leads to the same page, one with a picture first.
        (array_agg(track.id order by track.image_url is null, track.id))[1]
          as track_id
      from pg_temp.period_plays as play
      join public.tracks as track on track.id = play.track_id
      group by play.period, track.artist_id, lower(track.title)
    ) as ranked
    where ranked.position <= 10
  ) as counted
  on stored.period = counted.period and stored.position = counted.position
  when matched
    and (stored.artist_id, stored.track_id, stored.title, stored.play_count)
    is distinct from
      (counted.artist_id, counted.track_id, counted.title, counted.play_count)
  then
    update set
      artist_id = counted.artist_id,
      track_id = counted.track_id,
      title = counted.title,
      play_count = counted.play_count
  when not matched then
    insert (period, position, artist_id, track_id, title, play_count)
    values (
      counted.period, counted.position, counted.artist_id, counted.track_id,
      counted.title, counted.play_count
    )
  when not matched by source then delete;
end;
$$;

revoke all on function app_private.rank_listening()
  from public, anon, authenticated;

select app_private.rank_listening();

create or replace view public.top_artists_by_period
with (security_invoker = on) as
select
  ranked.period,
  ranked.position,
  artist.name as artist,
  ranked.play_count,
  ranked.artist_id
from public.artist_rankings as ranked
join public.artists as artist on artist.id = ranked.artist_id;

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
from public.track_rankings as ranked
join public.artists as artist on artist.id = ranked.artist_id;

create or replace view public.listening_periods
with (security_invoker = on) as
select 'last_30_days' as period
union
select period from public.artist_rankings;

drop view public.listening_plays_by_period;

alter publication supabase_realtime
  add table public.artist_rankings, public.track_rankings;

-- The plays are fetched at 04:20 UTC.
select cron.schedule(
  'rank-listening', '50 4,10,16,22 * * *',
  'select app_private.rank_listening()'
);

-- Asks the publication itself, because the view that describes it works out
-- every table in it for each question.
create or replace function public.watched_tables(view_names text[])
returns text[]
language sql
stable
set search_path = ''
as $$
  with recursive sources as (
    select class.oid, class.relkind, class.relname
    from pg_catalog.pg_class as class
    where class.relname = any (view_names)
      and class.relnamespace = 'public'::regnamespace
    union
    select class.oid, class.relkind, class.relname
    from sources
    join pg_catalog.pg_rewrite as rule on rule.ev_class = sources.oid
    join pg_catalog.pg_depend as dependency
      on dependency.classid = 'pg_catalog.pg_rewrite'::regclass
      and dependency.objid = rule.oid
      and dependency.refclassid = 'pg_catalog.pg_class'::regclass
    join pg_catalog.pg_class as class
      on class.oid = dependency.refobjid
      and class.relnamespace = 'public'::regnamespace
  )
  select coalesce(array_agg(sources.relname::text order by sources.relname), '{}')
  from sources
  where sources.relkind = 'r'
    and exists (
      select 1
      from pg_catalog.pg_publication_rel as published
      join pg_catalog.pg_publication as publication
        on publication.oid = published.prpubid
      where publication.pubname = 'supabase_realtime'
        and published.prrelid = sources.oid
    )
$$;

-- Looks for missing pictures once an hour. It went through every album and
-- artist each minute, long after the last one it could find.
select cron.alter_job(jobid, schedule := '37 * * * *')
from cron.job
where jobname = 'enrich-every-minute';
