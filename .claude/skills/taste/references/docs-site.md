# The docs site

Split out of `api.md`: the public surface of a package and the site that
documents it change for different reasons. `api.md` still owns what TSDoc must
say; this file owns what the site does with it.

## Stated

- **Generator: TypeDoc.** Rendering TypeDoc's JSON through a SolidStart page was
  offered and not chosen.
- **One site for the whole monorepo**, with a package index. Not one site per
  package.
- **Three kinds of metadata per export**, chosen from four offered:
  - the version it arrived in (`@since`), and the version a deprecation leaves
    in (`@deprecated`)
  - stability level — `@experimental` / `@alpha` / `@beta` against stable
  - examples that typecheck, so an example cannot rot
- **Source links were offered and not chosen.** TypeDoc enables them by default,
  so they are switched off deliberately.
- **Built now, published once a remote exists.** No remote exists yet.
- **Styled with `@ojb/tokens`** — the site obeys `typography.md`, `colour.md` and
  `form-space-motion.md` like any other page. TypeDoc's default theme does not.

## How to implement

### The three metadata tags are a cost, so spend them deliberately

`@since` and a stability tag on **every exported name** is a per-PR discipline,
not a one-off setup. The value only arrives if the tags are complete: a docs
site where half the exports carry `@since` is worse than one where none do,
because the reader cannot tell absence from omission.

```ts
/**
 * Charges a prepared invoice against the tenant's default payment method.
 *
 * @param invoiceId - Must reference an invoice in `sent` state.
 * @returns `ok: false` with a `declined` member on expected failure.
 * @since 1.2.0
 * @experimental Retry behaviour is still moving; pin the minor.
 * @example
 * {@includeCode ../examples/charge-invoice.ts}
 */
export function chargeInvoice(invoiceId: InvoiceId): Promise<Charged>;
```

Rules for the tags:

- **`@since` carries the version the export first shipped in**, never the
  current version. It is written once and then never touched.
- **`@deprecated` names the version it goes away in**, because "deprecated" with
  no horizon is a wish, not a plan: `@deprecated Use `charge` instead. Removed
in 3.0.0.`
- **A stability tag is the one legal exception to strict semver** (`api.md`).
  An `@experimental` export may break in a minor — which is exactly why the tag
  has to be on the export rather than in a changelog.
- **Untagged means stable.** Do not write `@public` to say what silence says.

### Examples are real files, not prose in a comment

An `@example` block written inline is a string: nothing compiles it, so it rots
the first time a signature changes. Instead, examples live as compiled
TypeScript and are pulled in with `{@includeCode}`.

```
packages/invoices/
  examples/
    charge-invoice.ts   # real code, in the typecheck graph
    tsconfig.json       # extends the package, noEmit
  src/
```

The examples folder is part of `tsc --build`, so a changed signature breaks the
build at the example — which is the whole point. It is not shipped: `files` in
`package.json` excludes it, and it never appears in `exports`.

### Source links are off

```jsonc
// typedoc.json
{ "disableSources": true }
```

Not forgotten — chosen. If this ever changes, the links need a remote to point
at, which is the same precondition as publishing.

### The theme

TypeDoc's default theme is driven by CSS custom properties, so the whole of it
can be redirected onto `@ojb/tokens` with a stylesheet rather than a theme
plugin. That is the smallest thing that satisfies the stated rule; reach for a
plugin only when a property turns out not to exist.

What must be true of the rendered site, from the rules that already apply:

| Rule                       | Source                 | What it means here                                                         |
| -------------------------- | ---------------------- | -------------------------------------------------------------------------- |
| Instrument Sans everywhere | `typography.md`        | Override TypeDoc's system-font stack                                       |
| Commit Mono on code        | `typography.md`        | Every signature, example and inline `code`                                 |
| Greyscale, no accent       | `colour.md`            | TypeDoc's blue links become `currentColor` with an underline               |
| Sharp corners              | `form-space-motion.md` | Radius 0 on panels, search, code blocks                                    |
| No shadows                 | `form-space-motion.md` | Except the search dropdown, which is a floating layer and takes a hairline |
| Nothing animates           | `form-space-motion.md` | Kill the accordion and sidebar transitions                                 |
| AAA text contrast          | `accessibility.md`     | TypeDoc's muted greys are not AAA; they must be re-derived                 |

The syntax highlighting is the hard part. TypeDoc uses Shiki, whose themes are
all multi-coloured, and `colour.md` permits no accent. Resolve it the way
`colour.md` resolves charts: distinguish by **weight and form**, not hue — a
near-monochrome theme where comments drop in lightness and keywords gain weight.

### Publishing

Build to a local output and leave it there. Wiring a deploy needs a remote, and
there is none; the build target exists now so that adding the deploy later is
one job and not two.

## Judgement calls this leaves open

- **No version has been published**, so `@since 0.0.0` would be the honest tag on
  everything written today — which is noise. The tag only starts paying at the
  first real release. Decide at that release whether to backfill or to start the
  discipline from there.
- **Source links were not selected in a multi-select**, which reads as a no but
  could have been indifference. They are off. Say if that was the latter.
- **Shiki's near-monochrome theme has to be built by hand**; no existing theme
  is greyscale. The weight-and-lightness scheme above is derived from
  `colour.md`, not stated — confirm it at the first code block that renders.
