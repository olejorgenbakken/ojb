# Terms of the services the products use

One entry for each service Stabel and the media app use or plan to use. Kept by `adviser-legal`, which
is not a lawyer. Check the entry before building on a service, and ask when it does not answer.

**How sure an entry is.** Most of the pages below are blocked from the sessions' network, so each
entry says what it rests on:

- **Page**: the page itself was read, on the date given. Quotes are word for word
- **Search**: only what a web search said about the page, on the date given. No quotes, since the
  wording was not seen. Read the page before the product is released or an application is sent

**Verdicts:** can be used, can be used if, cannot be used, or not settled. "Reading" marks what
`adviser-legal` takes a term to mean, as opposed to what it says.

Apple requires this too, in guideline 5.2.2 (page, 2026-12-28): "If your app uses, accesses, monetizes
access to, or displays content from a third-party service, ensure that you are specifically permitted
to do so under the service's terms of use. Authorization must be provided upon request."

## The media app: film and series

### Trakt

Can be used if the four points under "must" are met. Search, 2026-12-28:
<https://developer.trakt.tv/docs/api-use-policy>

- **Gives:** what was watched, ratings, lists, and data about films and series
- **Approval:** none for each app. Free, also for apps with income
- **Storing:** caching is encouraged, and no longest time was found. Pictures must be cached and not
  linked to directly
- **Must:** say that the app uses Trakt but is not endorsed or certified by it, in the app and in the
  App Store text. Stop reading an account when access is withdrawn. Say in the privacy text how to
  disconnect and ask for deletion. Stop using Trakt's catalogue data and artwork if the integration
  ends. A person's own history, ratings and lists are excepted
- **Forbidden:** collecting in bulk, selling or passing on the data, being a source of data for others
- **Limits:** 500 reads in 5 minutes and 1 write a second for each person. A registered app
  unused for 30 days is deleted. It counts toward a person's limit of connected apps
- **Not found:** the exact sentence to show

### TMDB

Can be used if the app has no income. Search, 2026-12-28:
<https://www.themoviedb.org/api-terms-of-use>

- **Gives:** posters, titles and descriptions
- **Approval:** a key for non-commercial use. Income needs a commercial agreement
- **Storing:** six months at most, so what is cached is fetched again or deleted before that.
  Reading: this also covers copies in iCloud
- **Must:** show TMDB's logo, less prominent than the app's own, and the sentence that the app uses TMDB
  and its APIs but is not endorsed, certified or otherwise approved by TMDB
- **Forbidden:** use with machine learning or AI, including training
- **Reading:** a tip jar is income, so the decision in #145 of no income and no tips is what keeps
  this free
- **Not found:** whether the key may be inside an app that anyone can download, and what is deleted when
  access ends

## The media app: music

### Apple Music through MusicKit

