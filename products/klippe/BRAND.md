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
| Deep water | `#2C2440` | Pages by night, text on what is pale, the water   | Pale stone |
| Pale stone | `#F3E7D6` | Cards, second buttons, text on deep water         | Deep water |
| Evening    | `#F0C3AE` | Pages by day, the sky in the icon                 | Deep water |
| Lichen     | `#C9D24A` | The car, the main button, the ring of a selection | Deep water |
| Rock       | `#A9637A` | Layers of rock                                    | Never      |
| Brass      | `#E3A733` | The nut, and nothing else                         | Never      |

- Every pair above has at least 7 to 1. `Brand.swift` has the colours, and a test counts them.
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

## Type

- **Dela Gothic One** for the name, titles, names of parts and places, prices, results and main buttons. Never for a
  sentence, never below 13 points, and never made bold or slanted.
- **Instrument Sans**, regular and semibold, for all else. Numbers that change while driving use it, since its
  digits have one width.
- **(proposed)** The plates on the signs keep their narrow letters, drawn as on real signs. Small letters are drawn
  the same way.
- **No name of a thing is written in capitals, ever.** One capital first, and never more: Camper, Fogsea, Peaks. The logo
  is a drawing, and a code for a run is a code.
- Both are under the SIL Open Font License, and have their licence in `licences`, which goes in the app. Dela Gothic
  One is cut to the Latin letters. Neither has a reserved name, so the cut may keep its own.

## The logo

The name in four layers of rock, where the last letter falls under the car, which is the same as in the icon. In
`ios/App/Assets.xcassets`, `logo-light.svg` is for what is pale and by day, and `logo.svg` for deep water and night.

- **(proposed)** Clear space: the height of the first layer of the K on all sides. The file has less.
- **(proposed)** At least 120 points wide with the car. Smaller than that, use the icon.
- Never straightened, outlined, shaded, in other colours or on a busy picture.
- On the front page it stands on the sky, which is made lighter by day and darker by night behind it. Never on striped
  rock: the picture that is shared has it on the colour of the page, under the scene.
- In text the name is Klippe, with one capital letter.

## The icon

The car tips over an edge that gives way. `ios/App/AppIcon.icon` has light and dark, and Apple makes the clear and
tinted ones from it. No words, no water and no border in it.

**The car is seen from the side, with a cab in front, an empty bed behind and no face** (the repo owner, 2026-12-30).

## The front page and the end page

Chosen by the repo owner on 2026-12-29: the car on the edge.

- **On the edge, in the air, falling.** The car as it became is the largest thing, and tells how it went. No word says that it
  went badly.
- The scene fills the screen, in the place and at the hour of the run. The menus lie on it as few, small things.
- **The largest words have at least 4.5 to 1** against what is behind them, and all smaller ones are on deep water or pale
  stone.
- **(proposed)** The car rocks on the edge, hangs in the air or tumbles slowly for as long as the page is there. With Reduce
  Motion all of it stands still.
- **An achievement is a number plate** on a garage door (the repo owner, 2026-12-30): painted for a common one, and else bronze, silver or
  gold, with the corners the signs have. The sky behind its picture is the metal. On top stands the place where it was found, with the
  landscape from there. The back is as after many years on a road: a sticker from the place and a ticket from the track.
- **The plate has a pattern that is only seen when it leans**, another for each place. It has the colours of a rainbow, which are light and
  not a part of the palette.
- **Only the living have a face.** Nothing lifeless is made human, in the whole game.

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
- The six places, chosen by the repo owner on 2026-12-29:

  | Place  | Shape and ground                  | Holds the road up          | Seen nowhere else       | Main colour |
  | ------ | --------------------------------- | -------------------------- | ----------------------- | ----------- |
  | Canyon | High walls in layers, deep water  | Stacks of flat stone       | The layers              | Red brown   |
  | Desert | Long dunes                        | Old timber                 | Very large ribs         | Orange      |
  | Forest | Tall trunks close by, moss        | Wide stumps                | Trunks along the road   | Deep green  |
  | Peaks  | Steep points with snow, low cloud | The tops of mountains      | The points              | Blue grey   |
  | Sea    | Open water close below, skerries  | Piles, and boats at anchor | A lighthouse and buoys  | Blue        |
  | Roofs  | An old town                       | Houses                     | Lit windows and a tower | Brick red   |

- **(proposed)** What is beside the road keeps half of its own colour at night, and lamps and windows are lit from the
  evening on. The road itself is only moonlight, so that it is the brightest there is.
- The road is at least 1.8 times as bright as what is beside it, so sand and snow are darker than they are outside.
- **Light** follows the hour where the player is: low and cool in the morning, high and clear at midday, warm with
  long shadows in the evening, and moonlight on the road at night. The lamps of the car are on at night.
- **Weather** is told by what is in the air and how far one sees. It never changes the colour of the rock so much
  that the place is another.

## The car

- A small pickup built at home: lichen green, a cab in front, an empty bed behind, and four large dark wheels with a nut of
  brass. The other kinds are of the same colour and pieces, and differ in shape (the repo owner, 2026-12-30).
- Few parts, each a simple shape that is known from behind and at the size it has on a phone.
- What is bought is seen on the car, where it sits. A part of a common upgrade is pale stone or grey metal, and one
  of a rarer upgrade is of the metal of its sign.
- Each upgrade is a thing that real cars have, or that those who drive far take with them. It sits where it works, has a place
  of its own, and is there once for each level. The sign has the same thing (the repo owner, 2026-12-30).
- It moves or lights up when it works, so that what happened is seen on the car.
- The car never has a face (the repo owner, 2026-12-30). So two round things are never side by side at the same height, and a
  nozzle goes dark all at once.
