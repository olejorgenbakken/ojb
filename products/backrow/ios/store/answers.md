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
- Suggestions send Trakt the numbers of titles that were liked, not liked or seen, and the people, studios, genres, subgenres, decades, countries, languages, channels and lists that come out of them. The network sends the numbers of up to 100 titles with a like or a dislike. The filters for genre, subgenre, country, language and channel in History send the numbers of seen titles, up to 300 at a time. An opened page sends its number or group, or the IMDb numbers of its titles when it is of a place, a subject, a source, an award or a time. Suggestions send up to 12 such numbers, and Trakt can guess an interest from them. So do up to five suggested titles, before they are opened. The same holds for them: Trakt is not a partner
  as Apple defines it, and the privacy page says it. `adviser-legal` reads it the same way, 2026-12-29. `adviser-apple` has the last word.
- What is shared to Backrow from another app sends Trakt the number or the name in a link to a title or a person at IMDb, TMDB or Trakt, or a number at IMDb alone, when Backrow opens. Words found in other links, a text or a picture, also the title of a page, are put in the field in Search. The first time, Search asks if they may be sent to Trakt at once, and names it (rule 5.1.2). A switch in Settings takes it back. After "Don't Allow" they are sent only when they are changed or search is tapped. A picture stays on the device. Trakt is not a partner as Apple defines it.
- The files for "Describe a film or series" are fetched from GitHub after a tap. GitHub gets the internet address, and is not a partner as Apple defines it. The description stays on the device.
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
be in the App Store. So look for such posters in the search before answering. Trakt asks for 18 years in its own terms. If that reaches people without an account there is open, <https://github.com/olejorgenbakken/ojb/issues/157>.

## Content rights

Yes, the app shows content from others, and has the right to use it. Films, series, posters, pictures of people and search
come from Trakt, whose [policy](https://developer.trakt.tv/docs/api-use-policy) says that images "may be
displayed in free and paid apps and must be cached".

- The sentence "Backrow uses Trakt but is not endorsed or certified by Trakt" is under Settings, and in
  the description.
- What Trakt is asked about is under Settings, in one line and on a page of its own, with a switch for suggestions, and in the privacy page. The repo owner
  chose those two places on 2026-12-29. No line in the grid says it, which a reviewer can ask about (rule 5.1.2).
- Where titles are set, what they are about and based on, their awards, when they are set and the pages of studios are
  from Wikidata, which is CC0. The file is in the app, and Settings says where it is from.
- The search by description uses a file made from Wikipedia, CC BY-SA 4.0, and a language model, MIT. Settings credits both.
- Trakt's logo is not used.
- "API access does not grant ownership of images", so posters are only shown in the app. They are never in
  App Store pictures or on a website.
- What came from Trakt goes if Backrow stops using it.

## Notes for review

> No account is needed. The app opens on a grid of posters.
>
> To try it: tap some posters, choose Done, and say what was liked. Taste then has
> suggestions, and History has what was marked.
>
> Trakt is a service for films and series, trakt.tv. Posters, pictures of people, search, suggestions and the pages about titles and people come from its public interface.
> There is no sign-in, and nothing is read from an account there. Settings says what it is asked about, and
> has a switch for suggestions.
>
> Suggestions stay within the limits for films and series in Screen Time. They are read with
> `ManagedSettingsStore`, without Family Controls, and are not kept or sent.
>
> Search has "Describe a film or series". It downloads about 45 MB from GitHub once, after a tap, and then
> searches on the device.
>
> Backrow is in the share sheet for links, texts and pictures. It finds the title or the words on the device and opens
> the app on the title or on Search. If the app does not open by itself, it shows them the next time it is
> opened. When there is no title, Search says so.
>
> There is no account with Backrow, so there is none to delete. Settings has Export and Delete
> everything.
>
> Backrow uses Trakt but is not endorsed or certified by Trakt.

## Pictures

None are taken. Open the build that is submitted with `-example YES`, which has made-up titles without
posters. Apple needs one size for each: iPhone 1320 x 2868 and iPad 2064 x 2752. The order and the words
are provisional.

| Picture | Says                   | Page                         |
| ------- | ---------------------- | ---------------------------- |
| 1       | What is seen and liked | Taste, with titles in it     |
| 2       | Say what was liked     | The opinions, with one title |
| 3       | A page for each title  | The page of a film           |
| 4       | All that is seen       | History                      |

The grid of posters cannot be shown, since the pictures are from Trakt.

From April 2027, apps built with the iOS 27.1 SDK or later also need iPhone Duo pictures.

## What is missing before the App Store

- The privacy page is on the web too, at `https://backrow.download/privacy` (rule 5.1.1). Settings has it.
- A support page. The address is `help@backrow.download` (the repo owner, 2026-12-30).
- `privacy.md` says how Trakt protects what it gets (rule 5.1.1).
- What Trakt's terms ask for without a sign-in, <https://github.com/olejorgenbakken/ojb/issues/157>.
- The rest of <https://github.com/olejorgenbakken/ojb/issues/315>.
