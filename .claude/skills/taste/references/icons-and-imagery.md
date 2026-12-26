# Icons, imagery and brand

Everything non-textual on screen. In a system with no accent colour and no
ornament, these are the only places visual interest can enter — which is exactly
why each is tightly fenced.

## Stated

- **Icons only where text cannot carry the information compactly enough** —
  status indicators, direction, close. **Never decoration beside a label.**
  A button reading `Save` does not get a disk icon.
- **Library: Lucide.** Consistent 2px stroke, neutral, broad coverage.
- **SF Symbols for actions on iPhone and Mac.** Stated. The system draws them to
  match its own buttons, and people know them. Lucide stays on the web and in the
  app icon. A symbol in a toolbar always has a label, which is its name to
  VoiceOver and its help text on a Mac.
- **A picture of a thing is in full colour**, on every platform. It is there so
  the thing is recognised, and a cover without its colours is a worse cover.
- **Greyscale at rest and colour on hover is for editorial pages only**, where a
  picture sets a mood. No product here has one yet, so it is not in `base.css`.
- **Lists are rows with a small picture. The overview is made of pictures**:
  shelves to swipe on a phone, a grid that follows the window where there is
  room.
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

The database names the picture of a row after its proportions, `poster_image`,
`square_image` or `wide_image`, and `PICTURES` in `packages/tokens/src/data` is
the frame it gets.

- **Fitted, never cropped.** Sources mix covers, icons and wide art, and a crop
  removes what makes a cover recognisable. What is left of the frame is
  `--surface`. _Mine, not stated._
- **A missing picture is an empty frame**, so names stay in line. No drawn
  placeholder: that would be an illustration.
- **The name beside a picture is its text**, so its `alt` is empty. An `alt`
  would say the name twice.
- **A list gets the small version**, about 300 pixels, from `small_image` in the
  database. A page about one thing gets the original.
- The palette stays neutral around pictures. They are the only colour.

## Brand

There is no logo, no wordmark file, no brand colour, and no illustration
system. The favicon and the app icon are one Lucide glyph, `library`. Stated.

```html
<link rel="icon" href="/favicon.svg" type="image/svg+xml" />
```

Use an SVG favicon with `currentColor` and a `prefers-color-scheme` rule inside
it, so the tab icon follows the OS mode like everything else. Pick a glyph that
reads at 16px — Lucide icons with interior detail do not.

**All icons come from one drawing**, `icon.svg` in the product's folder.
`pnpm generate:icons` makes the favicon, the home screen icons and the layered
icon for iPhone and Mac from it, and `pnpm generate:check` fails when they differ.

It can be edited in Figma: open the file, change it, choose Outline stroke, and
export it as a 24 by 24 SVG over the old one. It must be filled shapes, because
Apple's icon format does not draw strokes.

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
