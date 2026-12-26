# Libraries and APIs

## Stated

- **Named exports only, with subpath exports per feature** — `pkg/invoices`
  rather than one barrel. Matches the feature-folder layout from `code.md` and
  tree-shakes properly. Default exports were offered and rejected.
- **Strict semver.** A breaking change always takes a major. He was offered
  permanent `0.x` and rejected it, so packages make a real stability promise —
  including to himself six months later.
- **TSDoc and types as the documentation**, plus an automatically generated site
  carrying docs and metadata. **Generator: TypeDoc.**

## Exports

```jsonc
// package.json
{
  "name": "@ojb/invoices",
  "type": "module",
  "exports": {
    ".": "./dist/index.js",
    "./invoices": "./dist/invoices/index.js",
    "./billing": "./dist/billing/index.js",
  },
  "sideEffects": false,
}
```

Every subpath maps to a feature folder's `index.ts` — the public surface of that
feature, and the only legal import path into it. Adding a subpath is a
deliberate act of widening the API; it is not something a new folder gets for
free.

```ts
// Right
export { createInvoice, type Invoice, type InvoiceError } from "./invoices";

// Wrong — no default exports anywhere, regardless of how single-purpose
export default createInvoice;
```

The one exemption is a file a tool loads through `.default` by convention: a
SolidStart app's `src/app.tsx`, `src/entry-*.tsx` and `src/routes/**`, and any
`*.config.ts`. Nothing imports them by name, so they are not a public import
surface.

**Do not add a wildcard subpath** (`"./*"`). It makes every internal file public
and makes strict semver unkeepable, because a refactor of a private file becomes
a breaking change.

## Semver, kept honestly

Strict semver only means something if breaking changes are _detected_ rather
than remembered. The things that are breaking and easy to miss:

- Removing or renaming any exported name, including a type
- Narrowing a parameter type or widening a return type
- Adding a required field to an options object
- **Adding a member to an exported error union** — every consumer's exhaustive
  switch (see `code.md`) stops compiling, which is the entire point of the
  pattern, and is therefore a major
- Changing a CLI `--json` output key (see `cli.md`)

Changesets records the intent; the compiler should confirm it. Consider API
Extractor in CI for this — it was offered as a docs tool and not chosen, but its
API-report diff is the mechanical check that makes strict semver enforceable.
Raise it with him rather than adding it silently.

## Documentation

TSDoc carries the contract — units, error behaviour, ownership of returned
data — and nothing else. The types already state the shapes, so restating them
in prose is the rot `language.md` warns about.

```ts
/**
 * Charges a prepared invoice against the tenant's default payment method.
 *
 * @param invoiceId - Must reference an invoice in `sent` state.
 * @param timeoutMs - Upstream request timeout. No default: a wrong value here
 *   fails silently and expensively.
 * @returns `ok: false` with a `declined` or `gateway-error` member on expected
 *   failure. Throws only on broken invariants.
 */
export function chargeInvoice(
  invoiceId: InvoiceId,
  timeoutMs: number,
): Promise<Charged>;
```

TypeDoc generates the site from exactly this. Two consequences worth stating:
documentation cannot drift from the code, and **an undocumented export ships an
empty page** — which makes the gap visible rather than invisible.

Three further tags are required on every export — `@since`, a stability level,
and a typechecked `@example`. What they mean and why they are not optional is in
`docs-site.md`, which also owns the site itself.

## Judgement calls this leaves open

- **Errors are part of the public API.** Export the error union, not just the
  happy-path types, or consumers cannot write the exhaustive switch the design
  requires.
