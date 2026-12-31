# Language

Text is information, not care. Every word that is not carrying information is
removed — the same subtraction that governs the visual system.

## Stated

- **English everywhere.** UI, content, code, commits, documentation, and these
  skills. (Conversation with Claude happens in Norwegian; that is separate and
  does not change what gets written to disk.)
- **Text in a product is short and understood by anybody.** Stated on 2026-12-31. `adviser-writing.md` is asked about every
  change to it, and says how to try it on small models.
- **Documentation and code are direct and technical.** They assume a competent reader, use terms of art without
  explaining them, and cut connective filler.
- **An error is in plain words first, and the exact cause and code are below.** Stated on 2026-12-31. It was only technical
  until then. First what happened and what can be done, then the cause, so that the fault can still be found.
- **Impersonal.** Labels, buttons and errors have no pronouns.
- **"You" and "your" are allowed where they make the text clearer**: in exercise
  instructions, on websites, in the App Store and in what Siri says, and in short texts in the game Klippe (2026-12-31). Stated. "We" is
  never used.
- **Backrow sounds like a friend when it suggests something:** "You keep coming back to
  Tomas Ekvall. Try this one." Stated on 2026-12-28. The reason is true and comes from what is
  logged. Its labels, buttons and errors are as above.
- **No middle dot between facts, and no em dash in UI text.** Each fact is its
  own element: `kr 1 200 per month` and `kr 14 400 per year` are two lines, not
  one line joined by `·`. A clause that wants an em dash is a new sentence. Both
  are the fastest tells of generated text. Comments and documentation are not
  affected.

### Follows directly from the above

No pleasantries, no apologies, no emoji, no exclamation marks. These are not
style preferences to weigh — they are excluded by the four rules above.

## How it reads

| Wrong                                              | Right                                                                      |
| -------------------------------------------------- | -------------------------------------------------------------------------- |
| "Oops! Something went wrong 😕"                    | `No answer from the server.` Below: `ECONNREFUSED 10.0.0.4:5432`           |
| "We couldn't save your changes. Please try again." | `Not saved. The disk is full.` Below: `EDQUOT`                             |
| "You don't have permission to view this page"      | `No access to invoices.` Below: `403: role 'viewer' lacks 'invoices:read'` |
| "Your file has been saved successfully!"           | `Saved`                                                                    |
| "We're loading your dashboard…"                    | `Loading`                                                                  |
| "Are you sure you want to delete this?"            | `Delete 3 invoices. Not reversible.`                                       |
| "Welcome back, let's get started!"                 | _(nothing — the UI is the greeting)_                                       |

The pattern: name the thing and its state. The user's presence is not
acknowledged, the system does not refer to itself, and nothing is softened.

## Buttons and labels

Imperative verb, no article, no trailing period. `Save`, `Delete`, `Retry`,
`Export CSV`. Never `Save changes?`, never `Click here to save`.

A destructive action names its scope and its consequence, because that is
information: `Delete 3 invoices. Not reversible.` — and it is rendered in
`--danger` on text only, never as a red button fill.

## Error messages, concretely

Two parts, in this order, and nothing else:

1. **In plain words:** what did not happen, why, and what can be done
2. **Below:** the exact cause and where, with the error code, errno, HTTP status or constraint name

```
The invoice was not saved. Number 1042 is used by another one.

23505: duplicate key in invoices_number_key on invoices.number
```

What can be done is only said when it is known with certainty. "Please try again" is filler, and `Try again in 30 seconds.` is
information.

## Release notes

What somebody reads in TestFlight and the App Store when an app is updated. **Every change, divided in
groups**, chosen by the repo owner on 2026-12-29 over a short list and running text.

- **`New`, `Better`, `Fixed`, in that order.** A group with nothing in it is left out. TestFlight also has
  `Try first`: at most five things to do, for what nobody has seen on a screen.
- **Every change a person can notice has a line, and nothing else has one.** Code, tests, builds and words
  only the makers know are left out. The largest change is first in its group.
- **A line says what is possible now**, or what went wrong and no longer does, in the names the app has on
  the screen. One change, one line, no full stop: `Filters for genre, country and decade`.
- **Never `Bug fixes and improvements`.** A fault nobody met is left out, and one somebody met is named:
  `The timer stopped when the phone was locked`.
- **What needs an act comes with it, and first**: `Titles are now marked as seen without dates. Use Export
before updating to keep them`.
- **It is held against the code**, like the rest of the App Store, and what it says about health or training
  is read by the adviser it concerns.
- No version, date, greeting, thanks, link or issue number. The language is English.

They are in `store/notes.md` of the app, with the coming build under `Next`:

1. **The pull request that makes the change adds its line** under `Next`. `quality` looks for it.
2. **An upload stops when `Next` is empty**, repeats what the last build said, or has the wrong groups, a link
   or an emoji. Whether a line is true and clear is read by a person. The text goes to `What to Test` by itself.
3. **After the upload, `Next` gets the number of the build as its heading**, and a new `Next` is put above it.
   Whoever started the upload does it.
4. **A mistake is corrected under the number**, and `notes` in the workflow `App release` sends it again
   without a new build.

**In the App Store**, `What's New` is all the builds since the last version there, put together to one text
without `Try first`. What came and went between them is left out. Apple has no such field for a first version.
It is pasted in by hand, like the rest of `listing.md`.

## Privacy text

Every app has one that is very easy to understand (the repo owner, 2026-12-30):

- in good groups, with an icon where it helps
- with links to the places where a choice is changed, and to more information

What is true and required stays in it. `stabel` makes the form, and the other apps follow it.

## Commits and documentation

Conventional commits, in English, imperative mood: `fix(tokens): derive surface
lightness from seed`. The body explains _why_, since the diff already shows
_what_ — and only when the reason is not obvious.

Documentation follows the same voice: no "in this guide we will", no "simply",
no "just". State what the thing is and how it behaves. Code examples over prose
wherever a code example can carry the point.

## Judgement calls this leaves open

- **The part below is not a raw stack trace.** A 40-line trace in a dialog is noise. The trace is in the log, and how a long
  cause is hidden and opened was never specified, so ask.
- **Impersonal does not mean passive.** `Saved` beats `The file was saved by the
system`. Prefer the shortest construction that still names the subject.
- **Terms of art are allowed in the part below and in documentation; jargon invented in-house is not.** `ECONNREFUSED`
  is precise. `SyncManager phase 2 failure` is only precise to its author.
