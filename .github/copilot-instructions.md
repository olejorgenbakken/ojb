# In GitHub Copilot

`CLAUDE.md` holds for every agent here, also in Copilot. This file has only what
is different. The only rule it changes is which model gets a task.

## Names of tools

| `CLAUDE.md` says               | In Copilot                                                                                                         |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------ |
| `AskUserQuestion`              | `ask_user`, still one question at a time                                                                           |
| `send_message`                 | `send_session_message`, when the session has it. Otherwise a comment on the issue or pull request that it is about |
| `get_session`, `context_usage` | `get_session` has no `context_usage`. See "The context window" below                                               |
| A private artifact             | Not in every session. Without it, ask `coordination` how the repo owner is to see it                               |

A comment is public, so what cannot be public is never sent that way.

## The model of a session or a helper

The repo owner said on 2027-01-01 that an agent in Copilot chooses freely among the
vendors. So this table replaces the one in `CLAUDE.md`, and the line there that Sonnet
writes and Opus only reads. In Claude Code, `CLAUDE.md` holds.

| Task                                                     | `model`             | `reasoning_effort` |
| -------------------------------------------------------- | ------------------- | ------------------ |
| Search, count, make pictures, follow a build             | `gpt-6.1-terra`     | low                |
| `coordination` itself                                    | `claude-sonnet-5.6` | medium             |
| Text, small fixes, small changes to websites             | `claude-sonnet-5.6` | medium             |
| New features in the apps, SwiftUI, the database          | `claude-sonnet-5.6` | medium             |
| A hard fault, or one that Sonnet failed at twice         | `claude-opus-5.6`   | low                |
| UI and UX: a sketch, a new page, a new look              | `gpt-6.3-astra`     | medium             |
| 3D: a new model, body, movement or scene                 | `gpt-6.3-astra`     | high               |
| 3D: a change to what is there                            | `gpt-6.2-sol`       | high               |
| Icons and flat drawings, as SVG                          | `gpt-6.2-astra`     | medium             |
| A game: how it plays, what is on the track, balance      | `gpt-6.3-astra`     | medium             |
| Data: food tables, open data, counting, long PDFs, scans | `gpt-6.2-sol`       | high               |
| Scripts, builds and workflows                            | `gpt-6.2-sol`       | medium             |
| Research with sources, and the advisers not named here   | `claude-sonnet-5.6` | medium             |
| A method: suggestions, counting reps, statistics         | `claude-opus-5.6`   | medium             |
| Reading and trying a change that Claude did not write    | `claude-opus-5.6`   | medium             |
| Reading and trying a change that Claude wrote            | `gpt-6.3-astra`     | medium             |
| Security                                                 | `gpt-6.2-astra`     | medium             |
| Law, health, training and food                           | `claude-opus-5.6`   | high               |

- **Model and effort are always given**, in `kickoff` for `create_session` and directly for
  `task`. Left out, a new one gets those of the one that starts it.
- **A session does not change its own model.** When its task belongs to another row, it
  starts a helper if the piece is large, and else does it itself.
- **A model that is not offered** is replaced by the one in the nearest row, and the pull
  request says so.

Why each was chosen is in `.claude/areas/adviser-efficiency.md`. What a subject loads is in
`.claude/areas/coordination.md`.

## The context window

It was 200,000 tokens in the session where it was read, on Opus on 2027-01-01, and the
conversation was cut down to a summary at about 160,000. So the
limits are lower than in `CLAUDE.md`: **from 120,000 a session starts nothing new, and at
140,000 it hands over at once.** One that has already been summarised hands over too. This
shows what is used and the size of the window:

```sh
jq -rs 'map(select(.type == "session.usage_record").data.usage) | last | "\(.inputTokens) of \(.maxPromptTokens)"' \
  ~/.copilot/session-state/"$COPILOT_AGENT_SESSION_ID"/events.jsonl
```

## Archiving

**`archive_session` only takes sessions that the one who calls it started or coordinates**, as
its description says. It has not been tried across a handover. So
`coordination` archives its finished ones before it hands over, and starts the new one with
`detached: true`, so that the new one is not under the old. The new one tries to archive the
old one, and those that still ran. What is refused is given to the repo owner as links in one
message, to archive by hand.

## What costs

- **The cache of Opus lasts five minutes.** After a longer pause the whole conversation
  is paid for again, at 25 times the price of reading it from the cache. So a
  finished session is not woken for a small thing, and a wait is one call.
- **The model and the effort are not changed in the middle of a session,** since
  that empties the cache too.

## Git

- **The author is the repo owner's account**, with its `noreply` address, where the
  environment signs commits. With Copilot as the author the signing fails. The
  co-author line says that an agent made it.
- **A merge commit begins with `Merge`**, as git writes it. Another subject must
  have one of the types in `.commitlintrc.json`.
- **A line such as `Refs #482` comes in a paragraph before the co-author line.** The environment may
  add a log line of 85 characters. A body line has at most 80, and what comes after
  `Refs` is a footer, which has 100.

## A Mac build of Klippe

`klippe.yml` builds a push only on a branch under `claude/`. On another branch,
use `scripts/try-klippe.sh <commit>`.

## The check after an edit

`.github/hooks/taste.json` runs the same check as `.claude/settings.json`. It
sees files written with `create` and `edit`, and not those written from a shell.
