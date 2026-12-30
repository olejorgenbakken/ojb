# Klippe: from page to page without losing the car

Films in `films/`, frames in `board-transitions.png` (today above, new below) and `board-reduce-motion.png`. All pictures of the
world and the car come from the game's own renderer in `game/`, a copy. The words and buttons are laid over it from the approved
boards. What is drawn for "today" is the real world and the real shots, with the menus sketched.

## 1. Today

Between two pages there is nothing. `Menu.shot` changes and the next frame is another camera, another pose and often another world.
"Filmed" was made with the renderer. "Read" was read in the code only.

Worst first:

| #   | From and to                            | What happens now                                                                                                         | Time                                         | The car                                                | Sound                                              | How known |
| --- | -------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------- | ------------------------------------------------------ | -------------------------------------------------- | --------- |
| 1   | Choice to track                        | The choice is a flat page. After it the front page comes again, with the logo and "Go to track". Then a cut to the start | Two presses, and 0.4 s where none is taken   | Gone, then on an edge, then 100 m away                 | Calm music all the way, engine from the front page | Filmed    |
| 2   | Workshop to choice                     | The whole world goes away. Three pictures are drawn first, and nothing moves while that is done                          | A cut, and a stop that is not measured       | Vanishes                                               | Workshop music goes on                             | Filmed    |
| 3   | Finish to workshop                     | The car brakes for 32 m behind an unmoved camera. Then a stone tower under a flat evening sky, always in daylight        | 2.7 s, then a cut                            | Turns about 150 degrees and is lifted out of the world | Engine stops, music becomes calm                   | Filmed    |
| 4   | Last part lost to the end page         | The camera goes down into the rock and hides the car. 0.4 s after the edge it is cut to a fall at another platform       | 0.4 s, then a cut                            | Hidden by the rock, then turned 170 degrees            | Music stops at the cut                             | Filmed    |
| 5   | End page to a new run                  | The new world is built while the picture stands still. Then the front page, then a cut to the start                      | Two presses                                  | From the fall to an edge to the road                   | Silence, then calm                                 | Filmed    |
| 6   | Front page to track                    | A cut from the edge at platform 1 to the start 80 m before it. The car drives before there is a thumb on the screen      | A cut. 4.3 s to the first edge               | Turns 148 degrees, jumps 80 m back                     | Calm to driving at the next bar                    | Filmed    |
| 7   | After eight tracks to the end page     | As 3: it brakes to a stand, and then hangs in the air                                                                    | 2.7 s, then a cut                            | From standing to flying                                | The finish is heard, then silence                  | Read      |
| 8   | Endless, from the end page             | A cut from the air to the stone tower                                                                                    | A cut                                        | Stands at once                                         | Silence to calm                                    | Read      |
| 9   | A fall and back on the road            | 0.08 s of pause, then the car stands at the last long platform. The camera is there at once                              | A cut. Then from 0 to 24 m/s in 2 s          | Moves up to some hundred metres in a frame             | The thud is heard, the engine starts again         | Read      |
| 10  | Pause, and settings over a track       | A box comes at once. Settings hide the track                                                                             | At once                                      | Stays, except under settings                           | Fades out in 0.3 s                                 | Read      |
| 11  | Code                                   | The page behind changes to the place of the code when it is right                                                        | At once, with a stop while the track is made | Another car in one frame                               | None                                               | Read      |
| 12  | Open the app                           | A plain launch screen from iOS, then the front page as it is                                                             | Not measured                                 | Is there, standing                                     | Fades in                                           | Read      |
| 13  | On with a saved run                    | The front page with "Go to track 4/8", or the workshop if it was there                                                   | As 6                                         | As 6                                                   | As 6                                               | Read      |
| 14  | Away and back in the middle of a track | The track waits for the thumbs. This one is good, and the others should be like it                                       | At once                                      | Stays                                                  | Fades out and in                                   | Read      |

## 2. The idea

**Every page stands on the edge of a track, and every track begins with the leap from it.** What the car does all the time is also
how it goes from page to page.

- A track ends on a **ledge**: a broad rock across the end of the road. The workshop is that ledge, seen from outside the edge.
- The same ledge stands before the start of the next track. The car leaps off it and lands on the road.
- The front page is the ledge before the track where the run goes on.
- The end pages are the two ways to leave the road for good: up after eight tracks, and down when the last part is lost.

