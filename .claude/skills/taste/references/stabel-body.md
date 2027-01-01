# Stabel: the 3D body

Part of `stabel.md`, which says who stated it and has the list of the other files.

## The body

- **It is 3D and shows how an exercise is done**, during the workout as well.
- **An exercise is shown from the sides that matter for good technique.** The camera
  moves to the next side after each repetition.
- **Turning it is even.** It follows the finger exactly, keeps its size, and slows
  down by itself when let go.
- **Only the lamps make shadows.** Decided 2026-12-29. An extra shade where two parts meet made toes,
  armpits and the neck nearly black, and took a fifth to a quarter of the time to draw.
- **It has no face.** It shows a movement, not a person.
- **It is muscular, so the border of every muscle is seen**, but not so shaded that it
  looks like plastic. The skin is therefore matte and the border a thin line, which is
  derived.
- **On Training it gives one answer for each muscle**, with an icon close to the muscle. Decided on 2026-12-29
  with the rest of this list, and the film of it approved the same day:

  | State   | Looks             | Icon     | When                                       |
  | ------- | ----------------- | -------- | ------------------------------------------ |
  | Hurts   | Red with hatching | Plaster  | Pain that is logged and not over           |
  | Resting | Faded violet      | Bed      | Not rested from the last sets              |
  | Done    | No colour         | Check    | The whole lower goal for the week, not 80% |
  | Ready   | Strong yellow     | Dumbbell | Everything else                            |
  - The first that fits wins, from the top.
  - Icons are for the muscles seen from this side. They stand just outside the outline, so that nearness says
    what belongs together, and the line is short and faint. An icon never covers a muscle or another icon.
    They are hidden while the body turns or is zoomed.
  - A tap on a muscle opens a sheet, and the body and the row of muscles stay above it and can be tapped.
  - **The sheet says each thing once, and has no sentence that explains it.** Chosen by the repo owner on 2027-01-01 from
    pictures (#650). First how the muscle is, then the sets in 7 days, strength with its curve, and the exercises
    last. Rest and sets have a ring around their icon: rest is full when it can be trained hard again, and sets at
    the lowest number in the goal. Until then there is a gap in the ring. "About" says that rest is an estimate.
  - **A chosen muscle is focused on**: the body turns and the camera moves in, also from the row.
    Closing the sheet goes back to the whole body. With reduced motion it is a plain cut.
  - **Nothing on the page moves when a muscle is chosen.** Decided on 2026-12-29 after trying four ways: the
    body keeps its size, and only the camera moves, in the same time as the sheet comes up. The page had
    been squeezed to half the height at the same time, which he called unnatural. The row is
    therefore over the body, where the sheet never is.
  - The muscles are a row to swipe, always from chest to calves, and it reaches every one. The body stands
    still while the row is swiped.
  - One finger scrolls or turns, two zoom and move, and a button goes back. There is no double tap.
  - **The icons are there from the first day**, with yellow muscles, on the watch too. Decided on 2026-12-29. It replaces
    a calm start without icons, which looked like a fault on a real phone.
  - Provisional: the icons fade out while a muscle is open, since the sheet says the same. Before the first
    session the sheet gives "Ready", the goal for the week and the exercises, without strength.
  - Provisional: a muscle that mostly helps is shown only while it rests or hurts, as the plan has no goal for
    it. Without the body the row is a grid. With the largest text the sheet covers the page.

- **"Where does it hurt?" has the same body as Training, and larger, since it is alone on the page.** The row of
  muscles is under it. When a muscle is chosen the body gets smaller and makes room for what is under it.
  Asked for on 2026-12-29, after trying the build. Provisional: it goes in on the side that was tapped, it gets
  about a third of the page, the row holds every part that can hurt and not only those on Training, a second tap
  on a muscle goes back to the whole body, and one line on chest pain is there before a muscle is chosen, asked
  for by `adviser-training`. All of it, and the word to stop training, come before how strong the pain is.
- **The seat is round and full when it stands, and tight in a deep squat.** He turned down one that
  was pointed or flat when standing, and one that hung under the thighs. How is derived: the muscle
  is drawn in as the hip bends.
- **It is never cut by the frame it is in.**
- **It stands in an empty room with no decoration.** There is only the body and what it
  trains with. Detailed rooms were built and turned down: they looked uncanny and random.
  One seamless surface is derived.
- **The room depends on light or dark mode, and on the time of day.** This replaces a colour for
  each kind of place. Derived: that the place no longer changes it, and the colours, which are
  near grey by day, rose in the morning, violet in the evening and blue at night.
- **On Training it does simple movements by day.** It has no clothes and no office, and does not know the
  weather. Decided on 2026-12-29, in place of poses, clothes and a desk. Night is described further down.
- **The view fills the whole screen when training**, with the controls on top of it.
- **A page or card with the exercise at its top has the colour of the scene.** Grey text on
  it is darker than elsewhere, so it can be read, which is derived.
- **An exercise is shown with its movement wherever it is chosen or comes next**: during a
  rest, in the watch's list of swaps and in a suggested swap. The watch ends a workout with
  the trained muscles on the body.
- **It can be turned, tilted and zoomed.**
- **It is drawn with SceneKit.** RealityKit was chosen first, but it is missing on the
  watch and adds little to a room this plain.
- **The weight on the bar is the weight that is chosen.**
- **Weights let the exercise be seen when they are in front of it**, and they do it
  gently. They open from the middle and keep their edge and colour, which is derived.
- **It never goes through the equipment or itself, and it holds and rests on it
  exactly.** This is measured, and the build stops when a movement is wrong.
- **All exercises get a movement**, and it has to be right and look natural. One without shows
  its muscles, not a movement that is nearly right, which is derived.
- **The equipment is dark in light and dark mode alike**, decided 2026-12-29. In dark mode it is not
  made light to be seen: its edges catch the light. The body and the equipment stand in the same light.
- **The pictures of the equipment have texture**: knurled steel, leather with a seam, rubber, painted
  frames and cast plates. It fades out when the picture is small. A figure that moves goes without it,
  since it made a squat about a sixth slower to draw.
- **The equipment looks like what gyms have**, and like one gym: the same tubes, pads and weights, in
  the sizes that makers give, on a foot that does not tip. No maker's mark, and nothing yellow.
- **The body moves from one exercise to the next** instead of being swapped. The old equipment draws
  back, the body moves with its muscles changing colour on the way, and the new equipment grows
  around it. It takes about two seconds and nothing bounces.
- **On the phone's training page the exercises stand in a row.** Decided 2026-12-29, instead of a ring
  (#281), since it is to cost no more to draw than one body. Only the one that is done is there. When
  the exercise changes it goes out to one side while the next one comes in from the other, close behind,
  and the camera nearly stands still. One step back goes the other way.
- **There each one stands on a round platform of rubber with the mark pressed into its front** (#282).
  It is the exception from no decoration, together with a small plate with the mark on the cable tower.
  The mark is never yellow, and never on a wall, the clothes or the body. The platform turns with the body, and
  the mark is in front when the exercise comes (#645). Decided on 2027-01-01.
- **On Training each muscle has the colour of its state.** Decided 2026-12-29 (#367): ready is strong
  yellow, done has no colour, resting is a faded violet, and pain is red with stripes that lie still on
  the skin.
- **A muscle that is chosen is turned to the camera, which moves in on it**, and out again when it is let
  go. With reduced motion it is there at once. He said yes to the film of it on 2026-12-29, and to the
  icons: just outside the outline, level with their muscle, with a short faint line, and only for a
  muscle that is well seen from this side. None covers the body or another icon.
- **Its edges are smooth from close by too**, asked for on 2026-12-29. The edge of a colour, the line
  around a muscle and the stripes are found for each point of the screen and not painted in a picture.
- **On Training two fingers zoom.** One finger then moves along the body as well as turning it, and the
  icons are away until the whole body is seen again. He said yes to the film of it on 2026-12-29.
- **Under the plan on Training stands Movement and sleep**, one group with cardio, steps and sleep for seven
  days, with a bar towards the goal for the first two. What cardio is made of, cardio fitness and what is
  advised are on a page behind its row. What goes with strength is last. Decided on 2026-12-30 from a drawing
  he said yes to. Provisional: with Sleep and pulse off it is called Movement.
- **By day it breathes, moves its weight from one leg to the other, looks to the side now and then and
  stretches its back.** He said yes to it as calm as it is. The hands stay down, so it is never cut by its
  frame.
- **At night it stands too, "with closed eyes and calmer breath".** He turned down a bed on Training. It
  has no face, so the head sinks instead of eyes that close. Night is 22 to 7 by the clock, and the
  icons and the close look work as by day.

Provisional, chosen while he was away and not confirmed by him:

- With reduced motion the body is swapped at once. On the training page it is on a phone that is warm or
  saves power too.

## The plates

**The plates on a bar have the colours of competition plates**: red 25, blue 20, yellow
15 and green 10 kg. They are things and not states, so red there does not mean pain.
Offered and not chosen: grey plates.
