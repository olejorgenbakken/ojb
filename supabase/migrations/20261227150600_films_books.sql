-- Two new sections, Film and TV and Books: what is seen, wished for and owned.

create view public.watched_list
with (security_invoker = on) as
select
  row_number() over (order by watched.watched_at desc nulls last, watched.id)
    ::int as position,
  coalesce(movie.title, series.title) as title,
  coalesce(movie.release_year, series.release_year)::text as release_year,
  -- The source gives a day, stored as midnight UTC.
  (watched.watched_at at time zone 'UTC')::date as watched_on,
  watched.review,
  watched.rating as rating_of_five,
  coalesce('film/' || movie.id, 'series/' || series.id) as title_link,
  public.small_image(coalesce(movie.image_url, series.image_url))
    as poster_image
from public.watch_history as watched
left join public.movies as movie on movie.id = watched.movie_id
left join public.tv_shows as series on series.id = watched.tv_show_id;

create view public.watchlist_list
with (security_invoker = on) as
select
  row_number() over (order by wished.list_position nulls last, wished.id)::int
    as position,
  coalesce(movie.title, series.title) as title,
  replace(coalesce(movie.director, series.creator), '; ', ', ') as made_by,
  coalesce(movie.release_year, series.release_year)::text as release_year,
  movie.runtime_min as minutes,
  coalesce('film/' || movie.id, 'series/' || series.id) as title_link,
  public.small_image(coalesce(movie.image_url, series.image_url))
    as poster_image
from public.watchlist as wished
left join public.movies as movie on movie.id = wished.movie_id
left join public.tv_shows as series on series.id = wished.tv_show_id;

create view public.series_list
with (security_invoker = on) as
select
  row_number() over (order by title, id)::int as position,
  title as series,
  replace(creator, '; ', ', ') as made_by,
  array_to_string(genres[1:3], ', ') as genres,
  status,
  release_year::text as release_year,
  seasons,
  'series/' || id as series_link,
  public.small_image(image_url) as poster_image
from public.tv_shows;

-- One row per film with the words the lists and the pages share.
create view public.films_described
with (security_invoker = on) as
select
  movie.id,
  replace(movie.director, '; ', ', ') as director,
  -- The first three name the film well enough; some have fifteen.
  (
    select string_agg(
      upper(left(genre.short, 1)) || substr(genre.short, 2), ', '
      order by genre.place
    )
    from (
      select regexp_replace(name, ' film$', '') as short, place
      from unnest(movie.genres) with ordinality as listed (name, place)
      where place <= 3
    ) as genre
  ) as genres,
  case
    when exists (
      select from public.watch_history where movie_id = movie.id
    ) then 'Watched'
    when exists (
      select from public.watchlist where movie_id = movie.id
    ) then 'On watchlist'
  end as status
from public.movies as movie;

create view public.films_list
with (security_invoker = on) as
select
  row_number() over (
    order by movie.release_year desc nulls last, movie.title, movie.id
  )::int as position,
  movie.title as film,
  described.director,
  described.genres,
  described.status,
  movie.release_year::text as release_year,
  movie.runtime_min as minutes,
  'film/' || movie.id as film_link,
  public.small_image(movie.image_url) as poster_image
from public.movies as movie
join public.films_described as described using (id);

create view public.books_list
with (security_invoker = on) as
select
  row_number() over (order by title, id)::int as position,
  title as book,
  author,
  publisher,
  coalesce(published_year, publication_year)::text as release_year,
  purchase_date as bought_on,
  case when currency = 'NOK' then price end as price_nok,
  'book/' || id as book_link,
  coalesce(image_url, cover_url) as poster_image
from public.books;

create view public.film_pages
with (security_invoker = on) as
select
  movie.id,
  movie.title as film,
  nullif(movie.original_title, movie.title) as original_title,
  described.director,
  described.genres,
  described.status,
  replace(movie.country, '; ', ', ') as country,
  replace(movie.language, '; ', ', ') as language,
  movie.release_year::text as release_year,
  movie.runtime_min as minutes,
  case when movie.imdb_id is not null then 'imdb.com' end as imdb,
  case when movie.letterboxd_url is not null then 'letterboxd.com' end
    as letterboxd,
  case when movie.wikipedia_url is not null then 'wikipedia.org' end
    as wikipedia,
  movie.overview as description,
  'https://www.imdb.com/title/' || movie.imdb_id as imdb_link,
  movie.letterboxd_url as letterboxd_link,
  movie.wikipedia_url as wikipedia_link,
  movie.image_url as poster_image
from public.movies as movie
join public.films_described as described using (id);

create view public.film_watches
with (security_invoker = on) as
select
  movie_id as record_id,
  row_number() over (
    partition by movie_id order by watched_at desc nulls last, id
  )::int as position,
  (watched_at at time zone 'UTC')::date as watched_on,
  review,
  rating as rating_of_five
from public.watch_history
where movie_id is not null;

create view public.films_by_same_director
with (security_invoker = on) as
select
  movie.id as record_id,
  row_number() over (
    partition by movie.id order by other.release_year desc nulls last,
      other.title, other.id
  )::int as position,
  other.title as film,
  described.status,
  other.release_year::text as release_year,
  'film/' || other.id as film_link,
  public.small_image(other.image_url) as poster_image
from public.movies as movie
join public.movies as other
  on string_to_array(other.director, '; ') && string_to_array(movie.director, '; ')
  and other.id <> movie.id
join public.films_described as described on described.id = other.id;

create view public.series_pages
with (security_invoker = on) as
select
  id,
  title as series,
  replace(creator, '; ', ', ') as made_by,
  array_to_string(genres, ', ') as genres,
  status,
  release_year::text as release_year,
  seasons,
  overview as description,
  image_url as poster_image
from public.tv_shows;

create view public.book_pages
with (security_invoker = on) as
select
  id,
  title as book,
  subtitle,
  author,
  publisher,
  coalesce(published_year, publication_year)::text as release_year,
  pages,
  coalesce(retailer, purchase_retailer) as bought_from,
  purchase_date as bought_on,
  case when currency = 'NOK' then price end as price_nok,
  notes as description,
  coalesce(image_url, cover_url) as poster_image
from public.books;

insert into public.section_lists (position, section, title, view_name) values
  (201, 'Film and TV', 'Watched', 'watched_list'),
  (202, 'Film and TV', 'Watchlist', 'watchlist_list'),
  (203, 'Film and TV', 'Series', 'series_list'),
  (204, 'Film and TV', 'Films', 'films_list'),
  (301, 'Books', 'Books', 'books_list');

insert into public.record_types (name, view_name) values
  ('film', 'film_pages'),
  ('series', 'series_pages'),
  ('book', 'book_pages');

insert into public.record_lists (record_type, position, title, view_name) values
  ('film', 1, 'Watched', 'film_watches'),
  ('film', 2, 'By the same director', 'films_by_same_director');

grant select on
  public.movies,
  public.watch_history,
  public.watchlist,
  public.tv_shows,
  public.books,
  public.watched_list,
  public.watchlist_list,
  public.series_list,
  public.films_described,
  public.films_list,
  public.books_list,
  public.film_pages,
  public.film_watches,
  public.films_by_same_director,
  public.series_pages,
  public.book_pages
to authenticated;

alter publication supabase_realtime add table
  public.movies,
  public.watch_history,
  public.watchlist,
  public.tv_shows,
  public.books;