Can be used if covers and song texts sit with playback or playlists. Page, 2026-12-28: guideline
[4.5.2](https://developer.apple.com/app-store/review/guidelines/#apple-music), last updated 16 October
2026, and
[section 3.3.6 D of the Developer Program License Agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/).
`adviser-apple` has the last word on Apple's rules.

- **Purpose:** "You agree not to call the MusicKit APIs [...] for purposes unrelated to facilitating
  access to Your end users' Apple Music subscriptions."
- **Covers and titles:** "album art and music-related text from the MusicKit API may not be used
  separately from music playback or managing playlists". Not in marketing without permission from the
  rights holders
- **The person's data:** "Metadata from users (such as playlists and favorites) may be used only to
  provide a service or function that is clearly disclosed to end users and that is directly relevant to
  the use of Your Application"
- **Storing:** "You may not, and You may not permit Your end users to, download, upload, or modify any
  MusicKit Content". MusicKit Content is defined as "music, video, and/or graphical content rendered
  through the MusicKit APIs". Reading: no covers saved in iCloud
- **Forbidden:** payment for access, or earning on it indirectly
- **Must:** follow the Apple Music Identity Guidelines, and say in the purpose string that the data is
  read
- **Reading:** a page with only statistics and covers is the weak point. Each cover and title should
  play the music, or open it in Apple Music. Whether a play count may be saved in iCloud is not stated

### Spotify

Left out for now, by the decision in #145. Not read here.

## The media app: games

None of these is clear for an app without a server. The reason is mostly the key, not the data.

### Steam Web API

Not settled. Search, 2026-12-28: <https://steamcommunity.com/dev/apiterms>. The copy found was old.

- **Gives:** games owned and time played
- **Storing:** allowed, but the app must say what is stored and where, in a privacy text it follows
- **Must:** read a person's data only when that person asks
- **Forbidden:** sharing the key with anyone, suggesting that Valve is behind the app, keeping a Steam
  password, unwanted marketing
- **Limits:** 100,000 calls a day for each key
- **Reading:** a key inside an app that anyone can download is not kept secret, so the developer's own
  key cannot be used without a server. Each person getting a key of their own, kept only in the
  Keychain, may be allowed, but the terms do not say so

### IGDB

Cannot be used without a server, as far as is known. Search, 2026-12-28: <https://www.igdb.com/partners>
and <https://api-docs.igdb.com/>

- **Gives:** covers and facts about games, not what a person has played
- **Approval:** a commercial partnership, free today, for any product with income. An app without
  income seems to fall under the ordinary terms
- **Storing:** storing on own servers is listed as a benefit of the partnership, so it cannot be assumed
  without one
- **Reading:** access goes through Twitch with a secret that cannot be inside an app

### RAWG

Can be used if the use is small, and not recommended. Search, 2026-12-28: <https://rawg.io/tos_api> and
<https://rawg.io/apidocs>

- **Gives:** covers and facts about games
- **Approval:** none under 100,000 users a month
- **Must:** name RAWG as the source, with a link, on every page where its data is used
- **Limits:** 20,000 requests a month. Reading: for the whole app, which a few thousand people use up
- **Not found:** whether anything may be stored. Copying without permission is forbidden in general

## Stabel

### Open Food Facts

Can be used if the two gaps are closed. Search, 2026-12-28:
<https://world.openfoodfacts.org/terms-of-use>, <https://world.openfoodfacts.org/data>,
<https://openfoodfacts.github.io/openfoodfacts-server/api/> and
<https://opendatacommons.org/licenses/odbl/1-0/>

- **Licence:** ODbL for the database, Database Contents License for what is in it, CC BY-SA for the
  pictures
- **Must:** name Open Food Facts and the licence, with a link to the site, or to the product when one
  product is shown. Send a `User-Agent` in the form `Name/Version (e-mail)`
- **Limits:** 15 product lookups a minute for each person. No search while typing
- **Share-alike:** a changed copy of the database that is used publicly must be shared under the same
  licence
- **Asked for:** corrections people make are sent back. Reading: a wish and not a duty here, since
  Stabel publishes no database
- **Reading of Stabel:** a food saved in a person's own diary is not public use, so nothing has to be
  shared. Never merge its data into `library/foods.json`, which would change that
- **Gaps:**
  - `phone/AddFood.swift` sends `Stabel/1 (ojb.stabel)`, without an e-mail address
  - Neither the credit nor the page of a product links to the licence or to the product

### Matvaretabellen

Can be used. Search, 2026-12-28: <https://mattilsynet.no/mat-og-drikke/matvaretabellen/opphavsrett>

- **Licence:** CC BY 4.0, for any purpose
- **Must:** name the table, the year, Mattilsynet and `www.matvaretabellen.no`, and say what was changed
- **Stabel:** the credit has the name, the year, the owner, the licence and "Shortened". It lacks only a
  link to the licence

### Apple Weather

Can be used if one notice is added. Page, 2026-12-28: <https://developer.apple.com/weatherkit/> and
attachment 8 of the Developer Program License Agreement

- **Must, when weather is shown:** "you must clearly display the Apple Weather trademark [...] as well as
  the legal link to other data sources"
- **Must, when something is made from it:** "attribute the source of the data to 'Weather', along with a
  notice that the data provided by Apple has been modified"
- **Storing:** "may not be cached, pre-fetched, or stored [...] other than on a temporary and limited
  basis"
- **Stabel:** the mark and the link are under the switch in Recovery, and an answer is kept for an hour.
  Reading: clothes chosen from the weather are something made from it, and the notice is missing

### MoveKit

Can be used if the credit is completed. Search, 2026-12-28:
<https://movekit.com/open-exercise-dataset>

- **Licence:** CC BY 4.0 for the data. Its films and coaching texts are not included, and may not be used
- **Must:** "Exercise data by MoveKit, licensed under CC BY 4.0", or the like, with a link to
  movekit.com. CC BY also asks for a link to the licence and that changes are stated
- **Stabel:** the credit names MoveKit and the licence. It has no link to the licence, and does not say
  that the data was changed

### wger

Can be used if the exercise library is shared, or wger's part is taken out. Search, 2026-12-28:
<https://wger.de> and <https://creativecommons.org/licenses/by-sa/4.0/legalcode.en>

- **Licence:** CC BY-SA for most exercises, version 3.0 or 4.0, with an author for each
- **Must:** name the author, link to the licence, and say what was changed
- **Share-alike:** by section 4 of CC BY-SA 4.0, a database with a substantial part of the licensed one
  in it falls under the same licence when it is shared
- **Reading of Stabel:** `library/exercises.json` has 759 of its 1,850 exercises from wger in whole or
  in part, and is in the app. Leaving out wger's instructions does not change that, since names, muscles
  and equipment are what the database is. Names alone may not be protected. That is a question for a
  lawyer if the library is to stay closed

### free-exercise-db

Not settled. Its page on GitHub was read on 2026-12-28: <https://github.com/yuhonas/free-exercise-db>

- **Licence:** The Unlicense, so it is given to the public domain. The page warns that this does not
  cover the pictures, which Stabel does not use
- **Doubt:** other projects say the instructions were first copied from a commercial website. This
  comes from a search result and is not confirmed. If it is true, the licence is worth nothing for
  the text
- **Stabel:** the instructions of 875 exercises are shortened from it. Those with `own` are written from
  the exercise itself and are not affected

### Other parts

| Part                                    | Licence             | Duty                                                                                                |
| --------------------------------------- | ------------------- | --------------------------------------------------------------------------------------------------- |
| MakeHuman, the body                     | CC0                 | None. Credited                                                                                      |
| Microsoft's recordings, for repetitions | CDLA Permissive 2.0 | The text follows the recordings, and is in `reps/LICENSE`. The network made from them has no duties |

## Waiting

`adviser-security` has read the terms of Hardcover, YouTube, Discogs and Letterboxd. They are added when
that arrives. None is in the first version.
