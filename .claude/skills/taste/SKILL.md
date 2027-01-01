---
name: taste
description: Use when making any aesthetic or technical judgement call in this monorepo - choosing typography, colour, spacing, radius, borders, motion, or layout; picking a framework, runtime, package manager, linter or test strategy; writing UI copy, error messages, docs or commit messages; structuring packages and modules; or deciding how new a platform feature may be. Overrides the general-practice skills (visual-design, accessibility, typescript-craft, frontend-architecture, ux-patterns, project-tooling, technical-writing) wherever they disagree.
---

# Taste

This is Ole Jørgen's taste, stated by him directly and recorded verbatim. It is
not a style guide assembled from best practice, and it is not inferred from
existing code. Every rule here traces to an explicit answer; the raw answers are
in `taste-interview.md` at the repo root.

## This skill wins

The general-practice skills — `visual-design`, `accessibility`,
`typescript-craft`, `frontend-architecture`, `ux-patterns`, `project-tooling`,
`technical-writing` — remain useful for everything they cover that is not a
matter of taste. Where they disagree with this document, **this document wins**,
without discussion. The specific places they will disagree:

| General advice                                | What applies here instead                               |
| --------------------------------------------- | ------------------------------------------------------- |
| Use an accent colour to direct attention      | Only a brand's own. Hierarchy is type, weight and space |
| Subtle shadows and radius make UI feel modern | No shadows ever; radius is the voice's (`voices.md`)    |
| Motion gives feedback and continuity          | The voice decides, and `quiet` does not move            |
| Prefer Baseline Widely Available features     | Bleeding edge, no fallbacks, no polyfills               |
| Write friendly, reassuring microcopy          | Impersonal, short, no pleasantries                      |
| Hide the technical cause of an error          | Plain words first, exact cause and code below           |
| Use colour to separate chart series           | Pattern or shape always, colour where it helps          |

## The four laws

Every specific rule below follows from these. When a situation is not covered,
reason from these rather than from convention — and when they do not settle it,
**ask; never infer**.

One qualification applies to all four: four of the decisions below are a
**product's** to make, not the repo's, because a quiz should not look like a
dashboard. They are colour, corners, motion and a display font, and a product
makes them by picking one voice from a closed set — never by picking values.
`references/voices.md` has the set and the boundary. Nothing else in this
document varies by product, except in Stabel, whose exceptions are named in
`references/stabel.md`.

**1. Subtraction over addition.** Where a choice existed, the answer was always
"less": no accent colour, no radius, no borders, no shadows, no animation, two
weights, one typeface. The default move when something looks unfinished is to
remove a thing, not add one. Do not reach for decoration to solve a problem that
is actually spacing or hierarchy.

**2. Rules are absolute; exceptions are named.** Nothing here is a preference or
a default to be weighed. A rule holds unless this document names the exception
explicitly. Never write "generally avoid" or "prefer" — if a case is allowed, it
is listed. If it is not listed, it is not allowed, and the answer is to ask.

An explicitly requested visual pattern is not satisfied by a structurally
similar layout that lacks its defining visual treatment. When a request
conflicts with a rule, update the narrowest applicable reference and implement
that exception in the same change.

**3. The platform, at its newest — and as the root.** Two halves of one
instinct: never rebuild what the platform already does.

_At its newest:_ use the newest native solution available and never hand-build
what the platform now does itself. A library that reimplements a shipped browser
API is a liability, not a convenience. Before implementing any UI behaviour,
check whether a native API now covers it — the list in `references/stack.md` is
maintained, but it rots, so treat it as a floor and not a ceiling.

_As the root:_ the platform's own defaults are the starting point, and the
system is designed **with** the platform rather than around it. No reset, no
normalise, no undoing a default nobody objected to. Every declaration has to
pass one test: does it change how something looks, because a stated rule
differs from the default? Then keep it. Does it merely compensate for how the
platform behaves? Then leave it out and let the platform answer. Where the
skill is silent, the platform's answer **is** the answer — that is not an
inference, it is the law.

This holds on every platform in the repo, not only the web: the browser's user
agent stylesheet, and equally the defaults of SwiftUI, Jetpack Compose, AppKit
and the terminal. Where the taste and a platform convention collide, the split
is stated and narrow — **the platform wins on form** (corners, shadows, the
look of a native control) and **the taste wins on everything else** (type,
colour, spacing, motion, language). `references/platforms.md` has it in full,
and it is the one place where an absolute below is scoped rather than
universal.

