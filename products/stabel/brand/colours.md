# The colours of Stabel

Everything here is stated by the repo owner unless it says otherwise. The values are in `colours.ts`. The website reads `@ojb/tokens/stabel.css`, and the apps read `swift/Stabel.swift`.

![Every colour with its value, by day and by night](colours.svg)

| Colour                    | Means                                               | In Swift     |
| ------------------------- | --------------------------------------------------- | ------------ |
| Yellow, `--brand`         | Training, progress, and what can be pressed. A fill | `.brand`     |
| `--brand-text`            | The brand as text, a symbol or a line               | `.brandText` |
| Green, `--area-food`      | Food                                                | `.food`      |
| Violet, `--area-recovery` | Sleep and rest                                      | `.recovery`  |
| Rose, `--area-heart`      | Pulse and what is burned                            | `.heart`     |
| Blue, `--area-weight`     | Body weight                                         | `.weight`    |
| Orange, `--near`          | Not there yet, with a symbol as well. A fill        | `.near`      |
| Red, `--danger`           | Pain, and what deletes                              | `.danger`    |
| `--on-brand`              | What stands on yellow and orange                    | `.onBrand`   |
| `--on-area`               | What stands on the other five                       | `.onArea`    |

- **One yellow, the same in light and dark, for the icon, the app and the website.**
  Stated: the colour must work everywhere.
- **Yellow is a fill and never text on a light page.** It cannot be read on white,
  and darkened until it can, it is brown again. Text, symbols and lines use
  `--brand-text`: near black by day, and the yellow by night. What stands on the
  yellow is near black in both modes. Tests measure every pair.
- **Everything around it is plain.** The website has near white and near black
  pages, the apps have the pages of the system, and the room around the 3D body
  follows the mode and the time of day (`stabel-body.md`). A warm grey beside the yellow is seen as brown.
- **The 3D body is always lit with the yellow itself**, by day too.

Derived, and not confirmed by him: the exact yellow, `--brand-text`, orange for not there yet so that it is not taken
for the brand, food in green, and the exact hues of the other areas.
