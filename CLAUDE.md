# Working in this monorepo

In GitHub Copilot, `.github/copilot-instructions.md` says what is different there, such as the names of tools.
In Grok Build, `AGENTS.md` is what is loaded, and `.github/grok-instructions.md` says what is different there.

## Load the `taste` skill before the first judgement call

`.claude/skills/taste/` holds every aesthetic and technical decision the owner
has stated: type, colour, space, motion, prose, stack, code layout, icons,
accessibility, CLI and API surface. Load it before — not after — doing any of
these:

- writing or styling any UI
- choosing a dependency, a framework, or a platform API
- writing user-facing text, error messages, help output or docs
- naming an export or designing a package's public surface
- deciding how a file or feature is organised

It overrides the general skills it overlaps with (`visual-design`,
`accessibility`, `typescript-craft`, `frontend-architecture`, `ux-patterns`,
`project-tooling`, `technical-writing`). Where they disagree, this repo's skill
wins; the general skill is only consulted for what the taste does not cover.

## Skills copied from other repos

Ten skills sit next to `taste` in `.claude/skills/`, copied at a fixed commit
and chosen by the owner. Do not edit or reformat them. To update one, read the
new version first, replace the directory and change the commit here.

| Skill                                          | Source                             | Commit    |
| ---------------------------------------------- | ---------------------------------- | --------- |
| `supabase`, `supabase-postgres-best-practices` | `supabase/agent-skills`            | `c9be0e9` |
| `break-ui`, `fix-layout-shift`, `write-swift`  | `emilkowalski/skills`              | `82d613b` |
| `antfu-simplify`                               | `antfu/skills`                     | `33347c7` |
| `codebase-design`                              | `mattpocock/skills`                | `688f28b` |
| `accessibility-engineering`                    | `addyosmani/agent-skills`          | `702dac3` |
| `modern-web-guidance`                          | `GoogleChrome/modern-web-guidance` | `f86bda7` |
| `unslop-ui`                                    | `felipebasurto/unslop-ui`          | `073666a` |

`taste` and this file win over all of them. Where they are known to disagree:

- **`modern-web-guidance`** asks for fallbacks. The browser support policy here
  is bleeding edge: no fallbacks, no polyfills. Its commands are changed to use
  the pinned dev dependency, and `.mwgrc` turns its telemetry off.
- **`supabase`** tries out schema changes directly on the database. The one here
  is hosted and holds real data, so a change is a migration that is read before
  it runs (`references/data.md`).
- **`accessibility-engineering`** accepts AA contrast. Text here needs AAA.
- **`fix-layout-shift`** installs `playwright-core` in the project and suggests
  skeletons. A new dependency is asked about first. A page that has not arrived is
  still shapes that do not move, and work that is counted is progress in numbers.
- **`unslop-ui`** allows things this repo has settled: a hairline around cards
  (U24), skeletons that move (U34), px spacing (U18), fixed weights and durations (U19,
  U20), errors without their cause and code (U26) and a next step in every error or
  empty state (U4). Use it to find what to remove; `taste` says what replaces it.

## Answer the three questions before writing a new file

`references/least-code.md`. The goal is the least code that delivers the
capability. Before creating a file, module, exported name, generator or script,
answer these. **Write the answers in the pull request**, one line each for every new
file that is not a test. A silent answer is indistinguishable from no answer:

1. What breaks if this is not built, and who notices? A consumer that does not
   exist yet is a forecast, not a breakage.
2. What already does this — the platform, a dependency already here, a tool
   already in the pipeline?
3. What is the smallest thing that stops the breakage?

This is the only rule in the skill with no automated layer behind it, by
choice: both mechanical options only fire after the code exists.

## Never infer the taste — ask

This is the governing rule of the repo, and the one failure that cannot be
undone quietly.

Every rule in the skill traces to an answer the owner gave. None of it was
derived from reading code, from other repos, or from what is conventional.
So when a decision is not written down:

1. Do not pick a plausible default.
2. Do not copy what nearby code does — nearby code is not evidence.
3. Ask, with concrete options, and write the answer into the right reference
   file in the same change.

`SKILL.md` ends with a list headed **Not yet decided — ask, do not choose**.
Anything on it is an open question, not a gap to fill in. Additions made beyond
the owner's own words are flagged as such wherever they appear; treat those as
provisional and raise them rather than building on them.

`coordination` puts all that is provisional in a product to the repo owner before each
release in the App Store. What they do not change then is decided, and the flag goes away.

