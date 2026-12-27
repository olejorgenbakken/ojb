-- His settings, and the services he can sign in to, switch and fetch from. What
-- he connects belongs to his user: keys lie in the vault, so every device he
-- signs in on has them, and no app can read them back.

create function public.is_owner()
returns boolean language sql stable set search_path = '' as $$
  select auth.uid() is not null
    and lower(coalesce(auth.jwt() ->> 'email', '')) = 'olejorgenbakken@gmail.com'
$$;
revoke execute on function public.is_owner() from public, anon;
grant execute on function public.is_owner() to authenticated;

create table public.settings (
  user_id uuid primary key default auth.uid()
    references auth.users (id) on delete cascade,
  hidden_sections text[] not null default '{}',
  shows_details boolean not null default true,
  fetches_details boolean not null default true,
  -- The first part of `updates.id`: event, renewal, price, import.
  muted text[] not null default '{}',
  -- No hour is no summary.
  summary_hour smallint default 18 check (summary_hour between 0 and 23),
  updated_at timestamptz not null default now()
);
alter table public.settings enable row level security;
revoke all on public.settings from anon, authenticated;
grant select, insert, update on public.settings to authenticated;
create policy settings_owner on public.settings to authenticated
  using (user_id = auth.uid() and public.is_owner())
  with check (user_id = auth.uid() and public.is_owner());
alter publication supabase_realtime add table public.settings;

-- What each service is called and what can be done with it. The bookkeeping of
-- the imports stays in sync_sources.
create table app_private.services (
  source_key text primary key references app_private.sync_sources (source_key),
  position smallint not null unique,
  name text not null,
  brings text not null,
  -- Services with the same sign-in are connected together.
  signs_in_with text
    check (signs_in_with in ('google', 'spotify', 'tmdb', 'steam', 'trakt')),
  secret_name text unique,
  asks_for_key boolean not null default false,
  key_page text,
  needs_account boolean not null default false,
  can_switch boolean not null default true,
  -- Jobs for the worker, and whether his own account is read as well.
  jobs jsonb not null default '[]',
  reads_account boolean not null default false,
  -- Only for TMDB: its details have a queue of their own, and its row in
  -- sync_sources is off so that the worker leaves it alone.
  is_off boolean not null default false,
  check (not asks_for_key or secret_name is not null)
);
alter table app_private.services enable row level security;
revoke all on app_private.services from public, anon, authenticated;

create function app_private.is_on(wanted_key text)
returns boolean language sql stable set search_path = '' as $$
  select case when source_key = 'tmdb'
    then not service.is_off else source.enabled end
  from app_private.services as service
  join app_private.sync_sources as source using (source_key)
  where source_key = wanted_key
$$;

create table app_private.sign_ins (
  state text primary key,
  provider text not null,
  code_verifier text not null,
  return_to text not null,
  expires_at timestamptz not null default now() + interval '10 minutes'
);
alter table app_private.sign_ins enable row level security;
revoke all on app_private.sign_ins from public, anon, authenticated;

insert into app_private.sync_sources
  (source_key, display_name, domain, enabled, cadence, requires_credentials,
   credential_status)
values ('trakt', 'Trakt', 'film_tv', false, 'daily', true, 'missing')
on conflict (source_key) do nothing;

-- It has been asked every hour all along, whatever the switch said.
update app_private.sync_sources set enabled = true
where source_key = 'deezer';

insert into app_private.services
  (source_key, position, name, brings, signs_in_with, secret_name,
   asks_for_key, key_page, needs_account, can_switch, jobs, reads_account)
