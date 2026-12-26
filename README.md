# ole-jorgen

A monorepo for everything, across web, iOS, macOS, Android, TUI and CLI.
Products in `products/<product>/<platform>/`, shared libraries in `packages/` published
under `@ojb`.

Its second job is to hold the taste — a written record of every design and
technology decision, in `.claude/skills/taste/`, enforced by tokens, lint, a
checker, and hooks. Nothing in there was inferred; it is all stated. See
`CLAUDE.md`.

## Requirements

| Tool | Version |
| ---- | ------- |
| Node | >= 24   |
| pnpm | 12      |
| moon | latest  |

`moon` and `proto` are not installed yet:

```sh
curl -fsSL https://moonrepo.dev/install/proto.sh | bash
proto install moon
```

## Setup

```sh
git init                 # not yet run; see "Known gaps"
pnpm install
pnpm hooks:install       # core.hooksPath -> .githooks/
```

`.claude/settings.json` is tracked, so a clone gets the Claude Code hook for
free: every `Edit` and `Write` is checked against the taste the moment it lands,
and a violation is reported back to the model rather than waiting for a commit.

Claude cannot write that file itself — the sandbox protects it, because it
governs Claude's own permissions. If it ever needs changing, change it by hand
or through `/hooks`.

## Commands

| Command            | Does                                      |
| ------------------ | ----------------------------------------- |
| `pnpm check`       | Everything Moon knows how to check        |
| `pnpm lint`        | oxlint, including JSX accessibility rules |
| `pnpm check:taste` | CSS and conventions no linter can see     |
| `pnpm typecheck`   | `tsc --build` across the workspace        |
| `pnpm format`      | Prettier, write                           |
| `pnpm test`        | Tests, via Moon                           |
| `pnpm release`     | Publish what Changesets says to publish   |

`check:taste` takes paths, so it works on one file as well as the whole repo:

```sh
pnpm check:taste packages/tokens/src/colour/colour.css
```

Exit codes: `0` clean, `1` violations, `2` usage error.

## Packages

| Package       | What                                                                                                                                                              |
| ------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `@ojb/tokens` | Every value the taste states. One typed source emits a stylesheet per voice, an Xcode asset catalog and Android colour resources; the contrast targets are tests. |

## Known gaps

- **`git init` has not run.** The sandbox Claude works in cannot write
  `.git/config`, so the repo is not yet a git repo. Run `git init` by hand, then
  `pnpm hooks:install`. An empty `.git/info/` is left over from the attempt; it
  is harmless and `git init` will complete around it.
- **`moon` and `proto` are not installed**, so `.moon/` config exists but no
  Moon task has ever run. `pnpm check` and `pnpm test` fail until they are.
- **Four taste questions are still open.** They are listed at the end of
  `.claude/skills/taste/SKILL.md` under _Not yet decided_. Nothing should be
  built on top of them until they are answered.
- **No CI.** Typecheck and tests are deliberately left out of the pre-commit
  hook because they are too slow; right now that means nothing runs them
  automatically at all.