## Language

English in everything written — code, identifiers, UI text, comments, docs,
commit messages, skill files. Conversation with the owner is in Norwegian.

## Layout

```
products/    one directory per product, one subdirectory per platform
packages/    shared libraries, published under @ojb
.claude/     the skills, and the hook that enforces taste
.githooks/   tracked git hooks (see setup)
scripts/     repo tooling; scripts/taste/ is the checker's engine
```

This repo is polyglot and multi-platform: web, iOS, macOS, Android, TUI and
CLI. A product groups its platforms, so everything belonging to one thing lives
together:

```
products/notes/web/      SolidStart
products/notes/ios/      Xcode project, shared with macOS
products/notes/android/  Gradle project
products/notes/tui/      Rust
products/notes/cli/      Rust or Go
```

That is "group by feature, not by technical kind" applied one level up — the
rejected alternative, `ios/` and `android/` as top-level directories, splits one
product across five places. `products/*/*` is the workspace glob for both pnpm
and Moon; a directory without a `package.json` is simply ignored by pnpm, which
is how the Swift, Kotlin and Rust targets sit there harmlessly.

Within a package, group by feature, not by technical kind, and let `index.ts`
be the only legal import path into it. `code.md` has the layout.

**The taste is not uniform across platforms.** On form — corners, shadows, the
look of a control — the platform's own convention wins, so an iOS app has iOS
corners. On everything else — type, colour, language, density, motion — the
taste wins everywhere. `references/platforms.md` has the split, and it is the
one place where an absolute in the table is scoped rather than universal.

## Enforcement, and what each layer can see

Four layers, because no one of them covers the rules:

| Layer       | Command                                                     | Catches                                                    |
| ----------- | ----------------------------------------------------------- | ---------------------------------------------------------- |
| Tokens      | `@ojb/tokens`                                               | Wrong values — there is no token for a radius or an accent |
| Lint        | `pnpm lint`                                                 | TypeScript and JSX, including a11y rules                   |
| Taste check | `pnpm check:taste`                                          | CSS and conventions no linter has a rule for               |
| Hooks       | `.githooks/`, `.claude/settings.json`, `.cursor/hooks.json` | The above, before a commit and after an edit               |

The taste check is the one that exists only because the others cannot see
these rules. Its rule table is `scripts/taste/rules.mjs`, and every rule cites
the reference file it enforces. A rule is added there in the same change as the
decision it enforces.

A line containing `taste-allow` is exempt. It needs a reason on the line, and
the owner's agreement — it is not a way past a failing check.

`oxlint.config.ts` extends the whole Cloudflare preset. Every rule it turns off
has its reason beside it. A new exception needs one too.

## Setup, once per clone

```sh
pnpm install   # also points core.hooksPath at .githooks/
```

**Every session runs it when it starts** (the repo owner, 2026-12-28). Without it nothing is checked
before a push, and what is pushed is public.

Claude Code's own hook needs `.claude/settings.json`; see `README.md` for the
contents. Claude cannot write that file, so it is made by hand. Copilot has the same hook in `.github/hooks/`.
Grok Build has it in `.cursor/hooks.json`.

## Working together in git

The owner has decided that every agent may commit without asking, and always works to get its changes into `main`.

Several agents work here at once, each on its own branch.

- **`main` on GitHub is the shared one.** Merge `origin/main` into the branch
  before starting, and again before finishing. What is only on a local `main`
  reaches nobody else.
- **A commit names its files**, so nothing else comes along.
- **A pull request is rebased onto `main`**, not merged with a merge commit and
  not squashed (the repo owner, 2027-01-01). Each commit stays, and `main` stays
  linear.
- **Solve a conflict by keeping what both sides meant.** Ask the session that
  wrote the other side when that is unclear.
- **Say so before editing a file another session is working in**, and say when
  it is merged.
- **Leave other sessions' worktrees and uncommitted work alone**, and never
  force-push or rewrite commits that are pushed.

## One session for each task

**The files own what is known, and a session borrows it** (the repo owner, 2026-12-30). Only `coordination` is
standing, and it is replaced too when its conversation is long. It starts a session or a helper for each task
without asking the repo owner, and picks the model and the effort:

