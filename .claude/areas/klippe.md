# Klippe

A roguelike with a small car on a road in pieces, for iPhone, Mac and Apple TV. The
rules, the drawing, the sound and both apps are in `products/klippe`, and what is decided is in
`docs/superpowers/specs/2026-12-28-klippe-design.md`. `VOCABULARY.md` has every word that is shown.

The drawings, the approved boards, the number plates and the program that draws the films are in `products/klippe/design` on
the branch `claude/kart-sketch`, which is an archive. `README.md` there says what each is.

**No session works here all the time.** What is left is the issues with the label `klippe`, and `coordination` starts a
session for one of them.

## Where it is

- **One build for iPhone, iPad and Mac in TestFlight**, chosen by the repo owner on 2026-12-29, since it makes no upload
  longer. `ios/store/testflight.md` says what is turned on for a Mac. From the code it is run as `README.md` says. The identifier is `ojb.klippe`, and cannot be changed after the first upload.
- **The game is for two thumbs, upright and on its side**, also chosen then: the first steers, and the other jumps with a tap
  and glides while held. Which is which goes by who came first and not by the side (2026-12-30). A flick jumps too. One thumb is a setting, with the volume and colour blindness.
- **When the phone is turned on a track the picture turns**, and the car waits until the thumbs are on the screen.
- **A track that is chosen in a run under way starts by itself** (the repo owner, 2026-12-30). It is straight and safe for 2.6 seconds
  at the least, and 1.7 for the fastest paper car. The first start of a run, after a pause and when the phone is turned wait (provisional).

## What it is called and looks like

Chosen by the repo owner on 2026-12-29, from drawings:

- **The name is Klippe.** Skerry was liked first, and an app on the App Store has it already.
- **The icon is the car tipping over an edge that gives way.** The car is lichen green, `#C9D24A`.
- **The logo is the name in layers of rock, where the last letter falls** under the car. The type is Dela Gothic One.
- **The world is layered rock above still, dark water**, with the light of the place and the hour. Nothing large is as
  pale as the road. Water stays in the background, since the game is not calm.
- **Each biome moves in a natural way** (the repo owner, 2027-01-01). Water shows waves. The walls and the pale road
  stay still. The next landing stays clear. What each place does is in `products/klippe/brand/world.md`. This look is
  not built yet.
- **The colours of the menus**: `#2C2440` deep water, `#F3E7D6` pale stone, `#F0C3AE` evening, `#C9D24A` lichen.

**`products/klippe/brand/BRAND.md` leads to the rules**, with what is only proposed, and `BRAND-LIST.md` what is left to change.

## What the repo owner chose on 2026-12-30

**Always**

- No name of a thing in capitals. The logo is a drawing, and stays.
- Nothing lifeless is made human: no face, limbs or feelings, in pictures, movements or words. Lamps and grille must not look
  like a face. Animals may have one.
- Nothing fades. A thing swings out, comes up from an edge or turns into what it becomes. Only Reduce Motion fades.
- The land may move by itself, at most two things at a time. The car and the page wait for a touch.
- Haptics only for what means something. Silent until the volume is changed while the game is open.
- The road below and the big one in the sea are never told of in the store, in pictures or in notes. Their code may be public.

**The game**

- While driving there is only a thread at the upper right, fastened to the edge of the screen and never to the car. The spark plug at its end has
  the revs in its black body, and the brass nut the nuts of the track. The nut starts at the bottom of its thread, and how far up it is, is that
  number of the most this car can get on the chosen track (`mostNuts` in `Game.swift`). The pause button is in the upper left corner when no
  thumb is down.
