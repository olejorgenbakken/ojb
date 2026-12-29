# Answers for App Store Connect

Written on 29 December 2026 from the code and Apple's pages. **Provisional** is what the repo owner has
not said yes to.

## App information

| Field             | Answer                                                  |
| ----------------- | ------------------------------------------------------- |
| Bundle ID and SKU | `ojb.backrow` and `backrow`                             |
| Primary language  | English (U.S.), provisional                             |
| Category          | Entertainment, provisional. No second one               |
| Price             | Free, without in-app purchases, provisional             |
| Devices           | iPhone and iPad, with iOS 27                            |
| Countries         | The repo owner chooses                                  |
| Trader in the EU  | The repo owner answers                                  |
| Encryption        | Only what the system has, so exempt. It is in the build |
| Medical device    | No                                                      |

## App Privacy

**No, we do not collect data from this app.** `PrivacyInfo.xcprivacy` says the same: no collected types
and no tracking.

[Apple](https://developer.apple.com/app-store/app-privacy-details/) defines collecting as "transmitting
data off the device in a way that allows you and/or your third-party partners to access it for a period
longer than what is necessary to service the transmitted request in real time". Third-party partners are
"analytics tools, advertising networks, third-party SDKs, or other external vendors whose code you’ve
added to your app".

- The developer has no server, and gets nothing.
- Search History is "information about searches performed in the app". A search does go to Trakt, but
  Trakt's code is not in the app, so Trakt is not a partner as Apple defines it.
- Suggestions send Trakt the numbers of titles that were liked. The same holds for them: Trakt is not a partner
  as Apple defines it, and the privacy page says it. `adviser-legal` has not read this yet.
- Trakt can keep the text of a search. The label has no place for that, so the privacy page and the
  description say it.

Answer again if a server, an SDK or code from Trakt comes into the app.

## Age rating

The answers about content are provisional.

| Question                                       | Answer                                 |
| ---------------------------------------------- | -------------------------------------- |
| Parental controls, age assurance               | No                                     |
| Unrestricted web access                        | No. Links open in the browser          |
| User-generated content, messages, chat         | No. Nobody else sees the library       |
| Social media, also for those under 13          | No                                     |
| Shared location, dating, advertising           | No                                     |
| Profanity or crude humour                      | Infrequent: titles of films and series |
| Horror or fear                                 | Infrequent: posters                    |
| Alcohol, tobacco or drugs                      | Infrequent: posters                    |
| Mature or suggestive themes                    | Infrequent: posters and titles         |
| Sexual content or nudity                       | Infrequent: posters                    |
| Graphic sexual content and nudity              | None, after the search is tried for it |
| Violence, cartoon or realistic                 | Infrequent: posters                    |
| Guns or other weapons                          | Infrequent: posters                    |
| Prolonged graphic violence                     | None                                   |
| Medical, health or wellness                    | None                                   |
| Gambling, also simulated, contests, loot boxes | None                                   |

Apple calculates the rating, which should be 13+. With graphic sexual content the app is Unrated, and cannot
be in the App Store. So look for such posters in the search before answering. Trakt asks for 18 years in its own terms, so the app must work without it,
and does.

## Content rights

Yes, the app shows content from others, and has the right to use it. Films, series, posters and search
come from Trakt, whose [policy](https://developer.trakt.tv/docs/api-use-policy) says that images "may be
displayed in free and paid apps and must be cached".

- The sentence "Backrow uses Trakt but is not endorsed or certified by Trakt" is under Settings, and in
  the description.
- Trakt's logo is not used.
- "API access does not grant ownership of images", so posters are only shown in the app. They are never in
  App Store pictures or on a website.
- What came from Trakt goes if Backrow stops using it, except the person's own history, ratings and lists.

## Notes for review

> No account is needed. The app opens on a grid of posters.
>
> To try it without an account at Trakt: tap some posters, choose Done, and say what was liked. Home then has
> suggestions, and Library has what was marked. For a game, choose Search, type a name, choose the row that adds
> it by hand, then the game, and mark it as played.
>
> Trakt is a service for films and series, trakt.tv. Posters, search and suggestions come from its public interface.
> An account there can be connected under Settings, and is not needed for anything else in the app. The
> app then reads the history, ratings and watchlist, and changes nothing at Trakt. "Delete what was
> fetched" is asked when disconnecting.
>
> There is no account with Backrow, so there is none to delete. Settings has Export and Delete
> everything.
>
> Backrow uses Trakt but is not endorsed or certified by Trakt.

An account at Trakt for the reviewer is written in App Store Connect before the app is sent in, and never here.
Rule 2.1 asks for one when an app has a sign-in.

## Pictures

None are taken. Open the build that is submitted with `-example YES`, which has made-up titles without
posters. Apple needs one size for each: iPhone 1320 x 2868 and iPad 2064 x 2752. The order and the words
are provisional.

| Picture | Says                        | Page                          |
| ------- | --------------------------- | ----------------------------- |
| 1       | What is seen and liked      | Home, with titles in it       |
| 2       | Say what was liked          | The opinions, with one title  |
| 3       | A page for each title       | The page of a film            |
| 4       | What is seen, and for later | Library, with Saved for later |

The grid of posters cannot be shown, since the pictures are from Trakt.

From April 2027, apps built with the iOS 27.1 SDK or later also need iPhone Duo pictures.

## What is missing before the App Store

- The privacy page is published, and Settings links to it (rule 5.1.1).
- A support page and an e-mail address, and the address in `privacy.md`.
- The app says that searches, filters and liked titles go to Trakt (rule 5.1.2). A reading of the rule, for the repo owner.
- `privacy.md` says how Trakt protects what it gets (rule 5.1.1), and how long crash reports are kept.
- Trakt has given Production access, <https://github.com/olejorgenbakken/ojb/issues/157>.
- The rest of <https://github.com/olejorgenbakken/ojb/issues/315>.
