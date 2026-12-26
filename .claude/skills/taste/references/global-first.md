# Solving things globally

Law 4, in full. This is the one law that is about _where_ a decision lives
rather than what it says, so it cuts across every other reference.

## Stated

- **A value, a name or a rule goes up immediately** — the first time it is
  needed, not the third. These cannot be wrong the way an abstraction can be
  wrong: a colour in one place instead of six is not a bet about the future.
- **Logic and abstractions still follow the rule of three.** `code-structure`
  wins there: two similar pieces of code are a coincidence, and a wrong
  abstraction is more expensive than duplication because it is global and
  load-bearing.
- **The scope is everything, not just style:**
  - style and tokens
  - types and error shapes
  - tooling and configuration
  - dependencies and versions
- **A local exception is debt**, not a permitted variant. It may be written, but
  it is registered as something to remove — with an owner and a condition.
- **A global change is its own commit**, never mixed with a behaviour change.

## The distinction the first rule rests on

Everything turns on telling a _value_ from an _abstraction_, because they get
opposite treatment. The test is what happens when the next requirement does not
fit.

|                               | Value, name or rule                                                                                         | Abstraction                                                                              |
| ----------------------------- | ----------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------- |
| Examples                      | A colour, a spacing step, a font, a lint rule, an error-union member, a dependency version, a tsconfig flag | A shared component, a generic helper, a base class, a plugin registry, an options object |
| Next requirement does not fit | Add another value beside it. Nothing breaks.                                                                | Add a flag, then a second flag, then a branch. Everything that uses it bends.            |
| Cost of being wrong           | One edit, in one place                                                                                      | Every call site, plus the untangling                                                     |
| Therefore                     | Up immediately                                                                                              | Wait for the third                                                                       |

When unsure which side something is on, ask whether the thing has _behaviour_.
A token has no behaviour; a hook does. `--line-field` went up on first use. A
`<Field>` component that renders it waits until three fields exist.

## Where "up" is, per kind

Going up means a specific file, not a vague direction.

| Kind                             | Where it goes                          | Mechanism that makes it stick                                    |
| -------------------------------- | -------------------------------------- | ---------------------------------------------------------------- |
| Colour, space, type              | `@ojb/tokens`                          | `no-raw-*` in the taste check; `generate:check` for the source   |
| A CSS rule that holds everywhere | the `base` layer                       | `@layer` order fixed once in `shared.css`                        |
| A shared type or error union     | the owning package's `index.ts`        | Exhaustive `switch` + `assertNever` breaks consumers (`code.md`) |
| A TypeScript flag                | `tsconfig.base.json`                   | Every package extends it                                         |
| A lint or format rule            | `oxlint.config.ts`, `.prettierrc.json` | Pre-commit hook, CI                                              |
| A taste rule machines can check  | `scripts/taste/rules.mjs`              | `check-taste`, plus the Claude Code hook                         |
| A dependency version             | `pnpm-workspace.yaml` catalog          | `catalog:` in every `package.json`                               |
| A decision about how we work     | this skill                             | Four enforcement layers                                          |

**One version of each dependency, repo-wide.** Two versions of the same library
is a defect, not an accident: it doubles the bundle, splits the type graph, and
makes "which one does this import resolve to" a question anyone has to answer.
Declare versions in the workspace catalog and reference them as `catalog:`.

```yaml
# pnpm-workspace.yaml
catalog:
  typescript: ^5.8.0
```

```jsonc
// packages/anything/package.json
{ "devDependencies": { "typescript": "catalog:" } }
```

**Configuration is inherited, never re-declared.** A package's `tsconfig.json`
extends the base and adds only paths. If it needs to _override_ a base setting,
that is a local exception and takes the debt marker below — a quietly relaxed
strictness flag in one package is exactly the drift this law exists to stop.

## When a local fix is unavoidable

It happens. The rule is not that it never happens; the rule is that it never
happens _silently_, and that it is recorded as something to remove.

A local exception needs three things. All three, or it is not an exception, it
is drift:

1. **Why it could not be solved higher up.** Not "simpler here" — the actual
   obstacle.
2. **An owner.** A name, so the thing is somebody's.
3. **A condition for removal.** The event that makes the exception unnecessary.
   "When upstream fixes #1423", "when a third field exists", "at the first
   release". Not a date, and not "later".

```ts
// GLOBAL-DEBT(ojb): tsconfig here relaxes `exactOptionalPropertyTypes` because
// the Solid router's types fail under it. Remove when solid-router >= 0.16,
// which ships the fix.
```

A marker with no condition is the thing `code-structure` calls an aspirational
TODO: it will never be done, so it is a lie. Write the condition or solve it
properly.

**Debt is registered, not just commented.** If the exception affects a published
package's behaviour, it also goes in the changeset, so it surfaces in the
release rather than only to whoever opens that file.

## Global changes are their own commit

A change that touches everything and a change that alters behaviour must never
share a diff. The reviewer — including you, in six months — cannot tell which of
400 changed lines is the one that mattered, so the change gets approved on trust.

```
1. Move the value up. Behaviour identical. Its own commit.
2. Point the old call sites at it. Mechanical. Its own commit.
3. Change the value, if it needed changing. Small, separate, with its own test.
```

This is the sequencing `code-structure` requires of any refactor, applied to
this law specifically. Step 3 is revertible on its own, which is the whole
point: a global value change that turns out wrong should cost one revert, not an
archaeology session.

## What this law already produced

Worth reading as examples of the law working, since each one was reached before
the law was written:

- `--radius: 0` plus `* { border-radius: var(--radius) }` — sharp corners solved
  once, for everything, rather than per component.
- Two lightness seeds and two direction variables drive the entire palette in
  both modes. Changing the scheme is two numbers.
- `em`/`ch`/`lh` spacing — a component set in smaller type gets proportionally
  tighter air without anyone maintaining a second scale.
- `currentColor` on the focus ring — the ring follows the text colour in every
  context, so there is no per-context ring colour to get wrong.
- `index.ts` as the only legal import path — what is public is decided at the
  boundary, not negotiated per import.
- The "therefore not installed" list in `stack.md` — the platform solves it for
  every package at once.

## Judgement calls this leaves open

- **The debt marker is not enforced yet.** `GLOBAL-DEBT(owner):` with a
  condition is the stated form, but nothing checks that the owner and condition
  are present. That check belongs in `scripts/taste/rules.mjs` — it is the kind
  of rule this law says should be mechanical, so leaving it to discipline
  contradicts the law itself.
- **"Owner" is one person here.** The form carries a name because the rule was
  written for a repo with one contributor; if that changes, decide whether the
  marker names a person or a team.
- **No catalog exists yet.** The root `package.json` declares versions directly.
  Converting it is mechanical and should happen at the first second package that
  shares a dependency — which has not happened, since `@ojb/tokens` is alone.
