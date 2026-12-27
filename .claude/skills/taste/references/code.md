# Code and structure

## Stated

- **Feature folders.** Everything belonging to a feature lives together —
  component, logic, test and styles in the same directory. Not split by
  technical role.
- **TypeScript as strict as it goes.** `strict`, plus
  `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes` and
  `erasableSyntaxOnly`. Friction is the point.
- **Testing: the pyramid.** Many unit tests, fewer integration tests, a few e2e.
- **Typed errors in a union, with exhaustive matching enforced by the
  compiler.** Not thrown exceptions, not `Result` wrappers — discriminated error
  types the compiler forces every caller to cover.
- **Conventional commits**, enforced by a hook, plus **Changesets** so packages
  version independently.

Note the consistency with `language.md`: errors are precise, typed and technical
the whole way from the compiler to the string the user reads. The error union in
code is the same list of failures the message enumerates.

## tsconfig

```jsonc
{
  "compilerOptions": {
    // Stated by him
    "strict": true,
    "noUncheckedIndexedAccess": true,
    "exactOptionalPropertyTypes": true,
    "erasableSyntaxOnly": true,

    // Beyond the stated four — engineering additions consistent with
    // "as strict as it goes". Remove any he objects to; they are not his words.
    "noImplicitOverride": true,
    "noFallthroughCasesInSwitch": true,
    "noPropertyAccessFromIndexSignature": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "verbatimModuleSyntax": true,
    "isolatedModules": true,
    "skipLibCheck": true,
  },
}
```

`noUncheckedIndexedAccess` is the one that will hurt daily: every array index
returns `T | undefined`. That is the intended effect — handle it at the access
site rather than reaching for `!`. A non-null assertion in this codebase is a
defect waiting to be found, not a shortcut.

## Typed errors

Errors are data. They are declared as a discriminated union per operation, and
every consumer must handle every member or fail to compile.

```ts
export type LoadConfigError =
  | { kind: "unreadable"; path: string; errno: string }
  | { kind: "invalid-json"; path: string; at: number }
  | { kind: "schema-mismatch"; path: string; field: string };

export type Loaded<T> =
  { ok: true; value: T } | { ok: false; error: LoadConfigError };

/** Makes an unhandled union member a compile error, not a runtime surprise. */
export function assertNever(value: never): never {
  throw new Error(`Unhandled union member: ${JSON.stringify(value)}`);
}

export function describe(error: LoadConfigError): string {
  switch (error.kind) {
    case "unreadable":
      return `Read failed: ${error.path} (${error.errno})`;
    case "invalid-json":
      return `Parse failed: ${error.path} at byte ${error.at}`;
    case "schema-mismatch":
      return `Schema mismatch: ${error.path} field '${error.field}'`;
    default:
      return assertNever(error);
  }
}
```

Three properties this gives, all of which the stated rules depend on:

1. **Adding a failure mode breaks the build** everywhere it is unhandled.
2. **The message strings live in one exhaustive switch**, so `language.md`'s
   format is enforced in one place rather than scattered across call sites.
3. **No silent fallback.** `default:` is `assertNever`, never a plausible
   default — a fallback for an impossible case writes wrong data confidently.

Reserve `throw` for genuine invariant violations — bugs, not expected outcomes.
Expected outcomes belong in the union.

## Layout

```
packages/<package>/
  src/
    invoices/              # feature folder: one reason to change
      invoice-list.tsx
      invoice-list.test.ts
      invoice-list.css
      errors.ts            # the union for this feature
      index.ts             # the public surface — the only legal import path
    app.tsx
```

Callers import `invoices`, never `invoices/invoice-list`. If something outside
reaches past `index.ts`, the public surface is wrong — widen it deliberately
rather than normalising the reach-around.

Rust, Go and Python packages sit as siblings under `packages/`, each with its
own Moon task definition. Feature-folder grouping applies in those languages
too; it is a rule about change boundaries, not about TypeScript.

## Judgement calls this leaves open

- **The pyramid and typed errors interact well:** the error union is the natural
  unit-test matrix. A test per union member, at the level that produces it.
- **How a page looks is tested with real titles and covers**, from
  `products/<name>/examples`. What is personal in them is made up. Edge cases
  have small answers of their own.
- **e2e tests must include the keyboard walkthrough** required by
  `accessibility.md`, otherwise that gate never actually runs.
- **Changesets and Conventional commits overlap.** Keep the commit type and the
  changeset bump consistent: `feat` → minor, `fix` → patch, `!` → major.
