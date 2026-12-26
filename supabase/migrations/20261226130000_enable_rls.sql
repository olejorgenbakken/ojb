-- Row-level security on every table in public, with one read policy each.
--
-- Without this, every table reached through PostgREST is world-readable the
-- moment an anon key exists in a browser: the key is published by design, and
-- RLS is the only boundary behind it (references/data.md).
--
-- The policy is deliberately the simplest one that is true today — signed in
-- means you see everything — because 63 of the 78 tables have no user column to
-- write a narrower rule against. It stops being true the day a second person
-- gets an account, and the fix then is a user column per table, not a wider
-- policy.
--
-- READ THIS BEFORE RUNNING: this is the one migration that changes the
-- behaviour of existing data. Anything currently reading these tables with the
-- anon key and no session will stop working. The Supabase dashboard and any job
-- using the service role are unaffected — the service role bypasses RLS.

do $$
declare
  t record;
  policy_name text;
begin
  for t in
    select tablename from pg_tables where schemaname = 'public' order by tablename
  loop
    execute format('alter table public.%I enable row level security', t.tablename);

    policy_name := t.tablename || '_read';

    -- Idempotent: the migration can be re-run, and a table added later gets its
    -- policy from the same statement rather than from a second copy of it.
    if not exists (
      select 1 from pg_policies
      where schemaname = 'public'
        and tablename = t.tablename
        and policyname = policy_name
    ) then
      execute format(
        'create policy %I on public.%I for select to authenticated using (true)',
        policy_name, t.tablename
      );
    end if;
  end loop;
end
$$;

-- Note what is absent: there is no insert, update or delete policy anywhere.
-- Rows are entered through the Supabase dashboard, which uses the service role,
-- so writes work without one. The day an app needs to write, that is a policy
-- added deliberately for that table — not a blanket `for all`.
