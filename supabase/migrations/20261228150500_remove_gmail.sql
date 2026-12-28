-- Gmail is retired. Its messages, queue and token were deleted on 27 December.
-- This takes it out of the services in the apps, with the functions that only
-- its import and its review used. The runs it made stay in the log.

delete from app_private.services where source_key = 'gmail';

drop function public.review_gmail_queue(text, text, integer, integer);
drop function public.decide_gmail_review(uuid, text, text, text);
drop function public.gmail_sync_context();
drop function public.gmail_sync_set_state(
  text, text, text, boolean, boolean, text, text, boolean
);
drop function public.get_gmail_refresh_token();
drop function public.set_gmail_refresh_token(text);
