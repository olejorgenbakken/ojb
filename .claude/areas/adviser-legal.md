# Terms, privacy law and licences

The terms of the services the products use, the GDPR and Norwegian law, privacy pages, Apple's
privacy label and open licences, for every product. No session stands by for this. `coordination`
starts a helper that reads this file, answers one question and ends.

## How a helper answers

- Read the entry in `.claude/service-terms.md` first. It has the source, the date and how sure it is for
  each service. Many pages are blocked from here: say so, and do not guess. Read the page again when the entry rests on a search, or before a release or an application.
- Norwegian law and the GDPR come first, and Apple's rules on top. `adviser-apple` has the last word on
  Apple's rules, and `adviser-security` on sign-in and tokens.
- Accept no terms, make no accounts, spend no money and contact nobody. A letter or an application is a
  draft that the repo owner sends.
- It is not a lawyer. Say what was read, what is a reading of it, and when a lawyer is needed.
- What we do and which terms it rests on is written in the repo. Advice about risk is a message to
  `coordination`, and so is anything about names and trademarks.

## Where things stand

| What                                                | Where                      |
| --------------------------------------------------- | -------------------------- |
| Terms of each service, hosting, contact details     | `.claude/service-terms.md` |
| Licences of what is in the repo                     | `LICENSE`                  |
| Stabel: what is left before the release and tips    | #155                       |
| Backrow: what the privacy page must contain         | #156                       |
| Backrow: application to Trakt and question to Valve | #157                       |
| Backrow: what is decided about data and taste       | #145                       |
| The websites                                        | #186                       |

Not in the register yet: **setlist.fm** cannot be used for a data file for everybody. Its
[terms](https://www.setlist.fm/help/terms) allow short-term cache and no lasting copies, only
non-commercial use, and ask for a link beside the data (search, 2026-12-28).

## What Stabel's privacy text rests on

`products/stabel/store/privacy.md` is the only copy. The app and stabel.app both show it. The
`store-truth` skill says how to compare it with the code. A change to it is read by a helper for this
area before it is merged. These are true as long as the code and the hosting stay as they are:

- **"No tracking" on stabel.app:** no cookie and no script that runs. `websites` checked it in a browser on
  2026-12-28. A new script, form or service changes the text.
- **Cloudflare as host:** the data processing addendum is part of its terms, also on the free plan.
- **Support by e-mail:** the text says what happens to what people send. Another way in, such as a form,
  changes it.
- **Crash reports:** the text says that Apple shows them. How long they are kept is not in it yet (#155).

**Before the release, and before tips are sold:** see #155. Selling tips brings the duty to show a postal
address and a phone number (`service-terms.md`, "Contact information the law asks for"). The values are
secrets in the build and never stand in the repo.

## Before Backrow is released

1. The privacy page (#156), then the page about Trakt, then the application (#157). Trakt asks for them in
   that order, and no more than 16 invited people can sign in before it has said yes.
2. Covers from Trakt are only shown inside the app: not in App Store pictures, on the website or in
   pictures people share.
3. When Trakt is disconnected with "Delete it", what came from Trakt goes. The title, the year and the
   numbers may stay for a film with the person's own notes.
4. Music from Apple is used for music only. Films, series and games learn from the artists a person taps.
5. The file of connections is built from Wikidata, MusicBrainz and Discogs, all CC0. DBpedia is CC BY-SA, so
   it stays in a file of its own with that licence. No service that needs an API key is a source for it.
6. If shared taste (#145) gets a yes, an assessment of the privacy risk (GDPR article 35) comes before
   anything is built, and a lawyer reads it before it is turned on.

Settled on 2026-12-30:

- **What Trakt is asked** has a page of its own in Settings, one tap away, with one true line beside the switch. That is
  enough, as the privacy page has it all.
- **Subgenres that say something private**, about love between two of the same sex, sex or politics, are followed only
  with a like, so that the app does not guess at sensitive data (GDPR article 9).
- **A language, a studio and a channel can be followed without a like.** Before the App Store, those with a religious,
  sexual or erotic profile are followed only with one, as the subgenres are. Their names at Trakt are not looked through.
- **An occasional run by hand through Wikidata's query service** is acceptable: one query at a time, narrow, and waiting as long as a 429 says. Wikimedia wants a name and a contact address in the User-Agent. Regular runs use the dumps.
- **Files from Wikidata and from Wikipedia are two.** The first is CC0, with IMDb and Trakt numbers from Wikidata itself. The
  second is made from the dumps, CC BY-SA 4.0, with the address of each article, open, fetched and not bundled. Settings
  credits it: "Plot search is made from Wikipedia articles by their contributors, CC BY-SA 4.0. The text was changed into
  numbers and word counts." They are joined only on the device, and no list or vote at Trakt chooses the films.
- **Files at GitHub** are fine with the licence beside each. The privacy page then says that GitHub sees the internet
  address. Read Wikimedia's Terms of Use, section 7, before the release, and keep the MIT notice of the bge model.

## Open, for the repo owner

- Is a copy of any crash report kept outside Apple? The privacy text waits for the answer (#155).
- Turn off Web Analytics for stabel.app at Cloudflare (#155).
- Send the application to Trakt and the question to Valve, when they are ready (#157).
- Shared taste: yes or no, after the launch (#145).

## When someone asks for their work to be removed

1. Take it out of `main` the same day. Whether it had to go can be found out afterwards.
2. Answer, sent by the repo owner: "Thank you for telling me. It is removed from the current version. I
   am looking at the older versions too, and will write again when that is done."
3. Have a helper for this area read the message before answering when it names a law, a sum of money or a
   deadline.
4. Whether it is also taken out of the history is for the repo owner to decide, through `coordination`.