Only two things change place: the leap from the ledge, and a cloud. Neither has a black frame, and the car is in front of both.

### The camera holds the car, not the road

Today a camera is an eye and a point it looks at. When such a camera goes from one place to another the car slides out of the picture.
Here a shot is what is seen of the car:

- `yaw`, `pitch`, `far`: where the eye is from the middle of the car (0.7 m up). 0 is behind, 90 is to its right, 180 is ahead. Along the road, and not along the car, so that the car can turn by itself
- `at`: where on the screen the middle of the car is, as shares from the top left
- `half`: half the height of the view one metre away
- `roll`

All six go from one shot to the next with one curve, and the way the camera points is worked out last, so that the car is at `at`.
**The car cannot leave the screen, whatever it does itself.** `Camera.set(_ rig:)` and `Look` in `game/Sources` are 40 lines.

| Shot     | yaw   | pitch | far  | at         | half   | roll | The car                                               |
| -------- | ----- | ----- | ---- | ---------- | ------ | ---- | ----------------------------------------------------- |
| Drive    | 0     | 31.6  | 8.21 | 0.5, 0.776 | 0.577  | 0    | Taken from today's camera, with its tilt and widening |
| Front    | 147.5 | -15.8 | 8.5  | 0.5, 0.50  | 0.5745 | 0    | 0.5 m past the edge, tip 13. As the front page today  |
| Workshop | 180   | 11    | 9.6  | 0.5, 0.378 | 0.4856 | 0    | 3 m from the edge, turned -30. As the approved board  |
| Choice   | 0     | 26    | 14   | 0.5, 0.66  | 0.5774 | 0    | On the road at 40 m                                   |
| Fall     | 24    | 74    | 9.6  | 0.5, 0.455 | 0.5745 | -16  | About 7 m under the road, turn 20, tip -16, lean 12   |
| Leap     | -152  | -22   | 7.9  | 0.5, 0.50  | 0.5745 | 0    | As the end page today. Not filmed                     |

These are for an upright phone. On its side only `at` and `half` change, as `Pose` has them today: workshop 0.30, 0.45, front 0.36, 0.60.

Curves: `ease` is `s³(s(6s−15)+10)`, slow at both ends, for the camera. `out` is `1−(1−s)³` for the car, words and signs. `over` lifts the
camera by `4·over·s(1−s)` degrees on the way, so that it goes over the rocks beside the road, and not through them.

### Rules for all of them

1. **Words leave first**, all at once in 0.12 s. The next words come when the car is nearly there: 0.22 s, from 14 points lower.
2. A button works from the frame it is seen. **A press while the camera moves is taken**, and the camera goes on from where it is to the next shot. It never has to arrive.
3. A new touch on the picture goes to the last frame of the movement. Thumbs that were down already do not count, or every finish would be cut.
4. The car is steered from the frame it has landed, if the thumbs are down. The camera gets there on its own. If they are not, the car rolls 5 m, stands and says "Hold both thumbs on the screen to drive on", as after a pause.
5. Hour, weather and light are the ones of the place that is seen. Where the place changes, the light on the car goes over in 0.3 s.

## 3. Each of them

Times are from the press, or from what starts it.

### Front page to track. `1-front-to-track.mp4`

The ledge ends at 26 m, 3 m over the road. The first platform is 32 to 80 m, in place of 0 to 80. The first edge is where it is today, so
**the phrases and everything from 80 m on are not touched**.

| Time         | The car                                                                                    | The camera                            | Words                       |
| ------------ | ------------------------------------------------------------------------------------------ | ------------------------------------- | --------------------------- |
| 0 to 0.12    | Goes 0.12 m down on its springs                                                            | Front                                 | Leave                       |
| 0.12 to 0.72 | Leaps: 8.6 m ahead, 3 m down, with a gravity of 32. Up to 16 degrees nose up, lands with 0 | Front to Drive, 0.02 to 1.15, over 14 | None                        |
| 0.72         | Lands at 35 m with 14.3 m/s, and sinks 0.2 m                                               |                                       |                             |
| 0.72 to 1.42 | No thumbs: brakes and stands at 40 m. Thumbs: drives on, 12 m/s² up to 24                  |                                       | "Hold both thumbs", at 0.72 |

The eye is held over a line that goes from 4 m under the ledge to 1.5 m over the road from 0.05 to 0.5 s, so that it does not go into the ledge.

### Finish to workshop

