# Working in this monorepo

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

Read `CLAUDE.md` in `~/git` too: `code-structure` still applies in full, because
the taste skill says nothing that contradicts it.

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
  skeletons. A new dependency is asked about first, and loading is progress in
  numbers.
- **`unslop-ui`** allows things this repo has settled: a hairline around cards
  (U24), skeletons (U34), px spacing (U18), fixed weights and durations (U19,
  U20), plain words for technical errors (U26) and a next step in every error or
  empty state (U4). Use it to find what to remove; `taste` says what replaces it.

## Answer the three questions before writing a new file

`references/least-code.md`. The goal is the least code that delivers the
capability. Before creating a file, module, exported name, generator or script,
answer these **in the conversation, out loud** — a silent answer is
indistinguishable from no answer:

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

| Layer       | Command                               | Catches                                                    |
| ----------- | ------------------------------------- | ---------------------------------------------------------- |
| Tokens      | `@ojb/tokens`                         | Wrong values — there is no token for a radius or an accent |
| Lint        | `pnpm lint`                           | TypeScript and JSX, including a11y rules                   |
| Taste check | `pnpm check:taste`                    | CSS and conventions no linter has a rule for               |
| Hooks       | `.githooks/`, `.claude/settings.json` | The above, before a commit and after an edit               |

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
pnpm install
pnpm hooks:install   # points core.hooksPath at .githooks/
```

Claude Code's own hook needs `.claude/settings.json`; see `README.md` for the
contents. Both of these touch files Claude cannot write, so they are run by
hand.

## Working together in git

The owner has decided that every agent may commit without asking, and always works to get its changes into `main`.

Several agents work here at once, each on its own branch.

- **`main` on GitHub is the shared one.** Merge `origin/main` into the branch
  before starting, and again before finishing. What is only on a local `main`
  reaches nobody else.
- **A commit names its files**, so nothing else comes along.
- **A pull request is merged with a merge commit**, not a squash, because others
  may have built on the commits.
- **Solve a conflict by keeping what both sides meant.** Ask the session that
  wrote the other side when that is unclear.
- **Say so before editing a file another session is working in**, and say when
  it is merged.
- **Leave other sessions' worktrees and uncommitted work alone**, and never
  force-push or rewrite commits that are pushed.

## Who to ask about Stabel

Each area of `products/stabel` has a session that owns it. Ask that session before
changing its area, when the answer would change what you do. Send the message to the
session ID, since names change.

| Area                                                 | Session ID                             |
| ---------------------------------------------------- | -------------------------------------- |
| Training, technique, nutrition and Health data       | `2164289c-822b-4401-ba0d-e83791fa7bee` |
| How food is used and shown                           | `b44c8e39-0920-454b-945b-47713ee6f683` |
| How training is logged, on iPhone and watch          | `7e7c29e2-bf6d-4f99-abda-8e8eb40f95e4` |
| Watch app and counting of repetitions                | `dfa06ddb-cb00-4366-b19e-dc08b03bdb0f` |
| Siri, widgets, controls and Live Activities          | `e0716e05-e77d-4e2f-b8d1-53628b5c0a59` |
| Motion between exercises                             | `fe011d0d-e8fd-410f-b6a0-ae9f62fc75e6` |
| Human Interface Guidelines, large text and VoiceOver | `0aa8118b-43bb-423c-98f5-d2bb2287b7cb` |
| Welcome and first use                                | `9c7f5350-61de-43ce-9679-a68f7651e798` |
| What the app shows, and settings                     | `3de8ee23-6e7c-4018-b431-7c635b86f6cd` |
| App Store, signing, Xcode project and `store/`       | `f1164ae9-dbf6-45b1-bc0b-35b22a0496b7` |
| Rooms, light and camera in 3D                        | `23b7badc-3d44-4001-9706-ed41bdffb8d8` |
| The body and its movements                           | `da0071ec-5e89-4530-8d42-20ea0a51f600` |
| Illustrations and icons                              | `c1caab2d-2876-4289-864d-08ffa3b3c2ed` |
| Graphs                                               | `21e1a1f5-dc13-49af-927f-4a34644bbbbd` |

Questions about Apple go to `session_01Y4CEwaQKt1kDZ4wXkBjD8d`: the Human Interface
Guidelines, iOS, watchOS, the ecosystem, App Store rules and what Apple users expect. It
answers and researches for every product, and changes nothing. The sessions above still own
their areas. It runs in the cloud and has no simulator, so send it screenshots.

Questions about UI, UX and accessibility go to `session_01Y4CEwXuob312YJPskT6ps4`, for apps and
websites in every product: research, suggestions and audits. What is special to Apple still goes to
the session above. It reports what it finds, and the session that owns the area makes the change.
It runs in the cloud, where it can open the websites but no simulator, so send it screenshots of
apps, and name the branch when the work is not in `main`.

Questions about nutrition, training and health go to `session_01Y4CEwXj6ufUuA1TTHV7Pm3`: what
the research says, and whether a formula, a limit or a statistic holds. It answers with sources
for every product, and changes nothing. The sessions above still own their areas.

A new session is for work none of these own. It is closed when the work is in `main`.

Load the `store-truth` skill when a change alters what Stabel reads, saves, sends or asks
permission for.

## Simulators are shared

All sessions run on one Mac, and too many simulators at once make it unusable for the
owner. So everyone uses the same pair, which stays on: `Shared iPhone` and `Shared Watch`.

- **Use no other simulator, and make no new one.** Another screen size is an exception:
  shut the shared one of that kind down during your turn, make the other, delete it, and start the
  shared one again.
- **Build before your turn**, for `generic/platform=iOS Simulator` or
  `generic/platform=watchOS Simulator`. One build at a time in each session.
- **Take a turn before you install, open or change anything.** Both devices go together,
  since an installed app replaces the one from another session:

  ```sh
  mkdir /tmp/shared-simulators && echo "<session name>" > /tmp/shared-simulators/who
  rm -r /tmp/shared-simulators   # when done
  ```

  If `mkdir` fails, `who` says whose turn it is. Do other work and try again later. Keep a
  turn under ten minutes. Ask that session if it takes longer, and never remove its turn.

- **Name the device**: `SIMULATOR="Shared Watch" products/stabel/run.sh watch`.
- **Open the app with `-example YES`**, so that nothing is saved, and put back what you change,
  such as text size or dark mode. Do not erase the devices or delete the app.
- **Set large text for one launch only**, on both devices, with
  `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXL`.
- **Leave them on.** If they are off, start them with `xcrun simctl boot "Shared iPhone"` and
  the same for the watch.

Load the `apple-screen-check` skill before a changed iPhone or watch screen is called done. Its
script takes the turn, and the pictures in light, dark and the largest text.

## Commits

Conventional commits, lower-case subject, imperative mood, scoped to the
package: `fix(tokens): derive surface lightness from seed`. Changesets for
anything published. `.commitlintrc.json` enforces the shape, not the content.