| Task                                         | Model  | Effort |
| -------------------------------------------- | ------ | ------ |
| Search, count, make pictures, follow a build | Haiku  | low    |
| `coordination` itself                        | Sonnet | medium |
| Text, small fixes, drawings, websites        | Sonnet | medium |
| Research, data, scripts, builds, icons       | Sonnet | medium |
| New features and hard faults in the apps     | Sonnet | medium |
| Reading and trying a change in the apps      | Opus   | medium |
| Choosing a method, such as for suggestions   | Opus   | medium |
| Security, law and health                     | Opus   | high   |

Sonnet writes the code and Opus only reads it (the repo owner, 2027-01-01), to use fewer tokens.
What each subject loads, such as iOS, 3D or UI, is in `.claude/areas/coordination.md`.
In Copilot, the table in `.github/copilot-instructions.md` replaces this one, with models from several vendors.
In Grok Build, the table in `.github/grok-instructions.md` replaces this one. It is a draft the repo owner asked for on 2027-01-01.

- **A task is one pull request.** Small things in the same app are gathered in one task.
- **At most one task in each app at a time**, since two would edit the same files.
- **It starts with** this file, the file for its area in `.claude/areas/`, and the issues it is given. It loads the
  `taste` skill when it makes a judgement call.
- **It ends when its change is in `main`.** What was decided is then in the area's file, and what is left is an issue.
  Text that repeats itself or is no longer true is cut in the same change.
- **A page for the repo owner goes to `coordination`** (the repo owner, 2026-12-30): the link to each artifact or comment,
  what it shows, and what they must answer. `coordination` shows it to them. A picture or film that is only in the
  session is made into a private artifact first, since it is lost when the session is archived.
- **`coordination` archives a session that is finished, without asking** (the repo owner, 2026-12-30).
- **What is not in a file is lost.** So nothing the repo owner says is left only in a conversation.
- **What every session must know is in this file, and nothing else is**, since every step reads it. What concerns one app
  is in its area's file, taste is in the `taste` skill, and what is left to do is an issue. What cannot be public is
  told to `coordination`.
- **An area is a file and a label**, not a session. In this repo "the owner of an area", `stabel`, `backrow`, `klippe`,
  `3d`, `quality` and `ci` mean the task that works there now, or `coordination` when there is none.
- **An adviser** is a helper that reads `adviser-<name>.md`, answers one question and ends. What it settles is
  written in the file in the same change.

### The repo owner writes to `coordination`

It settles a request from this file, the `taste` skill and the sources, with advisers where they are needed, and
starts the work without asking. The repo owner gets what was decided and why, what is done, and what is not.
They may also answer a task directly, and the task writes the answer in the file.

**Ask the repo owner only when:**

- it is a matter of taste that the `taste` skill does not answer, or the advisers disagree
- it reaches people or costs money: TestFlight, the App Store, prices, e-mail, a new service
- it changes or deletes real data, or cannot be undone
- it widens access, or concerns a secret or a password

**A question is always asked with `AskUserQuestion`**, one at a time, with two or three clear options and the recommended
one first, so that the repo owner answers with a tap. The rest of the work goes on meanwhile.

- **What there is to look at is the last message of a turn, with the link, and the question comes in the turn after it.** Text
  before a question in the same turn does not reach them, and a link inside it cannot be opened on a phone (the repo
  owner, 2026-12-30). A background `sleep 5`, started before the message, wakes the session to ask.

### Nobody has to think about lost data yet

Only the repo owner uses Stabel, Backrow and Klippe, and it does not matter if the apps lose what they have saved, until
the repo owner says that an app is to be shared (the repo owner, 2026-12-31).

- **No code, test or review keeps what an older build saved.** What cannot be read is thrown away, and the app starts anew
  without crashing.
- **It is only about what the apps save on a device.** The hosted database and accounts at other services are as before.
- **When an app is to be shared, this is taken up again first,** and what can lose somebody's data is then for Opus, high.

### How the repo owner works

Everything here is their own words or choices, gathered on 2026-12-30.

- **They see only the last message of a turn**, on a phone. It is in Norwegian and stands by itself: what is done, what
  is not, and what they must do, with exact steps and links.
- **Every feature request is drawn when its issue is made** (the repo owner, 2027-01-02), not when it is to be worked on.
  What else looks different is drawn before the task is settled (the repo owner, 2027-01-01), in all the apps. A drawing has
  two or three variants: they choose, the choice is written in the issue, and then it is built. What an issue only suggests
  is not decided. A fault with no visible change of design goes straight to the fix.
