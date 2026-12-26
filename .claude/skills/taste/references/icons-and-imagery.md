# Icons, imagery and brand

Everything non-textual on screen. In a system with no accent colour and no
ornament, these are the only places visual interest can enter — which is exactly
why each is tightly fenced.

## Stated

- **Icons only where text cannot carry the information compactly enough** —
  status indicators, direction, close. **Never decoration beside a label.**
  A button reading `Save` does not get a disk icon.
- **Library: Lucide.** Consistent 2px stroke, neutral, broad coverage.
- **Imagery is greyscale at rest and full colour on hover.** An instant switch,
  since nothing animates. Colour becomes something the user reaches for rather
  than something the page asserts.
- **Never illustrations.** No mascots, no spot illustrations, no decorative
  graphics, no empty-state artwork.
- **Never a logo.** A simple favicon taken from Lucide, and nothing else. The
  project's name set in Instrument Sans is the entire identity.

## Icons

```tsx
/* Information-bearing: the status is the icon's job, text would cost a column */
<TriangleAlert aria-label="Overdue" />

/* Decoration: forbidden. The word already says it. */
<Save aria-hidden /> Save
```

Stroke width must match the weight of the text beside it. Lucide's 2px default
reads heavy next to `--weight-normal` body copy at small sizes — set
`stroke-width: 1.5` for inline icons and keep 2px only at `--text-lg` and above.

Size icons in `em` so they track the type (`form-space-motion.md`), never in px:

```css
.icon {
  inline-size: 1em;
  block-size: 1em;
  stroke-width: 1.5;
}
```

Icons inherit `currentColor` always. An icon never carries `--danger` on its
own — it carries it because the text it sits with does.

**Accessibility:** an information-bearing icon needs `aria-label`; a decorative
one would need `aria-hidden`, but decorative icons do not exist here, so
encountering `aria-hidden` on an icon is a sign the rule has been broken.

## Imagery

```css
img {
  filter: grayscale(1);
  transition-duration: 0s; /* instant, per the motion rule */
}

/* Colour on hover — and on focus, so the effect exists without a mouse */
img:hover,
a:hover img,
a:focus-visible img {
  filter: grayscale(0);
}
```

`:focus-visible` is included deliberately. He chose hover and did not ask for
focus; the colour shift carries no information, so hover-only does not breach
WCAG 1.4.1 — but a keyboard user reaching an image link and seeing nothing
change is a worse experience for no gain. **Flag this as an addition** rather
than assuming it; it is the one place here that goes beyond what he said.

Greyscale is applied in CSS, not baked into the asset, so the colour version is
always what is stored. Never ship a pre-desaturated file.

## Brand

There is no logo, no wordmark file, no brand colour, and no illustration
system. The favicon is one Lucide glyph. For subscriptions it is `receipt`.
Stated.

```html
<link rel="icon" href="/favicon.svg" type="image/svg+xml" />
```

Use an SVG favicon with `currentColor` and a `prefers-color-scheme` rule inside
it, so the tab icon follows the OS mode like everything else. Pick a glyph that
reads at 16px — Lucide icons with interior detail do not.

## Judgement calls this leaves open

- **"Where text cannot carry it compactly enough" is a judgement, and the bias
  is toward text.** If you are unsure whether an icon is information-bearing,
  it is not. Remove it.
- **Empty states get no artwork** (`form-space-motion.md`): a sentence and one
  action. The absence of illustration is not a gap to fill.
- **Icon-only buttons** still need an accessible name, and they fail the
  "compactly enough" test in most layouts that are already airy. Prefer the
  word; reserve icon-only for genuinely universal glyphs — close, back,
  external link.
