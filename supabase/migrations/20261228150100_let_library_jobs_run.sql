-- The worker takes several jobs at once and writes a run for each. A job for
-- the Spotify library was let into the queue, but not into the runs, so every
-- attempt to take jobs failed and nothing in the queue was fetched.
alter table app_private.sync_runs
  drop constraint sync_runs_entity_type_check,
  add constraint sync_runs_entity_type_check check (entity_type in (
    'metadata', 'events', 'messages', 'listening_history', 'watch_history',
    'watchlist', 'library', 'game_store_listings', 'youtube_channels',
    'youtube_videos'
  ));

-- The queue has no kind called podcasts. The button in the app asks for
-- metadata, and that has worked.
select cron.alter_job(
  jobid,
  command => replace(command, '''podcasts'',''import''', '''metadata'',''import''')
)
from cron.job
where jobname = 'enqueue-itunes-podcasts-weekly';
