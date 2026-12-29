# Language

Text is information, not care. Every word that is not carrying information is
removed — the same subtraction that governs the visual system.

## Stated

- **English everywhere.** UI, content, code, commits, documentation, and these
  skills. (Conversation with Claude happens in Norwegian; that is separate and
  does not change what gets written to disk.)
- **Direct and technical.** Assumes a competent reader. Uses terms of art without
  explaining them. Cuts connective filler.
- **Error messages are technically precise.** Exact cause, error code, stack
  trace where useful. Failures are not translated into plain language.
- **Impersonal.** Labels, buttons and errors have no pronouns.
- **"You" and "your" are allowed where they make the text clearer**: in exercise
  instructions, on websites, in the App Store and in what Siri says. Stated. "We" is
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

| Wrong                                              | Right                                        |
| -------------------------------------------------- | -------------------------------------------- |
| "Oops! Something went wrong 😕"                    | `ECONNREFUSED 10.0.0.4:5432`                 |
| "We couldn't save your changes. Please try again." | `Write failed: disk quota exceeded (EDQUOT)` |
| "You don't have permission to view this page"      | `403: role 'viewer' lacks 'invoices:read'`   |
| "Your file has been saved successfully!"           | `Saved`                                      |
| "We're loading your dashboard…"                    | `Loading`                                    |
| "Are you sure you want to delete this?"            | `Delete 3 invoices. Not reversible.`         |
| "Welcome back, let's get started!"                 | _(nothing — the UI is the greeting)_         |

The pattern: name the thing and its state. The user's presence is not
acknowledged, the system does not refer to itself, and nothing is softened.

## Buttons and labels

Imperative verb, no article, no trailing period. `Save`, `Delete`, `Retry`,
`Export CSV`. Never `Save changes?`, never `Click here to save`.

A destructive action names its scope and its consequence, because that is
information: `Delete 3 invoices. Not reversible.` — and it is rendered in
`--danger` on text only, never as a red button fill.

## Error messages, concretely

Three parts, in this order, and nothing else:

1. **What operation failed** — in the system's own vocabulary
2. **The exact cause** — error code, errno, HTTP status, constraint name
3. **The identifying context** — path, id, URL, table

```
Migration 0042_add_invoice_index failed: duplicate key value violates
unique constraint "invoices_number_key" (23505) on invoices.number
```

No suggested next step unless one is known with certainty. "Please try again" is
filler; `Retry after 30s (rate limit: 2 req/s)` is information.

## Commits and documentation

Conventional commits, in English, imperative mood: `fix(tokens): derive surface
lightness from seed`. The body explains _why_, since the diff already shows
_what_ — and only when the reason is not obvious.

Documentation follows the same voice: no "in this guide we will", no "simply",
no "just". State what the thing is and how it behaves. Code examples over prose
wherever a code example can carry the point.

## Judgement calls this leaves open

- **Technical precision is not an excuse for a raw stack trace in the UI.** The
  stated rule is exact cause and error code; a 40-line trace in a dialog is
  noise, not precision. Put the code and cause in the message, the trace in the
  log, and — per `SKILL.md` — ask before designing a disclosure pattern, since
  that was never specified.
- **Impersonal does not mean passive.** `Saved` beats `The file was saved by the
system`. Prefer the shortest construction that still names the subject.
- **Terms of art are allowed; jargon invented in-house is not.** `ECONNREFUSED`
  is precise. `SyncManager phase 2 failure` is only precise to its author.
