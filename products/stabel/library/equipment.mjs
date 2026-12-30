/** What has to be there to do an exercise, as `Spot.kit` in the app calls it. */

/** The machine for each family. One machine does several. */
const MACHINES = {
  "Ab machine": ["Crunch", "Selectorized torso rotation machine", "Side bend"],
  "Arm curl": ["Curl", "Preacher curl"],
  "Assisted pull-up": ["Dip", "Pull-up"],
  "Back extension": ["Back extension"],
  "Calf raise": ["Calf raise"],
  "Chest press": ["Chest press"],
  Fly: ["Butterfly reverse", "Fly", "Rear delt raise"],
  "Glute machine": ["Kickback", "Machine glute extension"],
  "Hack squat": ["Deadlift", "Lunge", "Romanian deadlift", "Squat"],
  "Hip machine": [
    "Hip abduction",
    "Hip adduction",
    "Single-leg side glute press",
  ],
  "Hip thrust": ["Glute drive", "Hip thrust"],
  "Lateral raise": ["Lateral raise"],
  "Leg curl": ["Leg curl"],
  "Leg extension": ["Leg extension"],
  "Leg press": ["Leg press"],
  Pulldown: ["Pulldown", "Pullover"],
  Row: ["Row", "Shrug"],
  "Shoulder press": ["Shoulder press"],
  "Triceps machine": ["Triceps extension", "Triceps on machine"],
};

/** Those the name and the family say wrong, or nothing, about. */
const TIED = {
  "Air bike": ["assault-bike"],
  "Calf raise": ["shrug-on-a-standing-calf-raise-machine"],
  Elliptical: ["arc-trainer", "elliptical"],
  "Exercise bike": [
    "bicycling-stationary",
    "cycling-cooldown",
    "cycling-intervals",
    "cycling-sprint",
    "cycling-warmup",
    "indoor-cycling-spin-bike",
    "recumbent-bike",
    "steady-state-ride",
  ],
  "Hip machine": ["single-leg-side-glute-press"],
  "Rowing machine": [
    "rowing-intervals",
    "rowing-machine",
    "rowing-sprint",
    "rowing-stationary",
    "steady-state-rowing-machine",
  ],
  "Ski erg": ["ski-erg", "ski-machine"],
  "Stair climber": ["stair-climber", "step-mill"],
  Treadmill: [
    "assault-runner",
    "incline-treadmill-walk",
    "jogging-treadmill",
    "treadmill-run",
    "walking-treadmill",
  ],
  // Not in the list of a place, so no place has it.
  Versaclimber: ["versaclimber"],
  "Chest press": ["machine-chest-press", "seated-bench-press"],
  "ab-wheel": ["ab-roller", "ab-wheel", "leg-wheel"],
  "adjustable-bench": [
    "helms-row",
    "single-arm-dumbbell-preacher-curl-on-an-incline-bench-backrest",
  ],
  "back-extension-bench": [
    "45-roman-chair-side-bend-oblique-hyperextension",
    "back-extension",
    "dumbbell-back-extension",
    "glute-ham-raise",
    "machine-45-degree-back-extension",
    "roman-chair-crunch",
    "single-leg-back-extension",
  ],
  "pull-up-bar": ["ice-cream-maker"],
  "dip-bars": ["captain-s-chair-oblique-knee-raise"],
  "jump-rope": ["fast-skipping", "jump-rope", "skipping-standard"],
  slider: ["floor-glider-hamstring-curls"],
  "Back extension": ["reverse-hyperextension"],
  "preacher-bench": [
    "cable-preacher-curl",
    "dumbbell-hammer-preacher-curl",
    "dumbbell-preacher-curl",
    "ez-bar-preacher-curl",
    "ez-bar-reverse-preacher-curl",
    "preacher-curl",
    "preacher-curl-externally-rotated",
    "preacher-curl-internally-rotated",
    "preacher-curl-isometric",
    "reverse-barbell-preacher-curls",
    "reverse-preacher-curl-close-grip",
    "zottman-preacher-curl",
  ],
};
const tiedTo = new Map(
  Object.entries(TIED).flatMap(([kit, ids]) => ids.map((id) => [id, kit])),
);
export const tiedIds = [...tiedTo.keys()];

/** A flat bench does as well, or the feet or hands are on it. */
const FLAT = new Set([
  "decline-push-up",
  "decline-push-up-depth-jump",
  "incline-plank-with-alternate-floor-touch",
  "incline-push-up",
  "incline-push-up-close-grip",
  "incline-push-up-depth-jump",
  "incline-push-up-reverse-grip",
  "incline-push-up-wide",
  "incline-shoulder-press-up",
  "incline-static-hold",
]);

/** The text says to lie on a bench, and the source does not list it. */
const ON_A_BENCH = new Set([
  "around-the-worlds",
  "bent-arm-dumbbell-pullover",
  "board-press",
  "close-grip-dumbbell-press",
  "dumbbell-hex-press",
  "dumbbell-hip-thrust",
  "dumbbell-lying-rear-lateral-raise",
  "dumbbell-triceps-extension-pronated-grip",
  "hamstring-curl",
  "kroc-row",
  "larsen-press",
  "lying-rear-delt-raise",
  "lying-supine-dumbbell-curl",
  "single-arm-heavy-row",
  "single-leg-hip-thrust",
  "straight-arm-dumbbell-pullover",
]);

/** The bar starts from the floor, from a clean, or is held at the chest. */
const FROM_THE_FLOOR = new Set([
  "barbell-hack-squat",
  "barbell-side-bend",
  "jefferson-squats",
  "power-clean-no-overhead-press",
  "squat-jerk",
  "weighted-sissy-squat",
]);
const needsRack = ({ id, load, name, how = [] }) =>
  load === "barbell" &&
  !FROM_THE_FLOOR.has(id) &&
  (/squat|bench press|overhead press|military press/i.test(name) ||
    /safety (pins|bars)|\b(un)?rack(ed)?\b|(on|across) (the|your) upper back/i.test(
      how.join(" "),
    ));

/** Everything but the weight, which is the load. It gives the same for what it has given. */
export function equipmentFor(exercise) {
  const { id, family, load, name, needs } = exercise;
  const tied = tiedTo.get(id);
  if (tied) {
    return [tied];
  }
  if (load === "machine") {
    const machine = /leg press/i.test(name)
      ? "Leg press"
      : Object.keys(MACHINES).find((kit) => MACHINES[kit].includes(family));
    if (!machine) {
      throw new Error(`"${id}" needs a machine that is not in equipment.mjs`);
    }
    return [machine];
  }
  const others = needs.filter((kit) => !["rack", "squat-rack"].includes(kit));
  if (ON_A_BENCH.has(id) && !others.includes("bench")) {
    others.push("bench");
  }
  const isRaised = /\bincline|\bdecline/i.test(name) && !FLAT.has(id);
  return [
    ...others.map((kit) =>
      kit === "bench" && isRaised ? "adjustable-bench" : kit,
    ),
    ...(needsRack(exercise) ? ["squat-rack"] : []),
  ];
}
