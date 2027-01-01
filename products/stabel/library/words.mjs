// The one vocabulary of the library. A word from a source that is not here fails the build.

/** Muscles, by the names the 3D body has. `null` has no place of its own on it. */
export const MUSCLES = {
  // free-exercise-db
  quadriceps: "quadriceps",
  shoulders: "deltoids",
  abdominals: "abs",
  chest: "chest",
  hamstrings: "hamstring",
  triceps: "triceps",
  biceps: "biceps",
  lats: "upper-back",
  "middle back": "upper-back",
  calves: "calves",
  "lower back": "lower-back",
  forearms: "forearm",
  glutes: "gluteal",
  traps: "trapezius",
  adductors: "adductors",
  neck: "neck",
  abductors: "gluteal",
  // MoveKit
  back: "upper-back",
  core: "abs",
  trapezius: "trapezius",
  tibialis: "tibialis",
  // wger, by its Latin names
  "anterior deltoid": "deltoids",
  "gluteus maximus": "gluteal",
  "rectus abdominis": "abs",
  "latissimus dorsi": "upper-back",
  "quadriceps femoris": "quadriceps",
  "triceps brachii": "triceps",
  "biceps brachii": "biceps",
  "pectoralis major": "chest",
  "biceps femoris": "hamstring",
  "obliquus externus abdominis": "obliques",
  gastrocnemius: "calves",
  brachialis: "biceps",
  "serratus anterior": null,
  soleus: "calves",
};

/** What gives the resistance. `null` says nothing about it. */
export const LOADS = {
  "body only": "body",
  bodyweight: "body",
  "none (bodyweight exercise)": "body",
  "gym mat": "body",
  "pull-up bar": "body",
  "dip bars": "body",
  barbell: "barbell",
  dumbbell: "dumbbell",
  kettlebells: "kettlebell",
  kettlebell: "kettlebell",
  cable: "cable",
  "cable machine": "cable",
  machine: "machine",
  "e-z curl bar": "ez-bar",
  "sz-bar": "ez-bar",
  bands: "band",
  band: "band",
  "resistance band": "band",
  "medicine ball": "medicine-ball",
  "weight plate": "plate",
  landmine: "landmine",
  sled: "sled",
  "suspension straps": "suspension",
  "foam roll": "foam-roller",
  "foam roller": "foam-roller",
  "battle ropes": "ropes",
  bicycle: "machine",
};

/** What an exercise is usually done with, when no source tells. */
export const USUAL = {
  Pulldown: "cable",
  "Straight-arm pulldown": "cable",
  Pushdown: "cable",
  "Leg press": "machine",
  "Leg extension": "machine",
  "Leg curl": "machine",
  "Pull-up": "body",
  "Push-up": "body",
  Dip: "body",
  Plank: "body",
  Crunch: "body",
  "Sit-up": "body",
  "Leg raise": "body",
  Jump: "body",
  Stretch: "body",
};

/** What has to be there as well. */
export const NEEDS = {
  bench: "bench",
  "incline bench": "bench",
  box: "box",
  chair: "bench",
  "pull-up bar": "pull-up-bar",
  "dip bars": "dip-bars",
  "squat rack": "rack",
  "exercise ball": "ball",
  "swiss ball": "ball",
  "stability ball": "ball",
  wall: "wall",
  towel: "towel",
  pole: "stick",
  dowel: "stick",
  slider: "slider",
  backpack: "backpack",
  "wrist roller": "wrist-roller",
  other: null,
};

/** What a name says is needed, where the field beside it says nothing. */
const NAMED_NEEDS = [
  [
    "pull-up-bar",
    /pull[- ]?ups?\b|chin[- ]?up|\bchins\b|muscle[- ]?up|hanging|rope climb|london bridge|inverted row|bodyweight (mid )?row|front lever|toes[- ]to[- ]bar/,
  ],
  ["box", /\bbox\b|step-?up/],
  ["bench", /\bbench\b|\bincline|\bdecline|preacher/],
  ["dip-bars", /^((ring|weighted) )?(triceps )?dips\b|\bbody-up\b/],
];
// These stand by themselves, with a seat of their own.
const STANDS = new Set(["machine", "cable", "smith", "suspension"]);
export function namedNeeds(name, load) {
  const text = name.toLowerCase();
  return STANDS.has(load)
    ? []
    : NAMED_NEEDS.flatMap(([need, words]) => (words.test(text) ? [need] : []));
}

