# Achievements for Klippe

> **Chosen by the repo owner, 30 December: the number plate**, on a garage door, with whole metal and a metal edge on
> hidden ones. The wheel, the badge and the key are turned down. Fleet, Overtime, Almost and Downhill have small cars
> and need simpler pictures at this size.

79 for the start, in four degrees. 171 ideas in all, and 92 thrown out. `board-achievements-4.png` shows how they can look, and `board-achievements-2.png` has all names, texts and pictures, with the frames from before.

## Degrees

**A degree says how likely a middling player has it after ten runs.** So it means the same for all of them.

| Degree    | Middling players who have it | Sign                           | Signs | Points each |
| --------- | ---------------------------- | ------------------------------ | ----- | ----------- |
| Common    | 50 % or more                 | Painted brown, white edge      | 23    | 4           |
| Uncommon  | 20 to 50 %                   | Bronze, round corners          | 18    | 8           |
| Rare      | 5 to 20 %                    | Silver, cut corners            | 24    | 12          |
| Legendary | under 5 %                    | Gold, cut corners and a groove | 14    | 20          |

Together 804 of the 1000 points at Apple. 196 are left for later ones.

- **Points cannot change after they are live.** So the degrees are measured again when road, upgrades and new things are finished, and are then fixed. Fogsea, Mudrain, Dustdevil, Streetfog, Confetti, Stubborn, Cat, Goat, Duck, Downhill, Jetlag, Hover, Excuse, Dragon, Scenic, Bubbles, Tightrope, Uncanny, Basement, Donor, Proud are near a border and can move.
- **It is not the same as hard.** Homesick is luck, and for a good player many come one or two degrees sooner.
- **Signs after ten runs**, simulated: a new player 14, a middling one 26, a good one 43.

## How it looks

**Decided by the repo owner on 2026-12-30:** the whole sign is metal, a hidden one has a metal edge that shows its degree, and what tells an achievement from an upgrade comes from a car. The nail on `board-achievements-3.png` was turned down.

**Not decided:** which thing from a car. `board-achievements-4.png` has four, and the wheel is recommended.

|              | The outline         | Hidden                | Not found, with a name                | The wall            | The picture, against an upgrade |
| ------------ | ------------------- | --------------------- | ------------------------------------- | ------------------- | ------------------------------- |
| **Wheel**    | Round, a black tyre | Inside of the hub cap | The wheel without its cap, five bolts | Shelves             | 70 %                            |
| Badge        | A shield            | The clamp behind      | The empty edge                        | Bars of a grille    | 74 %                            |
| Number plate | Wide, two screws    | The inside            | The empty edge                        | A garage door       | 70 %                            |
| Car key      | A blade below       | The other side        | The empty outline                     | A cupboard for keys | 72 %                            |

- All 79 pictures were tried on the wheel and can be read. Fleet, Overtime, Almost and Downhill have small cars, and should be made simpler.
- On the wheel bronze is round and silver and gold have eight sides, so the shape still tells the degree. The tyre is paler at night, or its outline would be gone.
- Left out: a badge with wings, since several real makes have one, and a key ring, since it is close to the nail.

- **The whole sign is metal**, as on an upgrade: bronze, silver or gold with a dark picture. `AlloyBoard`, `Alloy.reflected` and `metalInk` are used as they are. A picture is scaled by `AlloyBoard.share`.
- **A common one is painted**: brown with a white edge and a white picture. That is what a common upgrade is too, in green. Metal starts at uncommon, so that bronze is worth something.
- **Hidden: the back of the sign with a metal edge**, in the metal and with the corners of its degree. White paint for a common one. Inside, the same grey for all, and no name.
- **Not found, with a name: the edge without its picture.** It has the same metal and corners. The dashed place from before is gone, since a hidden one may not tell more than one with a name.
- **Without colour** the corners tell bronze from silver, and the groove tells silver from gold. The word stands after the name when a sign is touched, and after "Not found yet" for a hidden one. Nothing is written for a common one. VoiceOver reads the word.
- **On the end page** new achievements stand above the words, and the upgrades of the car in a smaller row below. The rarest stands first and is open. For a legendary one, light runs once along the edge. With Reduce Motion it stands still.
- **The order on the wall is by theme and never changes.**
- **`BRAND.md` needs two changes** when it is built: metal is also the sign of an achievement, and "An achievement is a brown sign" is only true for a common one. The thing from a car is new there.

## What counts, in general

- **Finished** means that `status` is `.finished`. "At the finish" is what holds on the last platform.
- Something from the workshop is told when the run ends, as all others. A run that is left with New run ends too.
- Runs from a code count, except where the daily run is named. The example run does not.
- A part is **found** when it goes back on the car.

## What changed from the first round

