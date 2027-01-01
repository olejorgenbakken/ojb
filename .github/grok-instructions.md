# In Grok Build

`CLAUDE.md` holds for every agent here, also in Grok Build. This file has only
what is different. The only rule it changes is which model gets a task.

The repo owner said on 2027-01-01 that the work moves to Grok Build now.
New work starts here. A Copilot session that is already running finishes its
pull request, and starts nothing new. A Grok Build session reads issue #482
before it starts, merges or uploads.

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

The repo owner asked on 2027-01-01 for a draft of the right model, effort and
context. This table is that draft. It follows the measured rows in
`.github/copilot-instructions.md`, with each model replaced by the nearest one
Grok Build offers here. In Claude Code, `CLAUDE.md` holds. In Copilot,
`.github/copilot-instructions.md` holds.

| Task                                                     | `model`             | effort | context |
| -------------------------------------------------------- | ------------------- | ------ | ------- |
| Search, count, make pictures, follow a build             | `composer-2.5`      | —      | 200k    |
| `coordination` itself                                    | `claude-sonnet-5-6` | medium | 300k    |
| Text, small fixes, small changes to websites             | `claude-sonnet-5-6` | medium | 300k    |
| New features in the apps, SwiftUI, the database          | `claude-sonnet-5-6` | medium | 300k    |
| A hard fault, or one that Sonnet failed at twice         | `claude-opus-5-6`   | low    | 300k    |
| UI and UX: a sketch, a new page, a new look              | `gpt-6.3-astra`     | medium | 272k    |
| 3D: a new model, body, movement or scene                 | `gpt-6.3-astra`     | high   | 272k    |
| 3D: a change to what is there                            | `gpt-6.2-sol`       | high   | 272k    |
| Icons and flat drawings, as SVG                          | `gpt-6.2-sol`       | medium | 272k    |
| A game: how it plays, what is on the track, balance      | `gpt-6.3-astra`     | medium | 272k    |
| Data: food tables, open data, counting, long PDFs, scans | `gpt-6.2-sol`       | high   | 1m      |
| Scripts, builds and workflows                            | `gpt-6.2-sol`       | medium | 272k    |
| Research with sources, and the advisers not named here   | `claude-sonnet-5-6` | medium | 300k    |
| A method: suggestions, counting reps, statistics         | `claude-opus-5-6`   | medium | 300k    |
| Reading and trying a change that Claude did not write    | `claude-opus-5-6`   | medium | 300k    |
| Reading and trying a change that Claude wrote            | `gpt-6.3-astra`     | medium | 272k    |
| Security                                                 | `gpt-6.3-astra`     | medium | 272k    |
| Law, health, training and food                           | `claude-opus-5-6`   | medium | 300k    |

- **Model, effort and context are always given.** Left out, a new one gets
  those of the one that starts it. They go in `model_options`. Composer has no
  effort and no context option.
- **The effort key follows the model.** Claude takes `reasoning_effort`. GPT
  takes `reasoning`. Grok 4.7 takes `reasoning_effort`.
- **The long window is used only where the table says 1m.** Above 272k, GPT
  bills the whole request at the long-context rate. Claude has no such extra
  rate, and still stays at 300k unless the files to read do not fit.
- **A session does not change its own model.** When its task belongs to another
  row, it starts a helper if the piece is large, and else does it itself.
- **A model that is not offered** is replaced by the one in the nearest row, and
  the pull request says so. GPT-6.1 Terra and GPT-6.2 Astra are not offered
  here. Haiku 5.5 is not offered here either. GPT-6.3 Astra has no SVG score
  on the board read on 2027-01-01, so icons use GPT-6.2 Sol.
- **Included usage** covers Grok 4.7 and Composer 2.5. The others are paid from
  prepaid credit. The table prefers the measured choice over the included pool.

Why the Copilot rows were chosen is in `.claude/areas/adviser-efficiency.md`.
What a subject loads is in `.claude/areas/coordination.md`.

## The context window

Grok Build does not show a token count the way Claude Code does. The limits in
`CLAUDE.md` still hold: a conversation stays short, and `coordination` hands
over when it can no longer hold what runs. `coordination` stays on 300k, so
that reading its own conversation again does not grow with a 1m window. The
new one reads `CLAUDE.md`, this file, `.claude/areas/coordination.md`, issue
#482 and the open pull requests, and not the old conversation. Its own ID goes
at the top of #482.

## Machines

The apps need a Mac. `.cursor/environment.json` asks for macOS and Xcode 27.2.
The saved environment uses Platform, Xcode version, and Install script on its
dashboard page. The `environment.json` block there is a readout. Until Install
script is `pnpm install --frozen-lockfile`, a session runs `pnpm install` when
it starts, as `CLAUDE.md` says, and tells the repo owner to set Platform to
macOS, Xcode version to 27.2, and Install script to
`pnpm install --frozen-lockfile`. GitHub's Mac jobs use Xcode 27.3, so a green
build here is not the merge gate. The gate is still the one in `CLAUDE.md`.

watchOS is not on the machine until it is downloaded. A session that must see
an Apple Watch screen runs `xcodebuild -downloadPlatform watchOS` first. The
environment does not download it, since the runtime is several GB.

On Linux there is no Xcode. Docker does not run on the macOS machines.

When the agent sleeps, processes end. A simulator that was booted is started
again after a wake.

## The check after an edit

`.cursor/hooks.json` runs the same check as `.claude/settings.json`. It sees
files written with the edit tools, and not those written from a shell.

## Git

- **The author is the repo owner's account.** The co-author line says that an
  agent made it.
- **A pull request is rebased onto `main`**, as `CLAUDE.md` says. A subject must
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