/** The resistance a name tells, which is surer than the field beside it. The first that fits. */
export const NAMED_LOADS = [
  ["smith", /\bsmith\b|\bmulti press\b/],
  ["ez-bar", /\bezbar\b/],
  ["trap-bar", /\btrapbar\b/],
  ["landmine", /\blandmine\b|\bt-?bar row/],
  ["suspension", /\bsuspension\b/],
  ["kettlebell", /\bkettlebell\b/],
  ["dumbbell", /\bdumbbell\b/],
  ["medicine-ball", /\bmedicine ball\b/],
  ["foam-roller", /\bfoam roll|\bsmr\b/],
  ["cable", /\bcable\b|\bpulley\b|\bpushdown\b/],
  ["machine", /\bmachine\b|\bleverage\b|\bpec deck\b/],
  ["sled", /\bsled\b|\bprowler\b/],
  ["barbell", /\bbarbell\b/],
  ["machine", /\bhack squat\b/],
  ["band", /\bbands?\b|\bbanded\b/],
  ["plate", /\bplates?\b/],
];

/** Different ways to write the same, in this order. */
export const SAME = [
  [/\((custom|hd|mp)\)|\bhd\b|- ?mp\b|\bcustom\b/g, " "],
  [/&|\+/g, " and "],
  [/\bdb\b|\bdumb bell\b/g, "dumbbell"],
  [/\bbb\b/g, "barbell"],
  [/\bkb\b/g, "kettlebell"],
  [/\b(sz|ez|e-z)[- ]?(curl[- ]?)?(bar)?\b/g, "ezbar"],
  [/\b(trap|hex)[- ]bar\b/g, "trapbar"],
  [/\bmulti-?press\b|\bsmith[- ]machine\b/g, "smith"],
  [
    /\btrx\b|\brings?\b|\bsuspension (straps?|trainer)\b|\bsuspended\b/g,
    "suspension",
  ],
  [/\b(exercise|swiss|stability|physio) ball\b/g, "gymball"],
  [/\b(push|press)[- ]?ups?\b/g, "pushup"],
  [/\bpull[- ]?ups?\b/g, "pullup"],
  [/\bchin[- ]?ups?\b/g, "chinup"],
  [/\bsit[- ]?ups?\b/g, "situp"],
  [/\bstep[- ]?ups?\b/g, "stepup"],
  [/\bflye?s?\b|\bflies\b/g, "fly"],
  [/\b(one|single|1)[- ](arm|hand)(ed)?\b|\bunilateral\b/g, "onearm"],
  [/\b(one|single|1)[- ]leg(ged)?\b/g, "oneleg"],
  [/\b(alternate|alternated|alternative|alternating)\b/g, "alternating"],
  [/\btriceps?\b/g, "triceps"],
  [/\bbiceps?\b/g, "biceps"],
  [
    /\bskull ?crushers?\b|\blying triceps (extension|press)s?\b/g,
    "skullcrusher",
  ],
  [/\b(close|narrow)[- ]grip\b/g, "closegrip"],
  [/\bwide[- ]grip\b/g, "widegrip"],
  [/\b(neutral|hammer)[- ]grip\b|\bpalms (facing )?in\b/g, "neutralgrip"],
  [/\b(reverse|underhand|supinated)[- ]grip\b|\bunderhand\b/g, "underhand"],
  [
    /\bmilitary press\b|\boverhead press\b|\bohp\b|\bshoulder press\b/g,
    "shoulderpress",
  ],
  [/\b(side )?lateral raises?\b|\bside raises?\b/g, "lateralraise"],
  [/\blat pull[- ]?downs?\b/g, "latpulldown"],
  [/\bpull[- ]?downs?\b/g, "pulldown"],
  [/\bpush[- ]?downs?\b|\bpress ?downs?\b/g, "pushdown"],
  [/\bbent[- ]over\b/g, "bentover"],
  [/\bhigh[- ]to[- ]low\b/g, "hightolow"],
  [/\blow[- ]to[- ]high\b/g, "lowtohigh"],
  [/\bbehind[- ](the[- ])?neck\b/g, "behindneck"],
  [/\bfeet[- ]elevated\b|\bfeet[- ]on\b/g, "decline"],
  [/\btwo[- ](arms?|dumbbells?)\b/g, " "],
  [/\(single\)/g, "onearm"],
  [/\brear delt(oid)?s?\b/g, "reardelt"],
  [/\bcross[- ]?over\b/g, "crossover"],
  [/\bhyper ?extensions?\b|\bback extensions?\b/g, "hyperextension"],
  [/\bpreacher\b|\bscott\b/g, "preacher"],
  [/\bromanian\b|\brdl\b/g, "romanian"],
];

