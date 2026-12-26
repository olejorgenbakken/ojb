-- Most played artists and tracks, per year, for the last 30 days and all time.
--
-- Plays are counted, not hours: most plays since 2021 have no duration.

-- One row per play. Since 2025 most Spotify plays are also in ListenBrainz.
-- Spotify records when a play ended and ListenBrainz when it began, and they
-- credit artists differently, so a pair is the same title within the play, give
-- or take two minutes. The ListenBrainz row is the one that counts.
create view public.listening_plays
with (security_invoker = on) as
select history.artist_id, history.track_id, history.played_at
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

-- A play belongs to its year, to all time, and for 30 days to the last 30.
create view public.listening_plays_by_period
with (security_invoker = on) as
select 'all_time' as period, artist_id, track_id
from public.listening_plays
union all
select 'last_30_days', artist_id, track_id
from public.listening_plays
where played_at >= now() - interval '30 days'
union all
select
  extract(year from played_at at time zone 'Europe/Oslo')::int::text,
  artist_id,
  track_id
from public.listening_plays;

-- What a reader can choose between: only years with plays in them.
create view public.listening_periods
with (security_invoker = on) as
select 'last_30_days' as period
union all
select 'all_time'
union all
select distinct
  extract(year from played_at at time zone 'Europe/Oslo')::int::text
from public.listening_history;

create view public.top_artists_by_period
with (security_invoker = on) as
select ranked.period, ranked.position, artist.name as artist, ranked.play_count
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

-- By title and not by track, because a song has one track row per release.
create view public.top_tracks_by_period
with (security_invoker = on) as
select
  ranked.period,
  ranked.position,
  ranked.title,
  artist.name as artist,
  ranked.play_count
from (
  select
    play.period,
    track.artist_id,
    min(track.title) as title,
    count(*)::int as play_count,
    row_number() over (
      partition by play.period
      order by count(*) desc, track.artist_id, lower(track.title)
    )::int as position
  from public.listening_plays_by_period as play
  join public.tracks as track on track.id = play.track_id
  group by play.period, track.artist_id, lower(track.title)
) as ranked
join public.artists as artist on artist.id = ranked.artist_id
where ranked.position <= 10;

-- The views run as the reader, so the tables behind them need a grant too.
grant select on table
  public.listening_history,
  public.tracks,
  public.artists,
  public.listening_plays,
  public.listening_plays_by_period,
  public.listening_periods,
  public.top_artists_by_period,
  public.top_tracks_by_period
to authenticated;

-- One table is enough to watch: a ranking changes when a play is added.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'listening_history'
  ) then
    alter publication supabase_realtime add table public.listening_history;
  end if;
end;
$$;
