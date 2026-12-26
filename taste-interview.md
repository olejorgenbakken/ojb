# Taste interview — raw answers

Working notes. Every answer below is Ole Jørgen's own, stated explicitly — nothing
is inferred from existing code or neighbouring repos. This is the source material
for the skills under `.claude/skills/`. Will be moved or renamed once the monorepo
structure is settled.

## 1. Frame

**Project types the taste must cover:** all four.

- Web apps (dashboards, internal tools, auth and state)
- Websites (landing pages, blog, portfolio, documentation)
- CLI and terminal tools
- Libraries and APIs with no UI

→ The skills must cover API and CLI taste, not just frontend.

**Overall expression:** Tight and minimal. Lots of air, few colours, almost no
ornament. Typography and whitespace do the work.

**Modernity:** Bleeding edge. Release candidates, new APIs and fresh frameworks
are fine when they are genuinely better. Breaking changes are acceptable.

## 2. Typography

**Setup:** One grotesque for everything. Hierarchy comes from size and weight,
never from switching typeface.

**Family:** Instrument Sans. Chosen over Inter and Geist because it is less
ubiquitous, has more character, and ships Instrument Serif as a designed
sibling. His stated criteria: _less widespread, Geist-like, works well
alongside code and serif._

**Serif:** Instrument Serif, for pull quotes and accents only — standfirsts,
quotations, the occasional numeral. Rare seasoning, never UI.

**Monospace:** Only where code actually appears (code blocks, terminal output).
Mono is a tool, not a design element. _(Which mono: undecided.)_

**Scale:** Fluid, via `clamp()`. Continuous scaling with the viewport rather
than steps at breakpoints.

**Weights:** Two. Regular for everything, medium or semibold for emphasis.
No more.

**Body text:** Narrow measure, generous leading — 65–70 characters per line,
line-height around 1.6.

## 3. Colour

**Palette:** No accent colour at all. Black, white and grey only. Colour enters
through content, imagery and syntax highlighting — never through the UI itself.

**Neutrals:** Pure greys, zero saturation. Neither warm nor cool.

**Modes:** Light and dark are equals and follow the OS. Both are designed from
the start; neither is an afterthought.

**Colour format:** OKLCH combined with CSS relative colour syntax. The whole
palette derives from a few seed values instead of being enumerated.

**Errors and destructive actions:** Red is permitted, but only on text and
icons — never as a background fill. Surfaces stay grey.

**Focus:** Outline in `currentColor` with a small offset. Needs no accent
colour and works in both modes.

**Data visualisation:** Series are distinguished by pattern and shape —
hatching, dashing, marker shape — not by colour. Survives print and colour
blindness.

**CLI:** Semantic colour only. Colour in the terminal appears solely where it
carries meaning (error, warning, success), never for decoration or branding.

## 4. Form and space

**Spacing:** Relative to text — `em`, `ch` and `lh` rather than px, so air
tracks font size automatically.

**Radius:** Sharp corners. Zero radius everywhere.

**Depth:** Whitespace only. Neither border nor shadow by default — air alone
separates content.

**Density:** Airy everywhere, in both apps and websites.

### The three named exceptions to borderlessness

Borderlessness is the rule, but it has exactly three exceptions:

- **Floating layers** (modal, menu, popover): a hairline border. This is the
  only place layering is marked — no shadow.
- **Form fields:** get a border even though nothing else does. Usability wins
  over the rule here.
- **Tables:** a 1px rule between rows _and_ faint zebra striping. Both.

**Extremes:** Pure white is allowed in light mode, but dark mode stops short of
pure black (pure black is punishing on OLED).

## 5. Motion

**Level:** No animation. Everything happens immediately.

**Easing:** Linear, wherever a transition exists at all. No acceleration.

**Reduced motion:** `prefers-reduced-motion` disables all non-essential motion.
(Little to disable, given the level above.)

**Modern APIs he wants regardless:** `@starting-style`, the native popover API,
and CSS anchor positioning — plus "many more, please".

> Interpretation awaiting confirmation: these are wanted for their
> _functionality_ (native behaviour, positioning without a library), not for
> motion. `@starting-style` is therefore used for state handling, not to animate
> anything in.

**Direct quote, and a load-bearing principle:** "vil ha mest mulig moderne stack
til enhver tid" — always the most modern stack available. Broader than motion;
see section 7.

## 6. Language

**Language:** English everywhere. UI, content, code, commits, documentation —
and all written artefacts including these skills. (Conversation between him and
Claude stays in Norwegian; that is separate.)

**Tone:** Direct and technical. Assumes a competent reader. Uses terms of art
without explaining them, cuts all connective filler.

**Error messages:** Technically precise. Exact cause, error code, stack trace
where useful. Do not translate failures into plain language.

**Person:** Impersonal. No pronouns — "File saved", not "You saved the file"
and not "We saved your file".

**Follows from the four above:** no pleasantries, no apologies, no emoji, no
exclamation marks. Text is information, not care.

## 7. Technology and modernity

**Baseline stance:** always the most modern stack available.

**Browser support policy:** Bleeding edge, no fallbacks. Adopt a feature as
soon as it ships in a browser he uses. No `@supports` wrapping, no polyfills,
no accommodation of older browsers.

**Modern CSS — everything he ticked, plus "og masse mer":**

- `light-dark()` and `@property`
- Container queries and `:has()`
- `@layer` and `@scope`
- `text-wrap: balance` / `pretty`

**Platform APIs — all of them, plus "og mange flere":**

- `field-sizing: content` and `appearance: base-select`
- Invoker commands (`command` / `commandfor`)
- `interpolate-size` and `calc-size()`
- Native carousel (`::scroll-marker`, `::scroll-button()`) and CSS `if()`

