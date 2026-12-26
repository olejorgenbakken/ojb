-- The Games section: what is played, wished for, judged and unlocked.

create view public.games_list
with (security_invoker = on) as
select
  row_number() over (
    order by last_played_at desc nulls last, playtime_hours desc nulls last,
      name, id
  )::int as position,
  name as game,
  platform,
  genre,
  case ownership_status
    when 'owned' then 'Owned'
    when 'played_not_owned' then 'Not owned'
  end as ownership,
  last_played_at as last_played_on,
  completion_pct as achievements_pct,
  playtime_hours as hours_played
from public.games_library
where status is distinct from 'cancelled';

create view public.game_wishlist_list
with (security_invoker = on) as
select
  row_number() over (order by title, id)::int as position,
  title as game,
  case store
    when 'app_store' then 'App Store'
    when 'steam' then 'Steam'
    else store
  end as store,
  discount_pct,
  (last_checked_at at time zone 'Europe/Oslo')::date as price_checked_on,
  price_nok
from public.game_wishlist_full
where removed_at is null;

create view public.game_opinions_list
with (security_invoker = on) as
select
  row_number() over (order by preference.verdict <> 'favorite', title.title)::int
    as position,
  title.title as game,
  case preference.verdict
    when 'favorite' then 'Favourite'
    when 'disliked' then 'Disliked'
    when 'do_not_recommend' then 'Not again'
    else preference.verdict
  end as verdict,
  preference.reason
from public.game_preferences as preference
join public.game_titles as title on title.id = preference.game_title_id;

create view public.game_achievements_list
with (security_invoker = on) as
select
  row_number() over (
    order by completion_pct desc nulls last, game_name, id
  )::int as position,
  game_name as game,
  platform,
  achievements_unlocked as unlocked,
  achievements_total as total,
  completion_pct as complete_pct
from public.game_achievements;

create view public.achievement_unlocks_list
with (security_invoker = on) as
select
  row_number() over (order by unlocked_at desc nulls last, achievement_name, id)
    ::int as position,
  achievement_name as achievement,
  game_name as game,
  platform,
  unlocked_at as unlocked_on,
  points
from public.achievement_unlocks;

create view public.achievement_profiles_list
with (security_invoker = on) as
select
  row_number() over (order by source, username)::int as position,
  username as profile,
  case source
    when 'psn' then 'PlayStation'
    when 'retroachievements' then 'RetroAchievements'
    when 'steam' then 'Steam'
    when 'trueachievements' then 'TrueAchievements'
    when 'xbox' then 'Xbox'
    else source
  end as service,
  games_played,
  games_completed,
  completion_pct as complete_pct
from public.achievement_profiles;

insert into public.section_lists (position, section, title, view_name) values
  (101, 'Games', 'Library', 'games_list'),
  (102, 'Games', 'Wishlist', 'game_wishlist_list'),
  (103, 'Games', 'Opinions', 'game_opinions_list'),
  (104, 'Games', 'Achievements', 'game_achievements_list'),
  (105, 'Games', 'Latest unlocks', 'achievement_unlocks_list'),
  (106, 'Games', 'Profiles', 'achievement_profiles_list');

grant select on
  public.games,
  public.game_titles,
  public.game_wishlist,
  public.game_store_listings,
  public.game_preferences,
  public.game_achievements,
  public.achievement_unlocks,
  public.achievement_profiles,
  public.games_library,
  public.game_wishlist_full,
  public.games_list,
  public.game_wishlist_list,
  public.game_opinions_list,
  public.game_achievements_list,
  public.achievement_unlocks_list,
  public.achievement_profiles_list
to authenticated;

alter publication supabase_realtime add table
  public.games,
  public.game_titles,
  public.game_wishlist,
  public.game_store_listings,
  public.game_preferences,
  public.game_achievements,
  public.achievement_unlocks,
  public.achievement_profiles;