**4. Solve it at the level where it can only be decided once.** A value, a name
or a rule goes to the highest level that can hold it — the token, the base
layer, the root config, the catalog — the moment it is needed, not the third
time. Everything below it then inherits the decision for free. Logic and
abstractions are the exception and still follow the rule of three. The full
rule, including what counts as a value and what to do when a local fix is
unavoidable, is in `references/global-first.md`.

## The absolutes, in one place

| Decision        | Value                                                              |
| --------------- | ------------------------------------------------------------------ |
| Typeface        | Instrument Sans. San Francisco in the apps Stabel and Backrow      |
| Serif           | Instrument Serif, pull quotes and accents only                     |
| Mono            | Commit Mono, only where code appears                               |
| Weights         | Two: regular, and medium or semibold                               |
| Type scale      | Fluid, `clamp()`                                                   |
| Measure         | 65–70 characters, line-height ~1.6                                 |
| Colour          | Greyscale. A brand has its colours, used where they make sense     |
| Colour format   | OKLCH with relative colour syntax                                  |
| Modes           | Light and dark, equal, OS-driven. By the hour in the game Klippe   |
| Pure values     | White yes, pure black never                                        |
| Red             | Text and icons only, never a fill                                  |
| Focus           | `currentColor` outline with offset                                 |
| Radius          | The voice decides. `0` in `quiet`                                  |
| Shadows         | None                                                               |
| Surfaces        | One flat colour. Blur and gradients only with a job, on pictures   |
| Borders         | Floating layers, form fields, tables — nowhere else                |
| Spacing         | `em`, `ch`, `lh` — never px                                        |
| Density         | Airy, everywhere                                                   |
| A screen        | Builds on the one before it. Crowded, or several long lists: ask   |
| Animation       | The voice decides. None in `quiet`; reduced motion always wins     |
| Charts          | Pattern, shape or a label, and colour where it helps               |
| Icons           | Instead of a word they say as clearly. Lucide, SF Symbols on Apple |
| Imagery         | Full colour, so things are recognised. Never illustrations         |
| Brand           | A logo is encouraged, whole and checked                            |
| Loading         | Still shapes where the content will be. No spinner, no motion      |
| Empty           | One sentence, a main action, and secondary ones when relevant      |
| Language        | English, in everything written                                     |
| Voice           | Impersonal, short, plain. "You" only where it makes text clearer   |
| UI punctuation  | No middle dot between facts, no em dash                            |
| Browser support | Bleeding edge, no fallbacks                                        |
| Defaults        | The platform's own are the root; override a stated difference only |
| Amount of code  | The least that delivers the capability; three questions first      |
| Platforms       | Web, iOS, macOS, Android, TUI, CLI; platform wins on form only     |
| Layout          | `products/<product>/<platform>`, plus shared `packages/`           |
| Framework       | Solid                                                              |
| Runtime         | Node with pnpm                                                     |
| Monorepo        | Moon                                                               |
| Languages       | TypeScript, Rust, Go, Python                                       |
| TypeScript      | Strictest available flags                                          |
| Errors in code  | Typed unions, exhaustive match                                     |
| Testing         | Pyramid                                                            |
| Lint            | oxlint with the Cloudflare preset, and Prettier                    |
| Commits         | Conventional, plus Changesets                                      |
| Exports         | Named only, subpath per feature                                    |
| Versioning      | Strict semver                                                      |
| Docs            | TSDoc and types, generated by TypeDoc                              |
| CSS selectors   | Element and ARIA or data attribute, inside `@scope`                |
| Inline styles   | None, including custom properties                                  |
| Resolution      | Highest level that can hold it, first time it is needed            |
| Local exception | Allowed, but debt: owner plus a removal condition                  |
| Docs site       | One for the whole repo, styled with `@ojb/tokens`                  |
| Export tags     | `@since`, stability, typechecked `@example` — all three            |
| CLI output      | Text by default, `--json` for machines                             |
| Accessibility   | WCAG 2.2 AA floor, AAA contrast on text                            |
| Voices          | A product picks one; it never picks values. Closed set             |
| Data            | Postgres owns the logic. Backrow has no server                     |
| RLS             | Enabled in the statement that creates the table                    |

