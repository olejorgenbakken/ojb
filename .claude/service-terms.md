# Terms of the services the products use

One entry for each service Stabel and Backrow, the media app, use or plan to use. Kept by `adviser-legal`, which
is not a lawyer. Check the entry before building on a service, and ask when it does not answer.

This file says what the terms say and what follows from them. What is decided for a product is in its issue:
[#145](https://github.com/olejorgenbakken/ojb/issues/145) for Backrow,
[#155](https://github.com/olejorgenbakken/ojb/issues/155) for Stabel and
[#186](https://github.com/olejorgenbakken/ojb/issues/186) for the websites. An account or a key at a service
does not change its terms.

**How sure an entry is.** Many of the pages below are blocked from the sessions' network, so each
entry says what it rests on. A point marked (search) is weaker than the rest of its entry:

- **Page**: the page itself was read, on the date given. Quotes are word for word
- **Page, read by another session**: the quotes are the ones that session sent. The session for sources is
  temporary
- **Search**: only what a web search said about the page, on the date given. No quotes, since the
  wording was not seen. Read the page before the product is released or an application is sent

**Verdicts:** can be used, can be used if, cannot be used, or not settled. "Reading" marks what
`adviser-legal` takes a term to mean, as opposed to what it says.

Apple requires this too, in guideline 5.2.2 (page, 2026-12-28): "If your app uses, accesses, monetizes
access to, or displays content from a third-party service, ensure that you are specifically permitted
to do so under the service's terms of use. Authorization must be provided upon request."

## Backrow: a taste profile made on the device

What the services allow as input to a model on the device:

| Source        | Input to a model on the device                                         |
| ------------- | ---------------------------------------------------------------------- |
| Trakt         | Yes. Personalised recommendations are named as allowed                 |
| Apple Music   | To find more music: yes, as read here. For films, series and games: no |
| Typed, tapped | Yes, for everything, when it is not filled in from Apple Music         |
| TMDB, Spotify | No. Both forbid machine learning, whether it trains or only calculates |

- **Apple Music and other kinds:** the agreement says MusicKit is not for "purposes unrelated to facilitating
  access to Your end users' Apple Music subscriptions". Reading: so what it tells does not choose films, series or
  games, also when the person taps an artist it has suggested
- **One person, one device.** A model trained on many people's data, or shipped with data from Trakt, is a new
  question
- **Apple's own file:** people can order their history at privacy.apple.com. It may be opened in the app
  and suggest artists to tick, which the person confirms. Count each artist with plain rules and train nothing
  on it, since Apple's terms for its services forbid training on "outputs" (page, `adviser-apple`, US version).
  Read only the music file, on the device, and do not keep the original. Reading: the agreement for MusicKit
  does not reach it, and `adviser-apple` agrees
- **Spotify's own file:** not for a developer who has accepted Spotify's terms, see there
- **In iCloud:** the profile as numbers, without covers, songs or titles. The history from Apple Music is best
  not synced
- **Apple's rules for it** (page, `adviser-apple`, 2026-12-28): no profile is built "surreptitiously" (5.1.2 iii),
  so it is shown and explained. The permission text mentions it from the start (5.1.2 ii). The app works for one
  who says no to Apple Music (5.1.1 iv)
- **Privacy:** a taste can reveal faith, politics or sexuality. It never reaches the developer, and the person
  can see, reset and delete it

## Backrow: data a model may be trained on

Judged on 2026-12-28 from searches, except where the entry for the service has a quote. Whoever trains on a set
reads its licence first. Backrow is free, without income.

| Data                                                         | May a model made from it be in the app?                                         |
| ------------------------------------------------------------ | ------------------------------------------------------------------------------- |
| The person's own facts, on their device                      | Yes                                                                             |
| Wikidata, and the core data of MusicBrainz                   | Yes, CC0. Not MusicBrainz' genres, tags and ratings, which are CC BY-NC-SA      |
| Rentfrow and others 2011, `10.1111/j.1467-6494.2010.00662.x` | Yes, as figures worked out from table 2, with credit. The table is not copied   |
| ListenBrainz' full files                                     | CC0, but they hold people's plays. Not before the privacy is weighed in writing |
| MovieLens                                                    | Only with permission                                                            |
| Trakt's catalogue, or data from many of its users            | No                                                                              |
| TMDB, Spotify, Last.fm                                       | No                                                                              |

- **A person's own plays from ListenBrainz** may be moved in, also those first sent there by Spotify. Where
  a play first came from is kept. Plays fetched from Spotify's API stay out
- **Last.fm's API** forbids training of AI, lasting copies and more than 50 MB (search)
- **Numbers from TMDB** are used once to find the one at Trakt, and are not saved

## Backrow: the file of connections

What it takes to ship a file made from open data, fetched by the app and matched on the device, so that nobody is
told which titles a person has. The three sources below are all CC0.

- **Must:** nothing is required. Name them anyway: "Made from Wikidata, MusicBrainz and Discogs"
- **Another licence:** a source that is not CC0 gets a file of its own, and is joined with the others only on the
  device. Nothing in the CC0 file is filled in or corrected from it (reading)
- **People:** only names and public roles in published works. Not what Wikidata says about faith, health,
  sexuality or politics. The file is made again each month, so that what a source removes is removed here too
- **IMDb's numbers:** can be used as keys when they come from Wikidata or MusicBrainz. IMDb's own files cannot.
  Reading: a number is a fact, and no text from IMDb was found that says so
- **The host** of the file sees the internet address of the device, which the privacy page says

### MusicBrainz, core data

Can be used. Page, 2026-12-28: <https://musicbrainz.org/doc/MusicBrainz_Database/Download>,
<https://musicbrainz.org/doc/About/Data_License> and <https://musicbrainz.org/doc/Replication>

- **Gives:** artists, albums, recordings, who did what, and links to films and series at IMDb
- **Licence:** for `mbdump.tar.bz2` CC0: "anyone can download and use the core data in any way they see fit. No
  restrictions, no worries!" The links between things are in it: `l_artist_recording`,
  `l_release_group_url`, `url`, `link` and the rest of the `l_*` tables
- **Stays out:** `mbdump-derived` with tags and ratings, and every other file than `mbdump` and
  `mbdump-cdstubs`. Most are CC BY-NC-SA 3.0. The names of genres are CC0, but which artist has which genre is not
- **Lookup from the device** (search): one request a second for each internet address, and a `User-Agent` with a
  contact address. Another sentence can be read as one a second for the whole app
- **Privacy** (search): its logs keep the address for 7 days, with what was asked for

### Discogs, monthly files

Can be used. Page, 2026-12-28: <https://data.discogs.com/> and the
[API Terms of Use](https://support.discogs.com/hc/en-us/articles/360009334593-API-Terms-of-Use), last updated 27
May 2025

- **Gives:** who played on, sang on and produced a record
- **Licence:** "This data is made available under the CC0 No Rights Reserved license". The terms count titles,
  credits, identifiers, artist names and links as CC0
- **Stays out:** pictures, data about users with their collections, and the marketplace. The terms call these
  restricted, and forbid passing them on
- **The API is not used.** What comes from it may not be shown when it is more than six hours old, and needs a
  notice beside it. Take everything from the monthly files

### Wikidata

The entry is under games below. For the file it is taken from the full copies, and not by asking one title at
a time. The present query service is reported to close in June 2027 (search), so the app does not use it.

## Backrow: film and series

### Trakt

Can be used. Page, 2026-12-28, except where marked: <https://developer.trakt.tv/docs/api-use-policy>,
<https://developer.trakt.tv/docs/create-an-app> and <https://app.trakt.tv/terms>

- **Gives:** what was watched, ratings, lists, and data and pictures for films and series
- **Income:** "You can use the Trakt API in free or paid apps, including apps supported by advertising,
  subscriptions, lifetime purchases, tips, or cosmetic purchases, provided your integration follows this
  policy."
- **Storing:** "You may cache data on users' devices or on a backend supporting your app's features."
  "There is no fixed maximum cache duration or required refresh interval under this policy." Pictures
  "must be cached". iCloud is not mentioned. Reading: the person's own
  iCloud is fine, being theirs and not passed on
- **Pictures:** "Images returned by the API may be displayed in free and paid apps and must be cached" (search,
  2026-12-29). It names no kind, so the wide ones (`fanart`) are as the posters. Nothing was found about cropping. The
  file is kept as it came, and cropped and faded only when it is drawn
- **Pictures of people** (`headshot`): yes, with these rules (`adviser-legal`, 2026-12-30, from `api-use-policy.md` and
  `images.md` in `trakt/trakt-api` at `d3fa623`). Only from Trakt's addresses and only when shown, in the same cache as
  posters. Never in App Store pictures, on a website, in an icon, in an export or in anything shared. Nothing is guessed
  from a face, no face is changed, and nobody seems to endorse the app. A name without a picture works as well. Before
  the App Store there must be a way to hide the picture of one person
- **Black and white and blurred in the network** is only how a picture is drawn, the same for all that is not chosen, and no
  file is changed. Fine as it is (a reading by `adviser-legal`, 2026-12-30)
- **Recommendations:** "You may use related titles and other permitted API results to support
  recommendations within your app, including personalized recommendations based on titles a user follows or
  enjoys." The policy says nothing about AI, models or training
- **Trailers:** a film can have an address to one on YouTube (search). How many do is not checked
- **Must:** show "Backrow uses Trakt but is not endorsed or certified by Trakt" in the app and in the
  App Store text. Stop reading an account when access is withdrawn, and say in the privacy text how to
  disconnect and ask for deletion
- **When the integration ends:** stop using Trakt's catalogue data and artwork. This does not concern "users' own
  watch history, ratings, or lists, or content independently obtained from another source"
- **Forbidden:** "bulk harvesting, or mirroring Trakt data to build a reusable copy of its catalog", selling the
  data, passing it on as a feed or dataset, and apps that promote piracy. So nothing from Trakt goes into the file
  of connections
- **Limits:** 500 reads in 5 minutes and 1 write a second for each person (search). A registered app
  unused for 30 days is deleted. Free accounts have a limit on such apps, two of them by a search
- **Age:** Trakt's own terms ask for 18 years. Backrow must work without Trakt for others
- **Approval:** a new app is in Development: "you and up to 16 people you invite can sign in". For
  everyone, Production access is asked for in My Apps. Most of it is checked automatically, and a person
  looks within a few business days if needed. It asks for:
  - a description of 100 to 500 characters, expected users a month, how Trakt is used, and other
    services
  - links to the app, to a privacy policy, and to a page or picture with the sentence above
  - an `https` address to return to after sign-in, on a domain the developer controls. An address of the
    app's own kind (`backrow://`) is refused, which is why Backrow has `backrow.download`
  - a verified GitHub account, and that the developer follows the notifications of `trakt/trakt-api` at GitHub
- **After approval:** Trakt can check again, and gives 14 days to correct something

### TMDB

Cannot be used in Backrow with a taste profile, not even for trailers. Page, read by
`adviser-security` on 2026-12-28: <https://www.themoviedb.org/api-terms-of-use> and
<https://developer.themoviedb.org/docs/faq>

- **Gives:** posters, titles and descriptions
- **Storing:** forbidden to "Cache, for longer than 6 months, any information obtained through or from
  TMDB or the TMDB APIs." Reading: this also covers copies in iCloud
- **Must:** show TMDB's logo, less prominent than the app's own (search), and a notice. The FAQ has "This
  product uses the TMDB API but is not endorsed or certified by TMDB." The terms have a longer one
  (search), so use the one in the terms
- **Forbidden:** to "Use the TMDB APIs or TMDB Content in connection with, including for training, a machine
  learning (ML) or artificial intelligence (AI) based Application." There is no exception for a model on the
  device
- **Key:** staff write in the forum, which is not the terms: "It's fine if every user is using your API
  key, I think the bigger question or issue is whether that key is public (in a GitHub repo for example)
  or not."
- **Reading:** a tip jar is income, so it is free only for an app without income and tips

### Letterboxd

Cannot be used. Page, read by `adviser-security` on 2026-12-28: <https://letterboxd.com/api-beta/>. "At
this time we are not granting access for data-analysis, visualization or recommendation projects, for
LLM or GPT-related use, for private or personal projects".

## Backrow: games

### Steam Web API

Cannot be used with a key of the developer's. With the person's own key it is not settled, so it is
left out of the first version until Valve has answered. Page, read by `adviser-security` on 2026-12-28:
<https://steamcommunity.com/dev/apiterms>, last updated July 2010

- **Gives:** games owned and time played
- **Key:** "You agree to keep your Steam Web API key confidential, and not to share it with any third
  party. This license is personal to you and specific to your Application." A key inside an app that
  anyone can download is not confidential (reading)
- **The person's own key:**
  - For: it is kept on their device and sent only to Steam, so the developer never gets it
  - Against: the licence is for the person's own "Application", and Backrow is not theirs. Getting a key
    also means giving a domain name (search)
  - Against: Steam Support tells people that the key should never be shared, since it is used to steal in
    trades (search, <https://help.steampowered.com/faqs/view/7F4E-1D40-43D0-73FD>). An app that asks for
    it teaches people to do what they are warned against
- **Storing:** allowed, but the app must say what is stored and where (search)
- **Must:** "You will post a privacy policy regarding the use of nonpublic end user data". Read a person's
  data only when that person asks (search)
- **Forbidden:** suggesting that Valve is behind the app, keeping a Steam password, unwanted marketing
  (search)
- **Limits:** 100,000 calls a day (search)

### RetroAchievements

Can be used if each person enters their own key. Page, 2026-12-28: <https://retroachievements.org/terms>.
Search: <https://api-docs.retroachievements.org/>

- **Gives:** old games played, and achievements
- **Key:** each person finds their own in their control panel. Nothing was found that forbids entering it
  in an app. Another open project says that using each person's own key is what the site asks for
- **Storing:** saving what does not change is encouraged, to spare the site
- **Text:** titles, descriptions "and related metadata may be referenced or reused by third parties". The logic behind
  them may not
- **Limits:** there is one, without a number
- **Not found:** anything on naming the source, pictures, income or apps for the public. Name
  RetroAchievements with a link anyway. Pictures of games belong to others, so leave them out

### Wikidata

Can be used. Page, 2026-12-28: <https://www.wikidata.org/wiki/Wikidata:Licensing>. Search:
<https://www.mediawiki.org/wiki/Wikimedia_APIs/Rate_limits>

- **Gives:** titles, years, makers, cast, composers and platforms, for films, series, games and music
- **Licence:** "All structured data [...] is released into the public domain under Creative Commons Zero". No
  duties, and it may be stored. Naming it is appreciated
- **Adding to it:** what a person adds is given under CC0, so nothing is copied there in bulk from a source with
  another licence
- **Must:** send a `User-Agent` that says which app it is, with a contact address. Wait when it answers
  429
- **Limits:** 200 requests a minute without sign-in. New in 2026 and may change
- **Pictures are not included.** Those on Wikimedia Commons each have their own licence and author, and
  logos can be trademarks. Covers are mostly not there

### IGDB

Cannot be used without a server. With one, not settled. Search, 2026-12-29, since none of the pages could be
read from here: <https://api-docs.igdb.com/>, <https://www.igdb.com/faq>, <https://www.igdb.com/partners> and
<https://legal.twitch.com/legal/developer-agreement/>

- **Key:** only app tokens, made with a secret that cannot be inside an app. A public client cannot make them
- **Income:** free for non-commercial use. The page on partners asks for a partnership when income is made or
  intended, and the FAQ is less strict. Ask IGDB first, through that page
- **Storing:** IGDB prefers it, but Twitch's agreement seems to say 24 hours. Ask first
- **Must:** name IGDB.com, visible and in a fixed place
- **Limits:** 4 requests a second, for all users together
- **Not found:** iCloud, rights to covers, recommendations, machine learning

### RAWG

Can be used if the use is small, and not recommended. Search, 2026-12-28: <https://rawg.io/tos_api> and
<https://rawg.io/apidocs>

- **Must:** name RAWG as the source, with a link, on every page where its data is used
- **Limits:** 20,000 requests a month. Reading: for the whole app, which a few thousand people use up
- **Not found:** whether anything may be stored

## Backrow: music

### Apple Music through MusicKit

Allowed as read here for playing music and finding more of it, but Apple has not confirmed it. Not settled for
a page that only shows history. Not used to choose films, series or games. Page, 2026-12-28: guideline
[4.5.2](https://developer.apple.com/app-store/review/guidelines/#apple-music), last updated 16 October
2026, and
[section 3.3.6 D of the Developer Program License Agreement](https://developer.apple.com/support/terms/apple-developer-program-license-agreement/).
`adviser-apple` has the last word on Apple's rules, and reads it the same way.

- **Purpose:** "You agree not to call the MusicKit APIs [...] for purposes unrelated to facilitating
  access to Your end users' Apple Music subscriptions."
- **Covers and titles:** "album art and music-related text from the MusicKit API may not be used
  separately from music playback or managing playlists". Not in marketing without permission from the
  rights holders
- **The person's data:** "Metadata from users (such as playlists and favorites) may be used only to
  provide a service or function that is clearly disclosed to end users and that is directly relevant to
  the use of Your Application"
- **Storing:** "You may not, and You may not permit Your end users to, download, upload, or modify any
  MusicKit Content". Reading: no covers saved in iCloud. A play count is not mentioned
- **Forbidden:** payment for access, or earning on it indirectly
- **Reading:** a page with only statistics and covers is a real risk. Playing the music from each one
  makes the case better and not certain
- **Apple's own recommendations:** can be shown, if they can be played there. Label which are from Apple Music
  and which are Backrow's (5.2.4 a)
- **[Apple Music Identity Guidelines](https://marketing.services.apple/apple-music-identity-guidelines)** (page,
  `adviser-apple`): only Apple's own badge or icon, unchanged. "On Apple Music", never "Apple Music's". The
  name is not translated. The line "Apple and Apple Music are trademarks of Apple Inc., registered in the U.S.
  and other countries" where legal text is shown
- **The media library:** `MPMediaQuery` and `MPMediaItem` count too, since Apple writes that the Media Player
  framework ["is part of MusicKit"](https://developer.apple.com/documentation/mediaplayer) (page,
  `adviser-apple`). iTunesLibrary on the Mac is not checked

### ListenBrainz

Not settled. "each of their client applications never make more than ONE call per second", read by
`adviser-security` on 2026-12-28 at <https://listenbrainz.readthedocs.io/en/latest/users/api/index.html>.
Reading: it counts for the app as a whole, which an app for the public cannot promise. Ask before
building on it.

### Spotify

Cannot be used for the public. Page, read by `adviser-security` on 2026-12-28:
<https://developer.spotify.com/terms>, <https://developer.spotify.com/policy>

- **Approval:** without a registered business, "The app owner and up to five other Spotify users"
- **Storing:** "you may not create persistent copies of, store, aggregate or create compilations or
  databases of Spotify Content"
- **Forbidden from 7 January 2027:** "Do not analyze the Spotify Content or the Spotify Service for any
  purpose, including [...] usage statistics", or to "ingest Spotify Content into a machine learning or AI
  model"
- **AI tools for development:** Spotify Content may not be put into them, only the documentation and the APIs
- **When it ends:** what was obtained through the API is deleted
- **A file a person has ordered from Spotify:** Spotify Content is also what is made available "by Spotify", so by
  the words the file is covered for one who has accepted the terms. Reading: not for Backrow

## Backrow: trailers

- **A link that opens YouTube:** can be used, and is recommended. YouTube's rules for the player do not apply,
  and Google gets nothing before the person taps (reading). For games, a link that searches YouTube, since no
  safe source was found
- **YouTube's player in the app:** can be used if all of this is met. Page, read by `adviser-security` on
  2026-12-28: <https://developers.google.com/youtube/terms/developer-policies> and
  <https://developers.google.com/youtube/terms/required-minimum-functionality>
  - people agree to a privacy policy before they use the app, and it links to Google's
  - the app links to YouTube's terms, and its own terms bind people to them
  - the "Made For Kids" status of each video is looked up
  - at least 200 by 200 px, nothing in front of it, and the app names itself in the `Referer` header
  - loading it "collects and shares some basic user data with YouTube", so it loads only when the person
    presses play. App Privacy at Apple is then judged again

## Backrow: not planned

All read by `adviser-security` on 2026-12-28.

- **YouTube:** not settled. 100 people until Google has verified the app. Data is kept "for no longer
  than 30 calendar days" before it is fetched again or deleted, and no figures may be made from it.
  <https://developers.google.com/youtube/terms/developer-policies>
- **Hardcover:** not settled. Sign-in works without a server, but an app must "Never ask a user to paste a
  PAT". Its policies are not read. <https://docs.hardcover.app/api/getting-started>

## Stabel

### Open Food Facts

Can be used, and the credit and the `User-Agent` are in place. Page, read by the session for sources
on 2026-12-28: <https://world.openfoodfacts.org/terms-of-use> and <https://world.openfoodfacts.org/data>.
The terms in French prevail, and were not read. Search:
<https://openfoodfacts.github.io/openfoodfacts-server/api/> and
<https://opendatacommons.org/licenses/odbl/1-0/>

- **Licence:** ODbL for the database, CC BY-SA for the pictures, without a version
- **Must:** "mention the licence and [...] attribute the authorship to Open Food Facts with a link to
  https://openfoodfacts.org, the appropriate local version [...] or the product page, when the information
  and data reproduced or re-used pertain to a specific product"
- **Where, for apps:** "for example, on product pages, search screens, and in the 'About' or 'Settings'
  sections [...] with clickable links back to Open Food Facts and the ODbL license"
- **Wording:** "Contains data from Open Food Facts, available under the Open Database License"
- **Use of the API:** welcome in released apps "as long as 1 API call = 1 real scan by a user". Stabel does
  that. A `User-Agent` in the form `Name/Version (e-mail)`, and 15 lookups a minute (search)
- **Forbidden:** medical use. Pictures can show things others own, and the one who uses them answers for it
- **Asked for, not required:** "please send those contributions back", and tell them about the app
- **Share-alike:** a changed copy of the database that is used publicly must be shared under the same
  licence (search)
- **Reading of Stabel:** a food saved in a person's own diary is not public use, so nothing has to be
  shared. Never merge its data into `library/foods.json`, which would change that

### Matvaretabellen

Can be used. Search, 2026-12-28: <https://mattilsynet.no/mat-og-drikke/matvaretabellen/opphavsrett>

- **Licence:** CC BY 4.0, for any purpose
- **Must:** name the table, the year, Mattilsynet and `www.matvaretabellen.no`, and say what was changed
- **Stabel:** the credit has the name, the year, the owner, the licence and "Shortened". The link to the licence
  is on the page of sources for food

### Apple Weather

Can be used, and the notice is in place. Page, 2026-12-28: <https://developer.apple.com/weatherkit/> and
attachment 8 of the Developer Program License Agreement

- **Must, when weather is shown:** "you must clearly display the Apple Weather trademark [...] as well as
  the legal link to other data sources"
- **Must, when something is made from it:** "attribute the source of the data to 'Weather', along with a
  notice that the data provided by Apple has been modified"
- **Storing:** "may not be cached, pre-fetched, or stored [...] other than on a temporary and limited
  basis"
- **Stabel:** the mark and the link are under the switch in Recovery, and an answer is kept for an hour.
  Reading: clothes chosen from the weather are something made from it, so the notice is
  shown too

### MoveKit

Can be used, and the credit is in place. Page, read by the session for sources on 2026-12-28:
<https://movekit.com/open-exercise-dataset>, <https://movekit.com/licensing>

- **Licence:** "Metadata license CC BY 4.0 Free for commercial apps with attribution". The films are
  "Evaluation only (excluded from CC BY 4.0)", and Stabel does not use them
- **The file Stabel reads:** "You can also query the live mirror at movekit.com/catalog.json." Reading: a
  mirror of the open dataset is covered by the same licence, though the file does not say so itself. The
  crosswalk says "CC BY 4.0" in the file
- **Must:** "Exercise data by MoveKit, movekit.com". CC BY also asks for a link to the licence and that
  changes are stated (search)
- **Doubt:** another page says "Do not train models on the metadata or redistribute it as a standalone
  dataset either." Reading: it is about what is bought, and Stabel has bought nothing. What is under CC BY
  may be shared on
- **Changed:** the file no longer has `mechanic` and `isUnilateral`, which `library/build.mjs` reads. A
  Creative Commons licence cannot be taken back, but that these two were ever in the open dataset is not
  confirmed

### wger

Can be used if the exercise library is shared under the same licence. It is, at
stabel.app/library. Page, read by the session for sources on 2026-12-28:
<https://wger.de/api/v2/license/>, <https://wger.de/api/v2/exerciseinfo/>,
<https://creativecommons.org/licenses/by-sa/4.0/legalcode.en> and
<https://creativecommons.org/licenses/by-sa/3.0/legalcode>. wger's own terms are not read, since its front
page answers with a check for robots.

- **Licences:** the exercise and each translation have their own. Of the 832 exercises Stabel uses, 682 are
  CC BY-SA 4.0, 125 are CC BY-SA 3.0 and 25 are CC0
- **Version 3.0 fits in 4.0:** an adaptation may be shared under "a later version of this License with the
  same License Elements"
- **Share-alike:** "if You include all or a substantial portion of the database contents in a database in
  which You have Sui Generis Database Rights, then the database [...] (but not its individual contents) is
  Adapted Material"
- **Must:** the author "if it is supplied by the Licensor", a link to the exercise, the licence with a link,
  and that it is changed. Version 3.0 also asks for the title. "It may be reasonable to satisfy the
  conditions by providing a URI or hyperlink to a resource that includes the required information", so a
  link from the app to the published file is enough (reading)
- **Authors:** 51 of the 832 have none in the licence field, and 28 have none anywhere. The name in `author_history` is used for the
  other 23, marked as coming from there. Reading: "author not given" and the link is enough for the 28
- **Not settled:** nobody may "apply any Effective Technological Measures" that restrict the licence. If
  Apple's copy protection does that is disputed. The openly published file is the usual answer
- **Reading of Stabel:** `library/exercises.json` has 759 of its 1,850 exercises from wger in whole or
  in part, and is in the app. Names, muscles and equipment are what the database is, so leaving out wger's
  instructions does not change this

### free-exercise-db

Can be used for names, muscles and equipment. Its page on GitHub was read on 2026-12-28:
<https://github.com/yuhonas/free-exercise-db>

- **Licence:** The Unlicense, so it is given to the public domain. The page warns that this does not
  cover the pictures, which Stabel does not use
- **Stabel:** the source does not say where its instructions come from, so none of them are used.
  Stabel's are written from the exercise itself

### Other parts

| Part                                    | Licence             | Duty                                                                                                                                                          |
| --------------------------------------- | ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| MakeHuman, the body                     | CC0                 | None. Credited                                                                                                                                                |
| Microsoft's recordings, for repetitions | CDLA Permissive 2.0 | The licence text must follow the recordings, also the short one in `reps/set.bin`, which is left out of the release. The network made from them has no duties |

## Contact information the law asks for

What one who sells to consumers must show, also when it is tips in an app.

Pages at Lovdata, read by the session for sources on 2026-12-28:

- **[ehandelsloven](https://lovdata.no/dokument/NL/lov/2003-05-23-35), section 8:** "navn, adresse,
  elektronisk postadresse og øvrige opplysninger som gjør det mulig å komme i direkte forbindelse", and an
  organisation number if there is one. For services "som vanligvis ytes mot vederlag". The fine is in
  section 20 a
- **[angrerettloven](https://lovdata.no/dokument/NL/lov/2014-06-20-27), section 8 d:** "geografisk adresse og
  telefonnummer, e-postadresse", for one who sells to consumers as a business. There is no lower limit for
  distance sales. One who aims at Norwegian consumers gives this "på norsk".
  Reading: a name, an address, a number and an e-mail address need no translation
- **[enhetsregisterloven](https://lovdata.no/dokument/NL/lov/2025-06-20-105):** a sole proprietorship has a
  right and not a duty to register, unless it is in a linked register, such as VAT. The address of a
  registered one is public, and its number must be on the website (7-2)

Not settled:

- Whether tips in a hobby app are a business. No text says so. Skatteetaten and Forbrukertilsynet can be
  asked
- Whether part of the duty is Apple's, which sells in its own name in Norway
- Post box: the European Commission's guidance from 2014 says it is not enough alone (search)

Apple has its own rule for
[traders in the EU](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/)
(page, 2026-12-28). A trader's address, phone number and e-mail are shown "in any of the 27 territories of
the EU", so not in Norway. An individual may give "Address or P.O. Box".

## Hosting of the websites

Pages, read by `coordination` on 2026-12-28, except where marked.

- **Cloudflare's free plan:** can be used, also with tips in the app. <https://www.cloudflare.com/terms/>,
  section 2.2.1, has no limit to non-commercial use. It forbids to "process or collect personal or business
  credit card information on any web property that is receiving Free Services", so no payment on the sites.
  The terms for [Workers](https://www.cloudflare.com/service-specific-terms-developer-platform/) have no such
  limit either
- **Cloudflare and personal data:** the [data processing addendum](https://www.cloudflare.com/cloudflare-customer-dpa/)
  is "incorporated by reference" in section 6.1, also for the free plan. It names internet addresses in logs, and
  rests on the Data Privacy Framework, with standard clauses if that ends (page, 2026-12-28)
- **Cloudflare from 15 January 2027:** the [new terms](https://www.cloudflare.com/terms-update/) keep the above
  (page, 2026-12-28)
- **Vercel Hobby:** cannot be relied on for stabel.app with tips. <https://vercel.com/legal/terms>, section 4:
  "You shall only use the Services under a Hobby plan for your personal or non-commercial use." Commercial is
  whatever is used for the financial gain of anyone involved (search)
