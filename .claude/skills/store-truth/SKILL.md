---
name: store-truth
description: Keeps what Progress (Stabel on the App Store) says about data true. Use when a change in products/progress adds, removes or moves anything the app reads, saves, shares or asks permission for - Health, HealthKit types, camera, location, motion, notifications, a new file or saved field, a network request, what iPhone and Apple Watch send each other - or adds content from others, a target, an entitlement or a background mode, or renames a tab or page that the notes for review name. Load it while building the feature, not only when editing store/.
---

# Store truth

The app makes promises about data in several places, and Apple rejects an app that breaks them.
No test compares the promises with the code. A change to the data is done when both agree, in the
same pull request.

## 1. Follow the data in the code

Read the code, not the store texts or what another session said about it. For each piece of data
the change touches, answer:

- **Where does it come from?** The person, Health, a sensor or the network.
- **Which file does it end up in?** Follow it to the encoder. Everything in Application Support,
  Documents and `UserDefaults` is in the device backup, and so in iCloud.
- **What goes to the other device?** Look for `Pair.shared.send` and `hear`, and at what is read
  from Health on each side.
- **What leaves the device?** Look for `URLRequest`. Note who gets it, what is in it and when.
- **What happens when it is refused, or turned off under Shown?** It is then neither asked for nor
  read, and the app still works.

## 2. Compare with each place that makes a claim

All are in `products/progress`.

| Place                                                      | Claims                                                                          |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------- |
| `UsageDescription` in `Progress.xcodeproj`                 | Why each permission is asked for, for each target, in Debug and Release         |
| `PrivacyInfo.xcprivacy`, one for each target that needs it | What is collected, and why some system APIs are used                            |
| `store/privacy.md`, which the app shows                    | What is kept, read, saved and sent                                              |
| `store/answers.md`                                         | App Privacy, age rating, content rights, notes for review with paths in the app |
| `store/listing.md`                                         | What the app does                                                               |
| `README.md`                                                | How it works                                                                    |
| `web/src/routes/`, the public website                      | What the app does, and the privacy page that App Store links to                 |

Search them for the old words as well as the new. A text about something that was removed, or that
"is to be" built, is as wrong as one that is missing.

## 3. Rules that are easy to break unnoticed

- **5.1.3:** health data is not kept in iCloud. What was read from Health therefore never goes in
  a file that is backed up. Read it again each time. `Diary.kept` leaves such weights out,
  and `Person.kept` such height, birth date and sex. What was typed in is kept, so a value carries
  where it came from.
- **5.1.1:** permission is asked for when it is needed, and the text says what it is used for.
- **5.1.2:** nothing is sent to others without the privacy text saying so.
- **2.5.4:** a background mode is used only for its purpose.
- **1.4.1:** a figure about health shows where it comes from, and the app says to ask a doctor.

The rules change. Read the current text at
<https://developer.apple.com/app-store/review/guidelines/> before relying on a detail.

## 4. Check

`products/progress/release.sh check` builds without signing and finds empty fields, missing
purpose strings and texts that are too long. It cannot tell that a text is false, so it does not
replace steps 1 and 2.

Say in the pull request which claims were compared, and what was not tried with real Health data.
When it is unclear what the text should promise, ask the session that owns `store/`, listed in
`CLAUDE.md`.