values
  ('spotify', 10, 'Spotify', 'Listening history', 'spotify',
   'spotify_refresh_token', false, null, true, true,
   '[{"entity_type":"listening_history","priority":15}]', false),
  ('listenbrainz', 11, 'ListenBrainz', 'Listening history', null, null,
   false, null, false, true,
   '[{"entity_type":"listening_history","priority":10}]', false),
  ('discogs', 12, 'Discogs', 'Records', null, 'discogs_token', true,
   'https://www.discogs.com/settings/developers', true, true,
   '[{"entity_type":"metadata","priority":18}]', false),
  ('setlistfm', 13, 'Setlist.fm', 'Concerts', null, 'setlistfm_api_key', true,
   'https://www.setlist.fm/settings/api', true, true,
   '[{"entity_type":"metadata","priority":18}]', false),
  ('deezer', 14, 'Deezer', 'Covers and details for music', null, null, false,
   null, false, true, '[]', false),
  ('trakt', 20, 'Trakt', 'Films and series watched', 'trakt', 'trakt_token',
   false, null, true, true, '[]', true),
  ('tmdb', 21, 'TMDB', 'Ratings, watchlist and details for films', 'tmdb',
   'tmdb_session_id', false, null, false, true, '[]', true),
  ('letterboxd', 22, 'Letterboxd', 'Films watched and watchlist', null, null,
   false, null, false, true,
   '[{"entity_type":"watch_history","priority":10},
     {"entity_type":"watchlist","priority":11,"payload":{"mode":"watchlist"}}]',
   false),
  ('tvmaze', 23, 'TVmaze', 'Details for series', null, null, false, null,
   false, true, '[]', false),
  ('youtube_data_api', 30, 'YouTube', 'Subscriptions, likes and playlists',
   'google', 'youtube_refresh_token', false, null, true, true, '[]', true),
  ('tubealfred_youtube', 31, 'TubeAlfred', 'YouTube history', null, null,
   false, null, false, false, '[]', false),
  ('itunes_podcasts', 40, 'Apple Podcasts', 'Details for podcasts', null, null,
   false, null, false, true,
   '[{"entity_type":"metadata","priority":30}]', false),
  ('steam', 50, 'Steam', 'Games, playtime and details', 'steam', null, false,
   null, false, true,
   '[{"entity_type":"metadata","priority":30,"payload":{"offset":0,"limit":6}}]',
   true),
  ('retroachievements', 51, 'RetroAchievements', 'Achievements', null,
   'ra_api_key', true, 'https://retroachievements.org/settings', true, true,
   '[{"entity_type":"metadata","priority":30,"payload":{"offset":0,"limit":10}}]',
   false),
  ('igdb', 52, 'IGDB', 'Details for games', null, null, false, null, false,
   true,
   '[{"entity_type":"metadata","priority":30,"payload":{"offset":0,"limit":12}}]',
   false),
  ('app_store', 53, 'App Store', 'Details for games and apps', null, null,
   false, null, false, true,
   '[{"entity_type":"metadata","priority":30,"payload":{"offset":0,"limit":12}}]',
   false),
  ('steam_prices', 54, 'Steam prices', 'Prices on the wishlist', null, null,
   false, null, false, true, '[]', false),
  ('app_store_prices', 55, 'App Store prices', 'Prices on the wishlist', null,
   null, false, null, false, true, '[]', false),
  ('hardcover', 60, 'Hardcover', 'Books read and wanted', null,
   'hardcover_token', true, 'https://hardcover.app/account/api', true, true,
   '[]', true),
  ('open_library', 61, 'Open Library', 'Details for books', null, null, false,
   null, false, true,
   '[{"entity_type":"metadata","priority":30,"payload":{"offset":0,"limit":12}}]',
   false),
  ('gmail', 70, 'Gmail', 'Events and orders', 'google', 'gmail_refresh_token',
   false, null, true, true, '[{"entity_type":"messages","priority":30}]',
   false),
  ('google_calendar', 71, 'Google Calendar', 'Events', 'google',
   'calendar_refresh_token', false, null, true, true,
   '[{"entity_type":"events","priority":30}]', false),
  ('wikidata', 80, 'Wikidata', 'Details for games', null, null, false, null,
   false, true,
   '[{"entity_type":"metadata","priority":30,"payload":{"offset":0,"limit":4}}]',
   false);

