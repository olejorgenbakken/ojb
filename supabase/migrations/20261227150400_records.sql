-- Everything in a list can have a picture and a page, and pages lead to each
-- other. As with the lists, the database says what there is, and the apps have
-- one general page that draws it.
--
-- Two more endings on a column name, and one more name:
--   `artist_link` is where the value in `artist` leads: `artist/<id>` for a page
--   here, or a whole address for one elsewhere.
--   `poster_image`, `square_image` and `wide_image` are the picture of the row,
--   named after its proportions.
--   `description` is the text on a page.
-- None of them is a column to show.

-- What has a page. The view has one row per `id`, and the name comes first.
create table public.record_types (
  name text primary key,
  view_name text not null unique
);

-- What a page leads to: rows whose `record_id` is the `id` of the page.
create table public.record_lists (
  view_name text primary key,
  record_type text not null references public.record_types (name),
  position int not null,
  title text not null,
  shape text not null default 'list' check (shape in ('list', 'ranking')),
  unique (record_type, position)
);

alter table public.record_types enable row level security;
alter table public.record_lists enable row level security;
create policy record_types_read on public.record_types
  for select to authenticated using (true);
create policy record_lists_read on public.record_lists
  for select to authenticated using (true);
grant select on public.record_types, public.record_lists to authenticated;

-- The tables behind some views that send changes. Watching another one is an
-- error.
create function public.watched_tables(view_names text[]) returns text[]
language sql stable security invoker set search_path = '' as $$
  with recursive sources as (
    select class.oid, class.relkind, class.relname
    from pg_catalog.pg_class as class
    where class.relname = any (view_names)
      and class.relnamespace = 'public'::regnamespace
    union
    select class.oid, class.relkind, class.relname
    from sources
    join pg_catalog.pg_rewrite as rule on rule.ev_class = sources.oid
    join pg_catalog.pg_depend as dependency
      on dependency.classid = 'pg_catalog.pg_rewrite'::regclass
      and dependency.objid = rule.oid
      and dependency.refclassid = 'pg_catalog.pg_class'::regclass
    join pg_catalog.pg_class as class
      on class.oid = dependency.refobjid
      and class.relnamespace = 'public'::regnamespace
  )
  select coalesce(array_agg(sources.relname::text order by sources.relname), '{}')
  from sources
  join pg_catalog.pg_publication_tables as published
    on published.pubname = 'supabase_realtime'
    and published.schemaname = 'public'
    and published.tablename = sources.relname
  where sources.relkind = 'r'
$$;

create or replace view public.sections
with (security_invoker = on) as
select
  list.slug,
  list.section as title,
  min(list.position) as position,
  array_agg(list.title order by list.position) as lists,
  public.watched_tables(
    array_agg(list.view_name) || array_agg(list.totals_view)
      || array_agg(list.notes_view) || array_agg(list.choices_view)
  ) collate "C" as tables
from public.section_lists as list
where public.has_rows(coalesce(list.rows_in, list.view_name))
group by list.slug, list.section;

-- What has a page, and the tables to watch while it is open.
create view public.record_pages
with (security_invoker = on) as
select
  type.name,
  public.watched_tables(
    type.view_name || array(
      select list.view_name
      from public.record_lists as list
      where list.record_type = type.name
    )
  ) as tables
from public.record_types as type;

create or replace function public.list_columns(view_name text) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select jsonb_agg(
    jsonb_build_object(
      'name', attribute.attname,
      'label', upper(left(words, 1)) || substr(words, 2),
      'kind', case
        when attribute.attname ~ '_nok$' then 'money'
        when attribute.attname ~ '_pct$' then 'percent'
        when attribute.attname ~ '_year$' then 'text'
        when type.typcategory = 'N' then 'number'
        when type.typname = 'date' then 'date'
        else 'text'
      end
    )
    order by attribute.attnum
  )
  from pg_catalog.pg_attribute as attribute
  join pg_catalog.pg_type as type on type.oid = attribute.atttypid
  cross join lateral replace(
    regexp_replace(attribute.attname, '_(nok|pct|on)$', ''), '_', ' '
  ) as words
  where attribute.attrelid = format('public.%I', view_name)::regclass
    and attribute.attnum > 0
    and attribute.attname !~ '_(link|image)$'
    and attribute.attname not in (
      'position', 'choice', 'id', 'record_id', 'description'
    )
$$;

-- The proportions of the pictures in a view, or null when it has none.
create function public.list_picture(view_name text) returns text
language sql stable security invoker set search_path = '' as $$
  select substring(attribute.attname from '^(.*)_image$')
  from pg_catalog.pg_attribute as attribute
  where attribute.attrelid = format('public.%I', view_name)::regclass
    and attribute.attname ~ '_image$'
$$;

