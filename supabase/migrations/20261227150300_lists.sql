-- Subscriptions and Music become data too, so a list can now have totals, notes
-- and something to choose between. It is read one list at a time, because a
-- ranking of every play takes seconds.
--
-- The database says what a value or a list is. How that looks is decided in
-- packages/tokens/src/data, once for every platform.

alter table public.section_lists
  -- In a `ranking` the last column is what the rows are ranked by.
  add column shape text not null default 'list'
    check (shape in ('list', 'ranking')),
  -- One row, with a column per total.
  add column totals_view text,
  -- What the reader should know about the numbers, in a column `note`.
  add column notes_view text,
  -- A `value` and a `label` per choice, the first one chosen to begin with. The
  -- list then has a column `choice` to match, which is not shown.
  add column choices_view text,
  add column choices_label text,
  -- Where to look for rows when the list itself is slow to look in.
  add column rows_in text,
  add check ((choices_view is null) = (choices_label is null));

create or replace view public.sections
with (security_invoker = on) as
with recursive sources as (
  select list.slug, class.oid, class.relkind, class.relname
  from public.section_lists as list
  join pg_catalog.pg_class as class
    on class.relname in (
      list.view_name, list.totals_view, list.notes_view, list.choices_view
    )
    and class.relnamespace = 'public'::regnamespace
  union
  select sources.slug, class.oid, class.relkind, class.relname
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
  -- Only the ones that send changes. Watching another one is an error.
  array(
    select sources.relname::text
    from sources
    join pg_catalog.pg_publication_tables as published
      on published.pubname = 'supabase_realtime'
      and published.schemaname = 'public'
      and published.tablename = sources.relname
    where sources.slug = list.slug and sources.relkind = 'r'
    order by 1
  ) as tables
from public.section_lists as list
where public.has_rows(coalesce(list.rows_in, list.view_name))
group by list.slug, list.section;

drop function public.read_section;

-- The columns to show, and what each one holds.
create function public.list_columns(view_name text) returns jsonb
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
    and attribute.attname not in ('position', 'choice')
$$;

-- One list with everything on it, or null when there is no such list.
create function public.read_list(
  section_slug text,
  list_title text,
  chosen text default null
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
     from public.%I as item %s',
    list.view_name,
    case when list.choices_view is not null then 'where item.choice = $1' end
  ) into rows using chosen;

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

revoke execute on function public.list_columns, public.read_list
  from public, anon;
grant execute on function public.list_columns, public.read_list
  to authenticated;

create view public.subscriptions_list
with (security_invoker = on) as
select
  row_number() over (order by service, id)::int as position,
  service,
  plan,
  renewal_date as renews_on,
  case billing_period
    when 'one_time' then 'once'
    else coalesce(billing_period, 'unknown')
  end as billed,
  price_nok
from public.subscriptions_nok
-- The same rows the totals count.
where status in ('active', 'trial');

create view public.subscription_totals_list
with (security_invoker = on) as
select
  1 as position,
  coalesce(monthly_price_nok, 0) as total_per_month_nok,
  coalesce(yearly_price_nok, 0) as total_per_year_nok
from public.subscription_totals_nok;

create view public.subscription_notes
with (security_invoker = on) as
select
  1 as position,
  format(
    '%s of %s not in the total: price, currency, rate or billing period missing',
    incomplete_count, subscription_count
  ) as note
from public.subscription_totals_nok
where incomplete_count > 0
union all
select 2, 'Exchange rate from ' || to_char(rate_quoted_on, 'FMDD FMMonth YYYY')
from public.subscription_totals_nok
where rate_quoted_on is not null;

create view public.listening_choices
with (security_invoker = on) as
select
  row_number() over (order by period desc)::int as position,
  period as value,
  case period
    when 'last_30_days' then 'Last 30 days'
    when 'all_time' then 'All time'
    else period
  end as label
from public.listening_periods;

create view public.top_artists_list
with (security_invoker = on) as
select position, period as choice, artist, play_count as plays
from public.top_artists_by_period;

create view public.top_tracks_list
with (security_invoker = on) as
select position, period as choice, title as track, artist, play_count as plays
from public.top_tracks_by_period;

grant select on
  public.subscriptions_list,
  public.subscription_totals_list,
  public.subscription_notes,
  public.listening_choices,
  public.top_artists_list,
  public.top_tracks_list
to authenticated;

insert into public.section_lists (
  position, section, title, view_name, shape,
  totals_view, notes_view, choices_view, choices_label, rows_in
) values
  (1, 'Subscriptions', 'Subscriptions', 'subscriptions_list', 'list',
    'subscription_totals_list', 'subscription_notes', null, null, null),
  (11, 'Music', 'Artists', 'top_artists_list', 'ranking',
    null, null, 'listening_choices', 'Period', 'listening_history'),
  (12, 'Music', 'Tracks', 'top_tracks_list', 'ranking',
    null, null, 'listening_choices', 'Period', 'listening_history');
