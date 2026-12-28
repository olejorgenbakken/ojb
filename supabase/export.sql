-- Writes all media to JSON files, one for each kind, in the folder it is run
-- from. It reads only. The files are personal: keep them out of this repo.
--
--   psql "$DATABASE_URL" -f path/to/ojb/supabase/export.sql
--
-- A file is one object: the name of a table, and its rows. Rows point to each
-- other by id, as in the database. A field without a value is left out.
-- `numbers` has what a thing is called at other services. names.json has the
-- names of the companies, shops and accounts that rows point to, and nothing
-- else about them.
--
-- Not here: what is not media, prices over time, and where each field in the
-- catalogue came from.
\set ON_ERROR_STOP on
\set QUIET on
\pset format unaligned
\pset tuples_only on
\encoding UTF8
set search_path = public, app_private;

create function pg_temp.rows_of(query text) returns json language plpgsql as $$
declare
  found json;
begin
  execute format(
    'select coalesce(json_agg(json_strip_nulls(to_json(item))), ''[]'') from (%s) as item',
    query
  ) into found;
  return found;
end $$;

create function pg_temp.export(kinds text[], variadic tables text[])
returns json language sql as $$
  select json_object_agg(name, rows) from (
    select name, pg_temp.rows_of(format('select * from %I', name)) as rows
    from unnest(tables) as name
    union all
    select 'numbers', pg_temp.rows_of(format(
      'select entity_type, entity_id, provider, id_type, external_id
       from entity_external_ids where entity_type = any (%L)', kinds
    ))
  ) as file
$$;

-- One moment for all the files, so that no row points to one that is missing.
begin isolation level repeatable read read only;

\o films-and-series.json
select pg_temp.export('{movie,tv_show}',
  'movies', 'tv_shows', 'watch_history', 'watchlist', 'categories');

\o games.json
select pg_temp.export('{game,game_record,game_title}',
  'games', 'game_titles', 'game_genres', 'game_tags', 'game_preferences',
  'game_wishlist', 'game_achievements', 'achievement_profiles',
  'achievement_definitions', 'achievement_unlocks', 'platforms');

\o music.json
select pg_temp.export('{artist,album,track}',
  'listening_history', 'tracks', 'albums', 'artists', 'playlists',
  'playlist_tracks', 'categories');

\o books.json
select pg_temp.export('{book}', 'books', 'categories');

\o podcasts.json
select pg_temp.export('{podcast}',
  'podcasts', 'podcast_episodes', 'podcast_listening', 'categories');

\o youtube.json
select pg_temp.export('{}',
  'youtube_channels', 'youtube_videos', 'youtube_likes', 'youtube_history',
  'youtube_items', 'youtube_categories', 'categories');

\o tickets.json
select json_build_object('tickets_events', pg_temp.rows_of(
  'select * from tickets_events where event_type in (''cinema'', ''concert'')'
));

\o names.json
select json_build_object(
  'companies', pg_temp.rows_of('select id, name from companies'),
  'retailers', pg_temp.rows_of('select id, name from retailers'),
  'accounts', pg_temp.rows_of('
    select id, coalesce(service, platform) as name from accounts where id in (
      select account_id from games
      union select account_id from achievement_profiles
      union select account_id from listening_history
      union select account_id from playlists
      union select account_id from podcasts
      union select account_id from tickets_events
      union select account_id from watch_history
      union select account_id from watchlist
      union select account_id from youtube_channels
    )
  ')
);

\o
commit;
\echo Wrote 8 files
