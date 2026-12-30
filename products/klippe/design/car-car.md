# The car and its upgrades

A suggestion, modelled in a copy of the game and not in the game itself. The owner has seen none of it. Everything marked
_suggested_ is a matter of taste that waits for an answer.

Code: `klippe/Sources/World/Car.swift` (car, mounts, what it answers to), `Parts.swift` (30 upgrades), `Form.swift` (shapes),
`Sock.swift` (the lives in the workshop). Boards: `board-front.png`, `board-car.png`, `board-parts.png`, `board-sets.png`,
`board-kinds.png`, `board-lives.png`. Films: `film-workshop.mp4`, `film-driving.mp4`.

## The idea

A small green pickup that somebody built. It has a cab, arches over the wheels and an open, empty bed, and the bed and the edges
around it are places to screw things on. Each upgrade is one real thing, as many of it as its level, always in the same place, with
two iron nuts at its foot. Brass is only for money, and for the nut in the middle of each wheel, which is the mark of the car.

## No face

The owner: the car never has a face. An earlier version of this model had one, with a round and a square lamp, a grille between them
and a crooked bumper. Today's car has two lamps on an empty front, which is weaker but reads the same way. What was changed:

| Was                                                                | Is                                                                        |
| ------------------------------------------------------------------ | ------------------------------------------------------------------------- |
| Two lamps high on the front, one round and one square, one tilted  | The lamps are the two ends of the bumper, low, square and in line with it |
| A grille between the lamps                                         | Gone. A hatch with a handle, to one side                                  |
| A crooked bumper                                                   | Straight, in front and behind                                             |
| Two lamps close together on narrow noses                           | One lamp in the middle on Soapbox, Trike, Buggy and Paper                 |
| White folds that met in a slant over the lamp on Paper             | Gone in front                                                             |
| Tail lamps high, with bumper and plate under them                  | The ends of the rear bumper. The plate hangs straight and to one side     |
| Lamps: one to three round work lamps over the windscreen           | One bar with one to three lit pieces that touch                           |
| Echo: two horns beside each other, which were two eyes from behind | One over the other on a post                                              |

`board-front.png` has all seven cars from the front: plain, with Lamps at each level, and with all that can sit in front.
The sign for Lamps is as before, since it is a single lamp with rays.

## The car

- 3.0 m long and 1.9 m wide, wheels 0.84 m across. Same green, same low stance and same brass nuts as today.
- Homemade: arches of flat pieces, a patch and brackets in iron, a hatch, ribs in the bed, a plate in two nuts.
- **The bed is empty** (_suggested_). A rack hid what stands under it, and cases looked like parts to count. Both are on `board-car.png`.
- Nothing on the car counts lives any more.

### Kinds

| Kind    | Known by                                             | Mounts that differ                                         | Triangles |
| ------- | ---------------------------------------------------- | ---------------------------------------------------------- | --------- |
| Rally   | Pickup with arches                                   |                                                            | 1,840     |
| Monster | Wheels as high as the cab, two stacks                | All higher. No place on the wheels                         | 1,928     |
| Soapbox | A box, thin wheels, a seat and a wheel to steer with | No roof, so no place there. Lamps sit on the bonnet        | 1,516     |
| Trike   | One wheel in front                                   | Front corners further back                                 | 1,468     |
| Buggy   | A cage and two seats                                 | Roof mounts on the cage                                    | 1,608     |
| Bus     | Tall, with a light stripe                            | The bed is the back of the roof. Two places in front of it | 1,724     |
| Paper   | Folds and thin wheels                                | All narrower                                               | 1,393     |

## Where things sit

`Mounts` in `Car.swift` holds the numbers for each kind. No two upgrades share a mount.