- **New rules.** Mending is not for sale, so Typical is now a part that is found and lost at the next gap. Vanity and Pampered are gone. Later is about signs for the road, since tools are used at once. All others hold with three things for sale.
- **In:** Basement, Reunion, Puzzle, Donor, Polite, Proud, Mole, Courier, Sorry, Elsewhere, Oh.
- **Out:** Vanity, Pampered, Circles, Picky, Flutter, Nightmare, Progress, Umbrella, Warned, Teacup, Loyal. Why is at the end.
- **Oh is for the big one.** The text explains nothing, and it is hidden. It needs a trace from all six places, over as many runs as it takes.
- **No words in capitals.** A name of a thing has a capital first. Words for a road or weather have none.
- Texts at Apple must not say more than those here. Oh and the weather are hidden there too.

## How it was measured

- Simulated drivers on a copy of the upgrade branch as it was today, without mending for sale: 1500 new, 1500 middling and 700 good runs. They buy at random and try for nothing.
- The weather comes from 4000 runs by the weather work, counted for as many tracks as each run lasted here.
- **What is not built was played as a guess**: the shares that `curious.md` suggests, and that a new, middling and good player takes the side trip 3, 5 and 7 times of ten. Those are marked.
- Three runs of ten are taken to be the daily run.
- The new road in phrases is not in it, and it will change every share for falls.
- Barefoot is 0 since these drivers always buy. Of 60 good runs that never bought, 72 % reached the end, and of 200 middling runs none did.

## Fair for all

- None needs sound, colour, movement, another person or a purchase. All are driving, buying or pausing with one thumb or with keys. Dizzy needs the car to be turned with a key. This was read, not tried.
- Many cannot come in every run, since place, weather, car and offers decide. Those with a name say the place or the car.
- Jetlag, Cat, Seaglow and Aurora can come at any hour with a night way or Nightfall. Nobody has to stay up.
- Eagle cannot come on track 1, since the new car does not fly 30 metres.

## What must be counted

1. Where each fall began, × just before, and whether the car had landed yet: Gravity, Typical, Stubborn, Regret, Almost.
2. Parts lost on the track: Confetti. A landing that climbs a front: Chinup.
3. In the workshop: whether anything was bought, and what was taken off: Dragon, Boomerang. Turns of the car: Dizzy.
4. In the run: hours, weathers and places driven, every upgrade the car has had, and all falls: Jetlag, April, Tourist, Barefoot, Homemade, Mint.
5. A narrow way driven to its end: Tiptoe, Tightrope.
6. Pause in the air: Hover. It belongs to the menu.
7. **From the new things, one event each:** landed on the road below, own part found, old car visited (and with how many parts), out of the tunnel, crate taken, lost and brought, a place seen on the horizon, a trace in view.
8. Over all runs, saved on the phone: Souvenir, Fleet, Oh. Almanac reads the wall.

## The 79

### Common

#### Uphill

There was an easier way

- Before: Drive a hard way to its end (open)
- Counts: `tally.isHardDone`
- Kind: feat
- After ten runs: 60.7 / 98.8 / 100 %. Measured
- Known today: yes
- Sign: The car up a steep edge

#### Chinup

Hit the front, and climbed up anyway

- Before: hidden
- Counts: A landing in `land` where the car was in the air and below `platform.top`, so that the front gives `speedAfterEdge`
- Kind: fall
- After ten runs: 95.4 / 98.6 / 98.8 %. Measured
- Known today: no, it must be counted
- Sign: The car on its way up a wall

#### Escape

Now it is clear why it had no sign

- Before: Some ways have no sign (hint)
- Counts: `tally.isEscaped`
- Kind: chance
- After ten runs: 81.5 / 98.1 / 99.9 %. Measured
- Known today: yes
- Sign: An open door and an arrow

#### Reunion

The car knew that part at once

- Before: hidden
- Counts: A part of its own is found and goes back on the car
- Kind: chance
- After ten runs: 30.3 / 96.7 / 100 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A wheel with an arrow back to it

#### Wreck

It still counts as a car

- Before: Finish a track with one part left (open)
- Counts: `status` is `.finished` and `parts` is 1
- Kind: feat
- After ten runs: 85.5 / 95.3 / 85 %. Measured
- Known today: yes
- Sign: A car with a wheel gone

#### Souvenir

A part of the car in all six places

- Before: hidden
- Counts: A fall has taken a part in each of `Biome`, over all runs
- Kind: long
- After ten runs: 45.1 / 90 / 58 %. Measured
- Known today: no, it must be counted
- Sign: A map pin with a wheel

#### Squirrel

The Forest will have to grow more

- Before: Take every nut on a Forest track (open)
- Counts: A finished track in `.forest` with 4 nuts or more in `track.pickups` that `isThere`, and all are in `taken`
- Kind: feat
- After ten runs: 25.9 / 89.8 / 100 %. Measured
- Known today: yes
- Sign: A squirrel with a nut

#### Elsewhere

