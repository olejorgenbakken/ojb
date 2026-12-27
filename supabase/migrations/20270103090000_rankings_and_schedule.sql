-- The plays are shown only to their owner and to the service role. The job that
-- ranks them is neither, so it counted none and deleted every ranking. It reads
-- as the service role, and only while it counts.
create or replace function app_private.rank_listening()
returns void
language plpgsql
set search_path = ''
as $$
declare
  claims text := coalesce(current_setting('request.jwt.claims', true), '');
begin
  perform set_config('request.jwt.claims', '{"role": "service_role"}', true);
  create temporary table period_tracks on commit drop as
  select
    period.name as period,
    track.artist_id,
    lower(track.title) as title_key,
    min(track.title) as title,
    count(*)::int as play_count,
    (array_agg(track.id order by track.image_url is null, track.id))[1] as track_id
  from public.listening_plays as play
  join public.tracks as track on track.id=play.track_id
  cross join lateral (values
    ('all_time'),
    (extract(year from play.played_at at time zone 'Europe/Oslo')::int::text),
    (case when play.played_at >= now()-interval '30 days' then 'last_30_days' end)
  ) as period(name)
  where period.name is not null
  group by period.name,track.artist_id,lower(track.title);
  perform set_config('request.jwt.claims', claims, true);

  -- An empty count is a fault in what is read, and never a reason to delete.
  if not exists (select from pg_temp.period_tracks) then
    raise exception 'Rank listening: there are no plays to count';
  end if;

  merge into public.artist_rankings as stored
  using (
    select * from (
      select period,artist_id,sum(play_count)::int as play_count,
        row_number() over(partition by period order by sum(play_count) desc,artist_id)::int as position
      from pg_temp.period_tracks
      where artist_id is not null
      group by period,artist_id
    ) ranked where ranked.position<=10
  ) counted
  on stored.period=counted.period and stored.position=counted.position
  when matched and (stored.artist_id,stored.play_count)
    is distinct from (counted.artist_id,counted.play_count)
    then update set artist_id=counted.artist_id,play_count=counted.play_count
  when not matched then
    insert (period,position,artist_id,play_count)
    values (counted.period,counted.position,counted.artist_id,counted.play_count)
  when not matched by source then delete;

  merge into public.track_rankings as stored
  using (
    select * from (
      select period,artist_id,track_id,title,play_count,
        row_number() over(partition by period order by play_count desc,artist_id,lower(title))::int as position
      from pg_temp.period_tracks
    ) ranked where ranked.position<=10
  ) counted
  on stored.period=counted.period and stored.position=counted.position
  when matched and (stored.artist_id,stored.track_id,stored.title,stored.play_count)
    is distinct from (counted.artist_id,counted.track_id,counted.title,counted.play_count)
    then update set artist_id=counted.artist_id,track_id=counted.track_id,
      title=counted.title,play_count=counted.play_count
  when not matched then
    insert (period,position,artist_id,track_id,title,play_count)
    values (counted.period,counted.position,counted.artist_id,counted.track_id,counted.title,counted.play_count)
  when not matched by source then delete;
end;
$$;

-- Each of these reads the whole history or every table. They started in the
-- same minute as each other and as the imports, and the database stopped
-- answering. Never on a multiple of five, where the other jobs are.
select cron.alter_job(job.jobid, schedule => moved.schedule)
from (values
  ('refresh-top-artists-cache', '11 * * * *'),
  ('refresh-top-tracks-cache', '26 * * * *'),
  ('refresh-listenbrainz-title-cache', '41 * * * *'),
  ('refresh-inventory-table-counts', '56 * * * *')
) as moved(name, schedule)
join cron.job as job on job.jobname = moved.name;
