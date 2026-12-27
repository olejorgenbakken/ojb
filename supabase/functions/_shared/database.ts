export interface Connections {
  secrets: {
    spotify_client_id?: string;
    tmdb_api_key?: string;
    tmdb_session_id?: string;
    trakt_client_id?: string;
    trakt_token?: string;
    steam_api_key?: string;
    hardcover_token?: string;
    youtube_refresh_token?: string;
  };
  steam_id: string | null;
  on: Array<string> | null;
}

// TMDB gives two kinds of key: a short one for the address, a long one to send.
export function withTmdbKey(
  path: string,
  key: string,
): [string, { headers?: { Authorization: string } }] {
  const url = new URL(`https://api.themoviedb.org/3/${path}`);
  if (key.length > 40) {
    return [url.href, { headers: { Authorization: `Bearer ${key}` } }];
  }
  url.searchParams.set("api_key", key);
  return [url.href, {}];
}