- At the finish the same nut counts, and what paid stands beside it. The plug pushes it up, and then it goes down and off the thread.
- **The plug that a fall takes** is a loose thing on the track (`Hanging.Loose`): it has the speed of the car, bounces on the road, and is left behind
  (the repo owner, 2026-12-30). On a wide screen the thread hangs out past the road, so there it goes in as it falls and lands right inside the
  edge (#549, `coordination`, provisional). It falls past a road that has no room for it beside the car (#675).
- **It is one nut from the drive to the workshop**, and never one that is hidden and another that is shown. The thread is right above its
  place there on every screen (`Stand.nut`), so it falls straight. The world draws it there too, and the page only leaves room.
- **The workshop has one page for all screens**: the car above, and what is for sale on the side of the stone below. On a wide one the two buttons
  stand one over the other at the right, and in a low one (`Stand.isLow`) the words are beside the signs.
- **A drag in the workshop turns only the car**, round and round, and never the eye (the repo owner, #576). A pinch still goes closer.
- **The page lets the nut go** (`isPageOpen`), and no time of its own does. It stands on the edge of the stone. How it hits is worked out as
  for a stiff body (`Tumble.swift`), with the sound and the knock at the touch. On an iPhone on its side the thread is drawn up through it
  first, so that it falls from high up, as fast as upright (#549, `coordination`, provisional).
- Two drawn thumbs for the first three starts, and then the tail lamps say it.
- The choice of track: the picture comes to you, and then the world is built towards the car, in 0.85 seconds. Then there are two buttons at the
  bottom, back and go to the track. Back is an arrow without a word, and VoiceOver reads "Back to all tracks". A touch on the scene opens and closes nothing, since another picture was opened by the touch that closed one.
- **The ground under the car fills the page at the choice of track**, up to the pictures and out to both sides on every screen (the repo owner, #552).
  The ledge a track begins on does the same (#674). Seven times as wide as high is the most.
- The car is the green pickup. Each upgrade is a real thing from a car, at its own place, and its sign shows the same thing.
- The shop is wholly random.
- Headlights light what is hard to see.

## Revs and lives (the repo owner, 2026-12-31, #580 and #587)

- **Revs** took the place of ×. A run starts at 1, and each track starts with the revs there were at the finish of the last (the repo owner,
  2027-01-02). They are never under 1 and have 4 as the top. A spark plug on the road gives 0.25. A bad landing takes none. Each rev above 1
  gives 5 % more speed. **The revs do not multiply nuts**: one nut picked up is one nut (the repo owner, 2027-01-02).
- **Nuts are the lives.** A fall leaves the revs. It takes all the nuts, also those from the tracks before. With no nuts it ends
  the run. A run begins with none.
- **Driving speed is not cut** by the outside of a bend, uphill, the front of a platform, a bad landing or a fall (the repo owner, 2027-01-01). Less
  revs still means a slower car.
- **The misfire is only seen and heard**: a cough, and a sooty plug for two seconds. The car looks the same after a fall.
- **The windsock stands at some of the jumps** where the wind is felt, and no longer at the edge of the screen, in the workshop, or on the tracks to choose from.
- **Wind is only weather**, the same kind of thing as rain and dust. It pushes only when the weather is windy, and a chosen track shows `Windy` as a sign.
- **The parts of the car, the lost parts on the road and the old car are gone**, and so are the upgrades that did nothing without them or without a
  start above 1: Garage, Airbag, Beacon, Weights, Dynamo, Hoarder and Camper. A saved run gets back what they cost. Soapbox is no longer for sale,
  and Fragile is on no new track. `Spare wheel` takes one fall in a run.
- **Set by a session and provisional**: a bad landing is within 0.3 metres of an edge, the plug is
  sooty for two seconds, and one in three of the jumps with 1.5 metres a second or more has a windsock.
- **Packages 1 to 3 are all in** (#482 has the order). `PlayTest.swift` measures the numbers, and `UPGRADES.md` has what it said before package 2.

**After this build**, in issues: Game Center (step 2 of #487), the privacy page (#488), forced tracks (#489), the crate (#490) and
the pictures for the App Store (#491).

**The privacy page** (#488) is `PrivacyView.swift`, and shows `ios/store/privacy.md` with the form of Stabel's. The row in
Settings and the page are not there while the text has something in square brackets. The Mac build from SwiftPM has no
text, so it never shows them.

## The road

Chosen by the repo owner on 2026-12-31 (#554, #559, #586), and built in the first part of package 3.

- **The land has a slope from the seed**, from level to 25 % down, and it is no hazard. The land does not climb (the repo owner, 2027-01-01). It changes only on long platforms, and is level at the
  start, at the finish and by a tunnel. The first stretch after the first choice is at most 0.1 steep. The rules count height from the land, so only
  the speed knows it: 4 metres a second more at the steepest. Uphill, the plate for a climb, is hidden.
- **Six kinds of road have no sign**: bends, bumps, narrow, kicker, moving and tilted (`Kind`). All go with all, one at a time on track 1 and 2, up to
  two on 3 to 5, and three from 6. The first platform of each way shows its kinds. A way without one is easy. `Hard`, `limp` and `climb` are gone.
- **3 of 10 kickers lead to a secret way.** The middle of the road before the next choice throws the car there.
- **A way turns off by 18 to 34 degrees**, and 32 to 40 when it has bends, over 40 to 62 metres. It was always 46 over 60 (provisional).
- **Every kind of way can be driven by a new car**, in `RoadTests`. `ROAD=8` prints how often three drivers fall on each of the 42, on track 8.
- **The numbers were set once with the simulated drivers** (2027-01-01), and are still provisional: a nut over a gap 0.2, slack `11 - 9.1 * hard`,
  usual difficulty `0.77 * difficulty + 0.13 * progress`, and `6 * hard` more jumps. The `climb` kind of road is removed (provisional). So is what
  a place has more of in place of `limp` and `climb`: `taper` in the canyon, `weave` on the peaks and `drops` on the roofs.
- **A `Mine cart` does not slide on a tilted platform.**
- **`Track.platforms` moves.** `Track.slide(to:)` puts those that slide where they are at `Game.clock`, so what reads them has the place of this moment.
  Nothing lies on a platform that slides, leans or throws, and nuts hang over the gaps.

## The forest

- **The seed picks one type for a track** (`Woods.swift`), from a draw of its own, so that nothing else on the track changes. A
  type is data. A new kind of tree is a case with its crown and colours, a mesh, and a line in a type.
- **The places for trees are fixed in the world** and not along the road, so the same trees stand there when a way is taken.
- No tree hides the next 60 metres of road or the signs between two ways. Tests hold it for all types.
- No tree rises through the ledge, also where only a wide page draws it (#690).
- **Chosen by the repo owner on 2026-12-30, from pictures**: the light haze (0.85), trestles of round logs under the road, and all
  six types. The trees are to have the height and the width they have in nature.
- **The look of all six is approved by the repo owner on 2026-12-31**, also Mixed and Wet as they are:
  https://claude.ai/artifact/2sSzEQDZfBDUp6idixFTik (private).
- **The ground goes between a ravine and a hillside along a track, from the seed** (the repo owner, 2026-12-30), with trees of 9 to 16
  metres, and 5 to 9 in the mountain birch. `rise` in `Forest.swift` is the shape, by the place in the world, so that it is the same
  for all ways at a choice. The side that goes up is one for each track (provisional). Between two ways it is a mean of both.
- **`fine` is the metres between two corners of the ground**, 12 in the forest and 40 elsewhere, so no mesh for each track is needed.
- **The ground knows the ways after the next choice too** (`coming` in `Blocks.swift`), since that choice can be as near as 255 metres when the one
  before it is made. Without them the ground past it moved by up to 17 metres while it was seen.
- **No tree stands within 9 metres of where a way is chosen**, since the same place belongs to another way after it. A tree as near to two ways
  is always of the first of them (`isFirst`).

## Places that are coming

Sky, Mine, Night city and the Moon are drawn (#572), and the repo owner said yes to the pictures on 2026-12-31. No track goes there before their rules are built.

- **`Biome.allCases` is where a track can go, and `Biome.coming` is what is only drawn.** A place that is moved from one to the other gives other
  tracks for every code, which `ComingTests` says.
- **A place can have its own hour, light and far things** (`hour`, `light` and `afar` in `Setting`). The Moon has a low sun and a black sky (provisional).
- **Left for when they come in:** no weather or hour on a sign in the Mine and on the Moon, their shapes behind the finish (`Horizon`), and light words on the
  black sky of the Moon, where `isNight` is false. `Track.offers` can give a windy way in any place, and `Signs.indices` stops
  the app on it in the Mine and on the Moon, so it must ask `biome.kinds` first.

## The six cars and the 15 upgrades

Decided in #584 and #587.

- **What is on the car is `upgrades: [Upgrade: Int]`** in `Run` and `Game`, and nothing on a track changes it. `Change`, the tools, the special signs, the
  burdens and what a way gave are gone.
- **`Model.holds` is the rule for slots**: six for any kind, more for one kind, and one kind the car cannot have. When it is full, one is removed by hand.
- **A car is not for sale before its place is there**: `Model.home` is nothing until then. Only Monster has one now.
- **`Game.follow(isHeld:)` is the hold in the air.** A touch that was a jump can glide, and never brakes.
- **Gearbox and Hydraulics are gone** (the repo owner, 2027-01-02), since a hill and a bad landing no longer cost anything. A saved run gets back what
  they cost (provisional).
- **A fall takes all the nuts, also at high revs, and the revs stay** (the repo owner, 2027-01-02).
- **Satnav counts from the next track** (`Run.searching`), since the next places are seen behind the finish.
- **Provisional**: what is gone in a saved run is paid back, and so is what the car has no room for then. The numbers for Commuter, Mine cart, Paper plane,
  Air brake and Satnav, and that Chains also hold better on a wet road.
- **`Badge` is the sign of an upgrade and the board of a car**, as flat layers. The board is made from the model, so it follows it.
- **To look at them:** `Preview <folder> sheet=1` writes each as an SVG, and `Preview out.png car=cart upgrades=wings:2,turbo` draws a car.

## The number plates

The 79, their pictures and their words are approved by the repo owner on 2026-12-30 (#487). What a plate looks like is in `brand/menus.md`, and its words
in `VOCABULARY.md`.

- **The order on the wall never changes**, and the name in the code is what is saved. Hopscotch is `bicycle` there.
- **`Wall` is saved before the run**, so an app that stops between them drives the track again and loses nothing. It also reads `phenomena`,
  which the versions up to 202612302314 saved. `Tests/DrivingTests/Saved` has a file as 202612302254 writes it.
- **A find is written once.** One from before the place was saved gets the rest the next time it happens, and is not new again.
- **Five cannot be found yet**, since the game has no crate, no daily run and no traces in all six places: Courier, Sorry, Monday, Once and Oh.
  They hang there as hidden until they can be found (the repo owner, 2026-12-30). So do twelve that ask for what is gone: Wreck, Confetti, Typical,
  Souvenir, Reunion, Puzzle, Donor, Polite, Proud, Bubbles, Caravan and Optimist. Uphill asks for a climb, and the land no longer climbs. Who has one keeps it. New plates are #588. Once becomes `open` when there is a daily run.
- **The way to the wall is a button on the front page and one in the settings** (the repo owner, 2026-12-30). On the front page it is only a
  picture beside the gear.
- **A run that was saved before this** gives nothing that asks for all of the run, such as Mint.
- **`plates.json` is the source of the pictures now**, one line for each, with flat shapes. `0`, `1`, `2` and `d` are the tones of the place. It
  was made from the drawings on `claude/kart-sketch`, and compared with them.
- **One shader in `PlatePress.swift` draws all of them.** It is the one from the drawings, line by line. `scripts/try-klippe.sh` compiles it.
- All plates from one place have the same landscape, while the drawings had trees and rocks of their own for each.

## How it is built

- `Driving` has the rules and `World` what is drawn. Both are plain Swift, and are tested on Linux.
- `Sources/Klippe` is the app. It is a program in the package on a Mac, and `ios/Klippe.xcodeproj` on an iPhone.
- **Swift on Linux** is the Docker image `swift:6.4`. `swift test -c release -Xswiftc -enable-testing` in `products/klippe`, with a
  `--scratch-path` outside the repo. SwiftUI and Metal are not compiled there, so a new commit is built on a Mac too.
- `Preview` draws the game without a phone, as pictures and frames of a film.
- `klippe.yml` builds and tests both on a Mac, for a push to a branch under `claude/` that changes the game and whose newest
  commit has the line `Mac-build: yes`. It has no key. The upload is `stabel.yml` with the app `klippe`.
- The Macs at GitHub have no Metal 4, so the pictures from there show the menus, and never the road.
- **The view ends in haze, and nothing changes while it is seen** (#513). Each place has its thickness and its `sight`, the metres to
  where the haze is full and only the sky is left, in `Setting`. The forest has 0.85 and 340, chosen by the repo owner on 2026-12-30.
  The others have 0.12 as before and 340, and the sea 345 (provisional). What is built when a way is chosen comes behind it, 500 metres ahead.
  On the last 420 metres of a track the sight grows to 900, so that the next places are seen behind the finish.
- **The next ways are built in the background** from 150 metres before a choice (`Coming` in `Frame.swift`). The one that is the same track as
  the game then has is used, and else it is built at once as before. The frame at a choice went from 16 to 0.6 ms in the forest on Linux.
- **The weather over a way grows from nothing at 235 metres and stays when the way is chosen** (#570), since no choice is nearer than 240 to the
  one before it. Each drop becomes smaller the closer it is, down to what falls around the car, where the weather comes over a second. The
  pillars of a duststorm rise and sink over two (#659), or fade in and out where they stand with Reduce Motion, and go over to the next way when it has the storm too, and the sky takes the colour of the dust with it. The sizes and times are provisional.
- **What is outside the picture or behind full haze is not drawn** (`Frame.drawn`), and that changes no pixel: `Preview` with `whole=1`
  gives the same file. `nothingChangesWhileItIsSeen` drives and fails when something as large as a letter comes, goes or becomes another shape.
  Nuts and × are seen on all the ways before one is chosen (the repo owner, 2026-12-30). A tree has one shape at every distance. The forest has 110,000 triangles in the picture at the most,
  by its finish, and the others under 70,000. Nobody has measured a frame on a phone.
- **The depth is 1 at the eye and 0 far away**, in `Camera.setMatrix` and in `Renderer.swift`. The shadow maps are the other way.
- **A frame moves the game by when it is shown** (`Beat.swift`), which a display link tells. The view does not draw by itself.
- **A sign that hangs swings up over the car**, since the eye would go through its plate. This is provisional.
- **A stored property of a class is never passed as `inout` to what can read it again.** A release build can read it even where the source
  would not, and Swift stops the app, while a debug build goes on. It stopped the choice of track in 202612301942, and was seen on Linux
  with `Renderer.swift` in release and a stand-in for Metal that draws nothing. Nothing else runs `Renderer.hang` before a phone.
- **A closure in a view must not look for a place in `menu.run`.** SwiftUI calls that of a `ForEach`, or of a view on its way out, again when
  the run changes, before the page is made again, so `hand[sign]` and `run.plans[index]` stopped the app when a sign was used or its
  track chosen, in 202612302056. `TracksView` has the run it was made with. An upgrade that has just come off the car has level 0, and
  `Pictures` draws that as level 1. Both crashes were seen in a simulator (`d6cc44d`), and are gone in `a1aa606`,
  which puts up and uses signs and leaves each page for another run. `Trial.swift` there can be used again.