-- Everything the apps need to show and offer for a service, never a key.
create function public.services()
returns table (
  source_key text,
  source_id uuid,
  name text,
  brings text,
  status text,
  is_on boolean,
  is_connected boolean,
  connected_as text,
  signs_in_with text,
  needs_app boolean,
  asks_for_key boolean,
  key_page text,
  can_switch boolean,
  can_fetch boolean,
  last_fetched_at timestamptz,
  last_error text
)
language sql stable security definer set search_path = '' as $$
  select
    service.source_key,
    source.id,
    service.name,
    service.brings,
    case
      when service.needs_account and not has.account then 'Not connected'
      when not switched.is_on then 'Off'
      when failing.source_key is not null
        or source.credential_status in ('expired', 'error') then 'Failing'
      when source.last_succeeded_at is null then 'On'
      else 'Working'
    end,
    switched.is_on,
    has.account,
    source.config ->> 'connected_as',
    service.signs_in_with,
    service.signs_in_with is not distinct from 'trakt' and not exists (
      select 1 from vault.secrets as secret
      where secret.name = 'trakt_client_id'
    ),
    service.asks_for_key,
    service.key_page,
    service.can_switch,
    switched.is_on and (
      jsonb_array_length(service.jobs) > 0
      or service.source_key in ('steam_prices', 'app_store_prices')
      or service.reads_account and has.account
    ),
    source.last_succeeded_at,
    case when failing.source_key is not null
      or source.credential_status in ('expired', 'error')
      then left(source.last_error, 200) end
  from app_private.services as service
  join app_private.sync_sources as source using (source_key)
  left join public.failing_imports() as failing using (source_key)
  cross join lateral (
    select app_private.is_on(service.source_key) as is_on
  ) as switched
  cross join lateral (
    select coalesce(
      case when service.signs_in_with = 'steam'
        then source.config ? 'steam_id'
        else exists (
          select 1 from vault.secrets as secret
          where secret.name = service.secret_name
        )
      end,
      false
    ) as account
  ) as has
  where public.is_owner()
  order by service.position
$$;

create function app_private.store_secret(secret_name text, value text)
returns void language plpgsql set search_path = '' as $$
declare
  known uuid;
begin
  select id into known from vault.secrets where name = secret_name;
  if found then
    perform vault.update_secret(known, value);
  else
    perform vault.create_secret(value, secret_name);
  end if;
end $$;

-- TMDB has a switch of its own that its job reads.
create function app_private.apply_switches()
returns void language sql set search_path = '' as $$
  update app_private.tmdb_enrichment_settings as setting
  set enabled = wanted.is_on, updated_at = now()
  from (
    select app_private.is_on('tmdb') and not exists (
      select 1 from public.settings where not fetches_details
    ) as is_on
  ) as wanted
  where setting.singleton and setting.enabled is distinct from wanted.is_on
$$;

create function app_private.settings_changed()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform app_private.apply_switches();
  return null;
end $$;
create trigger settings_changed after insert or update on public.settings
  for each row execute function app_private.settings_changed();

create function app_private.owned_service(wanted_key text)
returns app_private.services language plpgsql set search_path = '' as $$
declare
  service app_private.services;
begin
  if not public.is_owner() then
    raise exception 'This is only for the owner' using errcode = '42501';
  end if;
  select * into service from app_private.services
  where source_key = wanted_key;
  if not found then
    raise exception 'There is no service called %', wanted_key
      using errcode = '22023';
  end if;
  return service;
end $$;

