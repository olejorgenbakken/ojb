# Backrow

Backrow for iPhone, iPad and Mac: films, series, games and music, for everyone, with the data on the
device and in the person's own iCloud. The app is `products/backrow/ios`. What it counts and saves is
`core` in `products/subscriptions`, beside `open-data` and the old app in `ios`, until they are moved or
deleted. It has no Xcode, so the app is built on GitHub and not seen here.

It owns the product: [the plan](https://github.com/olejorgenbakken/ojb/issues/145), the order of the
work, and what is in the first version. The advisers advise, and it decides within what the repo owner
has said. Taste, cost and release go to the repo owner through `coordination`.

Session: `session_01Y4CEwYbCfzZxd1XbMr1LEW`

## The change of direction, 29 December

[Issue 328](https://github.com/olejorgenbakken/ojb/issues/328) removes the diary and fills the app from a
grid of posters, and [issue 329](https://github.com/olejorgenbakken/ojb/issues/329) makes the detail pages
lead onward. The repo owner has seen the [sketches](https://claude.ai/artifact/55ZYJ3t3SXj7mM61YSLh8P) and
chose one long grid with the filters at the top, no front page for a new person, and opinions only in the
second step. No upload is made without a yes.

- **Built, in [pull request 330](https://github.com/olejorgenbakken/ojb/pull/330):** the storage, the move from
  the diary, the grid, the opinions, the new Home and the texts for the App Store. `Library` joins what is
  saved into `Title`, a `Library.Change` says what each tap saves, and `Choices` picks the next posters.
- **No sign-in to Trakt and no import in the first version** (the repo owner, 2026-12-29). Trakt is the source of
  lists, search, facts and posters. Commit `f57cf7c` is the last that had the sign-in, the token, the reading
  of history, ratings and watchlist, and their tests. What the first builds fetched stays as seen, and the
  token is deleted when the store is opened.
- **Nobody types in a title** (the repo owner, 2026-12-29). The source is the only way in, so the first version is
  films and series, until games have a source with a yes. A title
  that was typed in before stays, and can be marked as not seen.
- **Trakt is told about in Settings and the privacy text only,** and Settings has a switch for suggestions, on from
  the start (the repo owner, 2026-12-29). It covers the titles like the liked ones, and the grid's own question for a
  genre or decade much is marked in. Posters, searches and chosen filters go to Trakt also when it is off.
- **The answers in [issue 333](https://github.com/olejorgenbakken/ojb/issues/333)** are built with the switch. An opinion
  is kept when a title is marked as not seen (`keptOpinion`), "Not interested" and "Saved for later" take the place of
  each other, and what Trakt said is like a title is kept for a day in the cache, and longer without a connection.
- **The detail pages** ([issue 329](https://github.com/olejorgenbakken/ojb/issues/329)): `Listing` says what the titles on a
  page have in common, and all of them are fetched at once, so that `Narrowing` only offers filters that leave
  something. A group is therefore the 100 most watched films and as many series, which is provisional. A tap opens, and
  "Mark" turns the posters into the grid. The titles of a studio or in a language have no list at Trakt, so those are
  text. Pictures of people are not shown, and nothing says how many titles of a person are seen before the page is open.
- **Trakt's real answers** were tried from Linux on 2026-12-29 with the app's own requests and reading code: the lists,
  the filters, a search, two titles and two people. All could be read. "Most watched" takes the filters, though its
  documentation names none. "Popular" without years only has this year, so it is not used. The repo owner allowed
  `api.trakt.tv` in the environment `ojb`. Nothing about a person is sent, and no answer is kept in the repo.
- **A page always has a view.** `onAppear` and `task` are not called on a `Group` with nothing in it, so the page of
  opinions was empty in build 202612290926, the first that the repo owner tried after the change. It compiled, and no
  test here opens a page.
- **Varied suggestions, [issue 360](https://github.com/olejorgenbakken/ojb/issues/360), part 1:** `Library.seeds` walks what
  is liked until five titles that do not lead to each other are chosen or ten are asked about, and
  `Library.suggestions` picks from them in turn. A series of films is no field at Trakt, so `seriesName` reads it from the
  title. In one list a name inside another counts as the same, such as "Spider-Man" in "The Amazing Spider-Man", which is
  provisional. It was tried on Trakt's real answers with two invented libraries.
- **The page of a title, [issue 361](https://github.com/olejorgenbakken/ojb/issues/361):** layout 1, in `TitlePage`. The wide
  picture is `images.fanart` at Trakt, kept in the cache as the posters are. Twenty of them were looked at on
  2026-12-29: none had the title in it, and several are light at the top, so it fades there. The answers stand in the order
  of the sketch, to the same sides as a swipe. Taps on them do not count for half a second, since they come where
  "Mark as seen" was. Provisional: that half second, four people before "All people", and genres in one row to scroll.
- **No bar at the bottom of a page in a tab.** The buttons of a title overlapped at the bottom in the same build, so
  they stand in the page.
- **No answer yet on:** iPad, Mac, dark mode, the largest text and VoiceOver.
- **Trakt:** public lists and posters may be shown without sign-in and kept on the device. Posters are saved and never
  linked to. No list of a studio's titles is found, and no field for a series of films. This network refuses
  `developer.trakt.tv`, and auto mode stopped a helper from reading it through Firecrawl.
- **Before the App Store:** `adviser-legal` settles if the 18 years and personal use in Trakt's terms reach
  the people who use the app.

## Games

**No games without covers** (the repo owner, 2026-12-29, after seeing the sketch). They wait for a source with
pictures and terms that allow it. If a single game then has no cover, its tile has the series small and the rest
of the title large, on flat grey, with the year and the genre.

Wikidata was tried as the source of facts, without a key, at `query.wikidata.org` on 2026-12-29. One query for each
fact: items that are directly a video game (Q7889) with at least 10 sitelinks, then P577, P136, P178, P179, P8345
and P86, and labels in `en`, then `mul`. All in one query, or labels asked for by a list of items, was too slow.

- 5,412 games, and 5,329 without the adult genres (44), the ones not released (10) and those with no year (29).
  With 5 sitelinks as the limit there are 13,187
- Genre 99 %, developer 96 %, series 65 %, composer 38 %, a picture 8 %. 127 kB compressed with the films
- 1,026 lead to a film through the series, the franchise or the composer. All those films have an IMDb number
- Sitelinks are a poor order, there are 361 uneven genres, no main developer and no similar games. Pairs such as
  "Pokémon Red and Blue", expansions and collections are filed as something else than a game
