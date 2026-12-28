# Kart game sketch Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A throwaway for the Mac that answers whether driving is fun for five minutes with no upgrades.

**Architecture:** A Swift package with two targets. `Driving` is plain Swift with all rules and a fixed time step. `Sketch` opens a window, reads keys and draws boxes with Metal 4.

**Tech Stack:** Swift 6, Swift Testing, AppKit, MetalKit, Metal 4.

**Spec:** `docs/superpowers/specs/2026-12-28-kart-game-design.md`

## Global Constraints

- Throwaway: it stays on its own branch and is not merged into `main`. Keeping any of it is a new decision.
- Grey boxes only. No upgrades, workshop, sound, saving, menus, iOS or tvOS.
- `Driving` imports nothing. The same inputs always give the same result.
- No dependencies.

## Changed on 2026-12-28

After Task 2 the repo owner asked for precise jumps instead of blocks, and stats at the top. The
blocks below are gone from the sketch. A double jump is turned on and off with D.
Then they asked for a new track each time and light from the real sun. T moves the clock an hour.

## Review Focus

- A slow frame: the kart must not pass through a block or skip a gap.
- Jump held down: one jump per press, not a jump on every landing.
- A fall just ahead of the chaser: one part is lost, not several in a row.
- The window loses focus with a key held: the key counts as released.
- The end of the track: the game stops there and can be started again.

---

### Task 1: Driving

**Files:**

- Create: `products/kart-sketch/Package.swift`
- Create: `products/kart-sketch/Sources/Driving/Game.swift`
- Create: `products/kart-sketch/Sources/Driving/Track.swift`
- Test: `products/kart-sketch/Tests/DrivingTests/GameTests.swift`

**Interfaces:**

- Produces:
  - `struct Input { var steer: Double; var jump: Bool }`, steer from -1 to 1
  - `struct Box { var centre: SIMD3<Double>; var size: SIMD3<Double> }`, in metres, z is forward
  - `struct Track { var floors: [Box]; var blocks: [Box]; var length: Double; static let first: Track }`
  - `enum Status { case driving, finished, over }`
  - `struct Game { init(track: Track); private(set) var kart: SIMD3<Double>; private(set) var speed: Double; private(set) var parts: Int; private(set) var chaser: Double; private(set) var status: Status; mutating func advance(by seconds: Double, input: Input) }`
- `advance` runs whole steps of 1/120 second and keeps the rest for the next call.

Values, all in one place at the top of `Game.swift` so they are easy to tune:

| Value                       | Start                                          |
| --------------------------- | ---------------------------------------------- |
| Top speed, acceleration     | 24 m/s, 12 m/s²                                |
| Sideways speed              | 10 m/s, 15% less for each lost part            |
| Jump, gravity               | 14 m/s, 40 m/s², jump 1 m/s more per lost part |
| Hitting the side of a block | Speed drops to 8 m/s, and the block is gone    |
| Falling 10 m below a floor  | Back to the start of the last floor, speed 0   |
| Chaser                      | 23 m/s, starts 30 m behind                     |
| Caught                      | One part less, the chaser is put 30 m behind   |
| Parts                       | 4, and the run is over at 0                    |

`Track.first` is 1200 m, 8 m wide, with 12 gaps of 8 to 12 m, 6 ledges 1.5 m high and 25 blocks. It
is written by hand, starts easy, and can be finished without a hit.

- [ ] **Step 1: Write the tests** in `GameTests.swift`, on small tracks made in the test:
  - `acceleratesToTopSpeed`: after 3 s with no input, `speed == 24`
  - `jumpsOncePerPress`: jump held for 3 s gives one time in the air
  - `clearsTheWidestGap`: at top speed, a jump at the edge crosses 12 m
  - `fallingPutsTheKartBack`: without a jump, the kart is on the last floor and `parts == 4`
  - `chaserTearsOffOnePart`: when caught, `parts == 3` and `kart.z - chaser == 30`
  - `caughtRightAfterAFallLosesOnePart`: one second after that, still `parts == 3`
  - `runIsOverWithoutParts`: a kart held back by blocks ends with `status == .over`
  - `finishes`: past `length`, `status == .finished`, and more calls change nothing
  - `slowFrameGivesTheSameResult`: one call of 0.5 s equals 60 calls of 1/120 s
  - `sameInputSameResult`: two games with the same inputs are equal
- [ ] **Step 2: Run them.** `swift test --package-path products/kart-sketch`. Expected: does not compile, `Game` is not found.
- [ ] **Step 3: Implement** the interfaces above. `Package.swift` adds `Sketch` only on macOS, so the tests also run on Linux.
- [ ] **Step 4: Run them again.** Expected: all 10 pass.
- [ ] **Step 5: Commit** the four files: `feat(kart-sketch): add driving rules`.

### Task 2: Something to drive

**Files:**

- Create: `products/kart-sketch/Sources/Sketch/main.swift`
- Create: `products/kart-sketch/Sources/Sketch/Renderer.swift`
- Test: by hand, on the repo owner's Mac

**Interfaces:**

- Consumes: `Game`, `Input`, `Track` and `Box` from Task 1
- Produces: `final class Renderer: NSObject, MTKViewDelegate` with `init(view: MTKView)` and `var input: Input`

- [ ] **Step 1: Window.** 430 by 900 points, portrait as on the phone, resizable. Arrow keys steer, Space jumps, R starts again. All keys are released when the window loses focus.
- [ ] **Step 2: Drawing.** One unit cube, drawn once per box with instancing through `MTL4CommandQueue`, with a depth buffer. The shader is a string compiled when the app starts, so `swift run` is enough. Light grey floors, darker blocks, near-black kart, and the chaser as a wall as wide as the track. Each face has its own shade of grey.
- [ ] **Step 3: Camera.** 7 m behind and 5 m above the kart, looking 12 m ahead of it. It follows sideways and up with a short delay, so that a jump is seen.
- [ ] **Step 4: Status.** The window title shows parts, metres to the chaser, and how to start again when the run ends.
- [ ] **Step 5: Try it** on the Mac. `swift run --package-path products/kart-sketch`. Expected: the track can be driven to the end, and each line in Review Focus holds.
- [ ] **Step 6: Commit** both files: `feat(kart-sketch): draw the track with Metal 4`.

### Task 3: The answer

- [ ] **Step 1:** The repo owner drives for five minutes and says what feels good and what does not.
- [ ] **Step 2:** Change the values in `Game.swift` and drive again, at most three rounds.
- [ ] **Step 3:** Write the answer and the final values in the spec under "First step", and commit it: `docs: record what the kart sketch showed`.
