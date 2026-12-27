-- One format for each kind of thing, so a row of pictures is even. Games had
-- wide art, tall covers and square icons in one column.

alter table public.game_titles add column cover_url text;

comment on column public.game_titles.cover_url is
  'The tall cover, 2:3. image_url is whatever the store had.';

do $$
declare
  name text;
begin
  foreach name in array array[
    'games_list', 'game_wishlist_list', 'game_achievements_list',
    'game_opinions_list', 'achievement_unlocks_list', 'game_pages',
    'achievement_pages', 'profile_games', 'company_games'
  ] loop
    execute format(
      'alter view public.%I rename column wide_image to poster_image', name
    );
    execute format(
      'create or replace view public.%I with (security_invoker = on) as %s',
      name,
      replace(
        pg_catalog.pg_get_viewdef(format('public.%I', name)::regclass),
        'COALESCE(title.image_url, title.header_image)',
        'COALESCE(title.cover_url, title.image_url, title.header_image)'
      )
    );
  end loop;

  -- Films, series and games are tall already.
  alter view public.latest_list rename column square_image to poster_image;
  execute 'create or replace view public.latest_list '
    || 'with (security_invoker = on) as '
    || replace(
      pg_catalog.pg_get_viewdef('public.latest_list'::regclass),
      'COALESCE(title.image_url, title.header_image)',
      'COALESCE(title.cover_url, title.image_url, title.header_image)'
    );
end;
$$;
