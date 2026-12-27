-- More than one agent changes this database, and they do not share a
-- conversation. What each must know stands on the object it is about.

comment on function app_private.listening_plays_rows() is
  'Returns rows only for the owner or the service role. A cron job is neither and gets zero rows without an error. Set the service role claim first, as rank_listening() does.';

comment on function app_private.rank_listening() is
  'Sets the service role claim while it counts, because listening_plays_rows() is empty without it. Keep this when changing the function.';

comment on materialized view app_private.top_artists_cache is
  'Heavy. Refreshed once an hour, at its own minute, since the overload on 27 December 2026. Do not run it more often.';

comment on materialized view app_private.top_tracks_cache is
  'Heavy. Refreshed once an hour, at its own minute, since the overload on 27 December 2026. Do not run it more often.';

comment on materialized view app_private.listenbrainz_title_plays_cache is
  'Heavy. Refreshed once an hour, at its own minute, since the overload on 27 December 2026. Do not run it more often.';

comment on function app_private.refresh_inventory_table_counts() is
  'Heavy. Refreshed once an hour, at its own minute, since the overload on 27 December 2026. Do not run it more often.';