Saw the next place, and took a Detour

- Before: hidden
- Counts: Detour changes the place of a track that was seen on the horizon
- Kind: silly
- After ten runs: 62.6 / 89.6 / 99 %. Measured
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A mountain, and an arrow away from it

#### Castaway

Small islands, and a road right beside

- Before: hidden
- Counts: Both small platforms of the phrase Islands are landed on
- Kind: silly
- After ten runs: 89.9 / 89.4 / 89.2 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new road, in phrases
- Sign: An island with a palm

#### April

All four seasons before lunch

- Before: Three kinds of weather on one track (open)
- Counts: Three different values of `track.weather` while driving one track
- Kind: chance
- After ten runs: 46 / 78.9 / 97.2 %. Measured
- Known today: no, it must be counted
- Sign: Sun, drop and flake

#### Sorry

The crate went down first

- Before: hidden
- Counts: A fall with the crate on the car
- Kind: fall
- After ten runs: 28.1 / 74.3 / 66.1 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A crate that cracks

#### Thunder

The light came first

- Before: hidden
- Counts: The car has driven 5 s in `.thunder`
- Kind: chance
- After ten runs: 41.6 / 74.1 / 93.9 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: A cloud and a bolt

#### Blizzard

Snow from the side

- Before: hidden
- Counts: 5 s in `.blizzard`
- Kind: chance
- After ten runs: 37.2 / 67.8 / 90 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: A flake and lines of wind

#### Duststorm

Dust in a hurry

- Before: hidden
- Counts: 5 s in `.duststorm`
- Kind: chance
- After ten runs: 38.3 / 66.2 / 87.2 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: Wind over a dune

#### Rainbow

Nobody found the end of it

- Before: hidden
- Counts: 5 s in `.rainbow`
- Kind: chance
- After ten runs: 30.8 / 60.6 / 85.2 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: Three bows

#### Optimist

Hoarder on the car, and 0 nuts

- Before: hidden
- Counts: `.tracks` is chosen with `.hoarder` on the car and `nuts` at 0
- Kind: silly
- After ten runs: 26.9 / 59.2 / 86 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A glass that is half full

#### Confetti

Three parts lost, and over the finish

- Before: hidden
- Counts: On one track the falls have taken 3 parts or more, and `status` is `.finished`. Parts that came back do not count against it
- Kind: fall
- After ten runs: 68.2 / 55.9 / 35.7 %. Measured
- Known today: no, it must be counted
- Sign: Parts in the air

#### Hover

Paused in the middle of a jump

- Before: Stop at the worst moment (hint)
- Counts: `isPaused` becomes true while `isOnPlatform` is false. A call or another app counts too
- Kind: silly
- After ten runs: 56.6 / 55.3 / 57.2 %. A guess, or built on one
- Known today: no, it must be counted
- Sign: The car in the air, between two bars

#### Mudrain

Rain, and already dirty

- Before: hidden
- Counts: 5 s in `.mudrain`
- Kind: chance
- After ten runs: 32.3 / 53.3 / 75.6 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: Drops and a splash

#### Goat

Four wheels, sure feet

- Before: Cross windy Peaks without a fall (open)
- Counts: A finished track in `.peaks`, `track.weather` has `.windy` at the finish, and `tally.falls` is 0
- Kind: feat
- After ten runs: 8.3 / 52.5 / 97 %. Measured
- Known today: yes
- Sign: A head with two horns

#### Fogsea

The clouds were below

- Before: hidden
- Counts: 5 s in `.fogsea`
- Kind: chance
- After ten runs: 25.8 / 51.4 / 77.9 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: Two tops over flat fog

#### Excuse

An easy road, a clear sky, and a fall

- Before: hidden
- Counts: A fall on a track with `trait` `.easy` and `track.weather` `.clear`
- Kind: fall
- After ten runs: 42 / 51.1 / 34.7 %. Measured
- Known today: yes
- Sign: A sun and an arrow down

#### Cat

Nobody woke up

- Before: Cross the Roofs at night without a fall (open)
- Counts: A finished track in `.roofs`, `track.daytime` is `.night` at the finish, and `tally.falls` is 0. A Night way or Nightfall counts
- Kind: feat
- After ten runs: 7.9 / 50.7 / 91.2 %. Measured
- Known today: yes
- Sign: A cat before the moon

### Uncommon

#### Donor

The old car could spare one

- Before: hidden
- Counts: A part from the old car goes on the car
- Kind: chance
- After ten runs: 7.6 / 49.8 / 90.8 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A car with its bonnet open

#### Basement

There was a road down here too

- Before: hidden
- Counts: A fall lands on the road below, and takes no part
- Kind: fall
- After ten runs: 33.7 / 46 / 34.6 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: Stairs that go down

#### Seaglow

The water had its lights on

- Before: hidden
- Counts: 5 s in `.seaglow`
- Kind: chance
- After ten runs: 19.1 / 39.7 / 64.3 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: Waves with sparks