The finish line is 30 m before the end, not 40, and the car stops 3 m from the end, not 8. The brake is 10.7 m/s², in place of 9.

**A, recommended: the camera swings round.** `2a-finish-to-workshop-swing.mp4`

| Time after the line | The car                                  | The camera                                       | Words                                                                      |
| ------------------- | ---------------------------------------- | ------------------------------------------------ | -------------------------------------------------------------------------- |
| 0                   | 24 m/s                                   | Drive                                            | The nuts of the track, 1.1 s                                               |
| 0.05 to 1.85        | Brakes                                   | Drive to Workshop, over 16, round the right side |                                                                            |
| 1.1 to 2.25         | Turns 30 degrees while it brakes, stands |                                                  | At 1.2: nuts, what is for sale, New offers and the arrow. They can be used |
| 2.1                 |                                          |                                                  | The signs around the car. They need a car that stands still                |

The stone under the car is the front of the ledge, so the dark under the words is a thing and not a colour. The road it came on is behind it.

**B: the car spins round.** `2b-finish-to-workshop-spin.mp4`. The camera only goes nearer and the car slides round 150 degrees. Less to
build, and nothing the camera can hit. But the words get pale road under them, not dark stone, so the approved
workshop has to be drawn again, and what is behind the car is the drop and not the road it drove.

### Workshop to choice

At the arrow: words leave. The camera goes over and behind the car, Workshop to Choice in 0.95 s, over 22. The car straightens in 0.24 s, rolls to the edge and leaps
as from the front page. The three pictures come up from below, 0.15 to 0.7 s, and **the car lands in the chosen one**.

- The other two are stills, as drawn today. The chosen one is the live world, seen through an opening in the screen. What is in the opening does not move with it.
- While the pictures come up the car is drawn last, over them, so it is never cut by an edge. That layer is only needed for that half second.
- **So one of the three is chosen from the start.** Without that the car has nowhere to land. To touch another one: that picture gets larger as in the board, and the car leaps from the one to the other, 0.25 s. Not filmed.
- The car stands on the road with its back to us, so the road ahead, the signs and the name are seen as in the board. The picture is seen from 14 m behind the car and not from 58 m, so the road takes more of the picture and the far road is smaller.

### Choice to track

The front page does not come again. "Go to track 4/8" drives.

**A, recommended: the picture opens.** `3a-choice-to-track-window.mp4`

| Time      | The picture                                                                        | The camera                 | Words                         |
| --------- | ---------------------------------------------------------------------------------- | -------------------------- | ----------------------------- |
| 0 to 0.12 |                                                                                    | Choice to Drive, 0 to 0.95 | Leave                         |
| 0 to 0.4  | The opening grows to the whole screen. The other two are pushed out over the edges |                            |                               |
| 0.45      |                                                                                    |                            | "Hold both thumbs", if needed |

The car is on the road already, so it can be driven from the first frame.

**B: the car leaps into the picture.** `3b-choice-to-track-leap.mp4`. The car stands on the ledge under the pictures, and leaps up into the chosen one
while it opens. No picture has to be chosen first, and the leap comes when it means most. But the place left for the pictures is a third less, the car stands between them and the
button, and the car is on the road after 0.92 s in place of 0, with the camera there at 1.2 in place of 0.95. It also has to be looked at again on a phone on its side, where the ledge has no room.

### The last fall to the end page. `4-last-fall-to-end.mp4`

Starts when the car is 1.2 m under the edge and has no parts left.

| Time      | The car                                                                                            | The camera                                                                              | Words                    |
| --------- | -------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- | ------------------------ |
| 0 to 0.68 | The time slows to 1.5 %. It hits the front of the next platform, is thrown back and lifts its nose | Drive to Fall, 0 to 1.3, over 12                                                        |                          |
| 0.05 on   | The last part leaves the roof and floats beside it                                                 | The eye is never under the road before 0.75 s, so it does not go into the rock as today | 0.7: all of the end page |
| 1.3 on    | Hangs, and turns by 1 or 2 degrees                                                                 | Still                                                                                   |                          |

Where the ground is nearer than 10 m (desert 7, forest 8) the car stops at 60 % of the depth. `Pose.above` does the same today. Not filmed.

### End page to a new run. `5-end-to-new-run.mp4`

"New run" goes straight to the track.