| Mount                                        | What                           |
| -------------------------------------------- | ------------------------------ |
| Wheels, one place                            | Steering, Splash or Tripod     |
| Roof, one place (two on Bus)                 | Wings, Sail or Camper          |
| Over the windscreen                          | Lamps                          |
| In front, right and left                     | Radar, Toll                    |
| Behind the cab on poles, left, middle, right | Junction, Homing, Monsoon      |
| Back of the bed, four in a row from the left | Hoarder, Magnet, Garage, Scrap |
| Right side, front to back                    | Echo, Piston, Rocket           |
| Left side, front to back                     | Hopper, Brink, Airjump         |
| On the edge of the tailgate, on tall posts   | Spoiler                        |
| On the tailgate                              | Streak                         |
| On arms over the tail lamps, left and right  | Dynamo, Priority               |
| Under the rear bumper, left and middle       | Turbo, Towing                  |
| At the wheels, inside                        | Springs                        |
| Out from both bumpers                        | Rumble                         |

Where two wanted the same spot:

- **Spoiler and the bed.** The blades stand 0.94 m up on two posts, thin edge to the eye, so what is in the bed is seen under them.
- **Streak and Dynamo** both wanted the tailgate. Streak is read while driving and has it. Dynamo is at the corner.
- **Turbo and Towing.** The pipes are left of the hook, and the plate is to the right.
- **Tail lamps.** Dynamo and Priority hang over them and the flaps of Splash under them, so that both lamps are always seen.
- **Sail and what is on poles.** The mast is on the cab and the poles are behind it. At level 3 the small sail is on top, not beside.

A test, `whatIsOnTheCarHasAPlaceOfItsOwn`, tries all pairs on all kinds.

## The upgrades

The rows of Airjump, Tripod, Rocket, Scrap, Monsoon, Priority, Brink, Hopper and Homing are the earlier versions. What is built is in the table under More real.

"Today" is the shape in the workshop build. In most cases it is a plain block, which says that something was bought but not what.

