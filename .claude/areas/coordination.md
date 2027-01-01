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
- **`coordination` hands over to a new one** when its own conversation is long, and reads only what it needs.

## The model for each subject

The repo owner asked on 2027-01-01 for the model that is best at each subject. The table in `CLAUDE.md` sets the
model and the effort by the kind of work. This one says what the kickoff names for the subject, since no source
we found ranks the models on 3D or SwiftUI. The rows and the trial are proposed by a session, not by the repo owner.

| Subject                         | Writes | Loads                                                    | Judged by                                 |
| ------------------------------- | ------ | -------------------------------------------------------- | ----------------------------------------- |
| iPhone, Apple Watch             | Sonnet | `write-swift`, `apple-screen-check`, the file of the app | Opus, as `quality.md` says                |
| 3D: models, bones, movements    | Sonnet | `3d.md`                                                  | Opus, blind, from the picture             |
| UI and UX                       | Sonnet | `taste`, `adviser-ui.md`                                 | The repo owner, from the drawing          |
| Websites                        | Sonnet | `taste`, `modern-web-guidance`, `websites.md`            | Opus, when code is changed                |
| Words                           | Sonnet | `taste`, `adviser-writing.md`                            | `adviser-writing`                         |
| Database                        | Sonnet | `supabase`, `supabase-postgres-best-practices`           | Opus, before the migration runs           |
| Security, law, health, training | Opus   | The file of the adviser                                  | The adviser, and the repo owner if unsure |

- **The model is chosen when a session or helper starts, and not changed in it.** A change empties the cache.
- **A task with two subjects follows the hardest one.** It is split only when the parts are in different files and
  each is large, since every new session reads the rules again.
- **Searching and pictures inside a task** go to a helper on Haiku when that saves more than the helper reads.
- **Sonnet that fails twice at the same fault stops.** It writes down what it tried, and a fresh helper on Opus
  finds the cause. Sonnet makes the fix.

**Trying another model, only in Copilot.** Claude Code has only the models from Anthropic. A small task that is
to be done anyway goes to the other model in place of Sonnet, so that nothing is made twice. Opus reads it as
always. One is tried at a time, and never on security, law, health or the database.

| Try for | `model`       | Why                                                                    |
| ------- | ------------- | ---------------------------------------------------------------------- |
| iPhone  | `mai-code-2`  | A quarter of the price of Sonnet until 2027-05-17, and then half       |
| 3D      | `gpt-6.2-sol` | The price of Sonnet. GitHub recommends it for complex code, not for 3D |

Write here after each: the task, the rounds before the yes, and what it cost when that is shown. After three
tasks `coordination` asks the repo owner whether the row is changed. Cheaper with more rounds is not cheaper.

Prices and what GitHub says each model is good at were read on 2027-01-01, in
[the prices](https://docs.github.com/en/copilot/reference/copilot-billing/models-and-pricing) and
[the comparison](https://docs.github.com/en/copilot/reference/ai-models/model-comparison). For each token, Opus
costs twice as much as Sonnet, and Sonnet 20 times as much as Haiku below 100,000 tokens.

## How it works

- **The next one starts with** `CLAUDE.md`, this file, the issue "Handover between coordinators", the open pull
  requests and `list_sessions`. It does not read the old conversation.
- **A merge:** all checks green on the newest commit, a yes from somebody who did not write it, and from the adviser it
  concerns. `gh api -X PUT repos/olejorgenbakken/ojb/pulls/<n>/merge -f merge_method=merge -f sha=<commit>`.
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
  `rate_limit_info`, and not a number, it counts as above.
- **A new issue** gets its label from the one who writes it. `coordination` sets the milestone, which is Later until the
  repo owner chooses something else.
- **A pull request closes its issue** with a `Closes #n` for each number, since "Closes #1 and #2" closes only the first. When
  something is left, the title and the text are cut to that. Before the repo owner is asked to choose among issues, each
  of them is held against the code: on 2026-12-30 three were offered that were already done.
- **Archiving:** each time a task says it is finished, and when a turn ends, the finished ones are archived: the change is
  in `main` or the answer is given, `unpushed_work` in `get_session` is false, and the links to its artifacts are here.
  One that the repo owner has yet to answer or see is written in the issue. An artifact is kept when its session is archived.

Its session is named at the top of the issue "Handover between coordinators", so that a handover changes no file.