#### Mole

In at one place, out at another

- Before: hidden
- Counts: The car drives out of the tunnel
- Kind: chance
- After ten runs: 1.4 / 35.9 / 81.7 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A mole in its hill

#### Ice

The shade kept the cold

- Before: hidden
- Counts: 5 s in `.ice`
- Kind: chance
- After ten runs: 14.2 / 35.8 / 62.8 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: Icicles under an edge

#### Mirage

The road was never wet

- Before: hidden
- Counts: 5 s in `.mirage`
- Kind: chance
- After ten runs: 16.1 / 35.4 / 55.9 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: A car and its trembling mirror

#### Dizzy

Three times round in the workshop

- Before: The car can be turned. And turned (hint)
- Counts: The turn of `Orbit` adds up to three whole rounds one way, in one workshop
- Kind: hidden thing
- After ten runs: 32.6 / 34.2 / 33.4 %. A guess, or built on one
- Known today: no, it must be counted
- Sign: A spiral

#### Penpal

Same road, another car

- Before: Drive a run from a code (open)
- Counts: A run made with `Run(code:)` has a finished track. An old code of one's own counts
- Kind: sharing
- After ten runs: 33.4 / 33.9 / 34.1 %. A guess, or built on one
- Known today: no, it must be counted
- Sign: An envelope

#### Polite

Came by, needed nothing, and left

- Before: Visit the old car (hint)
- Counts: The car drives up to the old car with no part missing
- Kind: kind
- After ten runs: 0.8 / 31.1 / 97.2 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A hat that is lifted

#### Camel

It never once asked for water

- Before: Finish a long track in the Desert (open)
- Counts: A finished track with `trait` `.long` in `.desert`
- Kind: feat
- After ten runs: 6.4 / 30.6 / 80.6 %. Measured
- Known today: yes
- Sign: A camel

#### Tourist

Six places, and no time for pictures

- Before: See all six places in one run (open)
- Counts: Finished tracks in all six of `Biome` in one run
- Kind: long
- After ten runs: 0.7 / 29.1 / 99.4 %. Measured
- Known today: yes
- Sign: A suitcase

#### Aurora

The sky moved, without a sound

- Before: hidden
- Counts: 5 s in `.aurora`
- Kind: chance
- After ten runs: 11.6 / 28.6 / 50 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: A curtain and stars

#### Courier

It was heavy, and somebody was waiting

- Before: hidden
- Counts: The crate comes to the house
- Kind: feat
- After ten runs: 1.2 / 25.1 / 91.8 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A parcel with a bow

#### Bubbles

Rain on a Soapbox. Very clean

- Before: Water would help a Soapbox (hint)
- Counts: A finished track with `model` `.soapbox` and `.rain` at the finish
- Kind: combination
- After ten runs: 2.8 / 22.3 / 58.5 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: Bubbles

#### Downhill

Eight tracks, all of them down

- Before: Finish track 8 (open)
- Counts: `stage` becomes `.won`
- Kind: feat
- After ten runs: 0 / 22.1 / 100 %. Measured
- Known today: yes
- Sign: A slope and a flag at its foot

#### Streetfog

The town was down there somewhere

- Before: hidden
- Counts: 5 s in `.streetfog`
- Kind: chance
- After ten runs: 9.4 / 21 / 34.4 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: Roofs over flat fog

#### Dustdevil

A small wind with plans

- Before: hidden
- Counts: 5 s in `.dustdevil`
- Kind: chance
- After ten runs: 4.7 / 20.6 / 43.5 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: A funnel

#### Tightrope

Nobody looked down

- Before: A narrow way in wind without a fall (open)
- Counts: A narrow way driven to its end while `track.weather` has `.windy`, and `tally.falls` is 0
- Kind: feat
- After ten runs: 0.7 / 20.2 / 77.2 %. Measured
- Known today: no, it must be counted
- Sign: A line and a pole

### Rare

#### Uncanny

Nuts and longest jump, the same number

- Before: hidden
- Counts: At the end `record.nuts` is `Int(record.jump)`, and above 0
- Kind: chance
- After ten runs: 9.9 / 19.1 / 1.3 %. Measured
- Known today: yes
- Sign: Two equal bars

#### Jetlag

Nobody knows what time it is

- Before: All four times of the day in one run (open)
- Counts: The car has driven in all four of `Daytime` in one run, on ways, with Nightfall or by the clock
- Kind: chance
- After ten runs: 3.2 / 18 / 61.7 %. Measured
- Known today: no, it must be counted
- Sign: A clock, half sun and half moon

#### Duck

Touched the water, and drove on

- Before: The Sea is not always the end (hint)
- Counts: `tally.bounces` is above 0
- Kind: chance
- After ten runs: 6.1 / 17.7 / 13.6 %. Measured
- Known today: yes. Waits for the new road, in phrases
- Sign: A duck on a wave