-- The same picture in about 300 pixels, from the services that offer it. The
-- original can be a hundred times as heavy, and a list has hundreds.
create function public.small_image(address text) returns text
language sql immutable security invoker set search_path = '' as $$
  select regexp_replace(
    regexp_replace(
      regexp_replace(
        regexp_replace(
          replace(
            replace(address, 'original_untouched', 'medium_portrait'),
            'hqdefault', 'mqdefault'
          ),
          '(themoviedb|tmdb)\.org/t/p/w\d+', '\1.org/t/p/w342'
        ),
        '(dzcdn\.net/.*/)\d+x\d+', '\1250x250'
      ),
      '(mzstatic\.com/.*/)\d+x\d+', '\1300x300'
    ),
    '(googleusercontent\.com/.*=s)\d+', '\1300'
  )
$$;

-- As before, with the picture, and with `at_most` for the first rows only.
drop function public.read_list;
create function public.read_list(
  section_slug text,
  list_title text,
  chosen text default null,
  at_most int default null
) returns jsonb
language plpgsql stable security invoker set search_path = '' as $$
declare
  list public.section_lists;
  options jsonb;
  rows jsonb;
  totals jsonb;
  notes jsonb;
begin
  select * into list
  from public.section_lists as candidate
  where candidate.slug = section_slug and candidate.title = list_title;
  if not found then
    return null;
  end if;

  if list.choices_view is not null then
    execute format(
      'select jsonb_agg(
         jsonb_build_object(''value'', value, ''label'', label) order by position
       ) from public.%I',
      list.choices_view
    ) into options;
    chosen := coalesce(chosen, options -> 0 ->> 'value');
  end if;

  execute format(
    'select jsonb_agg(to_jsonb(item) - ''choice'' order by item.position)
     from (
       select * from public.%I as item %s order by item.position limit $2
     ) as item',
    list.view_name,
    case when list.choices_view is not null then 'where item.choice = $1' end
  ) into rows using chosen, at_most;

  if list.totals_view is not null then
    execute format(
      'select jsonb_agg(to_jsonb(item)) from public.%I as item',
      list.totals_view
    ) into totals;
    totals := jsonb_build_object(
      'columns', public.list_columns(list.totals_view),
      'rows', coalesce(totals, '[]')
    );
  end if;

  if list.notes_view is not null then
    execute format(
      'select jsonb_agg(note order by position) from public.%I',
      list.notes_view
    ) into notes;
  end if;

  return jsonb_build_object(
    'title', list.title,
    'shape', list.shape,
    'picture', public.list_picture(list.view_name),
    'columns', public.list_columns(list.view_name),
    'rows', coalesce(rows, '[]'),
    'totals', totals,
    'notes', coalesce(notes, '[]'),
    'choice', case when options is not null then jsonb_build_object(
      'label', list.choices_label, 'value', chosen, 'options', options
    ) end
  );
end;
$$;

-- The start of every list in a section, for the overview.
create function public.read_shelves(section_slug text) returns jsonb
language sql stable security invoker set search_path = '' as $$
  select coalesce(
    jsonb_agg(
      public.read_list(list.slug, list.title, null, 12) order by list.position
    ),
    '[]'
  )
  from public.section_lists as list
  where list.slug = section_slug
    and public.has_rows(coalesce(list.rows_in, list.view_name))
$$;

-- One page: the row itself, and the lists that belong to it and have rows.
-- Null when there is no such page.
create function public.read_record(type_name text, id uuid) returns jsonb
language plpgsql stable security invoker set search_path = '' as $$
declare
  page_view text;
  page jsonb;
  list public.record_lists;
  rows jsonb;
  lists jsonb := '[]';
begin
  select type.view_name into page_view
  from public.record_types as type
  where type.name = type_name;
  if not found then
    return null;
  end if;

  execute format(
    'select to_jsonb(item) - ''id'' from public.%I as item where item.id = $1',
    page_view
  ) into page using id;
  if page is null then
    return null;
  end if;

  for list in
    select * from public.record_lists as candidate
    where candidate.record_type = type_name
    order by candidate.position
  loop
    execute format(
      'select jsonb_agg(to_jsonb(item) - ''record_id'' order by item.position)
       from public.%I as item where item.record_id = $1',
      list.view_name
    ) into rows using id;
    if rows is not null then
      lists := lists || jsonb_build_object(
        'title', list.title,
        'shape', list.shape,
        'picture', public.list_picture(list.view_name),
        'columns', public.list_columns(list.view_name),
        'rows', rows,
        'totals', null,
        'notes', '[]'::jsonb,
        'choice', null
      );
    end if;
  end loop;

  return jsonb_build_object(
    'picture', public.list_picture(page_view),
    'columns', public.list_columns(page_view),
    'row', page || jsonb_build_object('position', 1),
    'lists', lists
  );
end;
$$;

revoke execute on function
  public.watched_tables, public.list_picture, public.read_list,
  public.read_shelves, public.read_record
from public, anon;
grant execute on function
  public.watched_tables, public.list_picture, public.read_list,
  public.read_shelves, public.read_record
to authenticated;
grant select on public.record_pages to authenticated;
