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
  each other, and what Trakt answered for suggestions is kept in the cache for 30 days.
- **The detail pages** ([issue 329](https://github.com/olejorgenbakken/ojb/issues/329)): `Listing` says what the titles on a
  page have in common, and all of them are fetched at once, so that `Narrowing` only offers filters that leave
  something. A group is therefore the 100 most watched films and as many series, which is provisional. A tap opens, and
  "Mark" turns the posters into the grid. The page of a studio, a channel and
  a language came on 2026-12-30. Nothing says how many titles of a person are seen before the page is open.
- **Trakt's real answers** were tried from Linux on 2026-12-29 with the app's own requests and reading code: the lists,
  the filters, a search, two titles and two people. All could be read. "Most watched" takes the filters, though its
  documentation names none. "Popular" without years only has this year, so it is not used. The repo owner allowed
  `api.trakt.tv` in the environment `ojb`. Nothing about a person is sent, and no answer is kept in the repo.
- **A page always has a view.** `onAppear` and `task` are not called on a `Group` with nothing in it, so the page of
  opinions was empty in build 202612290926, the first that the repo owner tried after the change. It compiled, and no
  test here opens a page.
- **Suggestions, [issue 360](https://github.com/olejorgenbakken/ojb/issues/360).** The repo owner chose option C on
  2026-12-29: each name (`Lead`) is set to More, Normal, Less or Off, on the page of a suggestion and on "What
  suggestions follow", with two choices of what they lean towards. `Library.questions` says what to ask Trakt,
  `follow` which names count, and `taste` picks from them. It was tried on Trakt's real answers with two
  invented libraries: 20 to 25 questions, and five suggestions from five names.
  - A series of films has an official list at Trakt, called "… Collection". `seriesOfFilms` takes the longest one of
    at most 40 films, since prizes and Criterion have lists too. `seriesName` reads the title when there is none. A name
    inside another counts as the same there, such as "Spider-Man" in "The Amazing Spider-Man", which is provisional.
  - A composer is followed for films only: 19 of 22 had at least five other films, and 2 of 9 for series.
  - How known a title is, is its `votes` at Trakt, compared inside each list. "Lesser known" asks for page 5 of a genre or
    decade. Fewer than 100 votes is left out.
  - Kept in `UserDefaults`, and only what is changed, so the database keeps its form. Export and "Delete
    everything" have it too.
  - Provisional: all words on that page and in the reasons, seven titles asked about, ten names shown, three of the
    newest under "Mixed", genre and decade only from two titles, and the United States never as a country.
  - `adviser-legal` said yes on 2026-12-29, when only changed names are saved, answers are deleted after 30 days, pages
    that are opened do not use that cache, and no list is copied into the library. The privacy text has its words.
- **Taste, History and Search** (the repo owner, 2026-12-29). They replace Home and Library, and the four levels above.
  - Taste is all about suggestions: what is next, a row of posters for each name, and titles from the history last. What
    is seen is in History, and Settings is in the bar of Taste.
  - A name has a like, a dislike or nothing. **A dislike moves titles down and never removes them alone.** `taste` gives
    each title one score from its names, what it is like, genres, decade, country and every thumb. Old levels are read
    as thumbs: More as a like, Less and Off as a dislike.
  - The words are Like and Dislike, not thumbs. The page of a title has one calm card: Seen, Opinion and What stood out.
  - Sorting and filters in History are symbols in the bar, without a row of chips. The filter has a filled round when it
    is on, as in Apple's guidelines.
  - `.searchable` is on the pages that search, never on the `TabView`, which puts the field on every tab.
  - `adviser-legal` said yes when genres and countries are asked for only while that filter is open, at most 300, in a
    file of their own that stays when suggestions are off.
  - Provisional: a title that is not seen has "More like this" and "Not interested" when it is held, all weights in
    `scores`, eight titles from the history, and 12 posters in a row.
- **One title at a time is two piles** (the repo owner, 2026-12-29, from https://claude.ai/artifact/EFmTrxz8P2gBL9Upjshx5a,
  only the repo owner can open it. `adviser-ui` suggested A, without piles). The poster goes to a pile on its side, and the
  piles are the buttons. After the ten there is one list where any answer can be changed. It lies over the tabs, so that a
  swipe to the right does not go back.
  - The name, small, stands over the poster (the repo owner, 2026-12-29), so that it changes unnoticed while the eye
    follows the poster down.
  - An answer is shown at once and taken back if it is not saved. "No opinion" has no swipe.
  - Provisional: name in `headline` and the rest in `subheadline`, three posters seen in a pile, no posters in the piles
    at the largest text, and 0.4 seconds before the list.
- **Haptics** (the repo owner, 2026-12-29): a poster that lets go, like and dislike, and ten that are done. The switch is in
  Settings, on from the start. `InFront` plays them. Provisional: a light tap, a rigid and a soft one, and the system's
  success. The switch stays after "Delete everything". A thumb on a name is felt as one on a title is.
  In the network a node that is chosen and a page that takes over are felt too (the repo owner, 2026-12-30). Provisional:
  the system's selection, and a medium tap.
- **The page of a title, [issue 361](https://github.com/olejorgenbakken/ojb/issues/361):** layout 1, in `TitlePage`. The wide
  picture is `images.fanart` at Trakt, kept in the cache as the posters are. Twenty of them were looked at on
  2026-12-29: none had the title in it, and several are light at the top, so it fades there. The answers stand in the order
  of the sketch, to the same sides as a swipe. Taps on them do not count for half a second, since they come where
  "Mark as seen" was. Provisional: that half second, four people before "All people", and genres in one row to scroll.
- **Taste is a short front page** (the repo owner, 2026-12-30, option C of three sketches): what to see next, and one
  line each for people, films and series, genres, decades and countries (`NameGroup`). A
  line opens the rows of posters. The rows have no thumbs, only a small filled one when there is an answer. A hold, or
  the page of the name, has them. The page ends with one card that opens the swiping, which is the main way to answer
  many titles, and "Likes and dislikes" under it. That line is not in the list of names, where there is nothing to see
  (the repo owner). "From history" is taken away (the repo owner, the same day, option 1 of three). The card of the network
  goes above that one.
- **The network** (`Sources/Network`, issue 145) has the last 100 titles with an opinion. It lies over the tabs, since a
  drag to the right goes back in a stack. Genres, decades and countries are off until they are turned on under "What to
  show", because they tie everything together. Text at an accessibility size and VoiceOver get a list. Provisional: 100
  titles, 100 questions each time, and which tie Taste shows (the maker or series with the most liked titles).
  `adviser-legal` said yes on 2026-12-30, when Settings, `answers.md` and the listing name its questions too.
- **Into a page from the network** (the repo owner, 2026-12-30): the first tap chooses a node, and the next one opens its
  page, which grows out of the node. So do two fingers that go apart on it, when the node is half as wide as the screen.
  The panel is one button in the place of "Open page". `Model.enterPage` is the way out, run backwards.
- **The light in the network** is subtle and in the colours of the chosen one (the repo owner, 2026-12-30, after three
  sketches with one colour and more light). `Light` takes the two strongest colours from the picture. They glow behind it, and run
  out along its lines once when it is chosen. A name without a picture has grey light. Nothing runs with Reduce Motion, and
  there is no light with Reduce Transparency or Increase Contrast. Provisional: how strong, and 0.6 seconds.
- **Faces are cut 35 % from the top** of what does not fit (`Portrait.above`). Chosen by eye among five cuts of 14 pictures
  from Trakt on 2026-12-30, after the repo owner asked for them better centred. Nothing looks for a face in a picture.
- **More parts of taste** are chosen by the repo owner on 2026-12-30: subgenre, writer, cinematographer, studio, network,
  language, and then Wikidata. They are in issue 427.
- **A page is never empty when the app knows what goes there** (the repo owner, 2026-12-30). A page that was open is kept
  for the session in `Model.pages` and `Model.listings`, and the answers on the disk by `Web.keptData`. An answer more
  than a day old is shown, and the new one waits for the next time, so that nothing moves. A list gives the page its
  first part (`Trakt.Listed.details`), and `preparePages` fetches those Taste suggests. Tried on Linux: 0.8 seconds for a
  film the first time, 0.03 from the disk. Provisional: one day, 100 MB.
  `adviser-legal` said yes on 2026-12-30: Trakt sets no longest time. At most the five titles on Taste are fetched
  ahead, only with suggestions on, and lists never are, so that the cache does not fill itself. "Delete everything" also
  stops answers on their way from being kept.
- **Every page that has a node goes into the network by a pinch** (the repo owner, 2026-12-30, issue 435), and the card
  does the same movement. `NetworkZooming` shrinks the tabs to the node over the map, then the cover with the same map
  is put there without an animation, and closing goes back. Provisional: the fingers go together, at 0.7 or a quick one
  it goes on, a name has a row in the place of a card, and with Reduce Motion it is a fade.
- **The files for search and for Wikidata are two** (`adviser-legal`, 2026-12-30): what is from Wikidata is CC0, with IMDb
  and Trakt numbers from Wikidata and never from Trakt's API. What is made from Wikipedia's plots is CC BY-SA 4.0, from
  the dumps, with the address of each article, open, fetched and not bundled, and credited in Settings. They are joined
  on the device only. No list or vote from Trakt chooses the films.
- **The file from Wikidata is in the app** (the repo owner, 2026-12-30, issue 427), so nothing hosts it, and it is new with
  each update. It is made by hand with `products/subscriptions/open-data/titles.py`, about 8 minutes, with
  `--least 10`: titles with an article in 10 languages. The key is the number at IMDb. It has places, subjects, what a
  title is based on, awards and periods for 17,751 titles, in 168 kB with gzip (the same day). **Subjects, awards and
  periods are chosen one by one in `titles-kept.txt`**, since the rest has faith, illness, sexuality and abuse. A new one
  is added there and looked at first. Real people and countries are left out. It also has the pages of the 756 studios
  with four titles or more, by name. Those addresses are looked through by hand after each run, since among the smaller ones
  were some that make pornography, and an old address can get a new owner.
  Provisional: the limits of 5 titles for a place and 3 for what a title is based on, that a year counts as its decade, and
  that a war said to be the time is a subject. The name in `titles-kept.txt` is the one in the app, so that it can stand after "About"
  and "Set in", and a like is saved under it: a name that is changed there loses its likes. Wikimedia gets `backrow.download` as the contact (the repo owner, the same day).
- **Suggestions follow what is in that file** (issue 427): five more kinds of `Lead`, whose number is the name. `Library`
  has the file, so nothing is asked to know what a title has. Tried on 2026-12-30 with Trakt's real answers and 20 invented likes:
  48 questions where there were 44, 7 of them by the number at IMDb, and three of the five first suggestions were new. All of
  this is provisional:
  - A name counts from two liked titles, when it is three times as usual among them as in the file (`meaning`). New York City
    is on 1,848 of 17,751 titles, so 2 of 20 say nothing there, and 2 about chess do. No list by hand.
  - It counts half in the score, as a decade does, since a war is often the subject, the place and the time at once.
  - Four titles of each are asked about and twelve in all, after the lists, since those can have some of them.
  - The page of one shows what is in the library at once and asks about 24 more as it is scrolled. It has filters only when
    all are there.
  - "Story" and "Awards" on the page of a title, "Stories and awards" as one line on Taste, "Stories" and "Awards" in the
    network, off at first. The words and the symbols.
  - A studio has its official page when the name is the same: 30 of 71 studios at Trakt had one, before the smaller ones were left out.
- **Subgenres are the first of the four new parts** (the repo owner, 2026-12-30, issue 427). They come with the details of a
  title, which were read already, so nothing more is asked. A title has four as the median and up to 25 (600 most
  watched, the same day), so the mean of them counts, as it does for genres. Provisional: `epic` is followed only with a
  like, since 130 of the 300 most watched films have it, and two of the ten names can be subgenres. The question for the
  details is called `details` and not `groups`, so that what was kept without subgenres is asked for again. Those about love between two of the same sex, sex and politics are followed
  only with a like too, so that the app says nothing private that somebody has not said (`adviser-legal`).
- **Ecchi, pink film and sexploitation are not in the app as subgenres** (the repo owner, 2026-12-30). Their titles are still
  found by name. `adviser-apple` found no text that keeps what is behind an age check out of the age rating, so the age
  on the Apple account is not asked for.
- **Suggestions follow the limits for films and series in Screen Time** (the same day, issue 445). `AgeLimit` has Apple's
  numbers, and `readLimit` reads them when the app comes to the front, without Family Controls. No other age is asked for.
  With a limit, a title above it, with `NR` or without a certification is not suggested, which is provisional: of the 85
  most watched films from Norway 57 had none or `NR`, and of the 100 most watched of all none. The names with rows of
  posters follow it too. The history, search, opened pages and the posters to choose from do not, and the last is a
  question to the repo owner. Kept answers without a certification are asked for again only while there is a limit. The
  words in Settings and on Taste are provisional. Not tried on a device.
- **Writers and cinematographers are the second** (the same day). Films only, since the 20 series that were counted had
  none. Who has the job "Writer", "Screenplay" or "Director of Photography" itself, and not who made up the characters.
  Provisional: followed from two titles that are liked. The question is called `people` and not `makers`, for the
  same reason as `details`.
- **Studios are the third** (the same day). Each title needs a question of its own, so only the seven that are liked are
  asked about: seven more of the 60, and one for each studio that is followed. The network asks one for each title only
  when studios are turned on there. The filter in History has none, since it would take up to 300 more. The filter at
  Trakt is `studios=` with the short name. `studio_ids=` was said to work, and gives the whole list (tried again the same
  day). Provisional: followed from two titles, and only with a like when it has more than 200 films and series at Trakt,
  or only pays for them, as Warner Bros. (653). Of a title's studios the best and the worst count, since a film has three
  as the median (40 films and 21 series). A studio is left out when a series of films has all its titles.
- **Channels are the fourth** (the same day), called `network` at Trakt. The word here is "channel", since the app has a
  page called "The network". It comes with the details as a name without a number, so nothing more is asked than one list
  for a channel that is followed. The filter is `networks=` with the name. `network_ids=`, which is in Trakt's guide, gives
  the whole list, and so does a name that Trakt does not know, so the channel is checked on each answer. "Prime Video" and
  "Apple TV" are "Amazon" and "Apple TV+" in the filter. Of the 250 most watched series Netflix has 55, HBO 23 and
  Disney+ 18. Provisional: the word, followed from two series, and only with a like when it has more than 500 series at
  Trakt, as Netflix (2,439). The words are "first shown on", since nothing says where a series can be seen now.
- **Languages are the fifth** (the same day): the one a title was made in, from the details, so nothing more is asked than
  one list for a language that is followed. `languages=fr` gives what French is spoken in, so 2 of the first 100 films
  were made in it. `languages=fr,-en` leaves out where English is spoken too, and gives 89. It is 57 to 99 for nine other
  languages, and the language is checked on each answer. A title with some English in it is therefore not found by its
  language, as "Léon". Provisional: followed from two titles, and English only with a like, since 248 of the 250 most watched films
  are in it. English does not lift a title either.
- **Suggestions are short** (the repo owner, 2026-12-30). The heading is "Suggestions". Under a title stand a small
  picture or the symbol of what it follows, and a few words such as "Written by" and the name. The whole reason is on
  the page of the title. The words are provisional.
- **What holds for all suggestions is chosen in Settings**, and nowhere else (the same day): on or off, which titles count,
  and how known the suggestions are. What Trakt is asked has a page of its own there, with one line beside the switch.
- **Genres and subgenres have symbols by Apple** (the repo owner, 2026-12-30, issue 456). Nothing from SF Giant and nothing drawn
  by us. `Symbols.swift` has all 36 genres and 246 of 288 subgenres. A subgenre that is in many genres, or that says
  something private, has that of its genre or the general one. Provisional: each choice, and eyes for horror, a police light
  for crime, that of animation for anime and donghua, and a TV for soap and special interest. None is seen on a screen.
- **Privacy has the form that Stabel made** (the repo owner, 2026-12-30): four short lines, groups with a symbol, the full
  text one tap in, and rows that open the place of a choice. The symbols are grey. The app reads `store/privacy.md`
  itself, with SF Symbols in braces. "What Trakt is asked" in Settings opens that group of the text, so it is said in one place.
  Provisional: the row "Privacy" is hidden while something in the text stands in square brackets, the words of the four
  lines, the groups and the symbols. No row deletes anything: the three about Settings go back to it.
  `adviser-legal` and `adviser-writing` read the short lines the same day.
- **Links out are one line, "Links", that opens a menu** (the repo owner, 2026-12-30, from sketches): Letterboxd for films,
  Wikipedia, IMDb, the official page under its own host, Instagram and Trakt, from what Trakt says. Provisional: the order,
  and no Facebook, X or TikTok. Studios have no page at Trakt, so theirs come with the file from Wikidata.
- **An address pasted in Search finds its title**, and one from elsewhere is not sent. It is the first step of the share
  sheet. Apple names no way for a share extension to open its app, so that one has to show the title itself.
- **The share sheet has two buttons**, "Save for later" and "Mark as seen" (the repo owner, 2026-12-30, option 1 of three
  sketches, issue 447). `Share` is a program of its own, `ojb.backrow.share`, and puts a `Handover` in the group
  `group.ojb.backrow`. Only the app writes to the store, and it takes over when it comes to the front. A link to a
  title is looked up at once. The words from a text, or the tallest in a picture, which Vision reads, stand in a field and
  are not sent before "Search Trakt" is tapped, since they can be private (`adviser-legal`, 2026-12-30). **Provisional:**
  that step, which the sketches did not have, and that a text of more than 80 characters leaves the field empty. The search by description is not in it yet: its
  files and its model would have to fit in the little memory a share extension gets.
- **"Describe a film or series" finds a title from what is remembered of it** (the repo owner, 2026-12-30, issue 433): on
  the device, with a language model, in files that are fetched once after a tap. `plots.py`, `stories.py` and `model.py`
  in `open-data` make them, and the job `stories.yml` puts them in the release `stories-1` at GitHub with their licences,
  where nobody can change them. New files are a new release, with new sums in `Finder`. 18,000 titles, the ones with an
  article in the most languages. Of 136 descriptions, the right one was first for 84, among five for 111 and
  among ten for 116. The weights were chosen with the same descriptions, and 16 were written after reading the stories,
  so real use will be worse. **Provisional:** its own page with its own field, so that what is written there never goes to
  Trakt, and English only.
- **"What stood out" is in groups**, and "More like this" is one button and not a row that scrolls sideways (the same
  day). The button opens the same groups without the people. The names and the order of the groups are provisional.
- **Each part of taste has one symbol** (`Lead.Kind.symbol`), which the repo owner asked for on 2026-12-30. Which one is
  provisional. It stands in the round before a genre, a decade, a country or a series of films, beside the role of a
  person, over a list of one kind, and in filters.
- **Pictures of people** are asked for by the repo owner on 2026-12-30, and `adviser-legal` said yes. Trakt sends the
  address with the people of a title and with a search, and who has none, so nothing extra is asked there. Nearly all actors have one, and
  about half of the crew. The rules are in `service-terms.md`, under Trakt.
- **Links out of the app, issue 446.** `Trakt.links` reads them from what Trakt says of a title or a person. Titles have no
  language beside the article name, and it is the one on the English Wikipedia (41 of 41, 2026-12-30). A person without a
  language gets no link to it. Letterboxd is for films only. Provisional: the order, an official page named after its host, and
  nothing for Facebook, X and TikTok. They stand on one line, "Links", which
  opens a menu (the repo owner, 2026-12-30, option 1 of three).
- **Search is a tab with `role: .search`**, with `searchable` on that tab alone and `tabViewSearchActivation` on them
  all. On the `TabView`, `searchable` puts the field on every tab. On the page, the button is not by itself on iOS 27.
- **No bar at the bottom of a page in a tab.** The buttons of a title overlapped at the bottom in the same build, so
  they stand in the page.
- **No answer yet on:** iPad, Mac, dark mode, the largest text and VoiceOver.
- **Trakt:** public lists and posters may be shown without sign-in and kept on the device. Posters are saved and never
  linked to. This network refuses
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
