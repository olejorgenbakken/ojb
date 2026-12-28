-- Writes all media to JSON files, in the folder it is run from. It reads only.
-- The files are personal: keep them out of this repo.
--
--   psql "$DATABASE_URL" -f path/to/ojb/supabase/export.sql
--
-- A file is one object: the name of a table, and its rows. Rows point to each
-- other by id, as in the database. A field without a value is left out.
--
-- tables.json has every table, the number of rows it had, and the file it is in
-- or why it is in none. A table this file does not name stops the export before
-- anything is written.
\set ON_ERROR_STOP on
\set QUIET on
\pset format unaligned
\pset tuples_only on
\encoding UTF8

create temp table plan (
  name text primary key,
  file text,
  left_out text,
  query text,
  check (num_nonnulls(file, left_out) = 1)
);

insert into plan (file, name)
select file, unnest(string_to_array(names, ' ')) from (values
  ('films-and-series',
   'public.movies public.tv_shows public.watch_history public.watchlist
    watching.watches watching.ratings watching.letterboxd watching.film_log
    watching.tv_log watching.apple_tv watching.cinemas app_private.trakt_items'),
  ('games',
   'public.games public.game_titles public.game_genres public.game_tags
    public.game_preferences public.game_wishlist public.game_achievements
    public.achievement_profiles public.achievement_definitions
    public.achievement_unlocks public.platforms gameplay.games
    gameplay.play_events gameplay.achievements gameplay.game_log
    gameplay.game_collection gameplay.profile'),
  ('music',
   'public.listening_history public.tracks public.albums public.artists
    public.playlists public.playlist_tracks music.listens music.undated_listens
    music.loves music.spotify_saved music.spotify_saved_albums
    music.spotify_followed music.apple_favorites music.collection
    music.concerts music.concert_acts music.venues'),
  ('books', 'public.books'),
  ('podcasts',
   'public.podcasts public.podcast_episodes public.podcast_listening'),
  ('youtube',
   'public.youtube_channels public.youtube_videos public.youtube_likes
    public.youtube_history public.youtube_categories app_private.youtube_items'),
  ('shared', 'public.categories public.media_items')
) as files (file, names_in_lines),
lateral (select regexp_replace(names_in_lines, '\s+', ' ', 'g')) as line (names);

insert into plan (file, name, query) values
  ('tickets', 'public.tickets_events',
   'select * from public.tickets_events
    where event_type in (''cinema'', ''concert'')'),
  -- What a thing is called at other services.
  ('shared', 'app_private.entity_external_ids',
   'select entity_type, entity_id, provider, id_type, external_id
    from app_private.entity_external_ids'),
  -- Only the names of what the media point to.
  ('shared', 'public.companies', 'select id, name from public.companies'),
  ('shared', 'public.retailers', 'select id, name from public.retailers'),
  ('shared', 'public.accounts',
   'select id, coalesce(service, platform) as name from public.accounts
    where id in (
      select account_id from public.games
      union select account_id from public.achievement_profiles
      union select account_id from public.listening_history
      union select account_id from public.playlists
      union select account_id from public.podcasts
      union select account_id from public.tickets_events
      union select account_id from public.watch_history
      union select account_id from public.watchlist
      union select account_id from public.youtube_channels
    )');

insert into plan (left_out, name)
select left_out, unnest(string_to_array(names, ' ')) from (values
  ('not media',
   'public.app_purchases public.apps public.brands public.clothing_items
    public.competition_entries public.competition_wins public.competitions
    public.domains public.electronics public.equipment
    public.exchange_rate_fetches public.exchange_rates public.finn_selling
    public.finn_watchlist public.finn_watchlist_matches public.gift_cards
    public.gifts public.health_measurements public.locations
    public.order_items public.orders public.outfit_items public.outfits
    public.personal_profile public.profile_addresses public.profile_emails
    public.profile_phone_numbers public.profile_social_profiles
    public.travel_bookings site.cv_education site.cv_employer site.cv_link
    site.cv_person site.cv_position site.cv_project site.github_days
    site.github_items site.github_project_commits site.github_repos
    site.glossary_term site.og_page'),
  ('counted from the plays',
   'public.artist_rankings public.track_rankings'),
  ('prices over time',
   'public.game_price_snapshots public.game_store_listings'),
  ('where a field in the catalogue came from',
   'app_private.game_title_source_records app_private.metadata_observations
    metadata.observations app_private.merge_log
    app_private.entity_relationships'),
  ('how the server and the website work',
   'public.listening_arrivals public.record_lists public.record_types
    public.section_lists public.settings app_private.enrich_attempts
    app_private.enrich_providers app_private.external_event_inbox
    app_private.index_usage_snapshots app_private.inventory_table_counts
    app_private.listening_history_removed
    app_private.observability_collection_runs
    app_private.observability_metric_catalog
    app_private.observability_metric_samples
    app_private.observability_sources app_private.services
    app_private.sign_ins app_private.spotify_oauth_states
    app_private.structured_column_exceptions app_private.sync_jobs
    app_private.sync_runs app_private.sync_sources
    app_private.tmdb_enrichment_queue app_private.tmdb_enrichment_settings
    gameplay.state jobs.state music.state watching.state
    supabase_migrations.schema_migrations')
) as reasons (left_out, names_in_lines),
lateral (select regexp_replace(names_in_lines, '\s+', ' ', 'g')) as line (names);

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

create function pg_temp.export(wanted text) returns json language sql as $$
  select json_object_agg(
    name, pg_temp.rows_of(coalesce(query, 'select * from ' || name))
    order by name
  )
  from plan where file = wanted
$$;

-- One moment for all the files, so that no row points to one that is missing.
begin isolation level repeatable read read only;

-- Every table of ours. Those of Supabase itself have another owner.
do $$
declare
  unnamed text;
begin
  select string_agg(name, ', ' order by name) into unnamed
  from (
    select format('%s.%s', relnamespace::regnamespace, relname) as name
    from pg_class
    where relkind in ('r', 'p') and relowner = 'postgres'::regrole
      and relnamespace <> all (
        array['pg_catalog', 'information_schema']::regnamespace[]
      )
      and relpersistence <> 't'
  ) as ours
  where name not in (select plan.name from plan);
  if unnamed is not null then
    raise exception 'Export stopped: no decision for %', unnamed;
  end if;
end $$;

\o films-and-series.json
select pg_temp.export('films-and-series');
\o games.json
select pg_temp.export('games');
\o music.json
select pg_temp.export('music');
\o books.json
select pg_temp.export('books');
\o podcasts.json
select pg_temp.export('podcasts');
\o youtube.json
select pg_temp.export('youtube');
\o tickets.json
select pg_temp.export('tickets');
\o shared.json
select pg_temp.export('shared');

\o tables.json
select pg_temp.rows_of($$
  select name, file, left_out, (xpath('/row/count/text()', query_to_xml(
    format('select count(*) from (%s) as item', coalesce(query, 'select * from ' || name)),
    false, true, ''
  )))[1]::text::int as rows
  from plan order by name
$$);

\o
commit;
\echo Wrote 9 files
