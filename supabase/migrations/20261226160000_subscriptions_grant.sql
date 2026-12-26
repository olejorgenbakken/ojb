-- Lets a signed-in client read subscriptions.
--
-- The views are security_invoker, so reading them needs access to the table
-- behind them as well. The table has a read policy but no grant, and a policy
-- without a grant gives nothing.

grant select on table public.subscriptions to authenticated;
