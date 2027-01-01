// What an exercise asks of the body. The sources do not say this in the same way, or at all, so it
// is worked out here from the family, the name, the resistance and the muscles.

/** Each movement with the joints that work under load, and how hard it is on the back: 0 to 2. */
export const MOVEMENTS = {
  press: [["shoulder", "elbow", "wrist"], 0],
  "overhead-press": [["shoulder", "elbow", "wrist"], 1],
  row: [["shoulder", "elbow"], 1],
  pulldown: [["shoulder", "elbow"], 0],
  pullover: [["shoulder"], 0],
  "chest-fly": [["shoulder"], 0],
  "shoulder-raise": [["shoulder"], 0],
  "front-raise": [["shoulder"], 0],
  "rear-raise": [["shoulder"], 0],
  "shoulder-rotation": [["shoulder"], 0],
  shrug: [["shoulder"], 1],
  "elbow-flexion": [["elbow"], 0],
  "elbow-extension": [["elbow"], 0],
  wrist: [["wrist"], 0],
  squat: [["hip", "knee", "ankle"], 1],
  lunge: [["hip", "knee", "ankle"], 1],
  hinge: [["hip", "back"], 2],
  "hip-extension": [["hip"], 0],
  "hip-abduction": [["hip"], 0],
  "hip-adduction": [["hip"], 0],
  "knee-extension": [["knee"], 0],
  "knee-flexion": [["knee"], 0],
  "calf-raise": [["ankle"], 0],
  "shin-raise": [["ankle"], 0],
  "trunk-flexion": [["back"], 1],
  "hip-flexion": [["hip", "back"], 1],
  "trunk-extension": [["back"], 1],
  "trunk-rotation": [["back"], 1],
  "side-bend": [["back"], 1],
  brace: [["back"], 0],
  neck: [["neck"], 0],
  carry: [["wrist", "back"], 1],
  olympic: [["shoulder", "elbow", "wrist", "back", "hip", "knee", "ankle"], 2],
  jump: [["hip", "knee", "ankle"], 1],
  throw: [["shoulder", "elbow", "back"], 1],
  locomotion: [["hip", "knee", "ankle"], 0],
};

const OF_FAMILY = {
  Squat: "squat",
  Row: "row",
  "Chest press": "press",
  "Push-up": "press",
  "Close-grip press": "press",
  Dip: "press",
  "Shoulder press": "overhead-press",
  Jerk: "olympic",
  Clean: "olympic",
  Snatch: "olympic",
  Thruster: "olympic",
  Curl: "elbow-flexion",
  "Hammer curl": "elbow-flexion",
  "Preacher curl": "elbow-flexion",
  "Reverse curl": "elbow-flexion",
  "Triceps extension": "elbow-extension",
  Skullcrusher: "elbow-extension",
  Pushdown: "elbow-extension",
  Kickback: "elbow-extension",
  "Wrist curl": "wrist",
  Lunge: "lunge",
  "Split squat": "lunge",
  "Step-up": "lunge",
  "Leg press": "squat",
  Crunch: "trunk-flexion",
  "Sit-up": "trunk-flexion",
  "Leg raise": "hip-flexion",
  Plank: "brace",
  Rollout: "brace",
  Twist: "trunk-rotation",
  "Side bend": "side-bend",
  "Back extension": "trunk-extension",
  Jump: "jump",
  "Pull-up": "pulldown",
  Pulldown: "pulldown",
  Pullover: "pullover",
  "Straight-arm pulldown": "pullover",
  Deadlift: "hinge",
  "Romanian deadlift": "hinge",
  "Good morning": "hinge",
  Swing: "hinge",
  "Hip thrust": "hip-extension",
  Fly: "chest-fly",
  "Calf raise": "calf-raise",
  "Leg curl": "knee-flexion",
  "Leg extension": "knee-extension",
  "Lateral raise": "shoulder-raise",
  "Front raise": "front-raise",
  "Upright row": "shoulder-raise",
  "Rear delt raise": "rear-raise",
  "Face pull": "rear-raise",
  Rotation: "shoulder-rotation",
  Shrug: "shrug",
  Neck: "neck",
  Carry: "carry",
  "Hip abduction": "hip-abduction",
  "Hip adduction": "hip-adduction",
};