- Only what is bought is on the roof. The parts that are left are on the windsock (the repo owner, 2026-12-30).

## The nut

One model, the same on the road, at the top, in prices and in the workshop.

- While driving it is on a thread at the upper edge of the screen, right above its place in the workshop, with the nuts of this track
  cut into its side. It starts at the bottom, and is as far up as its number is of the most there is to get (the repo owner,
  2026-12-30). At the lower end is a black and square one that has `×` cut in, pale. In a fall that runs off, and a new one comes on.
- A number is cut with walls and a floor, so that the light in it changes. It is dark in brass and pale in black.
- It turns when the number changes, and is quite still when nothing happens.
- It hangs from a plate of steel that the edge cuts through, as the windsock does. Nothing is fastened to the car.
- At the finish the nut itself shows what the track paid. The black one pushes it up, and then it goes down and off the thread when
  what is in the workshop comes into view. It hits the stone as a real one does: an edge first, a bounce that is lower than the last,
  and rest on one of its sides. It is the same nut all the way (the repo owner, 2026-12-30). There is no board.

## Signs and windsock

- Signs by the road are still, and look like real road signs that belong to no country. Their posts stand on the rock.
- The windsock has bands of rock and pale stone. While driving it is at the left edge of the screen, and it is on the tracks
  to choose from.
- While driving it is a thing in the world with the light of the hour, and has one band for each part that is left. A fall
  tears one off. It hangs quite still when there is no wind.

## The menus

- The workshop has no cards and no page. Its words are in pale stone on the side of the stone the car stands on, which is
  always dark enough. On a wide screen they are at the right, over a haze of the page of the hour.
- Above in the workshop only shows what things are. The two buttons at the bottom do something, with one touch.
- The tracks to choose from are pictures to the edges, with no page and no lines between them. Nuts lie on deep water.
- Cards of pale stone on the page of the hour. **(proposed)** Corners of 12
  points. No shadows, and no lines around cards.
- Text is never right on the rock. On the sky it is, when `Ink` has made sure that it can be read. While driving it is in
  cut in metal, or pale stone on a plate of deep water, as the `×` on the road.
- An empty place in the shop is only empty, and nothing moves up.
- There are at most three things for sale, and nothing in front of the road while driving.

### Buttons

- **Every button has an icon before its word** (the repo owner, 2026-12-29), of the same size and colour. One icon has one
  meaning everywhere. It goes when the two have no room on one line. VoiceOver reads the word only.
- Settings and Share are the icon alone. Buttons in a dialog of the system have none.
- They are SF Symbols, and `klippe.yml` looks for each of them.

## Words

- **Plain** (chosen by the repo owner on 2026-12-29). They say what a thing does or what happened, without jokes and
  without a voice of their own: "Drive", "Sold", "Run over".
- Nothing is written after a fall. The part that is lost and the parts that are left are seen.

## Motion and sound

- **A movement tells one thing, once** (chosen by the repo owner on 2026-12-30). It answers a touch or something that happened.
- **What moves has weight.** All that arrives is in place within 0.5 seconds, and what it hits may settle for 0.4 more.
- **The car has weight and never a face.** It settles on its springs, and only the body and the parts move, since the wheels
  stand where the game says. Its lamps glow or light, and never blink, look or close.
- **The place lives, and the car and the page stand still until they are touched** (chosen by the repo owner on 2026-12-30). Wind bends
  trees, and birds, a fish, a buoy and lit windows may move by themselves. At most two of them are seen at a time. None begins
  1.6 seconds before a landing that matters, and nothing is ever between the eye and the next landing.
- **What did it goes first**, then what counts it, and then what it pays, 0.09 seconds apart.
- **The road tells how near it was**: painted stones shine on the inside of a bend, and stones come loose at the edge.
- Something that is not there yet is pale with a dashed edge, and what is lost hangs from one nut. Nothing fades.
- The picture is never shaken. The car is.
- In the menus a sign may turn when it is new or gets a level, and be tapped into the ground at a track. Its place stands still.
- **The lamps at the back wait for the thumbs**, one for each side, and glow up and down until it is there. A track that is chosen in a run under way does not wait. The words are only
  shown the first three times, and VoiceOver says them each time.
- A new touch ends all that moves, and nothing waits for a movement.
- With Reduce Motion what moved is there at once. The wheels still point where the car goes, and lamps light or are dark.
- **(proposed)** The last letter of the logo falls once, when the game is opened. Not with Reduce Motion.
- **(proposed)** Nothing in the menus moves by itself except the windsock, the place behind the car, and the car on the front page
  and the end page.
- **Haptics are only for what means something** (chosen by the repo owner on 2026-12-30). On the road: a fall, which is the
  strongest of all, a softer one when something on the car took it, `×` that is screwed tight, a landing less than 1.5 metres
  from the edge, and a thumb that the car waits for. In the menus: the nuts of a part that is bought, Weld, too few nuts,
  something legendary, a track chosen, a sign tapped down, a new plate, and haptics turned on. Two within 0.1 seconds are
  one, the strongest, and nothing else is felt for 0.4 seconds after a fall. A car with Rumble feels only its strips and falls.
- Nothing is told by haptics alone, and there is one switch for all of them. A Mac has only a purchase, a sign tapped down and
  a track chosen.
- **(proposed)** The three strips of Rumble are felt harder and harder.
- The sound is `toybox`, a small wooden car, and stays. **(proposed)** A part that falls is heard hitting the water.

## App Store

- The pictures show the homemade car up close, with short, plain words (chosen by the repo owner on 2026-12-29).
- Nothing is shown that the game does not have.
- **(proposed)** At least half of them are true screens from the build that is sent in. The others show the game's own
  models and places from another angle.
