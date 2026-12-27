import type { Ask } from "../_shared/ask.ts";
import { withTmdbKey } from "../_shared/database.ts";

// Each reads one account and answers in the names the database imports.

export interface ScreenItem {
  kind: "film" | "series";
  title: string;
  release_year: number | null;
  tmdb_id: number | null;
  imdb_id?: string | null;
  image_url?: string | null;
  season?: number;
  episode?: number;
  watched_at?: string;
  // Present means it is on the watchlist, also when nobody knows since when.
  listed_at?: string | null;
  rating?: number;
}

// Out of ten in both places, and out of five in halves here.
const outOfFive = (rating: number) => Math.round(rating) / 2;

const yearOf = (date: string | undefined) => Number(date?.slice(0, 4)) || null;

interface TmdbItem {
  id: number;
  title?: string;
  name?: string;
  release_date?: string;
  first_air_date?: string;
  poster_path: string | null;
  rating?: number;
}

export async function readTmdb(
  key: string,
  session: string,
  ask: Ask,
): Promise<Array<ScreenItem>> {
  const { id } = await ask<{ id: number }>(
    ...withTmdbKey(`account?session_id=${session}`, key),
  );
  const items: Array<ScreenItem> = [];
  for (const list of ["rated", "watchlist"]) {
    for (const media of ["movies", "tv"]) {
      for (let page = 1, last = 1; page <= last; page++) {
        const answer = await ask<{
          results: Array<TmdbItem>;
          total_pages: number;
        }>(
          ...withTmdbKey(
            `account/${id}/${list}/${media}?session_id=${session}&page=${page}`,
            key,
          ),
        );
        last = answer.total_pages;
        for (const item of answer.results) {
          items.push({
            kind: media === "movies" ? "film" : "series",
            title: item.title ?? item.name ?? "",
            release_year: yearOf(item.release_date ?? item.first_air_date),
            tmdb_id: item.id,
            image_url: item.poster_path
              ? `https://image.tmdb.org/t/p/w500${item.poster_path}`
              : null,
            ...(list === "rated"
              ? { rating: outOfFive(item.rating ?? 0) }
              : { listed_at: null }),
          });
        }
      }
    }
  }
  return items;
}

interface TraktMedia {
  title: string;
  year: number | null;
  ids: { tmdb: number | null; imdb: string | null };
}
interface TraktItem {
  type: string;
  movie?: TraktMedia;
  show?: TraktMedia;
  episode?: { season: number; number: number };
  watched_at?: string;
  listed_at?: string;
  rating?: number;
}

const PAGE = 250;

export async function readTrakt(
  client: string,
  token: string,
  ask: Ask,
): Promise<Array<ScreenItem>> {
  const headers = {
    "Content-Type": "application/json",
    "User-Agent": "Media/1.0",
    "trakt-api-version": "2",
    "trakt-api-key": client,
    Authorization: `Bearer ${token}`,
  };
  const items: Array<ScreenItem> = [];
  // The history first, as a rating needs something watched to belong to.
  for (const list of ["history", "watchlist", "ratings"]) {
    for (let page = 1, isMore = true; isMore; page++) {
      const answer = await ask<Array<TraktItem>>(
        `https://api.trakt.tv/sync/${list}?page=${page}&limit=${PAGE}`,
        { headers },
      );
      isMore = answer.length === PAGE;
      for (const item of answer) {
        const media = item.movie ?? item.show;
        const isWhole = item.type === "movie" || item.type === "show";
        if (!media || (list !== "history" && !isWhole)) {
          continue;
        }
        items.push({
          kind: item.movie ? "film" : "series",
          title: media.title,
          release_year: media.year,
          tmdb_id: media.ids.tmdb,
          imdb_id: media.ids.imdb,
          ...(item.episode && {
            season: item.episode.season,
            episode: item.episode.number,
          }),
          ...(list === "history" && { watched_at: item.watched_at }),
          ...(list === "watchlist" && { listed_at: item.listed_at ?? null }),
          ...(list === "ratings" && { rating: outOfFive(item.rating ?? 0) }),
        });
      }
    }
  }
  return items;
}

interface Snippet {
  title: string;
  description: string;
  publishedAt: string;
  thumbnails: { high?: { url: string }; default?: { url: string } };
  resourceId?: { channelId: string };
  videoOwnerChannelTitle?: string;
  videoOwnerChannelId?: string;
}
interface YoutubeItem {
  snippet: Snippet;
  contentDetails?: {
    videoId?: string;
    videoPublishedAt?: string;
    itemCount?: number;
  };
}

