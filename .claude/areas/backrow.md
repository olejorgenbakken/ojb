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
lead onward. The [sketches](https://claude.ai/artifact/55ZYJ3t3SXj7mM61YSLh8P) wait for the repo owner. No
screen is built before the answer, and no upload is made without a yes.

- **Done:** the storage, the move from the diary, Trakt's import and the export, in
  [pull request 330](https://github.com/olejorgenbakken/ojb/pull/330). `Library` joins what is saved into
  `Title`, and a `Library.Change` says what the store saves and deletes for each tap.
- **Next:** `Model.swift` and the pages in `products/backrow/ios/Sources` still use `Diary`, `Shelves` and
  `Viewing`, which are gone, so the app does not build. Then the grid and the opinions, then the detail
  pages, then the texts in `products/backrow/ios/store`, which still say diary.
- **Not tried:** the move on the real SwiftData. It needs a Mac build.
- **Trakt:** public lists and posters may be shown without sign-in and kept on the device. Posters are
  saved and never linked to. The most watched films may not be filterable, so a group is called popular. No
  list of a studio's titles is found, and no field for a series of films. This network refuses
  `developer.trakt.tv`, and auto mode stopped a helper from reading it through Firecrawl.
- **Before the App Store:** `adviser-legal` settles if the 18 years and personal use in Trakt's terms reach
  the people who use the app.