/** For names that no family has. The first that fits decides. */
const OF_NAME = [
  [/neck/, "neck"],
  [/bent press/, "overhead-press"],
  [/supine press/, "press"],
  [/garhammer/, "hip-flexion"],
  [/knee extension with overpressure/, "knee-extension"],
  [/cow-cat|quadriped arm|ab wheel/, "brace"],
  [/ice cream maker/, "pulldown"],
  [/conan/, "carry"],
  [/toe touch|sit & reach|pancake/, "hinge"],
  [/^upper back$/, "row"],
  [/backward drag/, "locomotion"],
  [
    /pull aparts?|rear-delt|back fly|\b[ytw]+l?\b.*(raise|fly|combo|exercise)|ytw|scarecrow|scapular retraction|split fly|trap-3|butterfly reverse|snow angel|lateral.*bent over|bent over low-pulley/,
    "rear-raise",
  ],
  [
    /throw|slam|chest pass|chest push|drop push|spell caster|heavy bag|return push|wall balls?$/,
    "throw",
  ],
  [
    /leap|skip|bound|landing|butt kick|cone sprint|bench sprint|push off|push-off|quick step|box shuffle/,
    "jump",
  ],
  [
    /sled|sprint|acceleration|high knees|moving claw|wheel|power stairs|walk\b|bear crawl|start technique|wall drills/,
    "locomotion",
  ],
  [
    /atlas|keg|tire flip|sandbag|stone|log lift|man maker|rack delivery|high pull/,
    "olympic",
  ],
  [/tibialis|dorsiflexion/, "shin-raise"],
  [/plantarflexion|soleus|balance board|ankle/, "calf-raise"],
  [/clamshell|fire hydrant|horse stance/, "hip-abduction"],
  [
    /pull[- ]through|hip hinge|single-leg hinge|windmill|elephant walks|arabesque|hip airplane/,
    "hinge",
  ],
  [
    /glute|frog p|donkey kick|hip (extension|lift|raise|press)|leg lift|flutter kick|pidgeon|figure four|happy baby|downward facing/,
    "hip-extension",
  ],
  [/hip flexion/, "hip-flexion"],
  [/terminal knee|black widow/, "knee-extension"],
  [/hamstring|nordic/, "knee-flexion"],
  [
    /pronation|supination|wrist|plate (pinch|hold)|hand squeeze|towel hang/,
    "wrist",
  ],
  [
    /shoulder rotation|interior rotation|external rotation|wall (angels|slides)|pendular|shoulder drills/,
    "shoulder-rotation",
  ],
  [
    /muscle[- ]up|front lever|front pull|hang$|scapula pull|rope climb|london bridge|lat pull|jal[oó]n|kipping|horizontal traction/,
    "pulldown",
  ],
  [/bench pull|pulley, narrow|power pull|pullback|sled pull/, "row"],
  [/tate|jm press|triceps|skull|body-up/, "elbow-extension"],
  [/hammercurl|biceps with|back pressure|hercules/, "elbow-flexion"],
  [
    /handstand|bradford|overhead hold|jammer|circus bell|pike hold|frog stand|kneeling arm drill|punches/,
    "overhead-press",
  ],
  [/around the worlds|iron cross|side pressure|upper chest/, "chest-fly"],
  [
    /raise|scaption|crucifix|car drivers|bus drivers|deltoid|side lateral|d2 flexion|pirate ships|power partials|claps/,
    "shoulder-raise",
  ],
  [
    /pause bench|benchpress|bench with palms|static hold|chest squeeze|wipers$|planche|vpushup|support|parallel bar hold/,
    "press",
  ],
  [/trap press|scapular/, "shrug"],
  [/wall sit|step-down|wall ball/, "squat"],
  [
    /rotation|180|landmine|corkscrew|judo|figure 8|between the legs|wipers|russian|oblique|cable lift/,
    "trunk-rotation",
  ],
  [
    /leg (pull|tuck|wheel)|knee tuck|l-sit|pike|pull-in|scissor|bottoms up|butt-ups|toe taps|jackknife|double-leg/,
    "hip-flexion",
  ],
  [
    /bug|bird|hollow|body saw|draw-in|stabilization|side hold|fallout|dragon|lever|climber|spider|quadriped|breathing|tilt|bridge|balance/,
    "brace",
  ],
  [
    /air bike|heel|cocoon|elbow to knee|teaser|v-up|otis|reach ups|sphinx|sit outs|w-raise/,
    "trunk-flexion",
  ],
];

