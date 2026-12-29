# App Store

What Apple and buyers see outside the app, for Stabel and later Backrow: the store page, the pictures and
their plan, the privacy answers, age rating, notes to the reviewer, TestFlight texts, the tips as products,
countries, and what is left before a release. In the repo it is `products/stabel/store/`. The app, the
upload and the privacy law belong to others. There is no session that stays: a helper reads this file,
does one task and ends.

**Nothing is uploaded, submitted, priced or changed at Apple without a yes from the repo owner through
`coordination`, each time.** A trademark question is a message to `coordination` and is not written here.

## Decided

- **By the repo owner:** the app is free with nothing locked, tips are in the first release, and trader in the
  EU is yes. The address and phone number are asked for only when tips are sold.
- **By `coordination`:** the 3D body is finished before the pictures are taken.
- **Provisional, chosen here:** the six iPhone and three Watch pictures, their order and words
  (`answers.md`, Pictures), and the wording in `listing.md` from 2026-12-29.

- **Release notes** are written as in `language.md`, and are in `store/notes.md` of each app. A line comes with
  the change. This area reads them all before an upload, and writes `What's New` for the App Store.

## Read this before changing a text

- **Every sentence is held against the Swift code**, with the `store-truth` skill, and not against `README.md`
  or another text. These were wrong until 2026-12-29, and are easy to write again:
  - 3D for every exercise. It is 1,384 of 1,850, so "most".
  - What was lifted last, in every set. It is under More on iPhone, and not on the watch.
  - The whole session on the wrist. Two versions of a changed set are chosen between on iPhone.
  - Every change can be undone. Of the plans, only the last one can.
  - Pain for seven days. It is up to seven, since it can be marked as gone.
  - Counting in most exercises. The watch counts in 953 of 1,850 (`Exercise.movesWrist`).
  - Sharing a picture from the watch. It is on iPhone.
- **The notes for review fit in 4000 bytes**, and `release.sh` does not check it. They were 4,954 characters.
- **`privacy.md` has one line for each paragraph.** The app shows each line as a row of its own.
- **The website says the same things** in `products/stabel/features.json`, which belongs to `websites`. A claim
  that changes here is told to them.
- **`privacy.md` is in the app and on stabel.app.** The submitted build must have the same text as the website.

## Sources

- Review guidelines: <https://developer.apple.com/app-store/review/guidelines/>
- Picture sizes:
  <https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/>
- Hobby or business in Norway:
  <https://www.skatteetaten.no/person/skatt/hjelp-til-riktig-skatt/arbeid-trygd-og-pensjon/hobby-ekstrainntekt-og-smajobber/>

## Open

- What is left before the release of Stabel is in the issues with `area:app-store`. The list for Backrow was
  sent to `coordination` on 2026-12-29, since nothing with its name is made public before a yes.
- Counting, sync and the widgets have not been tried on a real iPhone and Apple Watch, so the texts rest on
  the code.