| Upgrade  | What it does                     | The thing, where                               | Level          | What answers                                   | Sign                                                             |
| -------- | -------------------------------- | ---------------------------------------------- | -------------- | ---------------------------------------------- | ---------------------------------------------------------------- |
| Turbo    | A little more top speed          | Exhaust pipes with fire, under the bumper      | 1–3 pipes      | Fire grows with speed and boost                | Same                                                             |
| Steering | Turns better, less wind          | More tyres outside the wheels                  | 1–3 each       | Front wheels turn                              | Same                                                             |
| Springs  | Jumps higher                     | Coils at the wheels, and the car stands higher | 2–4 coils      | They go together at a landing                  | Same                                                             |
| Splash   | No sliding, more in weather      | Mudflaps with drops                            | 1–3 drops      | Blow out with speed, drops shine in weather    | Same                                                             |
| Lamps    | See further in dust and fog      | A bar over the windscreen                      | 1–3 lit pieces | Always lit                                     | One lamp with rays. The part counts pieces, the sign counts rays |
| Rumble   | The edge is felt before it comes | Feelers out to the sides                       | 1–3 pairs      | The ends shake and light up at the strips      | **New: feelers around the car**                                  |
| Piston   | Landings are boosts              | An open engine on the right                    | 1–4 pistons    | Sink for each landing, shoot up at the boost   | One piston with rings. The part counts pistons                   |
| Magnet   | Nuts come from further away      | Horseshoe magnets with a nut                   | 1–3            | The nut jumps when one is taken                | Same                                                             |
| Hoarder  | × starts higher for nuts saved   | Sacks with a nut on them                       | 1–3            | Fuller with more nuts                          | Same                                                             |
| Airjump  | More jumps in the air            | Propellers on a mast                           | 1–3            | One stops and droops for each jump used        | **New: propellers**                                              |
| Wings    | Glides                           | Feathers out from the cab                      | 1–3 each side  | Spread and beat in the air                     | Same                                                             |
| Tripod   | Turns worse, jumps higher        | A stick to hop on where a wheel was            | 1–3            | Goes together at a landing                     | **New: the stick**                                               |
| Garage   | Puts parts back after a track    | A toolbox with tools up                        | 1–3 tools      | Tools jump when a part is put back             | **New: the toolbox**                                             |
| Sail     | Wind becomes speed               | A mast with sails on the roof                  | 1–3 sails      | Turns with the wind                            | Same                                                             |
| Rocket   | Jumps in the air are boosts      | Rockets over the right rear wheel              | 1–3            | Fire at the jump                               | Same                                                             |
| Scrap    | Less wind for each part lost     | Bolts through the bed                          | 1–4            | Go down and shine while a part is lost         | Same                                                             |
| Radar    | Fast boosts give nuts            | The box that stands beside a road              | 1–3 waves      | Flashes when it counts                         | Same                                                             |
| Toll     | More × on the way                | A barrier with red bands                       | 1–4 bands      | Goes up when × is taken                        | Same                                                             |
| Monsoon  | Always rain, more nuts           | A cloud on a pole                              | 1–3 drops      | Drips                                          | Same                                                             |
| Camper   | × starts higher for places seen  | Tents on the roof                              | 1–3            | A light in the tents, always                   | Same                                                             |
| Junction | Three tracks to choose from      | A signpost                                     | 1–3 arms       | Nothing. It works between tracks               | **New: the signpost**                                            |
| Spoiler  | More on the inside of a bend     | Blades on two posts                            | 1–4 blades     | Leans in bends, shines on the inside           | Same                                                             |
| Priority | Keeps some × after a fall        | Gems on a shelf                                | 1–3            | Shine when × is kept                           | Same                                                             |
| Streak   | Landings in a row raise ×        | An arrow board, as behind road works           | 1–4 arrows     | One more is lit on the way to the next ×       | Same                                                             |
| Dynamo   | Boosts put a part back           | A battery                                      | 1–3 bars       | Fills with boosts, flashes when a part is back | Same                                                             |
| Brink    | × is higher for parts lost       | Loose stones in a tray                         | 1–3            | Glow while a part is lost, jump at a landing   | Same                                                             |
| Echo     | Boosts count again               | Horns that open to the back                    | 1–3 on a post  | Rings go out                                   | One speaker with waves. The part counts horns                    |
| Towing   | A fall takes × and not a part    | A chain with a hook                            | 1–3 links      | Shines as long as it can take a fall           | Same                                                             |
| Hopper   | Jumps by itself                  | Rabbits on the left front wheel                | 1–3            | They hop when it does                          | Same                                                             |
| Homing   | Steers by itself in the air      | A target on a pole                             | 1–3 rings      | Red, and turns the way it steers               | Same                                                             |

All are seen from behind while driving. Hardest to see there are Springs (behind the wheels) and Lamps (a thin lit line).

### Guessed without the name, from behind, small

These are my own guesses, and I drew the parts, so they are weak evidence. Somebody who has not seen them must try.

- Clear at once: Turbo, Steering, Splash, Sail, Camper, Wings, Spoiler, Homing, Dynamo, Streak, Toll, Junction, Rocket, Towing, Monsoon.
- The thing is clear, what it does must be learnt: Hopper, Magnet, Hoarder, Priority, Garage, Radar, Airjump, Echo, Piston, Tripod.
- Weakest: Scrap (bolts, but why?), Brink (stones, but why?), Rumble (feelers may be taken for legs), Lamps, Springs.

## More real: nine things that changed (decided by the owner, 2026-12-30)

Pictures: `board-real.png` (the first eight) and `board-real-2.png` (Jets, Autopilot and Airbag as they are built). Rules, numbers, rarity and the code
name stay, so old saves open. Only the title, the sign and the part change. All of it is built on `klippe/car`.

