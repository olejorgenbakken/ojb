-- What his own accounts at YouTube, TMDB, Trakt, Hardcover and Steam know. A
-- function on the server fetches it and hands it over here as json, already in
-- these names. An import adds what is missing and fills what is empty: it never
-- changes or removes a row, except that hours played only grow.

create table public.youtube_likes (
  video_id text primary key check (video_id ~ '^[A-Za-z0-9_-]{11}$'),
  title text not null check (btrim(title) <> ''),
  channel_title text,
  youtube_channel_id text,
  published_at timestamptz,
  image_url text check (image_url ~* '^https://'),
  liked_at timestamptz,
  created_at timestamptz not null default now()
);
create index youtube_likes_liked_idx on public.youtube_likes (liked_at desc);
alter table public.youtube_likes enable row level security;
create policy youtube_likes_owner on public.youtube_likes
  for select to authenticated using ((select public.is_owner()));
revoke all on public.youtube_likes from anon, authenticated;
grant select on public.youtube_likes to authenticated;
grant select, insert on public.youtube_likes to service_role;
alter publication supabase_realtime add table public.youtube_likes;

create view public.liked_videos_list
with (security_invoker = on) as
select
  row_number() over (
    order by liked.liked_at desc nulls last, liked.video_id
  )::int as position,
  liked.title as video,
  coalesce(channel.title, liked.channel_title) as channel,
  (liked.liked_at at time zone 'Europe/Oslo')::date as liked_on,
  'https://www.youtube.com/watch?v=' || liked.video_id as video_link,
  'channel/' || channel.id as channel_link,
  public.small_image(liked.image_url) as wide_image
from public.youtube_likes as liked
left join public.youtube_channels as channel
  on channel.channel_id = liked.youtube_channel_id;
revoke all on public.liked_videos_list from anon, authenticated;
grant select on public.liked_videos_list to authenticated;

insert into public.section_lists (position, section, title, view_name, shape)
values (404, 'YouTube', 'Liked', 'liked_videos_list', 'list');

-- A film or series, found by what identifies it, or added.
create function app_private.find_screen_item(item jsonb, can_add boolean)
returns uuid language plpgsql set search_path = '' as $$
declare
  found_id uuid;
  target text := case item ->> 'kind'
    when 'film' then 'movies' when 'series' then 'tv_shows' end;
begin
  if target is null or coalesce(btrim(item ->> 'title'), '') = '' then
    return null;
  end if;
  execute format(
    'select id from public.%I
     where tmdb_id = ($1 ->> ''tmdb_id'')::bigint
       or imdb_id = $1 ->> ''imdb_id''
       or (lower(title) = lower(btrim($1 ->> ''title''))
         and release_year = ($1 ->> ''release_year'')::int
         and (tmdb_id is null or $1 ->> ''tmdb_id'' is null))
     order by (tmdb_id = ($1 ->> ''tmdb_id'')::bigint) desc nulls last,
       (imdb_id = $1 ->> ''imdb_id'') desc nulls last
     limit 1', target
  ) into found_id using item;
  if found_id is null and can_add then
    execute format(
      'insert into public.%I (title, release_year, tmdb_id, imdb_id, image_url)
       values (
         btrim($1 ->> ''title''), ($1 ->> ''release_year'')::int,
         ($1 ->> ''tmdb_id'')::bigint, $1 ->> ''imdb_id'', $1 ->> ''image_url''
       )
       on conflict do nothing returning id', target
    ) into found_id using item;
  end if;
  return found_id;
end $$;

create function public.import_watched(source_name text, items jsonb)
returns int language plpgsql security definer set search_path = '' as $$
declare
  item jsonb;
  thing uuid;
  is_film boolean;
  changed int := 0;
  touched int;