/** Words that do not tell one exercise from another. */
export const EMPTY = new Set(
  "a an and the with on of to in for by using from at your or exercise flat medium grip version full".split(
    " ",
  ),
);

/** Exercises that are variants of the same one: the first that fits, by name and main muscle. */
export const FAMILIES = [
  ["Stretch", /\bstretch/],
  ["Foam rolling", /\bfoam roll|\bsmr\b/],
  [
    "Leg curl",
    /\b(leg|hamstring|nordic|legs)\b.*\bcurl|\bcurl.*\b(leg|hamstring)|glute[- ]ham/,
  ],
  [
    "Wrist curl",
    /\bwrist (curl|extension|flexion|roll)|palms-(up|down).*wrist|\bfinger curl/,
  ],
  ["Neck", /\bneck\b/, ["neck"]],
  ["Hammer curl", /\bhammer\b.*\bcurl|\bcross body.*curl/],
  ["Preacher curl", /\bpreacher\b/],
  ["Reverse curl", /\breverse\b.*\bcurl/, ["biceps", "forearm"]],
  ["Curl", /\bcurl/, ["biceps", "forearm"]],
  ["Upright row", /\bupright row/],
  ["Face pull", /\bface pull/],
  [
    "Rear delt raise",
    /\breardelt\b|\breverse\b.*(\bfly|\bpec deck)|\brear lateral|bentover lateralraise|\bpull-?aparts?\b/,
  ],
  ["Lateral raise", /\blateralraise\b/],
  ["Front raise", /\bfront\b.*\braise/, ["deltoids"]],
  ["Shrug", /\bshrug/],
  ["Calf raise", /\bcalf\b|\bcalves\b|\btoe raise/],
  [
    "Hip thrust",
    /\bhip thrust|\bglute bridge|\bbutt lift|\bbridge\b/,
    ["gluteal", "hamstring"],
  ],
  ["Good morning", /\bgood[- ]morning/],
  ["Romanian deadlift", /\bromanian\b|\bstiff[- ]leg/],
  ["Clean", /\bcleans?\b/],
  ["Snatch", /\bsnatch/],
  ["Jerk", /\bjerk/],
  ["Thruster", /\bthruster/],
  ["Deadlift", /\bdeadlift|\brack pull/],
  ["Leg press", /\b(one)?leg press/],
  ["Leg extension", /\bleg extension/],
  ["Split squat", /\bsplit squat|\bbulgarian/],
  ["Lunge", /\blunge/],
  ["Step-up", /\bstepup\b/],
  ["Squat", /\bsquat/],
  ["Swing", /\bswing/],
  ["Skullcrusher", /\bskullcrusher\b/],
  ["Pushdown", /\bpushdown\b/],
  ["Kickback", /\bkick-?back/],
  ["Triceps extension", /\bextension/, ["triceps"]],
  ["Dip", /\bdips?\b/],
  ["Push-up", /\bpushup\b/],
  ["Fly", /\bfly\b|\bcrossover\b|\bpec deck\b|\bbutterfly\b/, ["chest"]],
  ["Close-grip press", /\bclosegrip\b.*\b(bench|press)/, ["triceps"]],
  ["Shoulder press", /\bshoulderpress\b|\bpress\b/, ["deltoids"]],
  ["Chest press", /\bpress\b/, ["chest"]],
  ["Chest press", /\b(bench|floor|board|pin) press/],
  ["Pullover", /\bpullover/],
  ["Straight-arm pulldown", /\bstraight[- ]arm\b.*(pulldown|latpulldown)/],
  ["Pulldown", /\b(lat)?pulldown\b/],
  ["Pull-up", /\bpullup\b|\bchinup\b|\bchins?\b(?! tuck)/],
  [
    "Row",
    /\brows?\b|\browing\b/,
    ["upper-back", "trapezius", "deltoids", "biceps", "lower-back"],
  ],
  ["Back extension", /\bhyperextension\b|\bsuperman/],
  [
    "Leg raise",
    /\b(leg|knee|hip|toes?)\b.*\b(raise|bar|lift)/,
    ["abs", "obliques"],
  ],
  ["Rollout", /\broll-?outs?\b|\broll out\b|\bab roller/],
  ["Crunch", /\bcrunch/],
  ["Sit-up", /\bsitup\b/],
  ["Plank", /\bplank/],
  ["Twist", /\btwist|\bwood ?chop|\bchop\b|\bpallof\b/],
  ["Side bend", /\bside bends?\b/],
  ["Hip abduction", /\babduct/],
  ["Hip adduction", /\badduct/],
  ["Carry", /\bcarry\b|\bfarmer|\bwalk\b.*\b(suitcase|yoke)|\byoke\b/],
  ["Rotation", /\b(internal|external) rotation/],
  ["Jump", /\bjump|\bhops?\b|\bbound/],
];