| Code name  | Title     | The thing                                                   | Where                        | At each level                                                              | What moves                                                                                                        |
| ---------- | --------- | ----------------------------------------------------------- | ---------------------------- | -------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `tripod`   | Lowrider  | Hydraulic rams between axle and body. All four wheels stay  | Outside each wheel behind    | 1, 2, 3 on each side, and the car hangs 4 cm lower for each                | The pale rod is long in the air and short at a landing                                                            |
| `airjump`  | Airjump   | Bottles of compressed air                                   | On the left arch behind      | 1, 2, 3 bottles                                                            | Air is blown down, and the band on a spent bottle goes dark                                                       |
| `rocket`   | Jets      | Square bells that point down and back                       | Under the bumper behind      | 1, 2, 3 beside each other                                                  | Dark until a jump in the air. Then a pale flame of one length for 0.5 s, dark all at once, with light on the road |
| `hopper`   | Autopilot | Lidar drums on a foot, with one lit window that goes around | On the left arch in front    | 1, 2, 3 above each other. The sign has one drum, and a beam for each level | All is lit, and each has a beam, when it jumps by itself                                                          |
| `priority` | Airbag    | Bags in their covers                                        | Behind the cab               | 1, 2, 3 beside each other                                                  | Full 0.06 s after a fall, down again by 0.8 s (`Car.full`)                                                        |
| `brink`    | Beacon    | Warning lights from a breakdown truck                       | In a row along the left side | 1, 2, 3                                                                    | They turn as long as a part is lost                                                                               |
| `scrap`    | Weights   | Iron weights with a ring                                    | On the bed, to the right     | 1 to 4                                                                     | They glow as long as a part is lost                                                                               |
| `monsoon`  | Chaser    | The wind cups of those who drive after storms               | The right pole               | 1, 2, 3 rows                                                               | The wind and the speed turn them                                                                                  |
| `homing`   | Satnav    | Dishes on a mast                                            | The middle pole              | 1, 2, 3 above each other                                                   | They turn the way it steers in the air                                                                            |

What stays, all 22:

- **On real cars, vans and trucks:** Turbo, Steering, Springs, Spoiler, Splash, Lamps, Piston, Dynamo, Camper, Towing, Garage, Streak
  (the arrow of a road works truck), Echo, Rumble (feelers for the kerb), Hoarder, Magnet (trucks carry one that picks up nails).
- **Real, but rare on a car:** Sail (land yachts).
- **From beside the road, and carried by those who work there:** Radar, Junction, Toll. Toll has the weakest tie to its rule.
- **Wings are not real.** Keep them: they are read at once, and a car that flies is what the game is about.

Where the old names were used:

- Code: `Change.title` (new, seven titles), the pictures in `Levels.swift`, the parts in `Parts.swift`. `Change.Place.wheels`: a Lowrider no longer
  takes a wheel, but still shares the place with Steering and Splash, as the rule says. `Change.isLoss` is only `tripod`.
- `VOCABULARY.md`: Airjump, Rocket, Priority, Hopper, Brink, Scrap, Monsoon, Homing, Tripod. `BRAND-LIST.md`: Priority.
- `ios/store/notes.md`, under Next: Priority, Hopper, Brink, Monsoon.
- Achievements: Bicycle ("Tripod on a Trike. Two wheels left") and Tricycle no longer hold, since no wheel is lost. Suggested for Bicycle:
  "Lowrider on a Trike", with the same count. Oasis ("Monsoon in the Desert") becomes "Chaser in the Desert". The one that counts falls names Priority.
  Scrapyard and Parrot count other things and stay.
- `hud/` and `motion/` documents, and the touch of `tripod` in `Motion.swift`, which already leans the car and fits.

Triangles with all eight at their highest level: 4,967 to 5,430. No run can hold that set by chance often, and it stays under the limit of the frame.

## For the movements in `motion/`

`Stance` says what moves, and `Car.put` is the one place that uses it. A part tilts by `give` around `Mounts.root(of:)`, glows by `shine`, and
falls by `fallen`, `out` and `tipped`. The two nuts sit `apart` on each side of the root. Steering, Springs, Splash and Lowrider are parts of the
wheels and have no root. The chain of Towing is fastened at `Mounts(model).hook`, in the space of the car. `Car.full` is the one line that says how
full the airbags are, for `stance.airbag` to take over.

## The parts that are left, in the workshop