#### Proud

One part left, and drove past the old car

- Before: hidden
- Counts: A track with the old car is finished with 1 part, and the old car was not visited
- Kind: silly
- After ten runs: 1.9 / 17.6 / 8.5 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A plaster

#### Later

Two signs, saved for a better moment

- Before: hidden
- Counts: `stage` becomes `.won` with two signs for the road still held
- Kind: silly
- After ten runs: 0 / 17.4 / 100 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A drawer

#### Oasis

Monsoon in the Desert. Flowers soon

- Before: The Desert could use some rain (hint)
- Counts: A finished track in `.desert` with `.monsoon`
- Kind: combination
- After ten runs: 2 / 15.7 / 65.2 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A palm and a drop

#### Gravity

Tested at the first gap. It works

- Before: hidden
- Counts: `run.number` is 1, and the car falls before it has landed on any platform but the first
- Kind: fall
- After ten runs: 29.5 / 15.4 / 2.5 %. Measured
- Known today: no, it must be counted
- Sign: The car, nose down, beside an edge

#### Soggy

Rain on a car of Paper

- Before: Not a car for all weather (hint)
- Counts: A finished track with `model` `.paper` and `.rain` in `track.weather` at the finish. Snow counts
- Kind: combination
- After ten runs: 2.4 / 15.3 / 63.8 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A paper plane that hangs, with drops

#### Monday

The daily run, over on the first track

- Before: hidden
- Counts: A daily run becomes `.over` with `number` 1. Shares are of ordinary runs
- Kind: fall
- After ten runs: 60.6 / 12 / 0 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the daily run
- Sign: A calendar with a cross

#### Puzzle

Three of its own parts, back in place

- Before: What was lost is not always gone (hint)
- Counts: Three parts of its own go back on in one run. There are never more than three
- Kind: long
- After ten runs: 1.2 / 11.5 / 31.3 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A piece of a puzzle

#### Almost

The finish was right there

- Before: hidden
- Counts: `status` becomes `.over`, `nextChoice` is nil, and the car left the platform before the last one
- Kind: fall
- After ten runs: 9.8 / 10.9 / 2.6 %. Measured
- Known today: no, it must be counted
- Sign: A flag, and a gap before it

#### Carsick

Bends in a Bus, all the way

- Before: Think of the passengers (hint)
- Counts: A finished track with `model` `.bus`, where `trait` is `.bends` or a way with `roadType` `.bends` was taken
- Kind: combination
- After ten runs: 0.7 / 10.6 / 52.8 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A face that is not well

#### Moody

A rainbow and thunder, together

- Before: hidden
- Counts: `.rainbow` and `.thunder` are both in `game.phenomena` on one track
- Kind: chance
- After ten runs: 4.9 / 9.9 / 17.6 %. The weather work measured it
- Known today: yes. Waits for the weather branch
- Sign: A bow with a bolt

#### Boomerang

Taken off, and then bought again

- Before: hidden
- Counts: `.buy` of a change that `.remove` has taken off in the same run
- Kind: silly
- After ten runs: 0 / 9.5 / 73.4 %. Measured
- Known today: no, it must be counted
- Sign: A bent stick

#### Eagle

For a while it was not a car

- Before: Fly 30 metres in one jump in the Canyon (open)
- Counts: `tally.jump` is 30 or more in `.canyon`
- Kind: feat
- After ten runs: 0 / 9.4 / 17.2 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A bird from below

#### Caravan

Camper on top, Trailer behind

- Before: One can always bring more (hint)
- Counts: A finished track with `.camper` and `burden` `.trailer`
- Kind: combination
- After ten runs: 0.6 / 8.6 / 37 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A caravan

#### Typical

Found a part, and lost it at the next gap

- Before: hidden
- Counts: A part of the car, or one from the old car, is put on. The next fall starts before the car has landed on two more platforms
- Kind: fall
- After ten runs: 1.9 / 8.3 / 13.2 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: A wheel that falls from an edge

#### Windfall

40 nuts from one windy Forest track

- Before: What falls from trees in the wind (hint)
- Counts: A finished track in `.forest` with `.windy` at the finish, where the sum of `pay` is 40 or more
- Kind: feat
- After ten runs: 0 / 8.3 / 40.2 %. Measured
- Known today: yes. Waits for the numbers for ×
- Sign: A nut that falls from a tree

#### Regret

Fell at × 3. One × too many

- Before: hidden
- Counts: `fall` begins with `tally.times` at 3 or more, also when Towing or Priority keeps some
- Kind: fall
- After ten runs: 1.8 / 8.2 / 23.6 %. Measured
- Known today: no, it must be counted. Waits for the numbers for ×
- Sign: A cross that goes down

#### Overtime

The run was over. The car was not told

