# Platforms

This repo is not a web repo. It holds web, iOS, macOS, Android, TUI and CLI
targets, grouped per product — `products/notes/{web,ios,android,tui,cli}` —
because everything belonging to one thing belongs together. The rejected
alternative, a top-level `ios/` and `android/`, splits one product across five
directories.

Law 3 says the platform's defaults are the root. Six platforms means six sets of
defaults, and they do not agree with each other or, in places, with this skill.
This file is the only place in the skill where an absolute is **scoped** rather
than universal.

## The split: form follows the platform, everything else follows the taste

Stated. When the taste collides with a platform convention:

| Dimension                                                              | Who wins     |
| ---------------------------------------------------------------------- | ------------ |
| Corners and radius                                                     | The platform |
| Shadows and elevation                                                  | The platform |
| The look of a native control — switch, picker, sheet, tab bar, nav bar | The platform |
| Typeface, weights, type scale, measure, leading                        | The taste    |
| Colour, modes, the absence of an accent                                | The taste    |
| Spacing scale and density                                              | The taste    |
| Authored animation                                                     | The taste    |
| Language, voice, error text, empty states                              | The taste    |
| Icons and imagery                                                      | The taste    |
| Accessibility targets                                                  | The taste    |

So an iOS app has iOS corners and iOS sheets, and it has Instrument Sans,
a greyscale palette, airy spacing and impersonal English. It is recognisably
his without fighting the platform it runs on.

Offered and not chosen: the taste winning everywhere, which would put sharp
corners on Android and contradict what he said about designing with the
platform; and the platform winning outright on native, which would leave the
taste applying only to web, TUI and CLI, and then it would not be one taste.

## Navigation

Stated. **The app is called Personal and opens on an overview**: a list of
sections, tap in and go back, the same on iPhone, Mac and web. No tab bar. On the
web the sections are plain links at the top of every page.

## Per platform

**Web.** The stated rules stand in full, including `--radius: 0`. This is not
an exception to the split: Law 3's test asks whether a stated rule _differs_
from the default, and radius 0 is exactly such a rule, named in the absolutes
table and enforced by `no-radius`. `base.css` therefore overrides the browser's
corners, and leaves alone every default nothing disagrees with — `::backdrop`,
`:disabled`, selection, box-sizing, image overflow. (**Reading, not his words:**
the collision question was asked about Material and iOS. That "form follows the
platform" does not reach back and reopen radius on the web is the reading taken
here, because the web rules were stated directly and in detail. One sentence
reverses it.)

**iOS and macOS.** SwiftUI's own corner radii, materials and control
appearances. Dynamic Type must keep working, so the type scale maps onto text
styles rather than replacing them with fixed sizes. A `List` looks like a
`List`.

**Android.** Material's elevation and shape scale. The greyscale palette goes
in as a `ColorScheme` built from the generated colour resources; the shape scale
does not get zeroed.

**TUI.** The terminal is the platform: its colours, its box-drawing, its
conventions. No radius exists to argue about. The greyscale palette collapses
to the terminal's own foreground and background wherever it can, so a user's
theme is respected rather than overridden.

**CLI.** `cli.md` governs, and it already agrees with Law 3: stdout and stderr
are the interface, progress is numbers, and no part of it draws a box it was
not asked to draw.

## How a token reaches each platform

Law 3 answers this, and the answer is the same every time: **whatever the
platform already uses to hold a colour that changes with the appearance.** No
target gets a generated API, because on all three the platform resolves the
mode itself and generated code would resolve it once, at the wrong time.

| Platform    | What is generated                                | How it is read               |
| ----------- | ------------------------------------------------ | ---------------------------- |
| Web         | `colour.css`, derivation intact                  | `var(--fg-muted)`            |
| iOS / macOS | `Colours.xcassets/<name>.colorset/Contents.json` | `Color("fg-muted", bundle:)` |
| Android     | `values/colors.xml`, `values-night/colors.xml`   | `@color/fg_muted`            |
| TUI         | nothing yet — see the open points                | —                            |

Two consequences worth stating, because both look like omissions:

- **There is no `enum Colour` and no `Colour.kt`.** A generated Swift enum would
  be a second name for every token and a file to keep in step, replacing a
  lookup the platform does for free. The asset catalog carries both appearances
  in one file; that is the whole mechanism.
- **The hyphen becomes an underscore on Android**, because resource names take
  no hyphens. That is the only name translation in the system, and it happens in
  the emitter, not in the source.

Only the web keeps the derivation live, as `calc()` and `oklch(from …)`. The
others cannot evaluate either, so they get numbers resolved per mode — which is
why a seed change needs `pnpm generate:tokens` in the same commit.

## Platform-provided motion is not authored animation

"Nothing animates" forbids animation **you write**. A navigation push on iOS, a
Material ripple, a `<dialog>` opening — those are how the platform behaves, not
styles anyone chose, and Law 3 says leave them. Do not disable them, and do not
add to them.

_Derived from Law 3's test rather than stated. Flagged as such._

## Open points

- **Which platform a product starts on** is decided per product, and nothing
  here says one is primary.
- **Tokens reach these platforms by generation** from a single source — see
  `global-first.md`. CSS, `Colours.xcassets` and `values/` + `values-night/`
  are generated today; the ANSI output for the TUI is not, because a terminal
  answers none of the questions the other three do — it has no appearance query
  and no alpha channel.
- **Testing and lint per platform** are undecided. The taste check reads CSS
  and TypeScript only; it has nothing to say about Swift or Kotlin.
- **Which TUI and CLI language** — `stack.md` names Rust and Go both, without
  splitting them by use.
