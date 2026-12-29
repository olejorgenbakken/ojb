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
  films and series, until games have a source with a yes. The rest of
  [issue 333](https://github.com/olejorgenbakken/ojb/issues/333) is built with the detail pages.
- **Next:** the detail pages. Parts 6 and 7 of the sketches show them. A tap on a poster there opens the title, "Mark" turns the
  posters into the marking grid, and every list can be filtered by what it holds (the repo owner, in #329).
- **Not tried:** the move with a real library, Trakt's real answers to the lists, and anything on a screen.
- **Trakt:** public lists and posters may be shown without sign-in and kept on the device. Posters are
  saved and never linked to. The most watched films may not be filterable, so a group is called popular. No
  list of a studio's titles is found, and no field for a series of films. This network refuses
  `developer.trakt.tv`, and auto mode stopped a helper from reading it through Firecrawl.
- **Before the App Store:** `adviser-legal` settles if the 18 years and personal use in Trakt's terms reach
  the people who use the app.
