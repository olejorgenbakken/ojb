-- Being signed in was enough to read every table. Now it has to be him.
-- The jobs and the imports are not signed in, and are not affected.
set local lock_timeout = '5s';

do $$
declare
  policy record;
begin
  for policy in
    select tablename, policyname from pg_policies
    where schemaname = 'public' and cmd = 'SELECT' and qual = 'true'
  loop
    execute format(
      'alter policy %I on public.%I using ((select public.is_owner()))',
      policy.policyname, policy.tablename
    );
  end loop;
end $$;
