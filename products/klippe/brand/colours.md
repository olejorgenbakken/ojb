# The colours of Klippe

The values are in `colours.ts`. Rules marked **(proposed)** are not confirmed by the repo owner, and the others are decided.

![The seven colours with their values](colours.svg)

| Name       | For                                               | Text on it |
| ---------- | ------------------------------------------------- | ---------- |
| Deep water | Pages by night, text on what is pale, the water   | Pale stone |
| Pale stone | Cards, second buttons, text on deep water         | Deep water |
| Evening    | Pages by day, the sky in the icon                 | Deep water |
| Lichen     | The car, the main button, the ring of a selection | Deep water |
| Rock       | Layers of rock                                    | Never      |
| Brass      | The nut, and nothing else                         | Never      |
| Night      | Behind the icon in the dark, and nowhere else     | Never      |

- Every pair above has at least 7 to 1. A test counts them.
- **(proposed)** One main button in lichen on each screen, or none. What is selected has a ring, so that it is not
  told by colour alone.
- **The menus are light by day and dark by night** (chosen by the repo owner on 2026-12-29). It is night when it is
  night in the game, also when a sign made it so, and all pages follow the same rule. `Brand.Menu` has both sets:

  |                                       | Morning, midday, evening | Night      |
  | ------------------------------------- | ------------------------ | ---------- |
  | The page                              | Evening                  | Deep water |
  | Text on the page                      | Deep water               | Pale stone |
  | Ring of a selection, edge of the main | Deep water               | Lichen     |

  Cards, signs and the nut are the same in both. The car in the workshop stands in the light of the hour. Words on the
  picture of a track follow the hour too, and the sky is made lighter or darker under them.

- Signs keep the colours of real road signs, and are the only strong red, blue and green.

### Brass and metal

**Brass is the nut, and nothing else.** It is matt and orange, has six sides and a hole, and carries no picture. The one
that hangs at the top while driving has its number cut in, dark. Bronze,
silver and gold are polished, and are only the sign of an upgrade, its part on the car, and a number plate. A metal sign always has a dark
picture. Never a price, a times sign or a button.

- **How rare an upgrade is, is what it is made of** (the repo owner, 2026-12-30): matt green as painted for a common one,
  bronze as light as copper for an uncommon, silver for a rare and gold for a legendary. All of the sign is of it, and so is
  the part on the car. Cloth and tyres keep their own colour.
- They reflect the sky, the edge of the sky and the ground of the place and the hour. `Alloy.reflected` does it.
- Colour is not all that tells. Bronze is the darkest and has round corners. Silver is the lightest and has cut ones. Gold
  is the most polished, and has a groove too.
- **The level is how many there are of one simple thing** in the picture, never a number on it. What is tall stands in a row,
  and what is wide lies on top of each other. A fourth level turns the sign to gold.

### The signs of the 17 upgrades

What takes the place of the signs above, when the rules of the 17 upgrades are in the game (the repo owner, 2026-12-31). They
are drawn by `Badge.swift`, and until then nothing in the game shows them.

- **One thing is told in one way.** The kind is the shape and the colour of the board, how rare is the frame, which one is the
  picture, and the level is bolts in the frame, one to four.

  | Kind   | Shape         | Board     |
  | ------ | ------------- | --------- |
  | Speed  | Leans forward | `#A8411C` |
  | Air    | Round on top  | `#1F5C99` |
  | Safety | A shield      | `#34465C` |
  | Nuts   | Six sides     | `#5A611A` |

- A common one has a painted frame, and then come bronze, silver and gold. **(proposed)** Bronze has one line cut into the
  frame, silver two and gold three, so that it is not told by the colour alone.
- **A car has a wide board** with its own outline from the side, taken from the model. The frame of a common car is lichen as
  the car is, and the others have the metals.
