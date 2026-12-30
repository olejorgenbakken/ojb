# Backrow

Backrow for iPhone, iPad and Mac: films, series, games and music, for everyone, with the data on the
device and in the person's own iCloud. The app is `products/backrow/ios`. What it counts and saves is
`core` in `products/subscriptions`, beside `open-data` and the old app in `ios`, until they are moved or
deleted. It has no Xcode, so the app is built on GitHub and not seen here.

It owns the product: [the plan](https://github.com/olejorgenbakken/ojb/issues/145), the order of the
work, and what is in the first version. The advisers advise, and it decides within what the repo owner
has said. Taste, cost and release go to the repo owner through `coordination`.

RO is the repo owner, and all dates are December 2026. **What is called provisional was chosen by a session and can be
changed.** What RO decided is changed only by RO.

## What the app is

- **A long grid of posters to choose from, with filters, and no diary** (RO, 29, issues 328 and 329). Films and series only
  in the first version. No sign-in to Trakt and no import; commit `f57cf7c` is the last that had them. Nobody types in a
  title. Detail pages lead onward, and `Listing` with `Narrowing` only offers filters that leave something.
- **Tabs:** Taste, History and Search. Search is a tab with `role: .search`, with `searchable` on its list alone. On the
  `TabView` it puts a field on every tab.
- **Taste is a short front page** (RO, 30): "Suggestions", one line for each group of names, the card of the network, the
  card that opens the swiping, and "Likes and dislikes" under it, never in the list of names. "From history" is gone.
- **One title at a time is two piles** (RO, 29). The name stands small over the poster. "No opinion" has no swipe. Right is
  like or seen, left is dislike or not interested.
- **The page of a title** has one calm card: Seen, Opinion, and What stood out, which is in groups. "More like this" is one
  button. No row of chips that scrolls sideways (RO, 30).
- **History** has sorting and filters as symbols in the bar, without chips (RO, 29).
- **A name has a like, a dislike or nothing**, by a hold or on its page. The words are Like and Dislike. Everything that
  shapes taste can be held. No thumbs on rows, only a small filled one when there is an answer (RO, 30).
- **What holds for all suggestions is chosen in Settings and nowhere else** (RO, 30). Trakt is told about only there and in
  the privacy text. The switch for suggestions is on from the start.
- **Haptics are only those RO has chosen** (29 and 30): a poster that lets go, like and dislike, ten that are done, a node
  that is chosen and a page that takes over. A new one is asked about first.
- **Each part of taste has one symbol** (`Lead.Kind.symbol`), and genres and subgenres have Apple's (`Symbols.swift`, RO, 30).
  Nothing drawn by us. Which one is provisional, and none is seen on a screen (issue 456).
- **Pictures of people** are used everywhere (RO, 30), cut 35 % from the top (`Portrait.above`). Rules in `service-terms.md`.
- **Links out are one line, "Links", with a menu** (RO, 30). `Trakt.links` reads them. Letterboxd is for films only, and a
  studio's come with the file from Wikidata. Provisional: the order, and no Facebook, X or TikTok.
- **Privacy has the form of Stabel's** (RO, 30): short lines, groups with a symbol, and the full text one tap in. The app and
  the website read `store/privacy.md` itself, so a new icon must also be in `products/backrow/web/public/icons.svg`.

## Suggestions

`Library.questions` says what to ask Trakt, `follow` which names count, and `taste` gives each title one score.

- **A dislike lowers and never removes alone** (RO, 29).
- **Reasons are a few words with a picture or a symbol** (RO, 30). The whole reason is on the page of the title.
- **Names that are followed** (RO, 30, issue 427): directors, creators, writers, cinematographers, composers, actors, series of films,
  genres, subgenres, decades, countries, studios, channels, languages, and from Wikidata places, subjects, sources,
  awards and times. Limits and weights are provisional, and stand in the code.
- **Only with a like:** subgenres about love between two of the same sex, sex and politics (`adviser-legal`), and what is so
  common that it says nothing: `epic`, English, studios over 200 titles and channels over 500.
- **Ecchi, pink film and sexploitation are not subgenres in the app** (RO, 30). Their titles are found by name.
- **They follow the limits in Screen Time** (RO, 30, issue 445). `AgeLimit` has Apple's numbers. Provisional: a title without a
  certification is left out when there is a limit. The posters to choose from do not follow it, which is a question to RO.
  Not tried on a device.
- Kept answers have a name for each kind of question (`details`, `people`). A question that starts to read something new
  gets a new name, so that old answers are asked for again.

**What Trakt does and does not say**, tried in December:

- `subgenres=`, `studios=<short name>`, `networks=<name>` and `languages=` work. `studio_ids=` and `network_ids=` give the whole
  list, and so does a channel it does not know. `languages=fr` is what French is spoken in, so `languages=fr,-en` is asked,
  and the language is checked on each answer.
- "Popular" without years only has this year. "Most watched" takes the filters.
- "Prime Video" and "Apple TV" are "Amazon" and "Apple TV+" in the filter.
- A series of films has an official list called "… Collection". `seriesOfFilms` takes the longest of at most 40 films.
- Studios need one question for each title. Everything else comes with the details.

## The network

- **The last 100 titles with an opinion, over the tabs** (`Sources/Network`). Nodes are calm and stay where they glide to, and
  only the chosen one is in colour and focus. The largest text and VoiceOver get a list. Most groups are off at first.
- **The first tap chooses, the next one opens** the page, which grows out of the node. So do two fingers that go apart (RO, 30).
- **Every page with a node goes into it by a pinch**, and the card does the same movement (RO, 30, `NetworkZooming`).
- **The light is subtle and in the colours of the chosen one** (RO, 30, `Light`). None with Reduce Transparency or Increase
  Contrast, and nothing runs with Reduce Motion.
- Provisional: 100 titles, 100 questions, how strong the light is, and how far a pinch goes.

## Files and what is kept

- **A page is never empty when the app knows what goes there** (RO, 30): `Model.pages`, `Model.listings` and `Web.keptData`. An
  answer more than a day old is shown, and the new one waits for the next time. Only the pages of the five titles on Taste are fetched ahead, and
  only with suggestions on (`adviser-legal`).
- **The file from Wikidata is in the app** (RO, 30). It is made by hand with `open-data/titles.py --least 10`, about 8 minutes,
  with `backrow.download` as the contact (RO). It is CC0, with numbers from Wikidata and never from Trakt. **Subjects, awards
  and periods are chosen one by one in `titles-kept.txt`**, since the rest has faith, illness, sexuality and abuse, and the
  studios' addresses are looked through by hand after each run. A name that is changed there loses its likes.
- **"Describe a film or series"** (RO, 30, issue 433) searches on the device, in files that are fetched once after a tap. `plots.py`,
  `stories.py` and `model.py` make them, and the job `stories.yml` puts them in the release `stories-1`, which cannot be
  changed. New files are a new release with new sums in `Finder`. They are made from Wikipedia, CC BY-SA 4.0, and never
  joined with those from Wikidata outside the device. Of 136 descriptions the right one was first for 84 and among five
  for 111, on the same descriptions the weights were chosen with. What is written there never goes to Trakt (RO). English only.
- **What is shared opens the app** (RO, 30, instead of a sheet with two buttons, which is in the history at `452305e7`). A
  link to a title at IMDb, TMDB or Trakt opens its page. Anything else opens Search with the words in the field, and they are searched
  for live, as when they are typed, without a button (RO, 30). The first time, the system's alert asks over Search (RO, 30: yes to
  asking once, but not as content in the page, and in plain words), since Apple most likely wants it (`adviser-apple`). A switch in
  Settings changes it. After "Don't Allow" they are sent when somebody changes them or taps search, and nothing on the page says so. The words are the name in a link to Letterboxd or Wikipedia, the title of the page or the text, a name that can be
  read in the address, or the largest words in a picture (`Shared.field`). A page is never fetched.