- Before: Finish four tracks after the last one (open)
- Counts: Track 12 is finished in one run. Shares are from the survey of Game Center, with the old rules
- Kind: feat
- After ten runs: 0 / 7.3 / 100 %. A guess, or built on one
- Known today: yes. Waits for the upgrade branch
- Sign: A flag far behind the car

#### Bicycle

Tripod on a Trike. Two wheels left

- Before: Count the wheels (hint)
- Counts: A finished track with `model` `.trike` and `.tripod` on the car
- Kind: combination
- After ten runs: 0.7 / 7.2 / 27.8 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A bicycle

#### Once

One try was enough

- Before: Finish all eight in a daily run (open)
- Counts: A daily run becomes `.won`. Shares are of ordinary runs
- Kind: feat
- After ten runs: 0 / 7 / 94.1 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the daily run
- Sign: The number 1

#### Scenic

A Viewpoint in the dust. No view

- Before: Find a good spot for Viewpoint (hint)
- Counts: A finished track with `.viewpoint` put up, that began with `.dust`
- Kind: silly
- After ten runs: 0 / 5.2 / 26.1 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: Binoculars and dots

#### Dragon

Sat on 60 nuts, and bought nothing

- Before: Nuts are nice to look at (hint)
- Counts: `.tracks` is chosen with 60 nuts or more, and nothing paid for in that workshop. Shares are of runs that ever have 60
- Kind: silly
- After ten runs: 0 / 5.1 / 29.2 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the upgrade branch
- Sign: A heap of nuts with eyes over it

### Legendary

#### Stubborn

Missed one gap three times, then not

- Before: hidden
- Counts: The car has fallen 3 times or more after leaving the same platform, and then lands on one that begins after it. On the same track
- Kind: fall
- After ten runs: 7.4 / 4.6 / 2.9 %. Measured
- Known today: no, it must be counted
- Sign: Three crosses and a bow over them

#### Homesick

Back where it began

- Before: Finish track 8 in the Canyon (open)
- Counts: `stage` becomes `.won` on a track in `.canyon`
- Kind: chance
- After ten runs: 0 / 4.3 / 80.2 %. Measured
- Known today: yes
- Sign: A house in a gap between two walls

#### Namesake

Drove the run called Klippe

- Before: A name can also be a code (hint)
- Counts: `run.code` is `K11PPE`, and track 1 is finished
- Kind: hidden thing
- After ten runs: 3.8 / 3.8 / 4.1 %. A guess, or built on one
- Known today: yes
- Sign: A name tag

#### Tiptoe

A Monster on the narrow way

- Before: Monster, quietly (hint)
- Counts: `model` is `.monster`, and a way with `roadType` `.narrow` is driven to the `end` of its `Hazard`
- Kind: combination
- After ten runs: 0 / 3.2 / 24.7 %. Measured
- Known today: no, it must be counted. Waits for the upgrade branch
- Sign: Very large wheels on a thin beam

#### Bargain

Weld took something legendary. For this

- Before: hidden
- Counts: `.weld` loses a legendary change, and raises a common one
- Kind: silly
- After ten runs: 0 / 2.8 / 8 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A price tag with a star

#### Charter

Wings on a Bus. Now boarding

- Before: A Bus can take the short way (hint)
- Counts: A finished track with `model` `.bus` and `.wings`
- Kind: combination
- After ten runs: 0 / 2.5 / 24.7 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A bus with wings

#### Mint

Not a scratch in eight tracks

- Before: Finish track 8 without one fall (open)
- Counts: `stage` becomes `.won`, and `falls` is 0 on all eight tracks
- Kind: feat
- After ten runs: 0 / 1.9 / 84.8 %. Measured
- Known today: no, it must be counted
- Sign: A car with a shine

#### Oh

Best not to ask

- Before: hidden
- Counts: The traces in all six places have been in view, near enough and for a second, over all runs. Which they are is in the code only
- Kind: hidden thing
- After ten runs: 0 / 1.8 / 16.4 %. A guess, or built on one
- Known today: no, it must be counted. Waits for the new things on the road
- Sign: Two eyes that look away

#### Homemade

Nothing fancy, and it got there

- Before: Finish track 8 with common upgrades only (open)
- Counts: `stage` becomes `.won`. The car has had an upgrade, and never one that is not common or has a fourth level
- Kind: stubborn
- After ten runs: 0 / 0.7 / 15.9 %. Measured
- Known today: no, it must be counted. Waits for the upgrade branch
- Sign: A hammer and a nail

#### Skipstone

Five skips, and no water

- Before: As a flat stone does (hint)
- Counts: `tally.skips` is above 0
- Kind: feat
- After ten runs: 0.2 / 0.3 / 0.1 %. A guess, or built on one
- Known today: yes
- Sign: A stone and its bows

#### Fleet

Nowhere left to park

