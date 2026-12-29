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

> Backrow keeps films, series and games that are seen, and suggests what to see next. Tap posters to mark
> what is seen, say what was liked, or fetch it from Trakt.
>
> The diary from the first builds is gone. What was in it is now marked as seen, without days or minutes.
>
> The library is only on this device. There is no sync yet, and it is deleted with the app, so use Export
> in Settings first.
>
> Posters, search and suggestions come from Trakt, which can see the text of a search, the filters, and which
> titles posters and suggestions are fetched for.
>
> Backrow uses Trakt but is not endorsed or certified by Trakt.

**What to test**

> 1. Mark many films and series in the grid, fast. Does what comes further down follow?
> 2. Choose a genre and a decade, mark some, and clear the filters.
> 3. Say what was liked, leave halfway, and take it up again from Home.
> 4. Look at the suggestions. Do the reasons make sense?
> 5. Add a game by hand from Search.
> 6. If an earlier build was used: is every title still there?
> 7. Connect Trakt, close the app while it fetches, and open it again.
>
> Useful to know: where it stopped, what was hard to find and what looked wrong.

## 5. Install it

The iPhone or iPad needs iOS 27.

1. Under TestFlight, make a group under Internal Testing with automatic distribution, and add your own
   user. Up to 100 people in the team can test. Internal testing needs no review.
2. Install TestFlight from the App Store, and accept the invitation.
3. Install Backrow. A build works for 90 days.

## Before anyone outside the team

- Builds from `testflight` are for the team only. Others need one uploaded with `store`.
- Apple reviews the first build, and needs the contact and the privacy page.
- **Trakt lets only the developer and 16 invited people sign in** until it has given Production access
  (<https://github.com/olejorgenbakken/ojb/issues/157>). Others can use the rest of the app.
- The list in <https://github.com/olejorgenbakken/ojb/issues/315> is done.

## Not tried yet

The app has not been seen on a screen. The sign-in at Trakt, the posters and the Keychain have not been
tried on a device.
