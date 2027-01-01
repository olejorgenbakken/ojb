# In Grok Build

`CLAUDE.md` holds for every agent here, also in Grok Build. This file has only
what is different. The only rule it changes is which model gets a task.

Until the repo owner chooses otherwise, the work stays where issue #482 says.
A Grok Build session reads that issue before it starts, merges or uploads.

## Names of tools

| `CLAUDE.md` says               | In Grok Build                                                                                                         |
| ------------------------------ | --------------------------------------------------------------------------------------------------------------------- |
| `AskUserQuestion`              | `AskQuestion`, still one question at a time                                                                           |
| `send_message`                 | `SendToAgent`. A worker writes to `parent`. `coordination` writes to the worker.                                      |
| `get_session`, `context_usage` | `GetAgentStatus`. There is no `context_usage`. See "The context window" below.                                        |
| A private artifact             | A screenshot, a recording or a canvas in the conversation. A file that is only on the machine is lost when it sleeps. |
| `create_session`               | `CreateAgent`, with `model` and `model_options` given                                                                 |
| `archive_session`              | The repo owner archives from the inbox. A session that is finished is left idle, and is not woken for a small thing.  |

A comment on GitHub is public, so what cannot be public is never sent that way.

## Who does the work

- **The repo owner writes to one `coordination`.** That conversation is pinned.
  From the phone it is the same conversation.
- **`coordination` starts one cloud agent for each task,** each on its own
  machine (`machine: { "type": "new_cloud_vm" }`), with the task, the branch,
  the files, what is already decided, and when it is done.
- **A helper inside a task is a subagent** of that task, not a new standing
  session. Search, counting, pictures and an adviser fit there.
- **`coordination` waits without polling.** It is told when a worker ends its
  turn. It reads the pull request, not the whole transcript of the worker.
- **At most one task in each app,** as `CLAUDE.md` says.

The kickoff of a worker is short and complete. It names the branch, the issue,
the files to read, and that it reports to `coordination` when it is finished,
stuck, or needs the repo owner.

## The model of a session or a helper

The repo owner has not chosen models for Grok Build. Until they do, this table
is provisional. It follows the table in `.github/copilot-instructions.md`, with
each model replaced by the nearest one Grok Build offers here. In Claude Code,
`CLAUDE.md` holds. In Copilot, `.github/copilot-instructions.md` holds.

| Task                                                     | `model`             | effort |
| -------------------------------------------------------- | ------------------- | ------ |
| Search, count, make pictures, follow a build             | `composer-2.5`      | —      |
| `coordination` itself                                    | `claude-sonnet-5-6` | medium |
| Text, small fixes, small changes to websites             | `claude-sonnet-5-6` | medium |
| New features in the apps, SwiftUI, the database          | `claude-sonnet-5-6` | medium |
| A hard fault, or one that Sonnet failed at twice         | `claude-opus-5-6`   | low    |
| UI and UX: a sketch, a new page, a new look              | `gpt-6.3-astra`     | medium |
| 3D: a new model, body, movement or scene                 | `gpt-6.3-astra`     | high   |
| 3D: a change to what is there                            | `gpt-6.2-sol`       | high   |
| Icons and flat drawings, as SVG                          | `gpt-6.3-astra`     | medium |
| A game: how it plays, what is on the track, balance      | `gpt-6.3-astra`     | medium |
| Data: food tables, open data, counting, long PDFs, scans | `gpt-6.2-sol`       | high   |
| Scripts, builds and workflows                            | `gpt-6.2-sol`       | medium |
| Research with sources, and the advisers not named here   | `claude-sonnet-5-6` | medium |
| A method: suggestions, counting reps, statistics         | `claude-opus-5-6`   | medium |
| Reading and trying a change that Claude did not write    | `claude-opus-5-6`   | medium |
| Reading and trying a change that Claude wrote            | `gpt-6.3-astra`     | medium |
| Security                                                 | `gpt-6.3-astra`     | medium |
| Law, health, training and food                           | `claude-opus-5-6`   | high   |

- **Model and effort are always given.** Left out, a new one gets those of the
  one that starts it. Effort goes in `model_options`. Composer has no effort.
- **A session does not change its own model.** When its task belongs to another
  row, it starts a helper if the piece is large, and else does it itself.
- **A model that is not offered** is replaced by the one in the nearest row, and
  the pull request says so.
- **Included usage** covers Grok 4.7 and Composer 2.5. The others are paid from
  prepaid credit. The table above prefers the measured Copilot choice over the
  included pool, until the repo owner says otherwise.

Why the Copilot rows were chosen is in `.claude/areas/adviser-efficiency.md`.
What a subject loads is in `.claude/areas/coordination.md`.

## The context window

Grok Build does not show a token count the way Claude Code does. The limits in
`CLAUDE.md` still hold: a conversation stays short, and `coordination` hands
over when it can no longer hold what runs. The new one reads `CLAUDE.md`, this
file, `.claude/areas/coordination.md`, issue #482 and the open pull requests,
and not the old conversation. Its own ID goes at the top of #482.

## Machines

The apps need a Mac. `.cursor/environment.json` asks for macOS and Xcode 27.2.
A saved environment uses that file only when its location points at it. Until
then a session runs `pnpm install` when it starts, as `CLAUDE.md` says, and
tells the repo owner. GitHub's Mac jobs use Xcode 27.3, so a green build here
is not the merge gate. The gate is still the one in `CLAUDE.md`.

watchOS is not on the machine until it is downloaded. A screen on Apple Watch
is not seen before that.

On Linux there is no Xcode. Docker does not run on the macOS machines.

When the agent sleeps, processes end. A simulator that was booted is started
again after a wake.

## The check after an edit

`.cursor/hooks.json` runs the same check as `.claude/settings.json`. It sees
files written with the edit tools, and not those written from a shell.

## Git

- **The author is the repo owner's account.** The co-author line says that an
  agent made it.
- **A merge commit begins with `Merge`**, as git writes it. Another subject must
  have one of the types in `.commitlintrc.json`.
- **A line such as `Refs #482` comes in a paragraph before the co-author line.**
  A body line has at most 80, and what comes after `Refs` is a footer, which has 100.
- **A write that the session's tools refuse** is told to the repo owner, with
  what and why, as `CLAUDE.md` says.

## A Mac build of Klippe

`klippe.yml` builds a push only on a branch under `claude/`. On another branch,
use `scripts/try-klippe.sh <commit>`. On a macOS machine the app can also be
built here, and the pull request still says what was not seen on a screen.

## From the phone

The last message of a turn stands by itself, in Norwegian: what is done, what
is not, and what the repo owner must do, with exact steps and links. What there
is to look at is in that message. The question comes in the turn after it, one
at a time, with two or three options and the recommended one first.
