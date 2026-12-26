# Writing CSS

`form-space-motion.md` and `colour.md` say what the values are. `global-first.md`
says where a decision lives. This file says how the CSS itself is written — the
mechanics that keep the other two enforceable.

## Stated

- **CSS is always nested**, but nesting is for **state and variants only** —
  `&:hover`, `&:focus-visible`, `&[data-open]`, `@media`, `@container`. Structure
  is never nested. In practice that is one level.
- **Tokens are mandatory.** Any value that exists in `@ojb/tokens` is referenced
  as `var()`, never written out.
- **Everything else is a named variable too.** A one-off number becomes a local
  custom property at the top of the rule, not a literal in the middle of it.
- **No classes.** Components are styled by element type and by ARIA or data
  attributes — `button`, `[role="tab"]`, `[data-state="open"]` — inside
  `@scope`. The class is gone as a concept.
- **No inline styles. No exceptions.** There is no `style` attribute, including
  for custom properties.

## No classes: why this is affordable

A class is a name invented to hold styling. Dropping it forces every styling
hook to be something that was already true about the element — its type, its
role, its state. Two consequences, both wanted:

1. **Styling follows semantics.** You cannot style the open state without
   `[data-state="open"]` or `[aria-expanded="true"]` actually being on the
   element — which is the same attribute a screen reader needs. `accessibility.md`
   stops being a separate pass and becomes a precondition for the CSS working at
   all.
2. **A wrong name cannot exist.** `.card--featured-v2` is unwritable. There is
   no invented vocabulary to drift.

```css
/* Right: the element and its real state. */
@scope (dialog) {
  :scope {
    border: var(--hairline) solid var(--line);
    padding: var(--space-lg);

    &[open] {
      /* state nests; structure does not */
    }
  }

  button[aria-pressed="true"] {
    font-weight: var(--weight-emphasis);
  }
}
```

```css
/* Wrong: a name invented to hold styling. */
.dialog-wrapper .dialog__body--large {
}
```

Prefer **ARIA state over `data-` state** where an ARIA attribute exists for it:
`aria-expanded`, `aria-pressed`, `aria-current`, `aria-invalid`, `aria-busy`.
Reach for `data-` only when nothing in ARIA describes the state, so the two never
disagree about the same fact.

`@scope` is what makes this work without classes — it bounds the selectors to a
subtree, so plain element selectors stop being global. Without it, `button { }`
would be a repo-wide claim.

## Nesting: state in, structure out

The point of the limit is that nesting by structure binds the stylesheet to the
markup. Move a wrapper and the styling breaks, in a way nothing reports.

Inside a rule:

- `&:hover`, `&:focus-visible`, `&:disabled`, `&[aria-expanded="true"]`
- `@media`, `@container`, `@supports`
- `&::before`, `&::marker`, and the other pseudo-elements

Not inside a rule:

- a child element — it gets its own rule
- a descendant combinator standing in for a child
- a second unrelated selector

```css
/* Right — everything about one thing in one place. */
input {
  border: var(--hairline) solid var(--line-field);

  &:focus-visible {
    outline: var(--hairline) solid currentColor;
  }

  &[aria-invalid="true"] {
    color: var(--danger);
  }

  @container (inline-size > 40ch) {
    inline-size: var(--measure);
  }
}

/* Wrong — the label's styling now depends on sitting inside the field. */
input {
  label {
    /* ... */
  }
}
```

## Variables: tokens, then local names

```css
/* Right. */
@scope (main) {
  :scope {
    --sidebar-ratio: 0.28;

    display: grid;
    grid-template-columns: calc(100% * var(--sidebar-ratio)) 1fr;
    gap: var(--space-md);
  }
}

/* Wrong — 0.28 means nothing, and --space-md exists. */
@scope (main) {
  :scope {
    display: grid;
    grid-template-columns: calc(100% * 0.28) 1fr;
    gap: 1.25em;
  }
}
```

The local custom property goes at the top of the rule, before the declarations
that use it, so the numbers a rule depends on read as a small header.

**A local variable that appears twice has outgrown local.** Per Law 4 it is a
value, not an abstraction, so it goes to `@ojb/tokens` on the second use — not
the third.

## No inline styles: what replaces them

The rule is absolute, and it is only affordable because Law 3 already holds.
Nearly every historical reason to reach for `style=` is now a platform feature:

| Was an inline style                  | Now                                                                         |
| ------------------------------------ | --------------------------------------------------------------------------- |
| Positioning a tooltip, menu, popover | `anchor-name` / `position-anchor`, native anchor positioning                |
| Showing a modal above everything     | `<dialog>`, `popover`, the top layer                                        |
| A progress bar's width               | `<progress>`, or `::-webkit-progress-value` against the element's own value |
| Height of an opening accordion       | `interpolate-size: allow-keywords` with `calc-size()`                       |
| Sizing a textarea to its content     | `field-sizing: content`                                                     |
| Theme switching                      | `light-dark()` and `color-scheme`                                           |
| A computed colour                    | relative colour syntax, `oklch(from …)`                                     |
| Staggering a list                    | nothing to stagger — `form-space-motion.md` forbids animation               |

So the question "how do I get this runtime value into CSS without `style`?" is
usually the wrong question. Ask first which native feature now owns the problem;
`stack.md` carries the list and is explicitly a floor, not a ceiling.

**When a value is genuinely arbitrary and no native feature covers it**, the
answer is not an inline style. It is either a discrete state expressed as a data
attribute, or — if it truly cannot be discretised — a local exception under
`global-first.md`, which means a `GLOBAL-DEBT(owner):` marker with a removal
condition, and asking before writing it.

## What is checked mechanically

`scripts/taste/rules.mjs` enforces the checkable part:

| Rule                 | Catches                                    |
| -------------------- | ------------------------------------------ |
| `no-inline-style`    | A `style=` or `style={{` attribute in TSX  |
| `no-class-attribute` | `class=`, `className=`, `classList` in TSX |
| `no-class-selector`  | A class selector in CSS                    |

Nesting depth is not checked. A regex cannot count brace depth reliably, and the
rule as stated ("state and variants only") is about _what_ is nested rather than
how deep, which a linter cannot see at all.

## Judgement calls this leaves open

- **Nesting depth has no mechanical check**, so the one-level rule rests on
  review. If it drifts, the fix is a real CSS parser in the checker, not a
  cleverer regex.
- **`@scope` has no polyfill and never will**, which is the point, but it does
  mean a stylesheet written this way cannot be reused anywhere with a support
  floor below it. That is consistent with "bleeding edge, no fallbacks" and worth
  knowing before a package is published for outside use.
- **Solid renders `class`, not `className`.** The checker rejects both. If a
  library's typed props require passing a class through, that is a local
  exception and takes the debt marker.
- **Utility classes were never discussed.** The no-class rule removes them by
  construction, but it was answered as a question about component classes. Say if
  a utility layer was meant to survive.