/** Entries of wger that are not an exercise, or are in another language. */
export const NOT_ONE =
  /\blimber 11\b|\bradio taiso\b|\bcool-down\b|\bschwimm|\bpatadas\b|\bremo\b|\bmaquina\b|\bdrill\b|\bbobbing\b|\bhackenschmidt\b|\bsupino\b|\blento avanti\b|\bisometria\b|\bp.ndulo\b|\bcurl de\b|\bpress de\b|\bsentadilla|\bejercicio|\belevaci|\btest\b|\bworkout\b|\btraining\b|\bkegel\b/;

/** What a source gets wrong, by the source's own id. */
export const TRAINS = {
  "wger/1519": ["triceps"],
  "wger/1603": ["hamstring"],
  "wger/2757": ["obliques"],
  "wger/2676": ["neck"],
  "wger/1717": ["neck"],
  "wger/1886": ["gluteal"],
  "free-exercise-db/Lower_Back_Curl": ["lower-back"],
  "free-exercise-db/Smith_Machine_Reverse_Calf_Raises": ["tibialis"],
};

/** The resistance of an exercise in the library, where the source has another than what is done. */
export const LOADED = {
  "chair-squat": "smith",
  "floor-glider-hamstring-curls": "body",
  "hill-climb-repeats": "body",
  "lever-lying-chest-press-plate-loaded": "machine",
  "long-run": "body",
  "lunge-sprint-2": "smith",
  "nordic-curl": "body",
  "nordic-hamstring-curl": "body",
  "plate-loaded-lat-pulldown": "machine",
  "reverse-hyperextension": "machine",
  "reverse-nordic-curl": "body",
  "seated-hip-abduction": "machine",
  "single-arm-plank-to-row": "dumbbell",
  "single-leg-hamstring-curl": "machine",
  "sissy-squat": "body",
  "tempo-run": "body",
};