begin
  for item in select value from jsonb_array_elements(items) loop
    thing := app_private.find_screen_item(
      item, item ? 'watched_at' or item ? 'listed_at'
    );
    continue when thing is null;
    is_film := item ->> 'kind' = 'film';

    if item ? 'watched_at' then
      -- Letterboxd has often logged the same evening already.
      insert into public.watch_history (
        movie_id, tv_show_id, season, episode, watched_at, source, created_at
      )
      select
        case when is_film then thing end,
        case when not is_film then thing end,
        (item ->> 'season')::int, (item ->> 'episode')::int,
        seen.watched_at, source_name, seen.watched_at
      from (select (item ->> 'watched_at')::timestamptz as watched_at) as seen
      where not exists (
        select 1 from public.watch_history as known
        where coalesce(known.movie_id, known.tv_show_id) = thing
          and known.season is not distinct from (item ->> 'season')::int
          and known.episode is not distinct from (item ->> 'episode')::int
          and case when known.source = source_name
            then known.watched_at = seen.watched_at
            else abs(extract(epoch from known.watched_at - seen.watched_at))
              < 129600
          end
      );
    elsif item ? 'listed_at' then
      insert into public.watchlist (
        movie_id, tv_show_id, added_at, source, created_at
      )
      select
        case when is_film then thing end,
        case when not is_film then thing end,
        listed.added_at, source_name, listed.added_at
      from (
        select coalesce((item ->> 'listed_at')::timestamptz, now()) as added_at
      ) as listed
      on conflict do nothing;
    elsif item ? 'rating' then
      update public.watch_history
      set rating = (item ->> 'rating')::numeric
      where id = (
        select known.id from public.watch_history as known
        where coalesce(known.movie_id, known.tv_show_id) = thing
          and known.episode is null
        order by known.watched_at desc limit 1
      ) and rating is null;
    end if;
    get diagnostics touched = row_count;
    changed := changed + touched;
  end loop;
  return changed;
end $$;

create function public.import_youtube(
  channels jsonb, likes jsonb, own_playlists jsonb
)
returns int language plpgsql security definer set search_path = '' as $$
declare
  changed int := 0;
  touched int;
begin
  insert into public.youtube_channels (
    channel_id, title, description, image_url, url, relationship_status,
    subscribed_at, created_at
  )
  select
    item.channel_id, btrim(item.title), nullif(item.description, ''),
    item.image_url, 'https://www.youtube.com/channel/' || item.channel_id,
    'subscribed', item.subscribed_at, coalesce(item.subscribed_at, now())
  from jsonb_to_recordset(channels) as item (
    channel_id text, title text, description text, image_url text,
    subscribed_at timestamptz
  )
  where btrim(item.title) <> ''
  on conflict do nothing;
  get diagnostics touched = row_count;
  changed := changed + touched;

  update public.youtube_channels as channel
  set description = coalesce(channel.description, nullif(item.description, '')),
    image_url = coalesce(channel.image_url, item.image_url),
    subscribed_at = coalesce(channel.subscribed_at, item.subscribed_at)
  from jsonb_to_recordset(channels) as item (
    channel_id text, description text, image_url text, subscribed_at timestamptz
  )
  where channel.channel_id = item.channel_id
    and channel.relationship_status = 'subscribed'
    and (
      (channel.description is null and nullif(item.description, '') is not null)
      or (channel.image_url is null and item.image_url is not null)
      or (channel.subscribed_at is null and item.subscribed_at is not null)
    );
  get diagnostics touched = row_count;
  changed := changed + touched;

  insert into public.youtube_likes (
    video_id, title, channel_title, youtube_channel_id, published_at,
    image_url, liked_at, created_at
  )
  select
    item.video_id, item.title, item.channel_title, item.youtube_channel_id,
    item.published_at, item.image_url, item.liked_at,
    coalesce(item.liked_at, now())
  from jsonb_to_recordset(likes) as item (
    video_id text, title text, channel_title text, youtube_channel_id text,
    published_at timestamptz, image_url text, liked_at timestamptz
  )
  where btrim(item.title) <> ''
  on conflict do nothing;
  get diagnostics touched = row_count;
  changed := changed + touched;

  insert into public.playlists (
    name, source, description, image_url, track_count, created_at
  )
  select
    item.name, 'YouTube', nullif(item.description, ''), item.image_url,
    item.track_count, coalesce(item.created_at, now())
  from jsonb_to_recordset(own_playlists) as item (
    name text, description text, image_url text, track_count int,
    created_at timestamptz
  )
  where btrim(item.name) <> '' and not exists (
    select 1 from public.playlists as known
    where known.source = 'YouTube' and known.name = item.name
  );
  get diagnostics touched = row_count;
  return changed + touched;
