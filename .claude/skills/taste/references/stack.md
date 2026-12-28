# Stack and modernity

His words: _"vil ha mest mulig moderne stack til enhver tid"_ — always the most
modern stack available.

## Stated

- **Bleeding edge, no fallbacks.** Adopt a feature as soon as it ships in a
  browser he uses. No `@supports` wrapping, no polyfills, no accommodation of
  older browsers. He was offered progressive enhancement and Baseline, and chose
  against both.
- **Framework: Solid.** Fine-grained reactivity, JSX, no virtual DOM. SolidStart
  for SSR and routing. Chosen over Qwik for maturity and predictability.
  - **The one exception is `products/home/web`**, the repo owner's own page: plain HTML
    and CSS, built by Vite. Stated on 2026-12-28, for a page where nothing changes. It
    holds while the page is one route with no state and no data. The day one of those is
    not true, it is Solid.
- **Runtime: Node with pnpm.**
- **Monorepo: Moon.** Language-agnostic, Rust-based, caching and a dependency
  graph across every language in the repo.
- **Languages: TypeScript, Rust, Go, Python.** Rust for CLI tools, WASM and
  performance-critical pieces; Go for servers and single-binary CLIs; Python for
  scripts, data work and anything adjacent to ML. The repo is genuinely
  polyglot — that is why Moon rather than Nx.
- **Lint: oxlint with Prettier.** The whole `@cloudflare/oxlint-config` preset is
  on, type-aware through `tsrs`; `oxlint.config.ts` holds the exceptions and why.

## The rule that outlives the list

Law 3 in `SKILL.md`: **use the newest native solution; never hand-build what the
platform now does itself.** Before adding a dependency or writing a behaviour by
hand, check whether the platform now covers it. The list below is a floor, not a
ceiling — it was accurate when written and is wrong by now. He ticked every item
offered and asked for _"og masse mer"_, so when in doubt the answer is the newer
option.

### Adopted CSS

- `light-dark()` and `@property`
- Container queries and `:has()`
- `@layer` and `@scope`
- `text-wrap: balance` and `pretty`
- OKLCH and relative colour syntax (see `colour.md`)
- `field-sizing: content`
- `appearance: base-select` for styleable selects
- `interpolate-size` and `calc-size()`
- CSS `if()`
- Anchor positioning
- `@starting-style`

### Adopted platform APIs

- Native `popover` and `<dialog>` — never a modal library
- Invoker commands: `command` / `commandfor` — buttons that drive dialogs and
  popovers with no JavaScript at all
- Native carousel: `::scroll-marker`, `::scroll-button()` — never a carousel
  library
- `<details>` with `::details-content` for disclosure

### Therefore not installed

Modal libraries, popover and tooltip positioning libraries, carousel libraries,
animation libraries, CSS-in-JS runtimes, colour manipulation libraries,
`clsx`-scale utilities, and any polyfill. If a dependency's job is now a browser
feature, the dependency is a liability.

## Standing obligation

Before implementing any UI behaviour, and at the start of any new package:

1. Ask whether a native API now does this.
2. If this file does not mention it, check anyway — assume the list is stale.
3. When a newer native option is found, use it _and_ add it to the list in the
   same commit.

A stale list is the predictable failure mode of this file. Updating it is part
of the work, not a chore to defer.

## Open risk, to settle at the first UI package

oxlint was chosen for speed, but `accessibility.md` requires a11y lint rules,
and oxlint's `jsx-a11y` port plus Solid-specific coverage is thinner than
ESLint's. If the required rules are missing, raise it with him and settle on one
of: ESLint for the a11y ruleset alone alongside oxlint, or Biome plus ESLint.
Do not silently drop the a11y requirement to keep the fast linter — the
accessibility rules were stated, the linter choice was a tooling preference, and
the stated rule wins.

## Judgement calls this leaves open

- **"No fallbacks" applies to browsers, not to correctness.** It does not mean
  shipping something that throws for him too. Verify the feature works in his
  browser; do not add a path for anyone else's.
- **Bleeding edge is not an excuse for churn.** Adopt newer things because they
  are better, which was his stated condition — not merely because they are
  newer. A release candidate that is worse is still worse.
- **Solid's ecosystem is small**, and with the "not installed" list above it is
  smaller still. Expect to write more by hand. That is the accepted cost of
  both this choice and Law 1.