| Time         | What is seen                                                                                                |
| ------------ | ----------------------------------------------------------------------------------------------------------- |
| 0 to 0.12    | Words leave. The time goes on, and the car falls                                                            |
| 0.02 to 0.26 | A cloud comes up, in the colours of the sky of that place. The car is in front of it                        |
| 0.30         | The place is changed behind the cloud. If the track is not made yet, the car falls in the cloud until it is |
| 0.30 to 0.66 | The cloud goes. What was bought stays behind in it, and four new parts come down with the car               |
| 0.86         | Lands on the road at 35 m, and the parts land on the roof. Then as from the front page                      |

The camera goes from Fall to Drive, 0.12 to 1.2 s.

### The rest, not filmed

- **After eight tracks.** The car does not brake. It goes over the line and off the ledge, and the camera swings under it to Leap in 1.1 s. The time slows from 0.4 s to 1.0 s. Words at 0.8 s. No new building blocks.
- **Endless.** The time goes on, the car comes down on the ledge of a new track through the same cloud, and the camera goes from Leap to Workshop. 1.2 s.
- **A fall and back on the road.** The same cloud, short: 0.1 s in, 0.2 s out. The car is seen to come down 2.5 m onto the road while it already drives in the game, so it costs no time. The camera is behind it all the way.
- **Open the app.** The car rolls the last 2 m to the edge in 0.6 s and tips. The words and buttons are there from the first frame.
- **On with a saved run.** As the front page. If the run is in the workshop: the same ledge, and the camera swings from Front to Workshop in 0.6 s.
- **Pause.** Nothing moves. Settings lie over the track, and do not take its place.
- **Code.** A right code: the short cloud, and the car comes down on the ledge of that run.
- **Away and back.** As today.

## 4. Seconds, now and then

| From and to           | Now, until something can be done           | New, until something can be done | Now, to the first jump | New, to the first jump                                       |
| --------------------- | ------------------------------------------ | -------------------------------- | ---------------------- | ------------------------------------------------------------ |
| Front to track        | 0                                          | 0.72                             | 4.3                    | 2.8 with thumbs down, 2.7 after the thumbs if it stood still |
| Finish to workshop    | 2.7 + 0.4 where presses are not taken      | 1.2                              |                        |                                                              |
| Workshop to choice    | The stop to draw the pictures + 0.4        | 0.4                              |                        |                                                              |
| Choice to track       | 0.4 + a press more                         | 0                                | 4.3 after press two    | 2.7 after the thumbs                                         |
| Last fall to end page | 0.4 + 0.4                                  | 0.7                              |                        |                                                              |
| End page to a new run | The stop to make the track + 0.4 + a press | 0.86                             | 4.3 after press two    | 2.9 with thumbs down                                         |

The times to the first jump are worked out from 12 m/s² and 24 m/s, not measured on a phone.

## 5. Two places at once, also for the tunnel

`plat/curious.md` has a tunnel that comes out in another place in the middle of a track. It is the same problem as the choice, so **build one
thing for both**: a _passage_.

