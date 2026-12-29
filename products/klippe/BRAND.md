# What Klippe looks like

The rules for the game, the icon and the App Store. `BRAND-LIST.md` has what is left to change. Rules marked
**(proposed)** are not confirmed by the repo owner, and the others are decided.

## The look

**A homemade car leaps between pieces of pale road, high up, and each piece is held by the place it is in.** The leap, the fall and the
car that is screwed together are what is felt.

| It is                                                  | It is not                                           |
| ------------------------------------------------------ | --------------------------------------------------- |
| A quiet platformer from around 2001, sharp on a screen | A copy of a game, or its characters, art or sounds  |
| Few, large shapes with clear edges                     | Cliffs everywhere, small detail or noise            |
| Rock in layers, always held up by something            | Things that hover, a storm or something that chases |
| Something about to give way                            | Calm. Water is never the subject of a picture       |

In a picture for the icon, the logo or the store, the car is in the air, tips over or has lost something.

## Colours

| Name       | Value     | For                                               | Text on it |
| ---------- | --------- | ------------------------------------------------- | ---------- |
| Deep water | `#2C2440` | Pages and panels, text on what is pale, the water | Pale stone |
| Pale stone | `#F3E7D6` | Cards, second buttons, text on deep water         | Deep water |
| Evening    | `#F0C3AE` | The sky in the icon and in the workshop           | Deep water |
| Lichen     | `#C9D24A` | The car, the main button, the ring of a selection | Deep water |
| Rock       | `#A9637A` | Layers of rock                                    | Never      |
| Brass      | `#E3A733` | The nut, and nothing else                         | Never      |

- Every pair above has at least 7 to 1. `Brand.swift` has the colours, and a test counts them.
- **(proposed)** One main button in lichen on each screen, or none. What is selected has a ring, so that it is not
  told by colour alone.
- **(proposed)** The menus look the same day and night. The world has the light, and the menus are what stays.
- Signs keep the colours of real road signs, and are the only strong red, blue and green.

## Type

- **Dela Gothic One** for the name, titles, names of parts and places, prices, results and main buttons. Never for a
  sentence, never below 13 points, and never made bold or slanted.
- **Instrument Sans**, regular and semibold, for all else. Numbers that change while driving use it, since its
  digits have one width.
- **(proposed)** The plates on the signs keep their narrow letters, drawn as on real signs.
- Both are under the SIL Open Font License, and have their licence in `licences`, which goes in the app. Dela Gothic
  One is cut to the Latin letters. Neither has a reserved name, so the cut may keep its own.

## The logo

The name in four layers of rock, where the last letter falls under the car. `logo-light.svg` in `ios/store/pictures`
is for what is pale, and `logo.svg` in `ios/App/Assets.xcassets` for deep water and night.

- **(proposed)** Clear space: the height of the first layer of the K on all sides. The file has less.
- **(proposed)** At least 120 points wide with the car. Smaller than that, use the icon.
- Never straightened, outlined, shaded, in other colours or on a busy picture. Over the world it has a panel.
- In text the name is Klippe, with one capital letter.

## The icon

The car tips over an edge that gives way. `ios/App/AppIcon.icon` has light and dark, and Apple makes the clear and
tinted ones from it. No words, no water and no border in it.

## The world

- **The road is the palest large thing, everywhere and at every hour.** Nothing else is as pale, so a landing is
  seen at speed. This wins over every other rule here.
- **Nothing hovers.** Every piece of road is held by something that belongs to the place and is seen in the leap.
- **Rock** is flat stones on each other, in three to five tones of one place, with cut and uneven edges.
- **Water** is still, dark and far down, with faint rings. **(proposed)** A clear ring spreads where something falls
  in. No waves, foam or glitter.
- **Each place has a ground, a shape and a support of its own**, and not another colour of the same rock (the repo
  owner, 2026-12-29). It is known by its shape at night, in rain, in snow and in dust. What binds them is the pale
  road, the car, the signs, the few flat colours and the way down. Klippe is the drop, and not the kind of stone.
- **(proposed)** The places, where the repo owner chooses between A and B:

  | Place    | Shape and ground                  | Holds the road up        | Seen nowhere else        | Main colour |
  | -------- | --------------------------------- | ------------------------ | ------------------------ | ----------- |
  | Canyon   | High walls in layers, deep water  | Stacks of flat stone     | An arch over the road    | Red brown   |
  | Desert A | Long dunes                        | Old timber               | Very large ribs          | Orange      |
  | Desert B | An empty plain                    | The arches of a waterway | Arches in two storeys    | Orange      |
  | Forest A | Tall trunks close by, moss        | Wide stumps              | Birches among spruces    | Deep green  |
  | Forest B | Crowns to the horizon, no ground  | Living trees             | Being above the trees    | Leaf green  |
  | Peaks A  | Steep points with snow, low cloud | The tops of mountains    | The points               | Blue grey   |
  | Peaks B  | Blocks of ice that lean           | Pillars of ice           | Ice that shines at night | Blue green  |
  | Sea A    | Open water close below, new       | Wooden piles             | A lighthouse             | Blue        |
  | Sea B    | Open water close below, new       | Boats at anchor          | The boats                | Dark green  |
  | Roofs    | An old town, new                  | Houses                   | Lit windows              | Brick red   |

- **Light** follows the hour where the player is: low and cool in the morning, high and clear at midday, warm with
  long shadows in the evening, and moonlight on the road at night. The lamps of the car are on at night.
- **Weather** is told by what is in the air and how far one sees. It never changes the colour of the rock so much
  that the place is another.

## The car

- Lichen green, a low box with an open deck, and four large dark wheels with a nut of brass.
- Few parts, each a simple shape that is known from behind and at the size it has on a phone.
- What is bought is seen on the car, where it sits. **(proposed)** Parts are pale stone or grey metal, so that they
  stand out from the body, and what is lost leaves a hole, a stump or a bolt.
- **(proposed)** The four blocks on the deck are the parts that are left.

## The nut

One model, the same on the road, at the top, in prices and on the cards. What is gained and `×` lie over its edge in
deep water with a line of pale stone.

## Signs and windsock

- Signs are still, and look like real road signs that belong to no country. Their posts stand on the rock.
- The windsock has bands of rock and pale stone. It is only at the top while driving and on the cards of the tracks.

## The menus

- Panels of deep water and cards of pale stone, as in the drawing the repo owner chose. **(proposed)** Corners of 12
  points. No shadows, and no lines around cards.
- Text is never right on the rock. On the sky it is, when `Ink` has made sure that it can be read.
- An empty place in the shop has a dashed line, and nothing moves up.
- There are at most three things for sale, and one window at the top while driving.

## Motion and sound

- **(proposed)** What moves in the menus has weight: it leaves fast, lands and is still. 0.5 seconds at most, once.
- **(proposed)** The last letter of the logo falls once, when the game is opened. Not with Reduce Motion.
- **(proposed)** Nothing in the menus moves by itself except the windsock.
- The sound is `toybox`, a small wooden car, and stays. **(proposed)** A part that falls is heard hitting the water.

## App Store

- Pictures are true screens from the build that is submitted, in the frame in `ios/store/pictures`. Nothing is
  drawn in that the game does not show.
- **(proposed)** The first shows a leap, and the second a fall. The workshop comes third.
- **(proposed)** Words are at most six, in Dela Gothic One, and say what the player does.
