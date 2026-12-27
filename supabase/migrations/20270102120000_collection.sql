-- How much there is of everything, for the profiles. Services have a place of
-- their own there now, where they can be connected and turned off.

create view public.collection_list
with (security_invoker = on) as
select thing.position, thing.name, thing.amount
from (
  select 1 as position, 'Plays' as name,
    (select count(*) from public.listening_history) as amount
  union all
  select 2, 'Artists', (select count(*) from public.artists)
  union all
  select 3, 'Games', (select count(*) from public.games_list)
  union all
  select 4, 'Achievements',
    (select sum(achievements_unlocked) from public.game_achievements)
  union all
  select 5, 'Films', (select count(*) from public.films_list)
  union all
  select 6, 'Series', (select count(*) from public.series_list)
  union all
  select 7, 'Books', (select count(*) from public.books_list)
  union all
  select 8, 'Videos', (select count(*) from public.videos_list)
  union all
  select 9, 'Channels', (select count(*) from public.channels_list)
  union all
  select 10, 'Podcasts', (select count(*) from public.podcasts_list)
) as thing
where thing.amount > 0
order by thing.position;
revoke all on public.collection_list from anon, authenticated;
grant select on public.collection_list to authenticated;

delete from public.section_lists where position = 901;
insert into public.section_lists (position, section, title, view_name)
values (901, 'Profiles', 'Collection', 'collection_list');