`Pole.swift`: the same cloth as `Sock`, on a pole behind the car to the left, with a band for each part and a torn end.

## What the car can tell while driving

| The player asks                 | The car answers                                                       | So the top does not need                       |
| ------------------------------- | --------------------------------------------------------------------- | ---------------------------------------------- |
| Is a jump in the air left?      | The band on each bottle (Airjump)                                     | A count of jumps                               |
| How far to the next boost or ×? | Pistons down, arrows lit, battery filled                              | Bars and counters for upgrades                 |
| Will the next fall cost a part? | The hook shines (Towing)                                              | A shield                                       |
| Why did it just go faster?      | Fire from the jets, pistons that shoot up, longer fire from the turbo | A word or an icon                              |
| Is the edge near?               | Feelers that shine (Rumble)                                           | Light in the edges                             |
| Which way is the wind?          | The sail, if there is one                                             | Not enough alone. The windsock is still needed |

It cannot tell how many parts are left, how many nuts there are, or ×.

## Triangles

|                                               | Today                    | New                      |
| --------------------------------------------- | ------------------------ | ------------------------ |
| Rally, plain                                  | 5,096                    | 1,840                    |
| With Turbo, Spoiler, Piston, Dynamo, Junction | 5,532                    | About 2,920              |
| Ten ordinary sets                             |                          | 2,488–3,212              |
| Eight of what weighs most in one place        |                          | 3,392–4,780              |
| The heaviest eight there are, at level 3      |                          | About 6,400              |
| Three pictures while driving in the forest    | 60,507 / 60,507 / 56,257 | 57,251 / 57,251 / 53,001 |

The goal of 4,000 with eight parts is kept in ordinary sets and not in the worst. A run has six places, so eight is not reached today.
The whole picture gets lighter everywhere. For each part see `work/count.log`.

On `klippe/car` with the finds, the tunnels, the road below and the horizon, twelve upgrades at their highest level and rain
and wind: 88,752 in the forest, 78,310 in the canyon, 73,781 in the desert, 74,627 before a tunnel, and 41,478 with the big
one in the sea. The limit is 100,000. The most instances were 4,117, on the roofs, where the test asks for 4,000 at most in
its own views and the app has room for 8,000. A workshop has 46,000 to 48,300.

## What changes elsewhere

Built on `klippe/car`: `Around.swift`, all signs, the workshop's windsock, the fall without luggage, names, tests, `BRAND.md`, `BRAND-LIST.md`,
`VOCABULARY.md` and `store/notes.md`.

To be drawn again, not started:

| What                                  | Where                                                               | Why                                                                                              |
| ------------------------------------- | ------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| The icon and the logo                 | `ios/App/AppIcon.icon/Assets/car.svg`, `logo.svg`, `logo-light.svg` | Done: the new car from the side. `put_icon.py` writes all three                                  |
| The logo                              | `logo.svg` and `logo-light.svg` in `Assets.xcassets/logo.imageset`  | To be compared with the new car, since it may show the old one                                   |
| Store picture 3, Lose parts           | `make-car.sh` on `klippe/store-pictures`                            | Loose blocks from the roof. Parts are now on the windsock, so the idea must change too           |
| Store pictures 1, 2, 4, 5, 6, 7 and 8 | The same file                                                       | The same moments, drawn anew with the new car and parts. 4 is the workshop, which has a new page |

Achievements whose words change (the pictures are the plates agent's):

| Achievement                                                | Was                                | Is                                             |
| ---------------------------------------------------------- | ---------------------------------- | ---------------------------------------------- |
| Bicycle                                                    | Tripod on a Trike. Two wheels left | Lowrider on a Trike. No wheel is lost any more |
| Oasis                                                      | Monsoon in the Desert              | Chaser in the Desert                           |
| The one that counts falls                                  | Towing or Priority                 | Towing or Airbag                               |
| Tricycle, Firework (both on the list that was turned down) | Tripod, Rocket                     | Lowrider, Jets                                 |