- **There is one search** (RO, 30: "Hvorfor er det annerledes enn det vanlige søket? Søket bør også kunne søke mot ID-er på items og
  folk og sånn"). `Shared(typed:)` reads a link to a film, a series or a person at IMDb, TMDB, Trakt or Letterboxd, and `tt` or `nm`
  with a number, whoever put it in the field. A bare number is words, since "1917" is a title. An episode gives its series, since
  it has no page. Only a shared link to one title opens its page at once.
- **When there is no title in what was shared, Search says so** (RO, 30: "Det bør nok ikke ende i en tom side, men heller en empty
  state spesifikt for det tilfellet"): "No title found in the link", "text" or "picture" as the header of the ordinary page, without buttons
  (RO, 30), until somebody writes or leaves Search. Provisional: a text over 80 characters without its links is not a
  name, and words that look like an address are left out, also "Mr.Robot" without the space.
- **The field in Search is always at the top** (RO, 30, issue 512). The first tap on the tab opens the page, and a tap on it while
  Search is open puts the cursor in the field: the binding of the `TabView` is set once more, which `Pages` counts. From a page
  inside Search, the system goes back first, and the same tap opens the field (provisional). The × closes the keyboard and Search
  stays (RO, 30, issue 504), since `searchable` is on the list inside the stack, without `.tabViewSearchActivation`. The field is
  the system's, in the drawer of the bar, while Stabel has one of its own to have Scan beside it. `isPresented` is there for what is
  shared. The question waits 1.5 seconds: after 0.7 it never came when another page lay over the tabs. All of it is seen in a
  simulator, iPhone 18 Pro with iOS 27.
- **Apple does not support opening the app from the share sheet** (RO knows, 30), and can say no in the review. `Share` finds
  `UIApplication` among its responders and calls the public `open`, which [others report works](https://developer.apple.com/forums/thread/848791)
  on iOS 26 and 27. Not tried on a device. When it does not open, the sheet says so in one line, and what was shared waits as a
  file in the group `group.ojb.backrow`. The address `backrow://` says nothing by itself, since any app can call it.
- **Apple's Private Cloud Compute** can be the reserve when nothing on the device fits (RO asked, 30, and has applied to Apple).
  Before it is built, `adviser-legal` and `adviser-security` read what is sent, and RO sees a drawing.

## Learned the hard way

- **A page always has a view.** `onAppear` and `task` are not called on a `Group` with nothing in it.
- **No bar at the bottom of a page in a tab.** The buttons overlapped, so they stand in the page.
- **This network refuses `developer.trakt.tv`**, and `letterboxd.com` answers 403. Neither is worked around.
- **Not looked at yet:** iPad, Mac, dark mode, the largest text and VoiceOver on a device.
- **Before the App Store:** issues 156, 157, 428 and 437, and if the 18 years and personal use in Trakt's terms reach the
  people who use the app (`adviser-legal`).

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