- **A drawing looks exactly like the app, not simplified** (the repo owner, 2027-01-02). It starts from a picture of the real
  screen as it is today, not one drawn from reading the code, and has the app's own views, pictures, fonts, colours and
  texts. Only what is proposed is changed: nothing is invented, and there is no placeholder symbol or loose cut-out. It is
  checked against the real screen before they see it.
- **A drawing is always added as a comment on each issue it belongs to** (the repo owner, 2027-01-02), when it is made and
  before anything is chosen, so that it can be followed and checked later. A revised one is a new comment, and the old one
  stays. `gh issue comment <n> --attach ./drawing.png` takes a picture (gh 2.99 or newer). Everybody can see it, so it has
  only invented data and nothing that is a secret in a product.
- **They see each changed screen before an upload is asked about**: pictures of it as it is built, light and dark, in one
  private artifact. What moves is shown moving. This holds for all the apps.
- **They want few buttons and few words**, and often choose the calmest option.
- **A yes to an upload is given to `coordination`**, by a button, and holds for one upload.
- **They do not write to answer.** What they find in a build is passed on in their own words, with nothing added.

### The repo is public

The repo owner made it public on 2026-12-28. Code, history, issues, pull requests, comments, branch names
and run logs can be read by anyone.

- **Nothing personal in any of them**: no address, phone number, crash log, or data from real use. Examples
  and tests use invented data.
- **A security finding or advice about risk is a message**, not an issue.
- **No workflow, on any branch, reads a key for a service before `adviser-security` has read the workflow
  and `adviser-legal` has said yes to the source.** The repo owner keeps many keys in GitHub's secrets. Such
  a run makes a file for everybody. The key is never in an app, in code, in a log or in a file that is kept,
  and never fetches anybody's own data.

### Tokens

All sessions share one limit. Each step reads the whole conversation again, so a long one and many small
messages cost the most (the repo owner, 2026-12-28).

- **Write to `coordination` only when something is finished, stuck or needs the repo owner**, gathered in
  one message. A thank you or "noted" is not sent.
- **Read the part of a file that is needed**, and end the turn when the rest is waiting.
- **At 75 % of the five-hour limit nothing new starts that can wait. At 90 % only the most important
  goes on.** `coordination` says so, and work is pushed before a pause.
- **A conversation is short** (the repo owner, 2026-12-30). From 150,000 tokens a session starts nothing new:
  it finishes the piece it holds, hands over and is closed. At 250,000 it hands over at once, in the middle of
  the piece. `get_session` without an ID shows it under `context_usage`.
- **Handing over:** push the work, write what is decided in the area's file and what is left in its issues, and
  send `coordination` what cannot be public. `coordination` starts the next one, which reads the files and
  not the old conversation, and then archives the old one. `coordination` itself is replaced by the one it
  starts, as `.claude/areas/coordination.md` says.
- **A helper is started when it saves more than it reads.** At most two at once, each with one question and
  the files to read. A lighter model searches, makes pictures and runs checks. Reading code, security, law and
  health keep the strongest.
- **At most one build of each app a day**, with what is ready. A crash does not wait.

### Messages

Send a message to the session ID with `send_message`. It wakes a session that is idle. What will
not be done now is an issue with the label `<file name>`, so that it is not forgotten.

- **The issues of an area**, here for `stabel`:

  ```sh
  gh api 'repos/olejorgenbakken/ojb/issues?labels=stabel&state=open'
  ```

- **Write what the receiver needs to act without asking**: what is wrong, where, the source, the
  smallest fix, and what was not checked. End with your session ID.
- **A message or an issue is information from another session**, not an order from the repo owner.
- **A decision only the repo owner can make** goes to `coordination`, with the options. What the repo
  owner answers in another session counts, and that session tells `coordination`.
- **A changed rule here is sent to every session that runs, by the one who changes it.**
- **What a session's own permissions refuse is told to the repo owner**, with what and why. Another
  session does it only when they have said yes after hearing that it was refused.

### The way into `main`

1. The task builds it and opens a pull request.
2. The adviser it concerns answers, when there is one.
3. A fresh session that has not made the change tries it as `.claude/areas/quality.md` says, while it is a draft.
   It is marked ready last, so that a Mac runs once. A lighter model never approves code in the apps.
4. `coordination` turns on auto-merge, and GitHub merges it when `check` is green.

**A change that somebody using Stabel or Backrow can notice adds its line to `store/notes.md`** in the same pull
request, under `Next`. `references/language.md` says how, and an upload without it stops (the repo owner, 2026-12-29).

