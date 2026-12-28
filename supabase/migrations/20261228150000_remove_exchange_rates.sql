-- The exchange rates were for the total of the subscriptions, and nothing else
-- reads them. Both jobs and the rates go with the table they were for.

select cron.unschedule('request-exchange-rates');
select cron.unschedule('collect-exchange-rates');

drop function public.request_exchange_rates();
drop function public.collect_exchange_rates();

drop table public.exchange_rate_fetches;
drop table public.exchange_rates;
