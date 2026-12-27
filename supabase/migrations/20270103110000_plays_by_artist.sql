-- A page about one artist read all 150,000 plays once for every list on it,
-- because the plays came from a function that no filter reaches into. As a plain
-- view the filter reaches the index, and only the plays asked for are read.

-- A play Spotify reports is left out when ListenBrainz has the same title within
-- two minutes of it.
create function app_private.is_repeated_play(
  track uuid, played_at timestamptz, ms_played integer
) returns boolean
language sql stable security definer set search_path to ''
as $function$
  select exists (
    select from public.tracks as known
    join app_private.listenbrainz_title_plays_cache as other
      on other.title_key = lower(known.title)
    where known.id = track
      and other.played_at between
        is_repeated_play.played_at
          - coalesce(ms_played, 0) * interval '1 millisecond'
          - interval '2 minutes'
        and is_repeated_play.played_at + interval '2 minutes'
  )
$function$;
revoke all on function app_private.is_repeated_play from public, anon;
grant execute on function app_private.is_repeated_play to authenticated, service_role;

create function app_private.may_read_plays() returns boolean
language sql stable security definer set search_path to ''
as $function$
  select coalesce(auth.jwt() ->> 'role' = 'service_role', false)
    or coalesce(public.is_owner(), false)
$function$;
revoke all on function app_private.may_read_plays from public, anon;
grant execute on function app_private.may_read_plays
  to authenticated, service_role;

create or replace view public.listening_plays with (security_invoker = on) as
select play.artist_id, play.track_id, play.played_at, play.album_id
from public.listening_history as play
where (
    select app_private.may_read_plays()
  )
  and (
    play.source is distinct from 'spotify'
    or not app_private.is_repeated_play(
      play.track_id, play.played_at, play.ms_played
    )
  );

comment on view public.listening_plays is
  'Shows plays only to the owner or the service role. A cron job is neither and gets zero rows without an error. Set the service role claim first, as rank_listening() does. Keep this a plain view: a function around it makes every page read all plays.';

comment on function app_private.listening_plays_rows() is
  'No longer used by listening_plays, which reads the table itself. It reads all plays every time.';

comment on function app_private.rank_listening() is
  'Sets the service role claim while it counts, because listening_plays is empty without it. Keep this when changing the function.';
