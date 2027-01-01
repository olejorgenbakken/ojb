# In GitHub Copilot

`CLAUDE.md` holds for every agent here, also in Copilot. This file has only what
is different. No rule is changed by it.

## Names of tools

| `CLAUDE.md` says               | In Copilot                                                                                                         |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------ |
| `AskUserQuestion`              | `ask_user`, still one question at a time                                                                           |
| `send_message`                 | `send_session_message`, when the session has it. Otherwise a comment on the issue or pull request that it is about |
| `get_session`, `context_usage` | Not in every session. Without them a session cannot see how many tokens it has used                                |
| A private artifact             | Not in every session. Without it, ask `coordination` how the repo owner is to see it                               |

A comment is public, so what cannot be public is never sent that way.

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
