-- The apps have one general screen, and this is what it draws.
--
-- A section is one or more views. Such a view holds the columns worth seeing,
-- in reading order, with the name of the thing first and an amount last. Its
-- `position` orders the rows and is not shown. The end of a column name says
-- what the value is: `_nok` is money, `_pct` a percentage, `_year` a year.

create table public.section_lists (
  view_name text primary key,
  section text not null,
  slug text not null generated always as (
    replace(lower(section), ' ', '-')
  ) stored,
  title text not null,
  position int not null unique
);

alter table public.section_lists enable row level security;
create policy section_lists_read on public.section_lists
  for select to authenticated using (true);
grant select on public.section_lists to authenticated;

-- Whether the reader has anything to see in it. Runs as the reader, so a list
-- of rows that belong to someone else counts as empty.
create function public.has_rows(view_name text) returns boolean
language plpgsql stable security invoker set search_path = '' as $$
declare
  found_row boolean;
begin
  execute format('select exists (select 1 from public.%I)', view_name)
    into found_row;
  return found_row;
end;
$$;

-- The sections with something in them, and the tables to watch for changes.
create view public.sections
with (security_invoker = on) as
with recursive sources as (
  select list.view_name, class.oid, class.relkind, class.relname
  from public.section_lists as list
  join pg_catalog.pg_class as class
    on class.relname = list.view_name
    and class.relnamespace = 'public'::regnamespace
  union
  select sources.view_name, class.oid, class.relkind, class.relname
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
select
  list.slug,
  list.section as title,
  min(list.position) as position,
  array_agg(list.title order by list.position) as lists,
  array(
    select distinct sources.relname::text
    from sources
    join public.section_lists as other using (view_name)
    where other.slug = list.slug and sources.relkind = 'r'
    order by 1
  ) as tables
from public.section_lists as list
where public.has_rows(list.view_name)
group by list.slug, list.section;

-- The lists in a section that have rows, in one answer.
create function public.read_section(section_slug text)
returns table (title text, columns jsonb, rows jsonb)
language plpgsql stable security invoker set search_path = '' as $$
declare
  list record;
begin
  for list in
    select section_list.view_name, section_list.title
    from public.section_lists as section_list
    where section_list.slug = section_slug
    order by section_list.position
  loop
    execute format(
      'select jsonb_agg(to_jsonb(item) order by item.position)
       from public.%I as item',
      list.view_name
    ) into rows;
    continue when rows is null;

    title := list.title;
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
    ) into columns
    from pg_catalog.pg_attribute as attribute
    join pg_catalog.pg_type as type on type.oid = attribute.atttypid
    cross join lateral replace(
      regexp_replace(attribute.attname, '_(nok|pct|on)$', ''), '_', ' '
    ) as words
    where attribute.attrelid = format('public.%I', list.view_name)::regclass
      and attribute.attnum > 0
      and attribute.attname <> 'position';
    return next;
  end loop;
end;
$$;

grant select on public.sections to authenticated;
revoke execute on function public.has_rows, public.read_section from public, anon;
grant execute on function public.has_rows, public.read_section to authenticated;

alter publication supabase_realtime add table public.section_lists;