const imageOf = ({ thumbnails }: Snippet) =>
  thumbnails.high?.url ?? thumbnails.default?.url ?? null;

export async function readYoutube(token: string, ask: Ask) {
  const read = async (path: string) => {
    const items: Array<YoutubeItem> = [];
    let page = "";
    do {
      const answer = await ask<{
        items: Array<YoutubeItem>;
        nextPageToken?: string;
      }>(
        `https://www.googleapis.com/youtube/v3/${path}&maxResults=50&pageToken=${page}`,
        { headers: { Authorization: `Bearer ${token}` } },
      );
      items.push(...answer.items);
      page = answer.nextPageToken ?? "";
    } while (page);
    return items;
  };

  const subscriptions = await read("subscriptions?part=snippet&mine=true");
  const liked = await read(
    "playlistItems?part=snippet,contentDetails&playlistId=LL",
  );
  const playlists = await read(
    "playlists?part=snippet,contentDetails&mine=true",
  );
  return {
    channels: subscriptions.map(({ snippet }) => ({
      channel_id: snippet.resourceId?.channelId,
      title: snippet.title,
      description: snippet.description,
      image_url: imageOf(snippet),
      subscribed_at: snippet.publishedAt,
    })),
    likes: liked
      // One that is deleted or private has no owner any more.
      .filter(({ snippet }) => snippet.videoOwnerChannelId)
      .map(({ snippet, contentDetails }) => ({
        video_id: contentDetails?.videoId,
        title: snippet.title,
        channel_title: snippet.videoOwnerChannelTitle,
        youtube_channel_id: snippet.videoOwnerChannelId,
        published_at: contentDetails?.videoPublishedAt,
        image_url: imageOf(snippet),
        liked_at: snippet.publishedAt,
      })),
    own_playlists: playlists.map(({ snippet, contentDetails }) => ({
      name: snippet.title,
      description: snippet.description,
      image_url: imageOf(snippet),
      track_count: contentDetails?.itemCount,
      created_at: snippet.publishedAt,
    })),
  };
}

const READING = new Map([
  [1, "to_read"],
  [2, "reading"],
  [3, "read"],
  [4, "paused"],
  [5, "did_not_finish"],
]);

interface HardcoverBook {
  status_id: number;
  rating: number | null;
  read_count: number | null;
  book: {
    title: string;
    contributions: Array<{ author: { name: string } | null }>;
    editions: Array<{ isbn_13: string | null }>;
  };
}

export async function readHardcover(token: string, ask: Ask) {
  const answer = await ask<{
    data?: { me: Array<{ user_books: Array<HardcoverBook> }> };
    errors?: Array<{ message: string }>;
  }>("https://api.hardcover.app/v1/graphql", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token.replace(/^Bearer\s+/i, "")}`,
    },
    body: JSON.stringify({
      query: `{ me { user_books { status_id rating read_count book {
        title
        contributions(limit: 1) { author { name } }
        editions(where: { isbn_13: { _is_null: false } }) { isbn_13 }
      } } } }`,
    }),
  });
  if (!answer.data) {
    throw new Error(`Hardcover: ${answer.errors?.[0]?.message ?? "no answer"}`);
  }
  return answer.data.me
    .flatMap((me) => me.user_books)
    .map(({ book, ...mine }) => ({
      title: book.title,
      author: book.contributions[0]?.author?.name ?? null,
      isbns: book.editions.map((edition) => edition.isbn_13),
      reading_status: READING.get(mine.status_id) ?? null,
      rating: mine.rating === null ? null : Math.round(mine.rating * 2) / 2,
      // None is what it says about a book he has marked as read without a date.
      read_count: mine.read_count || null,
    }));
}

export async function readSteam(key: string, steamId: string, ask: Ask) {
  const { response } = await ask<{
    response: {
      games?: Array<{
        appid: number;
        playtime_forever: number;
        rtime_last_played?: number;
      }>;
    };
  }>(
    `https://api.steampowered.com/IPlayerService/GetOwnedGames/v1/?${new URLSearchParams(
      { key, steamid: steamId, include_played_free_games: "1" },
    )}`,
  );
  if (!response.games) {
    throw new Error("Steam shows no games: the profile hides them");
  }
  return response.games
    .filter((game) => game.playtime_forever > 0)
    .map((game) => ({
      app_id: String(game.appid),
      hours: Math.round(game.playtime_forever / 6) / 10,
      last_played_on: game.rtime_last_played
        ? new Date(game.rtime_last_played * 1000).toISOString().slice(0, 10)
        : null,
    }));
}
