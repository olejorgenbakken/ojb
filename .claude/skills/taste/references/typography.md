# Typography

One typeface carries the entire design. Colour, corners and motion are the
voice's (`voices.md`), and `quiet` has none of them. Type and space are the only
instruments every voice has, so every typographic decision is load-bearing.

The sizes in `rem`, `clamp()` and `ch` are for the web. On Apple's platforms the
scale follows Dynamic Type (`platforms.md`). The apps Stabel and Backrow have
San Francisco instead of Instrument Sans (`products/stabel/brand/type.md`, `platforms.md`).

## Stated

- **Instrument Sans for everything.** Hierarchy comes from size and weight, never
  from switching typeface. Chosen over Inter and Geist because it is less
  ubiquitous, has more character, and ships a designed serif sibling. His
  criteria, verbatim: _less widespread, Geist-like, works well alongside code and
  serif._
- **Instrument Serif for pull quotes and accents only.** Standfirsts, quotations,
  the occasional numeral. Never UI. Never body text. Never a heading in an app.
- **Commit Mono, only where code actually appears** — code blocks and terminal
  output. Mono is a tool, not a design element. Do not use it for labels,
  metadata, timestamps or IDs. Chosen as the free, neutral, little-used face
  closest to Instrument Sans in temperament.
- **Two weights.** Regular for everything, medium or semibold for emphasis. A
  third weight is not available, so do not design something that needs one.
- **Fluid scale via `clamp()`.** Continuous scaling with the viewport, not steps
  at breakpoints.
- **Body text at 65–70 characters, line-height ~1.6.**

## How to implement

Five steps is enough for a system with two weights. More steps invite a
hierarchy the weights cannot support.

```css
:root {
  --font-sans: "Instrument Sans Variable", sans-serif;
  --font-serif: "Instrument Serif", serif;
  --font-mono: "Commit Mono", monospace;

  /* Fluid steps. vi (viewport-inline) respects writing mode; prefer it to vw. */
  --text-xs: clamp(0.8rem, 0.78rem + 0.1vi, 0.875rem);
  --text-sm: clamp(0.9rem, 0.87rem + 0.15vi, 1rem);
  --text-base: clamp(1rem, 0.96rem + 0.2vi, 1.125rem);
  --text-lg: clamp(1.35rem, 1.2rem + 0.75vi, 1.75rem);
  --text-xl: clamp(1.9rem, 1.55rem + 1.75vi, 2.75rem);

  --weight-normal: 400;
  --weight-emphasis: 540; /* variable axis — between medium and semibold */

  --leading-body: 1.6;
  --leading-tight: 1.15; /* display sizes only; 1.6 is wrong at --text-xl */
}

body {
  font-family: var(--font-sans);
  font-size: var(--text-base);
  line-height: var(--leading-body);
  font-weight: var(--weight-normal);
}

/* Measure is a property of the text element, not of the page or a container.
   Stated: it sits on the elements themselves, so it holds without anyone
   remembering to mark a wrapper. */
p,
li,
dd,
blockquote {
  max-inline-size: 68ch;
}

/* Stated rule 1 of the skill: remove what nobody chose. Balanced headings and
   no orphans cost nothing and are the only "polish" this system permits. */
h1,
h2,
h3,
h4,
h5,
h6 {
  text-wrap: balance;
  line-height: var(--leading-tight);
}
p {
  text-wrap: pretty;
}

blockquote {
  font-family: var(--font-serif);
}
```

## Heading levels get three sizes, not six

Stated. `h1` takes `--text-xl`, `h2` takes `--text-lg`, and **`h3` through `h6`
are all `--text-base`** — told apart from body copy by `--weight-emphasis`
alone, and from each other by position only.

All six are still declared, because the browser scales all six and five of
those sizes were never chosen. This is the narrow case where Law 3's "the
platform is the root" does not apply: the default is a scale, and a scale is
exactly the kind of value this system states for itself.

Offered and not chosen: `h4` and below dropping to `--text-sm`, which would
make a heading smaller than the text it introduces; and leaving `h4`–`h6`
entirely to the browser.

A document that needs `h4` is usually too deep. Nothing enforces that.

## Links are underlined in prose, bare in navigation

Stated. A link is `currentColor` — the palette has no accent, so hue cannot
mark it, and WCAG 1.4.1 forbids colour as the only signal anyway. **The
underline is the entire signal**, which makes it load-bearing rather than
decorative.

The underline is on by default, so any context nobody has thought about gets
the accessible answer. **Navigation is the one named exception**: inside `nav`
or `[role="navigation"]`, position is the signal and a row of underlines is
noise.

**In `soft`, a heading, a name under a picture and a table are bare as well.** Each
is on a line of its own, never in running text, so position is the signal there
too. A heading that leads somewhere has a chevron, a link out of the site has an
arrow, and a name in a table is underlined when it is pointed at. A heading over a
part of a page is `1.25rem` there: the pictures under it carry the page.

```css
a {
  color: currentColor;
  text-decoration-thickness: from-font;
  text-underline-offset: 0.15em;
}

:where(nav, [role="navigation"]) a {
  text-decoration: none;
}
```

`from-font` rather than a chosen thickness: Instrument Sans ships an underline
metric, and Law 3 says use it instead of picking a number.

Offered and not chosen: underlining on hover and focus only, which leaves a
link invisible until pointed at.

**Open point.** A link styled as a button is not covered. It is in neither
category, and `button.md` does not exist yet.

Load Instrument Sans as a **variable font** so `--weight-emphasis` can sit
between the named weights — two weights is a rule about how many you _use_, not
about which files you ship. It comes from the npm package
`@fontsource-variable/instrument-sans`, imported by `@ojb/tokens`, whose family
name ends in "Variable". Stated.

## Judgement calls this leaves open

- **Headings in apps** have only size and weight to work with. If a heading is
  not reading as a heading, increase the step or add space above it. Do not
  reach for uppercase, letter-spacing, a rule line or a colour — none of those
  are in the system.
- **`--text-xl` and above** should drop to `--leading-tight`; 1.6 leading at
  display size looks like a mistake. The stated 1.6 governs body copy.
- **Never use the serif to fix a layout problem.** Its role is semantic (a
  quotation is being marked as a quotation), not compositional.
