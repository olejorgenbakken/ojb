# To TestFlight

GitHub builds, signs and uploads, as for Stabel. The membership and the key are steps 1 to 3 in
`products/stabel/store/testflight.md`, and are shared by both apps.

## 1. Register the identifier

At <https://github.com/olejorgenbakken/ojb/actions/workflows/stabel.yml>, choose Run workflow, `setup`
and the app `backrow`. It registers `ojb.backrow`, and then stops and asks for the app record.

## 2. Make the app record

At <https://appstoreconnect.apple.com/apps>, choose +, then New App.

| Field            | Value                                                                   |
| ---------------- | ----------------------------------------------------------------------- |
| Platforms        | iOS, which is iPhone and iPad                                           |
| Name             | Backrow. If it is taken, a working name will do until the first release |
| Primary language | English (U.S.)                                                          |
| Bundle ID        | `ojb.backrow`                                                           |
| SKU              | `backrow`                                                               |
| User access      | Full access                                                             |

Run `setup` again. It says "Ready for the first upload" when nothing is missing.

## 3. Upload a build

In the same place, choose `testflight` and the app `backrow`. Apple needs some minutes before the build
can be installed. The build answers the question on encryption itself: only what the system has, so exempt.

## 4. Fill in Test Information

In App Store Connect, under TestFlight.

| Field              | Value                                                   |
| ------------------ | ------------------------------------------------------- |
| Beta description   | Below                                                   |
| Feedback e-mail    | The repo owner fills it in. Never in the repo           |
| Contact            | Only for testers outside the team. Never in the repo    |
| Privacy policy URL | Only for testers outside the team, when the page exists |
| Sign-in required   | No                                                      |

**Beta description**

> Backrow keeps films and series that are seen, and suggests what to see next. Tap posters to mark
> what is seen, and say what was liked.
>
> The diary from the first builds is gone. What was in it is now marked as seen, without days or minutes. The sign-in to Trakt is gone too, and what it had fetched
> stays. Titles can no longer be typed in. Those that were stay, and go when they are marked as not seen.
>
> The library is only on this device. There is no sync yet, and it is deleted with the app, so use Export
> in Settings first.
>
> Posters, pictures of people, search and suggestions come from Trakt, which can see the text of a search, the filters, which
> titles posters, suggestions, the network and the filters in History are fetched for, the people whose pictures are fetched, and the people, studios, genres, subgenres, decades, countries, languages, channels and lists that
> suggestions follow, and titles with the same places, subjects, sources, awards and times. Suggestions can be turned off in Settings.
>
> Backrow uses Trakt but is not endorsed or certified by Trakt.

**What to test**

> 1. Mark many films and series in the grid, fast. Does what comes further down follow?
> 2. Choose a genre and a decade, mark some, and clear the filters.
> 3. Say what was liked, leave halfway, and take it up again from Taste.
> 4. Look at the suggestions. Do the reasons make sense?
> 5. Find a film in Search, save it for later, and see it on Taste.
> 6. Swipe a suggestion to each side. Does the next one take its place? Dislike one
>    name and like another. Do the suggestions change?
> 7. Search, sort and filter in History. Is what was looked for easy to find?
> 8. Turn the network off and on. Do posters and suggestions come back by themselves?
> 9. Open a title, then a person or a genre from it, filter the titles there, and go all the way back.
> 10. If an earlier build was used: is every title still there?
>
> Useful to know: where it stopped, what was hard to find and what looked wrong.

## 5. Install it

The iPhone or iPad needs iOS 27.

1. Under TestFlight, make a group under Internal Testing with automatic distribution, and add your own
   user. Up to 100 people in the team can test. Internal testing needs no review.
2. Install TestFlight from the App Store, and accept the invitation.
3. Install Backrow. A build works for 90 days.

## Before anyone but the repo owner is added

The repo owner is the only tester (2026-12-30). Nobody else is added, in the team or outside it, before they have
got this in writing from an address that is answered. `adviser-legal` wrote it.

> Ole Jørgen Bakken is responsible for the test of Backrow. Apple shows him crash reports, usage numbers, the
> device model and feedback, and the name and e-mail address of those invited by e-mail. They are used to find and
> fix faults (GDPR article 6 (1) f), and Apple can handle them outside the EEA. His own copies are deleted within
> three months after they were received. Trakt gets the internet address and questions that can show what is seen
> and liked. Reply to see, correct, delete, limit or object. Complaints go to Datatilsynet.

## Before anyone outside the team

- Builds from `testflight` are for the team only. Others need one uploaded with `store`.
- Apple reviews the first build, and needs the contact and the privacy page.
- The list in <https://github.com/olejorgenbakken/ojb/issues/315> is done.

## Not tried yet

The repo owner has tried build 202612290926 on an iPhone. No answer is known for iPad, Mac, dark mode, the
largest text and VoiceOver.
