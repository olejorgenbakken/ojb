import assert from "node:assert/strict";
import { test } from "node:test";

import { answersWith } from "../_shared/answers.ts";
import { readHardcover, readSteam, readTmdb, readTrakt } from "./read.ts";

/** Answers by what the address contains. */
const answers = (bodies: Array<[string, object]>) =>
  answersWith((url) => {
    const found = bodies.find(([part]) => url.includes(part));
    assert.ok(found, `nothing answers ${url}`);
    return found[1];
  });

const movie = {
  type: "movie",
  movie: { title: "Heat", year: 1995, ids: { tmdb: 949, imdb: "tt0113277" } },
};
const show = { title: "Dark", year: 2017, ids: { tmdb: 70_523, imdb: null } };

test("Trakt gives history, watchlist and ratings", async () => {
  const items = await readTrakt(
    "client",
    "token",
    answers([
      [
        "history",
        [
          { ...movie, watched_at: "2020-01-01T20:00:00Z" },
          {
            type: "episode",
            show,
            episode: { season: 1, number: 2 },
            watched_at: "2020-01-02T20:00:00Z",
          },
        ],
      ],
      [
        "watchlist",
        [{ type: "show", show, listed_at: "2020-02-01T00:00:00Z" }],
      ],
      [
        "ratings",
        [
          { ...movie, rating: 9 },
          { type: "season", show, rating: 3 },
        ],
      ],
    ]),
  );
  const heat = {
    kind: "film",
    title: "Heat",
    release_year: 1995,
    tmdb_id: 949,
    imdb_id: "tt0113277",
  };
  const dark = {
    kind: "series",
    title: "Dark",
    release_year: 2017,
    tmdb_id: 70_523,
    imdb_id: null,
  };
  assert.deepEqual(items, [
    { ...heat, watched_at: "2020-01-01T20:00:00Z" },
    { ...dark, season: 1, episode: 2, watched_at: "2020-01-02T20:00:00Z" },
    { ...dark, listed_at: "2020-02-01T00:00:00Z" },
    // The rating of one season is not one of the series.
    { ...heat, rating: 4.5 },
  ]);
});

test("Trakt is read to the last page", async () => {
  const pages: Array<string> = [];
  const ask = answersWith((url) => {
    pages.push(url);
    const isFull = url.includes("history?page=1&");
    return isFull ? Array.from({ length: 250 }, () => movie) : [];
  });
  await readTrakt("client", "token", ask);
  assert.equal(pages.filter((url) => url.includes("history")).length, 2);
});

test("TMDB rates out of ten, and does not say when something was listed", async () => {
  const film = {
    id: 949,
    title: "Heat",
    release_date: "",
    poster_path: null,
    rating: 7,
  };
  const none = { results: [], total_pages: 1 };
  const items = await readTmdb(
    "key",
    "session",
    answers([
      ["/account?", { id: 1 }],
      ["rated/movies", { results: [film], total_pages: 1 }],
      ["watchlist/movies", { results: [film], total_pages: 1 }],
      ["/tv", none],
    ]),
  );
  const expected = {
    kind: "film",
    title: "Heat",
    release_year: null,
    tmdb_id: 949,
    image_url: null,
  };
  assert.deepEqual(items, [
    { ...expected, rating: 3.5 },
    { ...expected, listed_at: null },
  ]);
});

test("a book Hardcover has not seen read has no read count", async () => {
  const [book] = await readHardcover(
    "Bearer token",
    answers([
      [
        "hardcover",
        {
          data: {
            me: [
              {
                user_books: [
                  {
                    status_id: 3,
                    rating: 4.25,
                    read_count: 0,
                    book: { title: "Dune", contributions: [], editions: [] },
                  },
                ],
              },
            ],
          },
        },
      ],
    ]),
  );
  assert.deepEqual(book, {
    title: "Dune",
    author: null,
    isbns: [],
    reading_status: "read",
    rating: 4.5,
    read_count: null,
  });
});

test("a hidden Steam profile is a failure, not an empty library", async () => {
  await assert.rejects(
    readSteam("key", "1", answers([["steampowered", { response: {} }]])),
    /hides them/,
  );
});
