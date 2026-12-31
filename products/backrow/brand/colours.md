# The colours of Backrow

Everything here is decided by the repo owner unless it says otherwise. The values are in `colours.ts`. The greys are the ones all products share. The app reads
`Color("backrow/brand", bundle: .tokens)`, and the website `@ojb/tokens/backrow.css`.

![Coral and what stands on it, with their values](colours.svg)

| Name         | Means                                                                 |
| ------------ | --------------------------------------------------------------------- |
| `brand`      | Coral, the same by day and by night. A fill, and the tint of a button |
| `on-brand`   | What stands on coral. White never does                                |
| `brand-text` | The text colour, day and night                                        |

- **Coral is never text or a thin line.** Coral that can be read is almost the red of `--danger`.
- **Coral alone never shows a state.** It needs a second sign with 3:1, such as a checkmark.
- **It is final when it is seen on a real screen.** If text cannot be read on it in Apple's glass, the lighter `#FF8A6B`
  is the way back.
- Pages, groups and text in the app have Apple's colours. `coordination` took this from the app being Apple's own.

## Not chosen

- **`#FF8A6B`**, the first one: a little pale.
- **`#FE8448`**, toward orange, and **`#FEA88E`**, a calm peach that is the weakest on a white page.
