-- Sends changes to subscriptions and exchange rates to signed-in clients.
--
-- Both, because the total depends on both. Realtime checks the read policy for
-- each client, so nothing reaches one that could not already read the row.
-- Safe to run again.

do $$
declare
  watched text;
begin
  foreach watched in array array['subscriptions', 'exchange_rates'] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = watched
    ) then
      execute format(
        'alter publication supabase_realtime add table public.%I', watched
      );
    end if;
  end loop;
end;
$$;