- Before: Finish a track in each of the seven cars (open)
- Counts: A finished track with each of `Model`, over all runs
- Kind: long
- After ten runs: 0 / 0.2 / 19.7 %. Measured
- Known today: no, it must be counted. Waits for the upgrade branch
- Sign: Three cars in a row

#### Barefoot

Eight tracks, and nothing on the car

- Before: Finish track 8 with no upgrade at all (open)
- Counts: `stage` becomes `.won`, and `changes` has been empty in the whole run. Shares are for a driver who tries
- Kind: stubborn
- After ten runs: 0 / 0 / 0 %. Measured
- Known today: no, it must be counted
- Sign: A foot

#### Parrot

Copy used on Echo. Copy used on Echo

- Before: Say it again (hint)
- Counts: `.copy(.echo)` is chosen
- Kind: combination
- After ten runs: 0 / 0 / 2.8 %. Measured
- Known today: yes. Waits for the upgrade branch
- Sign: A parrot

#### Almanac

Everything the sky can do

- Before: hidden
- Counts: All of `Phenomenon` are found
- Kind: long
- After ten runs: 0 / 0 / 0.7 %. Measured
- Known today: yes. Waits for the weather branch
- Sign: A book with a sun

## Thrown out

| Idea       | What it was                                  | Why not                                                                   |
| ---------- | -------------------------------------------- | ------------------------------------------------------------------------- |
| Scrapyard  | 40 parts lost in all                         | Counting                                                                  |
| Frequent   | 100 falls                                    | Counting                                                                  |
| Rich       | 1000 nuts in all                             | Counting                                                                  |
| Mileage    | 100 km in all                                | Counting                                                                  |
| Regular    | 50 runs                                      | Counting                                                                  |
| Catalogue  | Every upgrade bought once                    | Counting, and thirty of them                                              |
| Jinx       | Fell three times on one track                | Comes by itself, 14 % of middling runs                                    |
| Commuter   | Two tracks in a row in the same place        | Comes by itself, 38 % of good runs                                        |
| Drumroll   | Many short platforms in a row                | Comes by itself, 82 % of good runs                                        |
| Lost       | Same two places again and again              | Comes by itself                                                           |
| Patina     | Eight tracks with the first upgrade still on | Comes by itself in a good run                                             |
| Modest     | Never above × 1                              | Nobody notices that it happened                                           |
| Restless   | Rebuilt the car after each track             | Only makes work in the workshop                                           |
| Holiday    | Sea, Sea and Sea                             | Luck, and nothing to smile at                                             |
| Greedy     | Every hard way                               | Double of Uphill                                                          |
| Miracle    | Finished with one part on three tracks       | Double of Wreck                                                           |
| Skeleton   | One part left for four tracks                | Double of Wreck, 0 to 0.3 %                                               |
| Flawless   | A track without a fall                       | Designed before. Comes by itself. Mint is the one worth having            |
| Twelve     | Track 12                                     | Designed before. A number is not a name. Now Overtime                     |
| Hardway    | A hard way                                   | Designed before. Now Uphill, which is funnier                             |
| Leapfrog   | Jump over a whole platform                   | Never seen. At that speed the car skips instead                           |
| Kangaroo   | Eight jumps in eight seconds                 | Never seen                                                                |
| Passenger  | Let the car drive by itself                  | Never seen, and depends on a straight road                                |
| Firework   | Rocket, Piston and Turbo in one jump         | Never seen in 1600 runs                                                   |
| Collector  | Three legendary upgrades at once             | 0 to 0.5 %, and only counting                                             |
| Gilded     | Every upgrade at gold                        | 0 to 0.5 %, and only a full purse                                         |
| Magpie     | Magnet, Echo and Toll                        | 0 to 0.5 %, and no joke                                                   |
| Discount   | Bought all at Market                         | 0 to 0.5 %, and no joke                                                   |
| Allergic   | A track without one nut                      | A joke about an allergy                                                   |
| Darker     | The road at the darkest hour                 | Asks somebody to stay up, and has no night in a northern summer           |
| Sunrise    | Drive at sunrise                             | Asks for an hour of the real day                                          |
| Lunch      | Drive at midday                              | Asks for an hour of the real day                                          |
| Weekend    | Drive on a Saturday                          | Asks for a day                                                            |
| Weekly     | Seven daily runs in a row                    | A streak of days                                                          |
| Streak     | Three daily runs in a row                    | A streak of days                                                          |
| Return     | Came back after a month                      | Asks somebody to come back                                                |
| Generous   | Sent a code                                  | Rewards sending, and cannot be known                                      |
| Duel       | Beat a friend                                | Needs another person                                                      |
| Crowd      | Top ten in the daily run                     | Needs others, and few can                                                 |
| Patient    | Waited a minute at an edge                   | Boring to do on purpose                                                   |
| Statue     | Did not touch the screen                     | Boring, or by accident                                                    |
| Snail      | Slowest way over a track                     | The car sets its own speed                                                |
| Mirror     | A track with only right ways                 | Double of Circles                                                         |
| Indecisive | Turned between two ways                      | Cannot be told from ordinary steering                                     |
| Lawful     | Kept right all the way                       | A joke only where people drive on the right                               |
| Wrongway   | Drove backwards                              | The car cannot                                                            |
| Coyote     | Hung in the air, then fell                   | Belongs to others                                                         |
| Nobrakes   | There are no brakes                          | Close to words others have used                                           |
| Banana     | Fell on a slippery road                      | An old joke, and there is no banana                                       |
| Snowman    | Snow for three tracks                        | Luck, and nothing to do with the car                                      |
| Zoo        | All six animals                              | Counts other signs                                                        |
| Wallpaper  | The whole wall                               | Counts other signs, and is told to very few                               |
| Origami    | Paper to the end                             | Third joke about Paper. Soggy is the best                                 |
| Kite       | Paper in windy                               | Third joke about Paper                                                    |
| Airmail    | Paper with Wings                             | Third joke about Paper                                                    |
| Boat       | Splash on the Sea                            | Easy to get, and says little                                              |
| Trolley    | Towing and a Trailer                         | Caravan is clearer                                                        |
| Ship       | Sail on a Bus                                | Charter is clearer                                                        |
| Tricycle   | Tripod on an ordinary car                    | Bicycle is the better half of the same joke                               |
| Lights     | Lamps at midday                              | The picture says it all, and it is common                                 |
| Squint     | No Lamps at night                            | What everybody does                                                       |
| Miner      | Quarry in the Canyon                         | No surprise                                                               |
| Foresight  | Forecast, then the same way                  | Nobody sees the difference                                                |
| Hindsight  | Took Forecast away                           | Too thin                                                                  |
| Impatient  | Out of the workshop in two seconds           | Rewards not looking                                                       |
| Browsing   | Five minutes in the workshop                 | Rewards waiting                                                           |
| Foreman    | Roadwork on three tracks                     | Double of Progress                                                        |
| Loophole   | Towing at × 0.5                              | Too hard to explain                                                       |
| Vacancy    | No upgrade on a free place                   | What everybody has at the start                                           |
| Surgeon    | Swap with one part left                      | Too thin                                                                  |
| Debt       | Exactly 0 nuts after a repair                | Double of Optimist                                                        |
| Jackpot    | A track that paid 100 nuts                   | Counting. Windfall has a reason                                           |
| Halfway    | × 0.5 to the end                             | Forces a poor run, and nothing is seen                                    |
| Stairs     | All of the phrase Climb                      | Comes by itself, and the names are never shown                            |
| Slalom     | All of the phrase Weave                      | Comes by itself                                                           |
| Needle     | Landed on the last centimetre                | Cannot be seen by the one who did it                                      |
| Lucky      | A Lucky track with no nut taken              | Works against the run, and no one sees why                                |
| Encore     | The same code twice                          | Easy, and Penpal covers codes                                             |
| Palindrom  | A code that reads the same both ways         | Nobody would look, and the word is too long                               |
| Silent     | Sound turned off                             | Rewards a setting, and some need it                                       |
| Upside     | The phone turned round                       | Not the same for all, and not on a Mac                                    |
| Vanity     | One part left, and bought an upgrade         | Nothing else can be bought now, so the joke is gone. Proud has it instead |
| Pampered   | Three parts mended in one workshop           | Mending is no longer for sale. Puzzle has it instead                      |
| Circles    | Only left ways for four tracks               | Forces a way to play, for a thin joke                                     |
| Picky      | Four rounds of new offers, nothing bought    | Good runs are asked to waste nuts                                         |
| Flutter    | Four jumps before landing                    | A number, and no surprise                                                 |
| Nightmare  | Monster at night                             | What the name says, and no more                                           |
| Progress   | Roadwork on an easy track                    | Thin beside the new things on the road                                    |
| Umbrella   | Splash for four tracks without rain          | Nobody notices that it did not rain                                       |
| Warned     | Rumble shook, and it drove off               | One in five gets it, and does not know why                                |
| Teacup     | A fragile track without a fall               | Comes by itself for a good player                                         |
| Loyal      | One upgrade in the whole run                 | Seen in no run, and Barefoot says it better                               |

## Not checked

- No person has played for them.
- Skipstone came in none of 3700 runs. A test in the game shows that it can, with Turbo and Hoarder at gold and a full load of nuts.
- Hover, Dizzy, Penpal, Namesake, Castaway, Dragon and Overtime have a guessed share. So have all that wait for the new things on the road.
- The metals on the third and fourth board are what the game's own code gives for the menus. They have not been seen on a phone.
- The names are not searched for among other games.
- Nothing is made in the game or at Apple, and no picture is made at 1024 by 1024.