create function public.switch_service(service_key text, turn_on boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare
  service app_private.services := app_private.owned_service(service_key);
begin
  if not service.can_switch then
    raise exception '% cannot be switched from here', service.name
      using errcode = '22023';
  end if;
  if turn_on and service.needs_account and not exists (
    select 1 from vault.secrets where name = service.secret_name
  ) then
    raise exception 'Connect % first', service.name using errcode = '22023';
  end if;
  update app_private.services set is_off = not turn_on
  where source_key = service_key and source_key = 'tmdb';
  update app_private.sync_sources
  set enabled = turn_on, updated_at = now()
  where source_key = service_key and source_key <> 'tmdb';
  perform app_private.apply_switches();
end $$;

create function public.save_service_key(service_key text, new_key text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  service app_private.services := app_private.owned_service(service_key);
begin
  if not service.asks_for_key then
    raise exception '% does not take a key', service.name
      using errcode = '22023';
  end if;
  if coalesce(btrim(new_key), '') = '' or length(new_key) > 4000 then
    raise exception 'The key is empty or too long' using errcode = '22023';
  end if;
  perform app_private.store_secret(service.secret_name, btrim(new_key));
  update app_private.sync_sources
  set enabled = true, credential_status = 'configured', last_error = null,
    updated_at = now()
  where source_key = service_key;
end $$;

-- Trakt gives every person an app of their own.
create function public.save_trakt_app(client_id text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform app_private.owned_service('trakt');
  if coalesce(btrim(client_id), '') !~ '^[A-Za-z0-9_-]{8,255}$' then
    raise exception 'That is not a client ID' using errcode = '22023';
  end if;
  perform app_private.store_secret('trakt_client_id', btrim(client_id));
end $$;

-- Forgets the key and stops fetching. What it has brought stays.
create function public.disconnect_service(service_key text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  service app_private.services := app_private.owned_service(service_key);
begin
  delete from vault.secrets where name = service.secret_name;
  update app_private.sync_sources
  set config = config - 'connected_as' - 'steam_id',
    enabled = enabled and not service.needs_account,
    credential_status = case when service.needs_account
      then 'missing' else credential_status end,
    last_error = null,
    updated_at = now()
  where source_key = service_key;
end $$;

-- The address of the project is kept in the vault, as it is not for the repo.
create function app_private.call_function(function_name text, body jsonb)
returns void language plpgsql set search_path = '' as $$
declare
  project_url text;
  service_key text;
begin
  select decrypted_secret into project_url
  from vault.decrypted_secrets where name = 'project_url';
  select decrypted_secret into service_key
  from vault.decrypted_secrets where name = 'sync_worker_service_key';
  if project_url is null or service_key is null then
    raise exception 'project_url or sync_worker_service_key is not in the vault';
  end if;
  perform net.http_post(
    url := project_url || '/functions/v1/' || function_name,
    body := body,
    headers := jsonb_build_object(
      'Content-Type', 'application/json', 'apikey', service_key
    ),
    timeout_milliseconds := 60000
  );
end $$;

create function public.fetch_service(service_key text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  service app_private.services := app_private.owned_service(service_key);
  source app_private.sync_sources;
begin
  select * into source from app_private.sync_sources
  where source_key = service_key;
  if not app_private.is_on(service_key) then
    raise exception '% is off', service.name using errcode = '22023';
  end if;

  insert into app_private.sync_jobs
    (source_key, entity_type, operation, payload, priority, max_attempts)
  select
    service_key, job ->> 'entity_type', 'import',
    case when service_key = 'listenbrainz'
      then jsonb_build_object('username', source.config ->> 'username')
      else coalesce(job -> 'payload', '{}') end,
    (job ->> 'priority')::int, 3
  from jsonb_array_elements(service.jobs) as job
  where not exists (
    select 1 from app_private.sync_jobs as waiting
    where waiting.source_key = service_key
      and waiting.entity_type = job ->> 'entity_type'
      and waiting.status in ('queued', 'running')
  );

  if service_key in ('steam_prices', 'app_store_prices') then
    perform app_private.request_game_prices(replace(service_key, '_prices', ''));
  end if;
  if service.reads_account then
    perform app_private.call_function(
      'fetch-accounts', jsonb_build_object('source', service_key)
    );
  end if;
end $$;

-- Starts a sign-in. The answer from the service is only taken once, within ten
-- minutes, and only leads back to one of the apps.
create function public.begin_sign_in(provider text, return_to text)
returns table (state text, code_challenge text)
language plpgsql security definer set search_path = '' as $$
declare
  new_state text := encode(extensions.gen_random_bytes(32), 'hex');
  verifier text := encode(extensions.gen_random_bytes(48), 'hex');
begin
  if not public.is_owner() then
    raise exception 'This is only for the owner' using errcode = '42501';
  end if;
  if return_to !~
    '^(http://localhost:[0-9]{2,5}/|party\.lmfaole\.subscriptions://)[A-Za-z0-9/_-]*$'
  then
    raise exception 'The sign-in cannot return there' using errcode = '22023';
  end if;
  if not exists (
    select 1 from app_private.services as service
    where service.signs_in_with = begin_sign_in.provider
  ) then
    raise exception 'There is no sign-in with %', provider
      using errcode = '22023';
  end if;
  delete from app_private.sign_ins where expires_at < now();
  insert into app_private.sign_ins (state, provider, code_verifier, return_to)
  values (new_state, begin_sign_in.provider, verifier, begin_sign_in.return_to);
  -- Spotify answers to a function of its own, which looks here.
  if begin_sign_in.provider = 'spotify' then
    insert into app_private.spotify_oauth_states
      (state, code_verifier, expires_at)
    values (new_state, verifier, now() + interval '10 minutes');
  end if;
  return query select new_state, translate(
    encode(extensions.digest(verifier, 'sha256'), 'base64'), '+/=', '-_'
  );
end $$;

-- The rest is for the functions on the server only.
create function public.take_sign_in(wanted_state text)
returns table (provider text, code_verifier text, return_to text)
language sql security definer set search_path = '' as $$
  delete from app_private.sign_ins as sign_in
  where sign_in.state = wanted_state and sign_in.expires_at > now()
  returning sign_in.provider, sign_in.code_verifier, sign_in.return_to
$$;

create function public.save_connection(
  service_key text, secret text, details jsonb default '{}'
)
returns void language plpgsql security definer set search_path = '' as $$
declare
  service app_private.services;
begin
  select * into strict service from app_private.services
  where source_key = service_key;
  if secret is not null then
    perform app_private.store_secret(service.secret_name, secret);
  end if;
  update app_private.sync_sources
  set config = config || details, last_error = null,
    enabled = enabled or source_key <> 'tmdb',
    credential_status = case when requires_credentials
      then 'configured' else credential_status end,
    updated_at = now()
  where source_key = service_key;
  perform app_private.apply_switches();
end $$;

create function public.read_connections()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'secrets', coalesce((
      select jsonb_object_agg(secret.name, secret.decrypted_secret)
      from vault.decrypted_secrets as secret
      where secret.name in (
        'spotify_client_id', 'tmdb_api_key', 'tmdb_session_id',
        'trakt_client_id', 'trakt_token',
        'steam_api_key', 'hardcover_token', 'youtube_refresh_token'
      )
    ), '{}'),
    'steam_id', (
      select config ->> 'steam_id' from app_private.sync_sources
      where source_key = 'steam'
    ),
    'on', (
      select jsonb_agg(source.source_key)
      from app_private.services as source
      where source.reads_account and app_private.is_on(source.source_key)
    )
  )
$$;

do $$
declare
  signature text;
begin
  foreach signature in array array[
    'services()', 'switch_service(text, boolean)',
    'save_service_key(text, text)', 'save_trakt_app(text)',
    'disconnect_service(text)', 'fetch_service(text)',
    'begin_sign_in(text, text)'
  ] loop
    execute 'revoke execute on function public.' || signature
      || ' from public, anon';
    execute 'grant execute on function public.' || signature
      || ' to authenticated';
  end loop;
  foreach signature in array array[
    'take_sign_in(text)', 'save_connection(text, text, jsonb)',
    'read_connections()'
  ] loop
    execute 'revoke execute on function public.' || signature
      || ' from public, anon, authenticated';
    execute 'grant execute on function public.' || signature
      || ' to service_role';
  end loop;
  foreach signature in array array[
    'is_on(text)', 'store_secret(text, text)', 'apply_switches()', 'settings_changed()',
    'owned_service(text)', 'call_function(text, jsonb)'
  ] loop
    execute 'revoke execute on function app_private.' || signature
      || ' from public, anon, authenticated';
  end loop;
end $$;

-- The prices and the hourly look-ups ran whatever the switch said.
drop function app_private.request_game_prices();
create function app_private.request_game_prices(only_store text default null)
returns void language plpgsql set search_path = '' as $$
declare
  shop record;
begin
  for shop in
    select
      wished.store,
      case wished.store
        when 'steam' then
          'https://store.steampowered.com/api/appdetails'
          || '?cc=no&filters=price_overview&appids='
        else 'https://itunes.apple.com/lookup?country=no&id='
      end || string_agg(distinct wished.store_item_id, ',') as url
    from public.game_wishlist_full as wished
    join app_private.sync_sources as source
      on source.source_key = wished.store || '_prices' and source.enabled
    where wished.removed_at is null and wished.listing_id is not null
      and (only_store is null or wished.store = only_store)
    group by wished.store
  loop
    insert into app_private.sync_runs (source_key, entity_type, details)
    values (
      shop.store || '_prices',
      'game_store_listings',
      jsonb_build_object(
        'request_id',
        net.http_get(shop.url, timeout_milliseconds := 60000)
      )
    );
    update app_private.sync_sources
    set last_started_at = now(), updated_at = now()
    where source_key = shop.store || '_prices';
  end loop;
end;
$$;
revoke execute on function app_private.request_game_prices(text)
  from public, anon, authenticated;

create or replace function app_private.enrich_tick()
returns void language plpgsql set search_path = '' as $$
declare p record; v_sent int; v_left int;
begin
  if not pg_try_advisory_xact_lock(hashtext('app_private.enrich_tick')) then return; end if;
  perform app_private.enrich_throttle();
  perform app_private.enrich_apply_ids();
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
end $$;

-- A kind of thing he has hidden is not in the menu and not in what is latest.
create function public.is_hidden(section_slug text)
returns boolean language sql stable set search_path = '' as $$
  select exists (
    select 1 from public.settings where section_slug = any (hidden_sections)
  )
$$;
revoke execute on function public.is_hidden(text) from public, anon;
grant execute on function public.is_hidden(text) to authenticated;

create or replace view public.sections
with (security_invoker = on) as
select
  slug,
  section as title,
  min(position) as position,
  array_agg(title order by position) as lists,
  public.watched_tables(
    array_agg(view_name) || array_agg(totals_view) || array_agg(notes_view)
      || array_agg(choices_view)
  ) collate "C" as tables
from public.section_lists as list
where public.has_rows(coalesce(rows_in, view_name))
  and not public.is_hidden(slug)
group by slug, section;

create view public.section_choices
with (security_invoker = on) as
select slug, section as title, min(position)::int as position
from public.section_lists
where slug not in ('home', 'updates', 'profiles')
  and public.has_rows(coalesce(rows_in, view_name))
group by slug, section;
revoke all on public.section_choices from anon, authenticated;
grant select on public.section_choices to authenticated;

create or replace view public.latest_list
with (security_invoker = on) as
with played as (
  select artist_id, max(played_at) as happened_at
  from (
    -- The newest only: the whole history is slow to read.
    select artist_id, played_at
    from public.listening_history
    where artist_id is not null
    order by played_at desc
    limit 300
  ) as recent
  group by artist_id
  order by happened_at desc
  limit 4
),
watched as (
  select movie_id, tv_show_id, max(watched_at) as happened_at
  from public.watch_history
  where watched_at is not null
  group by movie_id, tv_show_id
  order by happened_at desc
  limit 4
),
gamed as (
  select game_title_id, max(last_played_at) as happened_at
  from public.games_library
  where last_played_at is not null and game_title_id is not null
  group by game_title_id
  order by happened_at desc
  limit 4
),
-- As many of each, so that a day of music does not push out a film.
found as (
  select
    'music' as section_slug,
    artist.name as title,
    'Listened to' as what,
    (played.happened_at at time zone 'Europe/Oslo')::date as happened_on,
    'artist/' || artist.id as title_link,
    artist.image_url as image
  from played
  join public.artists as artist on artist.id = played.artist_id
  union all
  select
    'film-and-tv',
    coalesce(movie.title, series.title),
    'Watched',
    (watched.happened_at at time zone 'UTC')::date,
    coalesce('film/' || movie.id, 'series/' || series.id),
    coalesce(movie.image_url, series.image_url)
  from watched
  left join public.movies as movie on movie.id = watched.movie_id
  left join public.tv_shows as series on series.id = watched.tv_show_id
  union all
  select
    'games',
    title.title,
    'Played',
    gamed.happened_at,
    'game/' || title.id,
    coalesce(title.cover_url, title.image_url, title.header_image)
  from gamed
  join public.game_titles as title on title.id = gamed.game_title_id
)
select
  row_number() over (order by happened_on desc, title, title_link)::int
    as position,
  title,
  what,
  happened_on,
  title_link,
  public.small_image(image) as poster_image
from found
where title is not null and not public.is_hidden(section_slug);
