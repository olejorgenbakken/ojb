-- At most three lists in a kind of media. A list that only repeated part of
-- another one is a column there, and the page of the game or film has the rest.

drop view public.games_list;

create view public.games_list
with (security_invoker = on) as
with found as (
  select
    game.name as game,
    game.platform,
    game.genre,
    case game.ownership_status
      when 'owned' then 'Owned'
      when 'played_not_owned' then 'Not owned'
    end as ownership,
    game.game_title_id,
    game.last_played_at,
    game.completion_pct,
    game.playtime_hours,
    game.id
  from public.games_library as game
  where game.status is distinct from 'cancelled'
  union all
  -- An opinion on a game that is not in the library.
  select title.title, null, null, null, title.id, null, null, null, title.id
  from public.game_preferences as preference
  join public.game_titles as title on title.id = preference.game_title_id
  where not exists (
    select from public.games_library as game
    where game.game_title_id = title.id
      and game.status is distinct from 'cancelled'
  )
)
select
  row_number() over (
    order by
      found.last_played_at desc nulls last,
      found.playtime_hours desc nulls last,
      found.game,
      found.id
  )::integer as position,
  found.game,
  found.platform,
  found.genre,
  found.ownership,
  case preference.verdict
    when 'favorite' then 'Favourite'
    when 'disliked' then 'Disliked'
    when 'do_not_recommend' then 'Not again'
    else preference.verdict
  end as verdict,
  found.last_played_at as last_played_on,
  found.completion_pct as achievements_pct,
  found.playtime_hours as hours_played,
  'game/' || found.game_title_id as game_link,
  public.small_image(coalesce(title.image_url, title.header_image))
    as wide_image
from found
left join public.game_titles as title on title.id = found.game_title_id
left join public.game_preferences as preference
  on preference.game_title_id = found.game_title_id;

drop view public.films_list;

create view public.films_list
with (security_invoker = on) as
with watched as (
  -- The last time, for a film seen more than once.
  select distinct on (movie_id)
    movie_id,
    (watched_at at time zone 'UTC')::date as watched_on,
    rating
  from public.watch_history
  where movie_id is not null
  order by movie_id, watched_at desc nulls last, id
)
select
  row_number() over (
    order by
      watched.watched_on desc nulls last,
      movie.release_year desc nulls last,
      movie.title,
      movie.id
  )::integer as position,
  movie.title as film,
  described.director,
  described.genres,
  described.status,
  watched.watched_on,
  watched.rating as rating_of_five,
  movie.release_year::text as release_year,
  movie.runtime_min as minutes,
  'film/' || movie.id as film_link,
  public.small_image(movie.image_url) as poster_image
from public.movies as movie
join public.films_described as described using (id)
left join watched on watched.movie_id = movie.id;

grant select on public.games_list, public.films_list to authenticated;

delete from public.section_lists
where view_name in (
  'game_opinions_list', 'achievement_unlocks_list', 'watched_list'
);

-- One at a time, since no two lists have the same position.
update public.section_lists set position = 201 where view_name = 'films_list';
update public.section_lists set position = 204
where view_name = 'watchlist_list';
update public.section_lists set position = 202 where view_name = 'series_list';
update public.section_lists set position = 203
where view_name = 'watchlist_list';

update public.section_lists set title = 'Suggested'
where view_name = 'suggested_channels_list';