/** Where the family or a word in the name points to the wrong movement. */
const OF_EXACT = {
  "Dip-bar knee raise": "hip-flexion",
  "Leg raises pull-up bar": "hip-flexion",
  "Windshield wipers": "trunk-rotation",
  "Barbell high incline bench press": "press",
  "Bench press isometric": "press",
  "Double kettlebell floor press": "press",
  "Crossbody leg swings": "hip-flexion",
  "Standing leg lift with external rotation": "hip-extension",
  "45° roman chair side bend (oblique hyperextension)": "side-bend",
  "Bent high pulls": "row",
  "Box handstand push-up": "overhead-press",
  "Leg wheel": "hip-flexion",
};

const OF_MUSCLE = {
  chest: "press",
  biceps: "elbow-flexion",
  triceps: "elbow-extension",
  deltoids: "shoulder-raise",
  "upper-back": "row",
  trapezius: "shrug",
  "lower-back": "trunk-extension",
  forearm: "wrist",
  abs: "trunk-flexion",
  obliques: "trunk-rotation",
  gluteal: "hip-extension",
  quadriceps: "squat",
  hamstring: "knee-flexion",
  calves: "calf-raise",
  tibialis: "shin-raise",
  adductors: "hip-adduction",
  neck: "neck",
};

/** More joints work in these than their movement says, such as the elbow in an upright row. */
const COMPOUND = new Set(["Hip thrust", "Plank", "Rollout", "Upright row"]);
/** Where the sources disagree with the joints, or with each other, in more than one of four. */
const UNCLEAR = new Set([
  "brace",
  "hip-extension",
  "hip-flexion",
  "pullover",
  "trunk-extension",
  "trunk-rotation",
]);

/** Stretches the sources have as strength, and names that do not say enough about what is done. */
const UNSURE = new Set([
  "Arabesque",
  "Elephant walks",
  "Front pull narrow",
  "Front pull wide",
  "Reverse Nordic curl",
  "Seated pancake good morning",
  "Sit & reach",
  "Standing pancake",
  "Standing pancake good morning",
  "Supine press",
  "Toe touch",
]);

/** Whether several joints work or one, for when no source says. Unknown where that is unclear. */
export function jointsOf({ name, movement, family, isHeld }) {
  if (isHeld || UNSURE.has(name)) {
    return;
  }
  if (COMPOUND.has(family)) {
    return "compound";
  }
  if (UNCLEAR.has(movement)) {
    return;
  }
  return MOVEMENTS[movement][0].length > 1 ? "compound" : "isolation";
}

const BENT_KNEES = /thrust|bridge|frog pump|glute drive|hip (lift|raise)/i;

/**
 * What helps, by the same rule for every exercise of a kind. Squats, leg presses and hip thrusts
 * hardly grow the hamstrings (10.1007/s00421-019-04181-y, 10.1249/mss.0000000000003957 and
 * 10.3389/fphys.2023.1279170). That lunges, split squats and step-ups do not count either, and that
 * the rear of the shoulder helps in every row, is judgement: only activity was measured.
 */
export function helpsIn({ name, movement, main, helps }) {
  if (movement === "row") {
    return [...new Set([...helps, "deltoids"])].filter(
      (muscle) => !main.includes(muscle),
    );
  }
  const isBent =
    ["squat", "lunge"].includes(movement) ||
    (movement === "hip-extension" && BENT_KNEES.test(name));
  return isBent ? helps.filter((muscle) => muscle !== "hamstring") : helps;
}