## References

Read the relevant one before working — the table above is a reminder, not the
reasoning.

- `products/<app>/brand/BRAND.md` — the brand of Stabel, Backrow and Klippe. Read it before anything is drawn or written for one
- `references/voices.md` — what a product owns, the closed set, and why not a range
- `references/least-code.md` — the three questions asked before a new file, and the traps they catch
- `references/platforms.md` — the six platforms, form-follows-platform, where an absolute is scoped
- `references/data.md` — Postgres owns the logic, the schema is the vocabulary, money, secrets, empty states
- `references/global-first.md` — Law 4 in full: what goes up immediately, where "up" is, local exceptions as debt
- `references/css-authoring.md` — nesting for state only, no classes, tokens plus local vars, no inline styles
- `references/typography.md` — typeface, scale, weights, measure, the serif's role
- `references/colour.md` — greyscale system, OKLCH derivation, both modes, where red is allowed
- `references/form-space-motion.md` — spacing units, the three border exceptions, density, what a screen carries, haptics; radius and motion defer to `voices.md`
- `references/language.md` — English, impersonal voice, error message form, docs and commits
- `references/stack.md` — modernity policy, Solid, Moon, pnpm, the native-API list
- `references/code.md` — feature folders, TypeScript flags, typed errors, testing
- `references/accessibility.md` — AA floor, AAA text contrast, the three verification gates
- `references/icons-and-imagery.md` — Lucide, pictures in colour, and what a brand needs before it ships
- `references/cli.md` — text-by-default output, dense help, semantic colour, exit codes
- `references/api.md` — named subpath exports, strict semver, TSDoc and TypeDoc
- `references/stabel.md` — the training and food app: HIG first, yellow, area colours, and the list of its `stabel-*.md`: which to read for what
- `references/docs-site.md` — one site, `@since` and stability tags, typechecked examples, the theme

## Enforcement

Taste that lives only in a document decays. Four layers carry these rules, and
all four must agree:

1. **This skill** — the reasoning, for Claude and for him
2. **Design tokens** — the values as code; nothing hardcoded anywhere
3. **Lint rules** — oxlint plus a11y rules, failing on violation
4. **Hooks** — pre-commit and Claude Code hooks that block breaches before they land

When a rule changes, it changes in all four in the same commit. A token that
disagrees with this file is a bug in whichever is older.

## Not yet decided — ask, do not choose

Adding a rule he has not stated is the one unrecoverable failure for this skill:
an invented rule is indistinguishable from a stated one, and he will follow it
believing it was his own. Where this document is silent, **ask**.

Known open points, each flagged in the reference that raises it:

- **Interactive CLI prompts** — never discussed; prefer flags until he rules
  (`cli.md`)
- **The oxlint and a11y-rules conflict** — may force a linter change
  (`stack.md`)
- **API Extractor in CI** — the mechanical check strict semver needs, but not
  something he chose (`api.md`)
- **Token generation to ANSI**, for the TUI — the only target left. CSS, the
  Apple asset catalog and the Android resources are generated; a terminal has
  no mode query and no alpha, so what a token becomes there is an open question
  (`global-first.md`, `platforms.md`)
- **Lint per platform, and tests in Kotlin** — the taste check reads CSS and TypeScript
  and has nothing to say about Swift or Kotlin (`platforms.md`)
- **Rust versus Go**, for the TUI and the CLI — both named, never split
  (`stack.md`)
- **A link styled as a button** — in neither the prose nor the navigation
  category (`typography.md`)
- **The playful voice's hue and display font** — both axes are product-owned,
  neither value is chosen, and a voice carries the colour language rather than
  an app choosing a colour (`voices.md`)
- **Where the environment lives** — a Supabase URL and anon key per
  environment, with nothing decided about how a build receives them
  (`data.md`)

Three additions have been made beyond his words and are marked as such where
they appear: the tsconfig flags past the four he named
(`code.md`); platform-provided motion counting as platform behaviour rather
than authored animation (`platforms.md`); `--radius: 0` surviving on the web
despite "form follows the platform" (`platforms.md`). All three are removable on
his say-so.

A fifth was made and then withdrawn: `data.md` said money is stored as integer
minor units, written before the existing schema was known. The schema uses
`numeric` in major units in more than twenty tables, so the addition was simply
wrong — which is the failure mode this list exists to make visible.