> **Consequence for the skills:** he said yes to everything and asked for more.
> An enumerated feature list rots. The skill must therefore express the _rule_ —
> "use the newest native solution; never hand-build what the platform now does" —
> with the list as a maintained appendix, plus an explicit instruction to check
> for newer alternatives before implementing anything.

**Framework:** Solid. Fine-grained reactivity, JSX, no virtual DOM; SolidStart
for SSR and routing. Chosen over Qwik for maturity and predictability.

**Runtime and package manager:** Node with pnpm.

**Monorepo tooling:** Moon. Language-agnostic, Rust-based, with caching and a
dependency graph across every language in the repo.

**Languages the monorepo must hold:** TypeScript, Rust, Go and Python.

- Rust — CLI tools, WASM, performance-critical pieces
- Go — servers and single-binary CLI tools
- Python — scripts, data work, anything adjacent to ML

→ This is why Moon over Nx: the repo is genuinely polyglot, not JS-with-extras.

## 8. Code and structure

**Organisation inside a package:** Feature folders. Everything belonging to a
feature lives together — component, logic, test and styles in the same
directory. Not split by technical role.

**TypeScript:** As strict as it goes. `strict` plus `noUncheckedIndexedAccess`,
`exactOptionalPropertyTypes` and `erasableSyntaxOnly`. Friction is the point.

**Testing:** The pyramid. Many unit tests, fewer integration tests, a few e2e.

**Error handling:** Typed errors in a union, with exhaustive matching enforced
by the compiler. Not thrown exceptions, not `Result` wrappers — discriminated
error types the compiler forces you to cover.

→ Note the consistency with section 6: errors are precise, typed and
technical all the way from the compiler to the message the user reads.

## 9. Accessibility

**Level:** WCAG 2.2 AA as the floor in every project, including private ones,
with AAA contrast on text — the greyscale palette makes AAA cheap to reach, so
there is no excuse not to.

**Verification — all four, no exceptions:**

- axe in CI on every commit
- keyboard walkthrough: no flow counts as done until it completes without a mouse
- screen reader: real VoiceOver testing on the primary flows
- lint rules, so failures surface while typing rather than in CI

## 10. Tooling

**Lint and formatting:** oxlint with Prettier. The fastest linter available,
Prettier for formatting.

> **Open risk:** he also wants a11y lint rules (section 9), and oxlint's
> `jsx-a11y` port plus Solid-specific coverage is thinner than ESLint's. If the
> rules he needs are missing, the fallback to settle is Biome-plus-ESLint or
> ESLint for the a11y ruleset alone. Flag this when the first UI package is set up.

**Commits:** Conventional commits, enforced by a hook, plus Changesets so
packages in the monorepo version independently.

## 11. The gaps, closed

Answered in a second pass, after the first version of the skill flagged them as
undecided.

**Monospace:** Commit Mono. Free, neutral, built for code, little used, and
generatable with custom settings. Closest to Instrument Sans in temperament.

**Icons:** Only where text cannot carry the information compactly enough —
status indicators, direction, close. Never decoration beside a label.
**Library: Lucide.**

**Loading states:** Progress as numbers — `42/128`, a percentage. Not a static
word, not a skeleton. Consistent with the technical voice.

**Empty states:** One plain sentence plus the single relevant action —
`No invoices` with a `Create` beside it.

**Imagery:** Greyscale at rest, full colour on hover. Instant switch, since
nothing animates — colour becomes something the user reaches for. **Never
illustrations.**

**Brand:** Never a logo. A simple favicon taken from the icon library, nothing
more.

**Exports:** Named exports only, with subpath exports per feature
(`pkg/invoices`). Matches the feature-folder layout and tree-shakes properly.

**Versioning:** Strict semver. Breaking changes always take a major.

**Documentation:** TSDoc and types, with an automatically generated site
carrying docs and metadata. **Generator: TypeDoc.**

---

## 12. The docs site

Asked as a follow-up, because "docs and metadata" above never said which
metadata.

**Metadata per export, chosen from four offered:**

- **The version it arrived in.** `@since` on every export, and `@deprecated`
  naming the version it goes away in.
- **Stability level.** `@experimental` / `@alpha` / `@beta` against stable.
- **Examples that typecheck.** Examples compiled in CI, so an example cannot
  rot.

**Offered and not chosen:** links to the source line. TypeDoc has this on by
default, so it is switched off deliberately rather than merely absent.

**Scope:** one site for the whole monorepo, with a package index — not one site
per package.

**Publishing:** built now, published once a remote exists. No remote exists yet.

**Appearance:** styled with `@ojb/tokens` — Instrument Sans, greyscale, sharp
corners, Commit Mono on code. Not TypeDoc's default theme.

---

## Cross-cutting observations

Three themes run through every answer and should shape the skills more than any
single rule does:

1. **Subtraction over addition.** No accent colour, no radius, no borders, no
   shadows, no animation, two weights, one typeface. Where a choice existed, the
   answer was consistently "less". A skill that merely lists allowed values will
   miss this; the skills must make removal the default move.
2. **Named exceptions, not soft guidelines.** Where he broke a rule he broke it
   precisely: red on text only, borders on exactly three things, serif for
   quotes only, colour in CLI only where semantic. The skills should state
   rules as absolutes with explicitly enumerated exceptions — never as "prefer"
   or "generally avoid".
3. **The platform, at its newest.** Bleeding edge with no fallbacks, native APIs
   over libraries, polyglot tooling. Combined with (1), the throughline is: let
   the platform do the work, and do nothing extra yourself.