const HOLDS =
  /\bhold\b|\bplank$|\bplank\b(?!.*(row|jack|reach|tap|twist|up|walk|drag|pull|lift|jump|saw|dip|climb))|\bl-sit|\bhang$|isometric|isometry|wall sit|\bstatic\b|^handstand$|front lever|elbow lever|^(tuck |dynamic )?planche|\bsqueezes\b|draw-in/;
const MOVES =
  /pull-up$|push-up|extension$|alternate|lateral raise$|dynamic|wipers/;
const RESTS =
  /\bseated\b|\blying\b|\bbench\b|\bincline\b|\bdecline\b|\bpreacher\b|\bsupported\b|\bprone\b|\bsupine\b|\bfloor\b|\bsit-?up|\bskull|\bspider\b|\bconcentration\b/;

export function facts({ name, family, main, load, level }) {
  const text = name.toLowerCase();
  let known =
    OF_EXACT[name] ??
    (family === "Kickback" && main[0] === "gluteal"
      ? "hip-extension"
      : OF_FAMILY[family]) ??
    OF_NAME.find(([pattern]) => pattern.test(text))?.[1];
  if (known === "shoulder-raise" && /\bfront\b/.test(text)) {
    known = "front-raise";
  }
  if (known === "calf-raise" && main[0] === "tibialis") {
    known = "shin-raise";
  }
  const movement = known ?? OF_MUSCLE[main[0]];
  if (!movement) {
    throw new Error(`"${name}" has no movement. Add it to facts.mjs`);
  }
  const [bends, weight] = MOVEMENTS[movement];
  const support =
    load === "machine" || load === "smith"
      ? "guided"
      : RESTS.test(text)
        ? "supported"
        : "free";
  const isHeld =
    (HOLDS.test(text) && (!MOVES.test(text) || text.endsWith("isometric"))) ||
    movement === "carry" ||
    undefined;
  return {
    guessed: !known,
    movement,
    joints: jointsOf({ name, movement, family, isHeld }),
    bends,
    support,
    back: back(movement, weight, load, support, text),
    level,
    length: length(movement, family, text),
    isHeld,
  };
}

function back(movement, weight, load, support, text) {
  if (movement === "row") {
    if (support !== "free" || load === "body" || load === "suspension") {
      return 0;
    }
    return /bent|pendlay|t-bar|yates/.test(text) || load === "barbell" ? 2 : 1;
  }
  if (movement === "squat" && ["barbell", "trap-bar"].includes(load)) {
    return 2;
  }
  if (movement === "squat" && /leg ?press/.test(text)) {
    return 0;
  }
  if (["overhead-press", "shrug"].includes(movement)) {
    return support === "free" && load !== "body" ? weight : 0;
  }
  if (["body", "suspension", "band"].includes(load)) {
    return Math.max(0, weight - 1);
  }
  return movement === "hinge" && load === "machine" ? 1 : weight;
}

/**
 * How long the muscle is while it works. Only where the same muscle was measured in both ways:
 * leg curls 10.1249/mss.0000000000002523, calf raises 10.3389/fphys.2023.1272106 and triceps
 * 10.1080/17461391.2022.2100279. Over all exercises the difference is close to nothing, 10.1055/a-2615-4935.
 */
function length(movement, family, text) {
  if (family === "Leg curl" && /seated|lying|prone|standing/.test(text)) {
    return text.includes("seated") ? "long" : "short";
  }
  if (movement === "calf-raise" && family === "Calf raise") {
    return /seated|bent[- ]knee/.test(text) ? "short" : "long";
  }
  if (movement === "elbow-extension") {
    if (/overhead|french/.test(text)) {
      return "long";
    }
    if (/pushdown|kick-?back/.test(text)) {
      return "short";
    }
  }
  return;
}

export const LEVELS = {
  beginner: "beginner",
  intermediate: "intermediate",
  advanced: "advanced",
  expert: "advanced",
};