end $$;

-- Only books he has here. One he has read and not owned has no place yet.
create function public.import_reading(items jsonb)
returns int language plpgsql security definer set search_path = '' as $$
declare
  changed int;
begin
  update public.books as book
  set reading_status = coalesce(book.reading_status, item.reading_status),
    rating = coalesce(book.rating, item.rating),
    hardcover_read_count = coalesce(book.hardcover_read_count, item.read_count)
  from (
    select distinct on (known.id)
      known.id, read.reading_status, read.rating, read.read_count
    from jsonb_to_recordset(items) as read (
      title text, author text, isbns jsonb, reading_status text,
      rating numeric, read_count int
    )
    join public.books as known
      on read.isbns ? known.isbn13::text
      or (lower(known.title) = lower(read.title)
        and lower(known.author) = lower(read.author))
    order by known.id, coalesce(read.isbns ? known.isbn13::text, false) desc
  ) as item
  where book.id = item.id
    and (
      (book.reading_status is null and item.reading_status is not null)
      or (book.rating is null and item.rating is not null)
      or (book.hardcover_read_count is null and item.read_count is not null)
    );
  get diagnostics changed = row_count;
  return changed;
end $$;

create function public.import_playtime(items jsonb)
returns int language plpgsql security definer set search_path = '' as $$
declare
  changed int;
begin
  update public.games as game
  set playtime_hours = greatest(game.playtime_hours, item.hours),
    last_played_at = greatest(game.last_played_at, item.last_played_on)
  from (
    select distinct on (known.id)
      known.id, played.hours, played.last_played_on
    from jsonb_to_recordset(items) as played (
      app_id text, hours numeric, last_played_on date
    )
    join app_private.entity_external_ids as elsewhere
      on elsewhere.provider = 'steam'
      and elsewhere.entity_type = 'game_title'
      and elsewhere.external_id = played.app_id
    join public.games as known on known.game_title_id = elsewhere.entity_id
    left join public.platforms as platform on platform.id = known.platform_id
    -- The same game on another platform has hours of its own.
    where coalesce(platform.name, known.platform) = 'Steam'
    order by known.id, played.hours desc
  ) as item
  where game.id = item.id
    and (
      item.hours > coalesce(game.playtime_hours, 0)
      or item.last_played_on > coalesce(game.last_played_at, '-infinity')
    );
  get diagnostics changed = row_count;
  return changed;
end $$;

-- The log is the same one the other imports write.
create function public.start_import(service_key text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  run_id uuid;
begin
  update app_private.sync_sources set last_started_at = now()
  where source_key = service_key;
  insert into app_private.sync_runs (source_key, entity_type, status)
  values (service_key, 'metadata', 'running')
  returning id into run_id;
  return run_id;
end $$;

create function public.finish_import(
  run_id uuid, seen int, changed int, problem text default null
)
returns void language plpgsql security definer set search_path = '' as $$
declare
  service_key text;
begin
  update app_private.sync_runs
  set status = case when problem is null then 'succeeded' else 'failed' end,
    finished_at = now(), items_seen = seen, rows_updated = changed,
    error_count = case when problem is null then 0 else 1 end,
    error = left(problem, 500)
  where id = run_id
  returning source_key into strict service_key;
  update app_private.sync_sources
  set last_succeeded_at =
      case when problem is null then now() else last_succeeded_at end,
    last_error = left(problem, 500)
  where source_key = service_key;
end $$;

do $$
declare
  signature text;
begin
  foreach signature in array array[
    'import_watched(text, jsonb)', 'import_youtube(jsonb, jsonb, jsonb)',
    'import_reading(jsonb)', 'import_playtime(jsonb)', 'start_import(text)',
    'finish_import(uuid, int, int, text)'
  ] loop
    execute 'revoke execute on function public.' || signature
      || ' from public, anon, authenticated';
    execute 'grant execute on function public.' || signature
      || ' to service_role';
  end loop;
  revoke execute on function app_private.find_screen_item(jsonb, boolean)
    from public, anon, authenticated;
end $$;

select cron.schedule(
  'fetch-accounts-daily', '20 5 * * *',
  $$select app_private.call_function('fetch-accounts', '{}')$$
);
