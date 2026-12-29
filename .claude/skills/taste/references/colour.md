# Colour

There is no palette. There is a lightness axis, and the colours of a brand.

**Colour can always be used where the brand makes it make sense.** Stated on
2026-12-28. Stabel has its colours in `stabel.md`, and Backrow has coral, `#FF7955`,
which is a fill and never text.
A brand's colours are tokens in a voice, never written by hand in an app. What
follows is for a product without a brand.

**Saturation is the voice's**, not this file's — `voices.md`. Everything below
describes `quiet` and `soft`, which are both grey. `stabel` has a palette and a
`--brand`, stated, and `voices.md` has it. How saturated a playful product may be, and toward
which hue, is an open question and deliberately unanswered: a voice carries the
colour language, and an app does not choose a colour. The contrast floors on this page
are **not** a voice's to change at all.

## Stated

- **No accent colour at all.** Black, white and grey only. Colour reaches the
  screen through content and syntax highlighting — never through the UI. Pictures
  are content and keep their colours; see `icons-and-imagery.md`.
- **A picture may colour the page behind it**, in `soft`. Stated. The colour comes
  from content and never reaches a button or a menu. `TONE` in
  `packages/tokens/src/data/source.ts` takes the hue from the picture and the
  lightness from a grey, so AAA holds for every picture. `tone.test.ts` measures
  that. Never raise its numbers without the test.
- **Pure greys, zero saturation.** Neither warm nor cool. Chroma is `0`, not
  "nearly 0".
- **Light and dark are equals** and follow the OS. Both are designed from the
  start.
- **OKLCH with relative colour syntax.** The palette derives from a few seed
  values rather than being enumerated.
- **Pure white is allowed; pure black is not.** Dark mode stops short of `#000`
  because pure black is punishing on OLED.
- **Red is permitted on text and icons only** — never as a background fill.
  Surfaces stay grey. Red therefore means exactly one thing: error or
  destructive. It is the only colour in the system, so it must never appear
  decoratively.
- **Focus is a `currentColor` outline** with an offset. It needs no accent
  colour and works identically in both modes.
- **Chart series are distinguished by pattern, shape or a label**: hatching, dashing,
  marker shape. This survives print and colour blindness. **Colour may be used too, where it
  makes the chart better.** Stated on 2026-12-28. It is never the only thing that tells two apart.

## How to implement

The live implementation is `packages/tokens/src/colour/colour.css`. **If this
file and that file disagree, the token file is right** — it is the one the
browser reads.

Two seeds per mode, swapped by the media query. Everything else derives, so
moving a seed moves the whole system coherently.

An app may let him choose light or dark over the system's choice. On the web that
is `<html data-scheme="light">` or `"dark"`, set before the first paint, and it
swaps the same seeds. Without it the system decides.

**The constraint that shapes the derivation:** `light-dark()` cannot be the
origin of a relative colour. It resolves at used-value time, while
`oklch(from …)` needs an absolute colour at computed-value time. So the seeds
are **lightness scalars**, not colours, and relative syntax is used only where
the origin is already absolute.

```css
:root {
  color-scheme: light dark;
  --l-bg: 1; /* white is allowed */
  --l-fg: 0.18; /* pure black is not */
  --dir: -1; /* direction a raised surface moves from the background */
  --fg-dir: 1; /* direction a text tier moves from the foreground */
}

@media (prefers-color-scheme: dark) {
  :root {
    --l-bg: 0.18;
    --l-fg: 0.93;
    --dir: 1;
    --fg-dir: -1;
  }
}

:root {
  --bg: oklch(var(--l-bg) 0 0); /* absolute, so it can be an origin */
  --fg: oklch(var(--l-fg) 0 0);

  --surface: oklch(calc(var(--l-bg) + 0.04 * var(--dir)) 0 0);
  --surface-2: oklch(calc(var(--l-bg) + 0.08 * var(--dir)) 0 0);

  /* 0.17 is the largest offset clearing AAA on --surface-2 in both modes. */
  --fg-muted: oklch(calc(var(--l-fg) + 0.17 * var(--fg-dir)) 0 0);

  --line: oklch(from var(--fg) l c h / 0.18); /* relative: origin is absolute */
  --line-field: oklch(from var(--fg) l c h / 0.8);

  --danger: light-dark(oklch(0.42 0.168 25), oklch(0.78 0.128 25));
}
```

**Two text tiers, not three.** A `--fg-subtle` at offset 0.38 existed and was
removed: measured, it reached 3.20:1 on dark `--surface-2`, below even the AA
floor, and the offset that would fix it (0.29) put it 0.12 from `--fg-muted` —
close enough that the two stopped reading as separate tiers. Where a third tier
seems necessary, the answer is a smaller size or more space.

**Two line weights, because the stated exceptions are two different things.**
`--line` is decoration — table rules, which also carry zebra, and the edge of a
floating layer. At 1.20:1 in light mode it is below WCAG 1.4.11 and must never
be the only thing identifying a control. `--line-field` exists for the form
field, where the border is its only affordance, and 0.8 is where light mode crosses
3:1.

**Every number above is measured, not picked.** Changing any of them means
recomputing the contrast table for both modes against all three surfaces. The
earlier values were chosen by eye and three of them failed the stated targets
while their own comments claimed otherwise.

**The two direction variables:** in light mode a raised surface is _darker_ than
white, because white is the ceiling; in dark mode it is _lighter_ than the
background. Muting text moves it the opposite way — toward the background — so
`--fg-dir` is always the negation of `--dir`. Writing a second set of values per
mode instead of flipping these two means the derivation is wrong.

```css
/* Red is a foreground, never a fill. There is no --danger-bg, by design. */
.error {
  color: var(--danger);
}
.error svg {
  fill: currentColor;
}

/* Works wherever the text stands on the page. A control with a fill
   sets outline-color: var(--fg). 2px is WCAG 2.4.13. */
:focus-visible {
  outline: 2px solid currentColor;
  outline-offset: 2px;
}
```

## Judgement calls this leaves open

- **Do not add `--danger-bg`, `--success`, `--warning` or `--info`.** They were
  explicitly refused. Success is conveyed by the text saying so, and by the
  thing having visibly happened.
- **Disabled state has no token, and needs none.** Removing `--fg-subtle` took
  the obvious answer with it, and keeping it as `--fg-disabled` was offered and
  refused. That looked like a gap for a while; Law 3 closed it. The platform
  already greys a disabled control, per OS and per engine, with the behaviour
  its users recognise — and nothing in this skill disagrees with it, so the
  platform's answer is the answer. `base.css` therefore styles `:disabled` not
  at all. The rule that remains: never reduce opacity on a container, because
  it drags everything inside along.
- **Selected and hover states** move one surface step. That is the entire
  vocabulary — there is nothing else to reach for.
- **Syntax highlighting is content, not UI**, so it may be in colour. Pick a
  theme once and token it; do not let it leak into interface chrome.
- **Charts:** build the pattern vocabulary before the first chart, not per
  chart — solid, 45° hatch, dotted, dashed, cross-hatch, in that order — so two
  charts in the same project never disagree. Shape applies to markers and
  legend keys together, or the legend stops working.