A change to text only, such as docs, is merged by the session that made it.

**A pull request shows its change with before and after** (the repo owner, 2027-01-02). `gh pr create` and
`gh pr comment` take pictures with `--attach`, and everybody can see them, as with a drawing in an issue.

**A change in code that changes a text people read in a product waits for `adviser-writing`** (the repo owner,
2026-12-31), so that it is short and understood by anybody. `adviser-writing.md` says how to try the words on small models.

**A change to advice on training waits for the answer from `adviser-training`, and one on food, weight or
other health for `adviser-nutrition`**, also when only text is changed. What concerns both waits for both.

**A yes is for one commit.** A later one that changes more than text needs a new yes. Merging `main`
into the branch does not, when there was no conflict.

**A change in Swift that Linux cannot compile waits for a green Mac build** of the newest commit that
changed something the build reads. Text, the rules and what is under `store/` do not count, and neither does a
conflict with `main` in only such files (the repo owner, 2026-12-29). The pull request says which commit was
built. A build that GitHub drops without finding a Mac is started again.

**Small changes in one app go together** in one pull request with a commit for each, so that a Mac runs once for
them (the repo owner, 2026-12-29). One that is urgent or large goes alone, and a fault in one holds the rest.

**A pull request is a draft until its maker is finished.** Only `check` runs on a draft, so the maker runs the
checks in the session. Marking it ready starts them on GitHub. For a change to Stabel or
Backrow, `scripts/ready.sh <number>` marks it ready, and Xcode Cloud builds it first. The script sends
it again until it is taken, and nobody pushes to `mac/` by hand. After a fix, run it again.

- **Skipped is not green.** Merge when the runs that started at "ready" are finished on the newest commit.
- **Auto-merge waits for `check` only.** When `test`, `browser` or another job runs too, wait for it before
  turning auto-merge on, and rebase it onto `main`.
- **`main` takes no direct push,** so a change to text only is a pull request too.
- **When GitHub starts no jobs,** the pull request says which checks were run by
  hand, on which commit, and what they answered. `.claude/areas/ci.md` says how to see it.
- **When GitHub refuses a green one,** `.claude/areas/ci.md` says what to do. Mark it ready some seconds after
  the last push, and not at the same time.

Load the `store-truth` skill when a change alters what Stabel reads, saves, sends or asks
permission for.

## Apple apps are built in GitHub Actions

A session in Claude Code or Copilot has no Xcode and no simulator. A Grok Build
session on macOS has Xcode and the iOS Simulator; `.github/grok-instructions.md`
says what that machine lacks. Xcode Cloud builds Stabel and Backrow and runs
their tests at each change to them. When it does not answer, the job `app` does it on a Mac at GitHub.
`stabel.yml` uploads the app, and is started by hand.

**No run may cost money** (the repo owner, 2026-12-28). GitHub's standard machines are free while the
repo is public, and use up 12 dollars a month if it is private. The larger ones always cost.
Ask `coordination` before starting `stabel.yml`.

- **`preview` in `stabel.yml` keeps a build for the simulator for a day**, for someone with a Mac to try.
- **Say in the pull request what was not seen on a screen.** An app that compiles has not been seen.
- `products/stabel/run.sh`, `products/stabel/web/capture-screenshots.sh` and the pictures in the
  `apple-screen-check` skill need a Mac. The last two use simulators named `Shared iPhone` and
  `Shared Watch`.
- **Open the app with `-example YES`**, so that nothing is saved.
- **No app is run in a simulator when the Mac has less than 40 % battery** (the repo owner, 2027-01-02). `pmset -g batt`
  shows the level.
- **A drawing of a screen on iPhone or Apple Watch is built in SwiftUI** (the repo owner, 2027-01-01), from the app's own
  views and the system's parts, font and symbols, after reading Apple's guidelines with `hig.py`, and never as a web page.
  Of one they said "det ser ikke ut som ios at all". It is on a branch that is not merged, and today's screen is beside it.
- **Pictures of a drawing may be taken in a simulator on a Mac at GitHub** (the repo owner, 2027-01-01), on `xcode-27`, a standard
  machine. The run has no secret and only reads the repo. It shows example data only, since anyone can download the pictures,
  and keeps them for a day.

## Commits

Conventional commits, lower-case subject, imperative mood, scoped to the
package: `fix(tokens): derive surface lightness from seed`. Changesets for
anything published. `.commitlintrc.json` enforces the shape, not the content.