/** The exercises the body can show, by their id in the library. */
export const MOVES = {
  "barbell-bench-press": "Bench press",
  "dumbbell-incline-bench-press": "Incline press",
  "dumbbell-bench-press": "Dumbbell bench press",
  "dumbbell-curl": "Curl",
  "dumbbell-hammer-curl": "Hammer curl",
  "triceps-pushdown": "Triceps pushdown",
  "dumbbell-lateral-raise": "Lateral raise",
  "barbell-squat": "Squat",
  "barbell-romanian-deadlift": "Romanian deadlift",
  "barbell-bent-over-row": "Barbell row",
  "cable-rope-pushdown": "Rope pushdown",
  "cable-rope-overhead-triceps-extension": "Overhead rope extension",
  "ez-bar-skullcrusher": "EZ bar skullcrusher",
  "ez-bar-preacher-curl": "Preacher curl",
  "cable-pec-fly": "Cable fly",
  "machine-pec-fly": "Machine fly",
  "incline-machine-chest-press": "Incline machine press",
  "butterfly-reverse": "Reverse fly",
  "lat-pulldown": "Lat pulldown",
  "neutral-grip-lat-pulldown": "Neutral-grip pulldown",
  "machine-seated-cable-row": "Seated cable row",
  "kneeling-cable-crunch": "Kneeling cable crunch",
  "machine-leg-extension": "Leg extension",
  "seated-leg-curl": "Seated leg curl",
  "lying-leg-curl": "Lying leg curl",
  "machine-seated-calf-raise": "Seated calf raise",
  "machine-leg-press": "Leg press",
  "calf-press-on-the-leg-press-machine": "Leg press calf raise",
  "barbell-hip-thrust": "Hip thrust",
};

/** The same exercise under two names no rule can tell, by source and id. */
export const JOINED = [
  [
    "free-exercise-db/Bent_Over_One-Arm_Long_Bar_Row",
    "free-exercise-db/One-Arm_Long_Bar_Row",
  ],
  [
    "free-exercise-db/Bradford_Rocky_Presses",
    "free-exercise-db/Standing_Bradford_Press",
  ],
  ["movekit/cable-chest-press", "free-exercise-db/Standing_Cable_Chest_Press"],
  ["movekit/machine-pec-fly", "free-exercise-db/Butterfly"],
  ["movekit/cable-pec-fly", "free-exercise-db/Cable_Crossover"],
  [
    "free-exercise-db/Standing_Dumbbell_Calf_Raise",
    "free-exercise-db/Calf_Raise_On_A_Dumbbell",
  ],
  ["movekit/copenhagen-plank", "wger/1605"],
  [
    "movekit/standing-dumbbell-overhead-press",
    "free-exercise-db/Dumbbell_Shoulder_Press",
  ],
  [
    "movekit/dumbbell-single-leg-calf-raise",
    "movekit/single-leg-standing-calf-raise",
  ],
  ["movekit/lat-pulldown", "movekit/wide-grip-lat-pulldown"],
  ["movekit/incline-push-up", "movekit/bodyweight-elevated-push-up"],
];

/** What gives the resistance, where the source and the name do not tell. */
export const TOLD_LOADS = {
  body: /^(ab roller|black widow|bodyweight mid row|box skip|dead ?bug|dragon-?flag|feet-assisted|garhammer|handstand|happy baby|hindu|hyper y|inverted row|kipping|london bridges|otis-up|parallel bar|platform hamstring|power stairs|prone|quick leap|rope climb|scissors|seated figure four|side to side box|single-cone|single-leg (high box|push-off)|squat ->|standing leg lift|towel superman|tuck l-sit|wall angels|balance board|braced squat|bench sprint|drop push)/i,
  machine:
    /^(butterfly|glute drive|hammerstrength|legend|pause hack|reverse v-squat|seated (bench press|hip adduction)|single-leg side glute|rowing, t-bar|rowing seated)/i,
  barbell: /^(axle|incline skull|rack deadlift|speed deadlift|weighted squat)/i,
  dumbbell: /^(kroc row|weighted step-?ups|crucifix|rowing, lying)/i,
  plate: /^(bus drivers|svend|weighted neck|seated head harness)/i,
};