- A passage has two worlds (`from`, `to`), one car, one camera, and an **opening**: the part of the screen where `to` is drawn.
- The two roads are laid together: the start of `to` is moved and turned so that its road goes on from where the road of `from` ends. Then the same car and the same camera are right in both, and nothing jumps when `from` is let go.
- Draw `from`, then `to` where the opening is (a mask in Metal's stencil), then the car last.
- The light on the car goes from the one place to the other in 0.3 s, and the haze and wind with it.

Only the opening is different:

| Where           | The opening                                                         | `from` is let go            |
| --------------- | ------------------------------------------------------------------- | --------------------------- |
| Choice to track | A rectangle that grows to the screen in 0.4 s                       | When it covers the screen   |
| Tunnel          | The far mouth: the hole in the world, as it is seen from the camera | When the camera has gone in |
| New run, code   | A cloud that covers all of it. Only one world is drawn at a time    | Behind the cloud            |

For the one who builds the tunnel:

- **The walls do the work.** Inside, almost nothing of `from` is seen, and only what is in the far mouth of `to`. Draw `to` with the nearest 150 m of road only until the camera is half way.
- Give it 40 m of straight road inside (1.7 s at 24 m/s). That is time enough for the sound to go over.
- The camera is 5 m over the road and 7 m behind, so the roof must be at least 6.5 m up, or the camera must go down to it. With a lower roof the eye is inside the rock.
- Both places can use the same meshes (section 8), so what must be made for the far side is only its track and its rocks. Loading the meshes once is needed for both, and should be built first.
- A track has one place today (`track.biome`). A passage needs two `World` values, not a track with two places. Then Camper counts when `from` is let go, as at a choice.

## 6. Sound

- **The music never stops between two pages that are one movement.** Calm on the ledge, and the change to driving comes with the leap and not with the press: `stage` becomes `driving` at the landing, and the bar rule of today does the rest.
- **The engine** is heard also in the workshop, low and idling, until the arrow. It lifts for the leap, and the landing is the same thud as in the game.
- **The wind** of the new place comes with the opening or the cloud, 0.4 s.
- **The last fall:** the engine and music sink with the time, over 0.7 s, down to the wind alone. "New run" lets the time go: the same sounds come back up.
- **The cloud** has no sound of its own but the wind, louder for 0.3 s.
- Haptics: one at the landing. None for a page.
- With the phone on silent all of it must be understood without sound. The films have none, so they show that.

## 7. With Reduce Motion

No camera moves, and no car. Each is a still, words that leave (0.12 s), the two pictures through each other in 0.2 s, and words that come
(0.22 s). The car is in both pictures, so it is seen where it went. See `board-reduce-motion.png`.

- Finish: the car brakes as today with the camera behind it, and the pictures cross at 0.6 s.
- The last fall: the time stops at once, at 0.2 s, and the pictures cross at 0.3 s.
- Choice: the opening does not grow. The whole picture crosses.
- A new run: no cloud.
- The time to where something can be done is the same or shorter.

## 8. What it costs

| Part                                                                      | Where                                  | Size                  |
| ------------------------------------------------------------------------- | -------------------------------------- | --------------------- |
| Shots that hold the car, and going from one to another                    | `World/Camera.swift`, `Pose.swift`     | Small                 |
| The ledge, before a track and after it                                    | `World/Rock.swift`                     | Small                 |
| First platform from 32 m, finish 30 m from the end, stop 3 m from the end | `Driving/Track.swift`, `Game.swift`    | Small, with new tests |
| The leap, the slide and the slow time, as poses over time                 | `World`                                | Medium                |
| The meshes loaded once, and not for each track                            | `Klippe/Drive.swift`, `Renderer.swift` | Small                 |
| The passage: two worlds, an opening, the car last                         | `Renderer.swift`, Metal                | The largest           |
| The cloud                                                                 | One more share in the sky's shader     | Small                 |
| Words that leave and come                                                 | `Klippe/Pages.swift`, `Menu.swift`     | Small                 |

Drawing, counted by the renderer (limit 100,000 triangles in a view, shadows not counted in any of these):

| Film                          | Most in one frame of one place | Two places at once                     |
| ----------------------------- | ------------------------------ | -------------------------------------- |
| Front to track, new run, fall | about 58,000                   | Never                                  |
| Finish to workshop            | 24,000                         | Never                                  |
| Choice of track               | 33,000                         | At most 57,000, for less than a second |

The places differ, and a canyon with a full road has 58,000. Two such at once are over the limit, so the place that is left should be drawn with
the near road only (it is covered in 0.4 s).

**Making a track is cheap.** `film times` on this machine: the first world 163 ms, and 2 to 4 ms for each after it, in all six places. All of them have
the same 258,151 triangles to choose from, so one buffer on the graphics chip serves two places. `Renderer.load` copies all of it again
for every track and every picture today, and that is the likely stop at 1, 2 and 5 in the list. Load it once, and measure on a phone before
anything is moved off the main thread.

Order: shots and ledge first. They give the front page, the finish and the last fall, and need no second world. Then the meshes loaded once, with
the cloud. Then the passage.

## 9. Where it touches the others

- **The workshop (`ui`)**: the approved picture is kept as it is. The signs around the car come 0.9 s after the rest, since the car is still sliding. Behind the car the finish gate now stands over the road, and two of the signs are near its posts. The gate should be behind the signs, or the signs may keep the place they have.
- **The choice (`ui`)**: should do two things differently. One track is chosen from the start, and the camera of the chosen picture is 14 m behind the car on the road, not high over an empty road.
  The name of the place then has rock behind it and not sky, so it needs light words or a plate. In the film it is too dark
- **The road (`plat`)**: nothing before 80 m but a shorter first platform. The last platform must be straight, flat and at least 30 m after the line. The tunnel: section 5.
- **The system (cars)**: the shots are for the small car. A longer or higher car type needs `far` times its size, as the board for Monster has 85 %.
- **What is seen while driving (`hud`)**: comes 0.22 s after the landing, not at the press.

## 10. Not checked

- Nothing has been on a phone, and no film has been seen by anyone but me. How it feels in the hand is not known. A swing round the car in 1.8 s after each track may be too much by the eighth.
- In the films nobody touches anything to cut a movement short. It is described, not tried.
- Only canyon and peaks, clear weather, daylight, one seed of each. Not desert or forest, where the ground is near, and not roofs, sea or night.
- Only an upright phone. On its side, on an iPad and on a Mac the shots are reasoned, not drawn.
- Only the small car, with wings.
- After eight tracks, endless, the ordinary fall, opening the app, code, and a change between two tracks at the choice are described and not filmed.
- How long the phone uses to make a track and to draw two worlds.
- In the films the last road before the line is straight. A bend there turns the ledge with it, and has not been tried.

## 11. No fading, on any page

The repo owner's rule: nothing fades, except with Reduce Motion. One value in the environment, `isAway`, and each thing answers it in its own way.

| Place                                                  | Before                                         | Now                                                                                                                 | Who     |
| ------------------------------------------------------ | ---------------------------------------------- | ------------------------------------------------------------------------------------------------------------------- | ------- |
| A page that opens                                      | All words fade in, 0.22 s                      | What is at the top comes down, the rest comes up from the edge, 0.32 s                                              | passage |
| A page that is left                                    | Its picture fades, 0.12 s                      | The picture is parted between what is above and below, or beside, the car, and each part goes over its edge, 0.18 s | passage |
| Workshop: signs around the car                         | Fade in and out, 0.2 s                         | The line is drawn out from the part, and the sign turns up at the end of it, 0.24 s. Backwards when they go         | passage |
| Workshop: the large button after a purchase            | Fades in, 0.2 s                                | Comes up from the edge, 0.24 s                                                                                      | passage |
| Workshop: signs that a tool changes, the ring for keys | One frame                                      | Its own round                                                                                                       | motion  |
| Choice: a sign that is taken back                      | Fades                                          | Falls flat at the foot of its post                                                                                  | passage |
| Choice: the tracks                                     | Fade in, and a dark veil over those not chosen | Let down from above on boards. The one that is chosen becomes the whole place, 0.85 s, and the others tip and fall  | passage |
| Nightfall                                              | The picture changes in one frame               | The sun goes down in 0.8 s, 0.42 s after the sign is let go, and lamps light one by one. Back in half the time      | passage |
| New run, and a code that shows its place               | The place changes in one frame                 | Through the cloud                                                                                                   | passage |

What still changes in one frame, without fading: settings, the pause, a card on the front page, and what a button says.

## The choice of track as it is built

`Outlook` in `Sources/World/Outlook.swift` has all of the movement, and `TracksView` only what lies on it. `films/8-choice-combo.mp4` is what the
owner said yes to. The film tool draws the built code with `look/run2.sh`.

| Seconds      | The world                                                         | On the glass                                                                  |
| ------------ | ----------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| 0 to 0.40    | The picture comes to the eye. The others tip and fall, 0.05 apart | The nut and the sock go to the top, and those of the others fall              |
| 0.10 to 0.40 |                                                                   | The name hangs down, the conditions come from the side, the button from below |
| 0.16 to 0.67 | The near road rises, the furthest first                           | The button can be pressed from 0.3                                            |
| 0.42 to 0.85 | The ledge changes block by block, and the car hops                |                                                                               |

- **Back:** the same backwards, from any moment, by a touch on the scene or Escape. To another track with the keys: back at twice the speed, then there.
- **Go before it is over:** the rest runs four times as fast, at most about 0.2 s, and then the car leaps out.
- **One track only:** the page opens as that place, and there is nothing to go back to.
- **Reduce Motion:** the last picture crosses into the new one in 0.2 s.

The nut and the windsock are things in the world (`Tells`), drawn from `Nut.drawn` and `Sock.hung` as at the top while driving.
They hang from the upper edge of each picture, go with it to the top of the page in 0.34 s, and those of the others fall with
their boards. When a sign changes what a track pays, the nut turns to the new number in 0.45 s. When the car leaves they are
pulled up in 0.22 s. On small screens they are smaller on the pictures (`Page.fits`) and grow when one opens.
