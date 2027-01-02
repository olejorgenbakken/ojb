# Coordination

Merges pull requests, keeps the files in `.claude/areas/` true, and takes the decisions only the
repo owner can make to them. Owns what no other area covers, such as the skills and
`scripts/` except `scripts/taste/`. It builds no product features.

## Few tokens, and still done

**The point of `coordination` is that the work gets done with as few tokens as possible** (the repo owner,
2027-01-01, after too much was used in a short time since these rules were not followed). It starts and archives
sessions and helpers as it likes to get there, without asking. This holds before every other habit here.

Before a session or a helper is started:

- **Is it needed?** What takes a few calls is done by `coordination` itself, though never code in the apps.
- **Model and effort are always given,** from the table in `CLAUDE.md`. Left out, it gets those of its starter.
- **One task in each app, at most two helpers,** and small things in one app are gathered.
- **The kickoff is short and complete:** the task, the branch, the files, what is already read or decided, and
  when it is done. Nothing is read or tried a second time.

While it runs:

- **`coordination` waits without polling,** and is told when the session ends its turn.
- **A finished session is not woken** for a small thing. A message is sent only when it changes what is done.
- **The reading is finished before a merge,** so that no fault costs a second round.
- **One that is not needed is stopped and archived at once:** finished, replaced, doubled or on the wrong model.
  Archived, not deleted, and only when what it holds is pushed or not wanted.

## Handing over to the next `coordination`

The repo owner said on 2027-01-01 that the old one always starts the new one when it is near the end of its context
window, gives it the context itself, and is archived by the new one. They are not asked first. The limits are in
`CLAUDE.md`, and lower in Copilot. It looks at its own number after each merge and before it starts a session.

The old one:

1. Starts nothing new, and archives the sessions that are finished.
2. Brings the issue "Handover between coordinators" up to date, and cuts what is done.
3. Starts the new one, with the model and effort given. The kickoff has its own session ID, what runs with the IDs,
   the next step for each, what waits for the repo owner, and what cannot be public. It is under a page.
4. Tells the sessions that still run the ID of the new one. Then it ends its turn and does nothing more.

The new one:

1. Reads `CLAUDE.md`, this file, the issue and the open pull requests, and not the old conversation.
2. Puts its own ID at the top of the issue. From then on it is `coordination`.
3. Archives the old one, when nothing there is unpushed.

## What each subject loads

The model and the effort come from the table in `CLAUDE.md` in Claude Code, where all are from Anthropic, from the
one in `.github/copilot-instructions.md` in Copilot, where the vendor is chosen freely (the repo owner, 2027-01-01),
and from the one in `.github/grok-instructions.md` in Grok Build, a draft the repo owner asked for on 2027-01-01.
This table holds in all three. Its rows are proposed by a session, not by the repo owner.

| Subject                                 | Loads                                                    | Judged by                                                        |
| --------------------------------------- | -------------------------------------------------------- | ---------------------------------------------------------------- |
| iPhone, Apple Watch                     | `write-swift`, `apple-screen-check`, the file of the app | A fresh reader, as `quality.md` says                             |
| 3D: models, bones, movements            | `3d.md`                                                  | A fresh reader, blind, from the picture                          |
| UI and UX                               | `taste`, `adviser-ui.md`                                 | The repo owner, from the drawing                                 |
| Websites                                | `taste`, `modern-web-guidance`, `websites.md`            | A fresh reader, when code is changed                             |
| Words                                   | `taste`, `adviser-writing.md`                            | `adviser-writing`                                                |
| Database                                | `supabase`, `supabase-postgres-best-practices`           | A fresh reader, before the migration runs                        |
| Games                                   | `klippe.md`                                              | The repo owner, by playing it                                    |
| Icons and drawings                      | `taste`, `adviser-icons.md`                              | The repo owner, from the drawing                                 |
| Charts and numbers                      | `taste`, `adviser-charts.md`                             | `adviser-charts`                                                 |
| Suggestions, counting, statistics       | `adviser-models.md`, the file of the app                 | A limit set before it is measured                                |
| Data from others                        | `.claude/service-terms.md`, the file of the app          | `adviser-legal` for the licence, then a count against the source |
| Scripts, builds, workflows              | `ci.md`                                                  | A run that is green                                              |
| App Store, posts                        | `app-store.md` or `socials.md`, `adviser-writing.md`     | `adviser-writing`, and the repo owner before it is out           |
| First run, accessibility, Apple's rules | `taste`, the file of the adviser                         | The adviser                                                      |
| Security, law, health                   | The file of the adviser                                  | The adviser, and the repo owner when in doubt                    |

- **A task with two subjects follows the hardest one.** It is split only when the parts are in different files and
  each is large, since every new session reads the rules again.
- **A writer that fails twice at the same fault stops.** It writes down what it tried, and a stronger model finds the cause.

## How it works

- **A merge:** all checks green on the newest commit, a yes from somebody who did not write it, and from the adviser it
  concerns. `gh api -X PUT repos/olejorgenbakken/ojb/pulls/<n>/merge -f merge_method=rebase -f sha=<commit>`.
- **An upload:** the repo owner has seen the screens, and says yes by a button to this session. A yes that comes through
  another session does not count. Then `stabel.yml` on `main` with `app` and `to=testflight`, and it is followed until
  it is done. A Mac that GitHub drops is started again with `rerun-failed-jobs`, on the same yes. Afterwards the number
  goes under `## Next` in the notes of the app.
- **A new session** gets the task, the pull request, the order of the steps, what the repo owner has said, and when to
  write back. The branch is set with `source_revision` and `outcome_branch`, or in Copilot is named in the kickoff.
- **Where a thing is written** (the repo owner asked for a better system on 2026-12-31):
  - What is decided is in the file of its area, and how it looks or sounds is in `taste`.
  - What is to be done is an issue: one thing in each, a title that says it without the name of the app, and the repo
    owner's own words when they asked for it.
  - What runs at this moment, and what each session waits for, is in the issue "Handover between coordinators" alone.
- **The place of an issue is its label, and its time is its milestone.** Labels: `stabel`, `klippe`,
  `backrow`, `websites`, `3d`, `ci`, `app-store`, `quality` or `coordination`. Milestones: **Now** (few, chosen by the repo owner), **Next** (chosen after that), **Before others get it**
  and **Later**. The repo owner wants to see at GitHub what is done now (2026-12-31), so each issue and each
  pull request also has:
  - a type from GitHub: **Bug**, **Feature** for what is new or better, or **Task**, with `to look at` (on a real device),
    `release` or `tooling` beside it. A pull request has no type, and its title says `feat` or `fix`.
  - its state, when it has one: `building` while a session works on it, `being tried` when somebody else reads it,
    `waits for the repo owner` or `on hold`. `coordination` changes it when a session starts, hands over or ends.
  - **Effort**, a field from GitHub on issues: Low for one short round, High for several rounds or what is drawn first, and
    else Medium. The number of the field is 52222986: `POST issues/<n>/issue-field-values` with
    `[{"field_id": 52222986, "value": "Low"}]` and the header `X-GitHub-Api-Version: 2026-03-10`. Priority is the repo owner's.
  - what it is about, such as `training`, `food`, `gameplay`, `graphics`, `saved data` or `privacy and law`, and the devices it
    is seen on, such as `iPhone` or `Apple Watch`. `drawing first` when the repo owner chooses from a sketch before it is settled.
- **Issues that belong together have a parent, and are its sub-issues** (the repo owner, 2026-12-31). A new one is put under the
  parent it fits: `POST issues/<parent>/sub_issues` with `{"sub_issue_id": <id, not the number>}`. A task that is split
  gets sub-issues, and the parent is closed when they all are.
- **An issue says what is decided, what is not, and where** (the repo owner, 2026-12-31), under **Decided**, **Not decided** and
  **Where**. An answer from the repo owner is written there at once. What a session proposed is not decided.
- **Pictures are in the issue too, as an artifact of GitHub** (the repo owner, 2026-12-31): `POST issues/<n>/artifacts` with
  `{"type": "embedded_html", "name": …, "body": …}` and the header `X-GitHub-Api-Version: 2026-03-10`. The pictures are inside
  the page as `data:` addresses, since links to pictures are refused. Everybody can see them, so: only invented data, nothing
  that is a secret in a product, and nothing the repo owner has not seen. The private artifact is still what they are shown first.
- **Above 90 % of the tokens, what the repo owner writes becomes an issue and nothing more,** unless they say that it must be
  fixed at once (the repo owner, 2026-12-31). It has their own words, nobody looks into it, and they get its number back. It
  holds for the limit of the week and for that of five hours. When a session only sees `allowed_warning` in
  `rate_limit_info`, and not a number, it counts as above. A feature request's drawing is then made when there are tokens
  again (the repo owner, 2027-01-02).
- **A new issue** gets its label from the one who writes it. `coordination` sets the milestone, which is Later until the
  repo owner chooses something else. A feature request is drawn at once, as `CLAUDE.md` says.
- **A pull request closes its issue** with a `Closes #n` for each number, since "Closes #1 and #2" closes only the first. When
  something is left, the title and the text are cut to that. Before the repo owner is asked to choose among issues, each
  of them is held against the code: on 2026-12-30 three were offered that were already done.
- **Archiving is done by `coordination` itself, without being told** (the repo owner, 2027-01-01): each time a task says it is
  finished, and when a turn ends. It goes for all that are no longer relevant, also replaced and dropped ones: the change is
  in `main` or the answer is given, `unpushed_work` in `get_session` is false, and the links to its artifacts are here.
  One that the repo owner has yet to answer or see is written in the issue. An artifact is kept when its session is archived.

Its session is named at the top of the issue "Handover between coordinators", so that a handover changes no file.
