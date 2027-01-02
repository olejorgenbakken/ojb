import { readFile, writeFile } from "node:fs/promises";
import { text } from "node:stream/consumers";
import { MOVES } from "./words.mjs";

/**
 * Which movement the body shows for an exercise, as a pattern in a few words: "row cable one". The
 * patterns themselves are in shared/Patterns*.swift, and `body/fit.sh -library` proves that every
 * one named here exists and that nothing goes through anything.
 *
 * An exercise nobody has modelled gets nothing. The app then shows its muscles, which is better
 * than the wrong movement.
 */

const TOOL = {
  barbell: "barbell",
  "ez-bar": "ez",
  dumbbell: "dumbbells",
  kettlebell: "kettlebells",
  cable: "cable",
  band: "band",
  machine: "machine",
  smith: "smith",
  landmine: "landmine",
  suspension: "straps",
  plate: "plate",
  "medicine-ball": "ball",
  "trap-bar": "trap",
};

/** The first word whose pattern fits, from pairs of a pattern and a word. */
const pick = (name, pairs) => pairs.find(([is]) => is.test(name))?.[1];
const say = (...words) => words.flat().filter(Boolean).join(" ");

const ONE =
  /single-arm|one-arm|1-arm|one-hand|unilateral|\(single\)|\bsingle\b/;
const ALT = /alternat|see-?saw/;
const SEATED = /seated|sitting/;

/** One side at a time, or in turns. */
const sides = ({ n, oneSided }) =>
  ALT.test(n) ? "alt" : ONE.test(n) || oneSided ? "one" : undefined;

const slope = (n) =>
  pick(n, [
    [/high.incline|incline ohp/, "high"],
    [/decline/, "decline"],
    [/incline/, "incline"],
  ]);

const RULES = {
  olympic(e) {
    const { n, load } = e;
    if (!["barbell", "dumbbell", "kettlebell"].includes(load)) {
      return;
    }
    if (
      /bottoms-up|man maker|bent high|double.*alternating|jerk balance|rack delivery|snatch-grip deadlift|sumo/.test(
        n,
      )
    ) {
      return;
    }
    if (n.startsWith("front squat")) {
      return "squat barbell front";
    }
    if (n === "clean deadlift") {
      return "hinge floor barbell";
    }
    const one =
      load !== "barbell" &&
      /single-arm|alternating|^kettlebell (dead|hang) clean|^open palm|^dumbbell snatch/.test(
        n,
      ) &&
      !n.startsWith("double") &&
      "one";
    const tool = TOOL[load];
    if (/thruster/.test(n)) {
      return say("thruster", tool, one);
    }
    if (/snatch balance/.test(n)) {
      return "dropsnatch";
    }
    if (n === "jerk dip squat") {
      return "jerkdip barbell";
    }
    const hang = /hang|blocks/.test(n) && "hang";
    if (/pull/.test(n)) {
      return say(
        "pull",
        tool,
        one,
        hang,
        /snatch/.test(n) && "wide",
        /high/.test(n) && "high",
      );
    }
    const style = pick(n, [
      [/split (clean|snatch)/, "split"],
      [/muscle/, "muscle"],
      [/power|clean (and|&) press/, "power"],
      [/./, load === "barbell" ? "squat" : "power"],
    ]);
    if (/snatch/.test(n)) {
      return say("snatch", tool, one, hang, style);
    }
    if (/clean/.test(n)) {
      return say(
        "clean",
        tool,
        one,
        hang,
        load === "barbell" && /jerk/.test(n) ? "power" : style,
        pick(n, [
          [/no overhead/, undefined],
          [/press/, "press"],
          [/jerk/, load === "barbell" ? "splitjerk" : "jerk"],
        ]),
      );
    }
    return say(
      "jerk",
      tool,
      one,
      pick(n, [
        [/split|^jerk ol/, "split"],
        [/squat/, "squat"],
        [/./, "push"],
      ]),
    );
  },
  jump({ n, load, oneSided }) {
    if (load !== "body") {
      return;
    }
    if (/skater|lateral bound to stick/.test(n)) {
      return "bound";
    }
    if (/^bounds$|^single-leg bound/.test(n)) {
      return n === "bounds" ? "run bound" : undefined;
    }
    if (
      /2-to-1|approach|depth|lateral (box|push)|shuffle|box skip|cone|hurdle|sprint|skipping|quick step|crossover|diagonal|standing long|stride|lateral hop|single-leg butt|quick leap/.test(
        n,
      ) &&
      !n.startsWith("lateral cone")
    ) {
      return;
    }
    const how = pick(n, [
      [/bench jump|box jump/, "box"],
      [/tuck/, "tuck"],
      [/star/, "star"],
      [/broad/, "broad"],
      [/butt/, "butt"],
      [/frog/, "frog"],
      [/pogo/, "pogo"],
      [/split|scissors/, "split"],
      [/side hop|lateral cone/, "side"],
      [/snap/, "snap"],
      [/hop/, "one"],
      [/vertical|countermovement|rocket/, ""],
      [/./, "none"],
    ]);
    if (how === "none" || (oneSided && how !== "one")) {
      return;
    }
    return say("jump", how);
  },
  throw({ n, load }) {
    if (load !== "medicine-ball" && !/wall ball/.test(n)) {
      return;
    }
    if (/3 point|run release|supine|single-arm/.test(n)) {
      return;
    }
    return pick(n, [
      [/slam/, "slam"],
      [/wall ball/, "wallball"],
      [/chest|return push/, "toss chest"],
      [/overhead/, "toss over"],
      [/backward/, "toss back"],
      [/scoop|mb throw/, "toss scoop"],
    ]);
  },
  cardio({ n, load, name }) {
    if (
      /swim|aqua|kick(board| with|ing)|breathing|on water|skating|jump rope/.test(
        n,
      )
    ) {
      return;
    }
    const onMachine = load === "machine";
    return pick(n, [
      [/^battle ropes/, "ropes"],
      [/ball slams/, "slam"],
      [/^bear crawl/, "crawl"],
      [/boxing/, "punch"],
      [
        /suspen|climbmill|step mill|blaze|wall-hold|arc trainer|versaclimber|retro|jumps|skips|skipping/,
        "",
      ],
      [/burpee/, "burpee"],
      [/squat thrust/, "burpee thrust"],
      [/butt kicks|talons/, "run butt"],
      [/jumping jack/, "jack"],
      [/mountain climber/, "climber"],
      [/^high.knees/, "run high"],
      [/march/, "run march"],
      [/prowler/, "sled fast"],
      [/recumbent/, "bike recumbent"],
      [/assault bike/, "bike air"],
      [/spin bike|cycling (sprint|intervals)/, "bike spin"],
      [/bicycling|cycling|steady state ride/, onMachine ? "bike" : "bike spin"],
      [/elliptical/, "elliptical"],
      [/rowing/, "rower"],
      [/ski (erg|machine)/, "skierg"],
      [/stair/, "stairs"],
      [/walk|hiking/, onMachine ? "run walk tread" : "run walk"],
      [/rucking|step jack/, ""],
      [
        /run|jogging|sprints|hill climb/,
        onMachine || /treadmill/.test(name) ? "run tread" : "run",
      ],
    ]);
  },
  locomotion({ n, load }) {
    if (load === "sled" && n === "sled push") {
      return "sled";
    }
    return n === "marching high knees"
      ? "run march"
      : n === "bear walk 2"
        ? "crawl"
        : undefined;
  },
  wrist({ n, load }) {
    if (
      !["barbell", "dumbbell"].includes(load) ||
      /pronation|supination|rotations|behind|finger|standing/.test(n)
    ) {
      return;
    }
    return say(
      "wrist",
      TOOL[load],
      /down|extens/.test(n) && "down",
      /bench/.test(n) && "bench",
      /single-arm|eccentric/.test(n) && "one",
    );
  },
  press(e) {
    const { n, load } = e;
    const tool = TOOL[load];
    if (load === "body") {
      if (/dip-bar knee/.test(n)) {
        return "hangraise knees bars";
      }
      if (n.startsWith("floor dips")) {
        return;
      }
      if (/dip/.test(n)) {
        return pick(n, [
          [/bench|chair|floor/, "dip bench"],
          [/chest/, "dip chest"],
          [/./, "dip"],
        ]);
      }
      if (!/push-?up/.test(n)) {
        return;
      }
      if (
        /archer|clock|depth jump|deficit|handstand|hindu|reverse-grip|planche|rotations|to side plank|parallettes|russian|three-point|side to side|single-arm|tyson|on exercise ball|vpush/.test(
          n,
        )
      ) {
        return;
      }
      return say(
        "pushup",
        /close-grip|diamond|triceps position|\(close/.test(n)
          ? "narrow"
          : /wide/.test(n) && "wide",
        pick(n, [
          [/knee/, "knees"],
          [/decline|feet on/, "decline"],
          [/incline/, "incline"],
          [/pike/, "pike"],
          [/wall/, "wall"],
          [/clap|explosive|plyo/, "clap"],
        ]),
      );
    }
    if (/push-up/.test(n)) {
      return n.startsWith("dumbbell push-up") ? "pushup dumbbells" : undefined;
    }
    if (load === "machine" || /plate loaded/.test(n)) {
      return /dip|incline|decline|lying/.test(n)
        ? undefined
        : "press seated machine";
    }
    if (load === "suspension") {
      return n === "suspension chest press" ? "press straps" : undefined;
    }
    if (load === "cable") {
      return say(
        "press",
        slope(n) ??
          (/bench press/.test(n) ? "flat" : SEATED.test(n) && "seated"),
        "cable",
        sides(e),
      );
    }
    if (
      !["barbell", "dumbbell", "kettlebell", "ez-bar", "smith"].includes(load)
    ) {
      return;
    }
    if (/chain press|guillotine|neck press|to chin|^single-arm floor/.test(n)) {
      return;
    }
    if (/static hold/.test(n)) {
      return "press incline dumbbells hold";
    }
    const single = n.startsWith("single dumbbell");
    if (single) {
      return "press flat goblet";
    }
    return say(
      "press",
      /bridge/.test(n)
        ? "bridge"
        : /floor/.test(n)
          ? "floor"
          : (slope(n) ?? "flat"),
      tool,
      pick(n, [
        [/hex/, "hex"],
        [/reverse|underhand/, "reverse"],
        [/palms.*in|neutral|hammer/, "neutral"],
        [/close|tucked/, load === "dumbbell" ? "neutral" : "narrow"],
        [/wide/, "wide"],
      ]),
      load !== "barbell" && sides(e),
    );
  },

  "overhead-press"(e) {
    const { n, load } = e;
    const tool = TOOL[load];
    if (/high.incline/.test(n)) {
      return say("press high", tool);
    }
    if (/bench press isometric/.test(n)) {
      return "press flat barbell hold";
    }
    if (/kettlebell floor press/.test(n)) {
      return "press floor kettlebells";
    }
    if (
      load === "body" ||
      load === "other" ||
      /anti-grav|bent press|bradford|cuban|devil|kreis|around|jammer|para press|to side|side-on|isometric|suspension/.test(
        n,
      )
    ) {
      return;
    }
    if (load === "machine") {
      return "overhead seated machine";
    }
    if (load === "landmine") {
      return "overhead landmine one";
    }
    if (load === "smith") {
      return "overhead seated smith";
    }
    return say(
      "overhead",
      n.startsWith("z press")
        ? "sit"
        : /incline/.test(n)
          ? "high"
          : /seated|sitting/.test(n) && "seated",
      tool,
      pick(n, [
        [/arnold/, load === "dumbbell" ? "arnold" : undefined],
        [/behind/, "behind"],
        [/neutral|palms-in/, "neutral"],
      ]),
      /push/.test(n) && "push",
      /hold/.test(n) && "hold",
      load !== "barbell" && sides(e),
    );
  },

  row(e) {
    const { n, load } = e;
    if (/renegade|plank to row/.test(n)) {
      return load === "dumbbell" ? "pushup dumbbells row" : undefined;
    }
    if (
      /lying dumbbell row ss|gorilla|upper back|pullback|shotgun|rotation|supinating|power pull|perpendicular/.test(
        n,
      )
    ) {
      return;
    }
    if (
      load === "body" ||
      load === "suspension" ||
      n.startsWith("inverted row")
    ) {
      if (/backpack|doorframe|single-arm/.test(n)) {
        return;
      }
      return say(
        "bodyrow",
        (load === "suspension" || /straps/.test(n)) && "straps",
        /incline/.test(n) && "easy",
      );
    }
    const under =
      /underhand|reverse|supinated|yates|hands under/.test(n) && "under";
    if (load === "machine") {
      return /t.bar/.test(n)
        ? "row landmine"
        : /high row|single-arm/.test(n)
          ? undefined
          : say("row seated machine", under);
    }
    if (load === "landmine" || /long bar|meadows/.test(n)) {
      return /chest-supported/.test(n)
        ? "row prone landmine"
        : say("row landmine", /single-arm|meadows|unilateral/.test(n) && "one");
    }
    if (load === "cable") {
      if (/standing row|bent row|neck/.test(n)) {
        return;
      }
      if (/rear-delt|high/.test(n)) {
        return say(
          "row",
          /kneel/.test(n) ? "kneel" : /seated/.test(n) && "seated",
          "cable",
          "above",
          sides(e),
        );
      }
      return say(
        "row seated cable",
        under,
        !under && /wide/.test(n) && "wide",
        sides(e),
      );
    }
    if (load === "band") {
      return say("row", SEATED.test(n) && "sit", "band");
    }
    if (load === "smith") {
      return "row bent smith";
    }
    if (!["barbell", "dumbbell", "kettlebell", "ez-bar"].includes(load)) {
      return;
    }
    const lying = /incline|chest-supported|seal|bench|lying|helms/.test(n);
    return say(
      "row",
      lying ? "prone" : "bent",
      TOOL[load],
      under,
      /rear-delt/.test(n) && "wide",
      !lying && /unilateral|single|kroc/.test(n) ? "one" : sides(e),
    );
  },

  pulldown(e) {
    const { n, load } = e;
    if (load === "body" || /pull-?up|\bchins?\b/.test(n)) {
      if (
        /front lever|german|horizontal|ice cream|inverted lat|kipping|muscle-up|london|rope climb|archer|side to side|single-arm|typewriter|towel|mixed|gorilla|sternum|rings|trx|fingerboard|commando|rocky/.test(
          n,
        )
      ) {
        return;
      }
      if (/leg raises/.test(n)) {
        return "hangraise straight";
      }
      if (/australian/.test(n)) {
        return "bodyrow";
      }
      if (n.endsWith("hang")) {
        return "pullup hang";
      }
      if (/scapul/.test(n)) {
        return "pullup scap";
      }
      if (/machine/.test(n)) {
        return "pullup machine";
      }
      return say(
        "pullup",
        pick(n, [
          [/chin/, "under"],
          [/neutral|v-bar/, "neutral"],
          [/wide/, "wide"],
        ]),
        pick(n, [
          [/band/, "band"],
          [/l-sit/, "tuck"],
          [/jump|foot-assisted/, "jump"],
          [/weighted/, "weighted"],
        ]),
        /hold/.test(n) && "hold",
      );
    }
    if (
      /isometric|lat pull dumbbell|front pull|cross body|incline bench|modified|rocky/.test(
        n,
      )
    ) {
      return;
    }
    return say(
      "pulldown",
      /half-kneel/.test(n) ? "half" : /kneel/.test(n) && "kneel",
      load === "band" && "band",
      pick(n, [
        [/behind the neck/, "behind"],
        [/v-bar/, "close"],
        [/close-grip front|^close-grip lat|narrow/, "close"],
        [/supinated|underhand|biceps|under/, "under"],
        [/neutral/, "neutral"],
        [/wide|ancho/, "wide"],
      ]),
      /single-arm|1-arm|unilateral/.test(n) && "one",
    );
  },

  "chest-fly"(e) {
    const { n, load } = e;
    if (
      /around|iron cross|bodyweight|pressure|bent over|twist|suspension/.test(n)
    ) {
      return;
    }
    if (load === "machine") {
      return "Machine fly";
    }
    if (load === "dumbbell") {
      return say(
        "fly",
        slope(n) ?? (/upper/.test(n) ? "incline" : "flat"),
        "dumbbells",
        sides(e),
      );
    }
    if (load === "band") {
      return "fly band";
    }
    return say(
      "fly",
      slope(n) ?? (/bench/.test(n) && "flat"),
      "cable",
      pick(n, [
        [/low-to-high|^low|upper/, "up"],
        [/high-to-low|lower/, "down"],
      ]),
      sides(e),
    );
  },

  pullover(e) {
    const { n, load } = e;
    if (/front raise/.test(n)) {
      return "free raisepull barbell";
    }
    if (/row|side straight/.test(n)) {
      return;
    }
    if (load === "machine") {
      return;
    }
    if (load === "dumbbell") {
      return "pullover flat goblet";
    }
    if (load === "barbell") {
      return say("pullover", slope(n) ?? "flat", "barbell");
    }
    if (load === "band") {
      return /straight arm/.test(n) ? "pullover band" : undefined;
    }
    return "pullover cable";
  },

  "elbow-flexion"(e) {
    const { n, load } = e;
    if (
      /trifecta|elevated|drop curl|to press|isometric|externally|internally|zottman|kong|w curl|lying(?! against)|bodyweight|manual|backpack|towel|pressure|hercules|with band$|gorilla|inverted|plate|prone/.test(
        n,
      )
    ) {
      return /lying high bench/.test(n) ? "curl high barbell" : undefined;
    }
    const hammer = /hammer/.test(n) && "hammer";
    const reverse = /reverse|overhand/.test(n) && "reverse";
    if (load === "suspension") {
      return sides(e) || hammer || reverse ? undefined : "curl straps";
    }
    if (load === "machine") {
      return /dumbbells/.test(n)
        ? "curl preacher dumbbells"
        : "curl preacher machine";
    }
    if (/preacher|scott/.test(n)) {
      return load === "barbell" || load === "ez-bar"
        ? say("curl preacher", TOOL[load], reverse)
        : load === "dumbbell"
          ? say("curl preacher dumbbells", hammer, sides(e))
          : say("curl preacher", TOOL[load]);
    }
    if (/concentration/.test(n)) {
      return load === "dumbbell" ? "curl concentration" : undefined;
    }
    if (/spider/.test(n)) {
      return say("curl spider", TOOL[load]);
    }
    if (load === "cable") {
      if (hammer) {
        return "curl cable hammer";
      }
      if (/bayesian/.test(n)) {
        return "curl cable behind";
      }
      if (/high cable|overhead/.test(n)) {
        return "curl cable high";
      }
      return say("curl cable", reverse, /single-arm/.test(n) && "one");
    }
    if (load === "kettlebell") {
      return /two hands|goblet/.test(n)
        ? "curl goblet"
        : say("curl kettlebells", sides(e));
    }
    if (load === "ez-bar" && /cable/.test(n)) {
      return "curl cable reverse";
    }
    return say(
      "curl",
      /over incline/.test(n)
        ? undefined
        : /incline/.test(n)
          ? "incline"
          : SEATED.test(n) && "seated",
      TOOL[load],
      pick(n, [
        [/hammer/, "hammer"],
        [/reverse/, "reverse"],
        [/drag/, "drag"],
        [/close/, load === "dumbbell" ? undefined : "narrow"],
        [/wide|inner/, "wide"],
      ]),
      /cross-body/.test(n) ? ["cross", "alt"] : sides(e),
    );
  },

  "elbow-extension"(e) {
    const { n, load } = e;
    if (/glute kickback|leg kickback|kneeling kickbacks/.test(n)) {
      return /single-leg cable/.test(n) ? "legback cable" : undefined;
    }
    if (
      /jm press|tate|to skull|body|plank|towel|incline pushdown|internal|cross|drag|rocking|-pronated|isometric|halo|sled|plate/.test(
        n,
      )
    ) {
      return;
    }
    if (load === "suspension") {
      return /standing/.test(n) ? "extension straps" : undefined;
    }
    if (load === "machine" || load === "other") {
      return;
    }
    if (/kickback|bent-over/.test(n)) {
      return say(
        "kickback",
        TOOL[load],
        /two-arm/.test(n) ? undefined : load !== "band" && "one",
      );
    }
    if (load === "band") {
      return /skull/.test(n) ? "extension flat band" : "extension band";
    }
    if (load === "cable") {
      if (/overhead|low cable|low-pulley/.test(n)) {
        return say(
          "extension cable",
          /rope|press/.test(n) && "rope",
          /single-arm/.test(n) && "one",
        );
      }
      if (/lying/.test(n)) {
        return "extension flat cable";
      }
      if (/incline/.test(n)) {
        return "extension incline cable";
      }
      if (/kneeling/.test(n)) {
        return "extension kneel cable rope";
      }
      return say(
        "pushdown",
        pick(n, [
          [/rope/, /single-arm/.test(n) ? undefined : "rope"],
          [/reverse/, "reverse"],
          [/v bar|v-bar/, "close"],
        ]),
        /single-arm/.test(n) && "one",
      );
    }
    const lying =
      /skull|incline|decline|lying|floor|barbell triceps extension$/.test(n) &&
      !/overhead/.test(n);
    return say(
      "extension",
      lying
        ? /floor/.test(n)
          ? "floor"
          : (slope(n) ?? "flat")
        : SEATED.test(n) && "seated",
      load === "dumbbell" && !lying && !sides(e)
        ? "goblet"
        : load === "kettlebell"
          ? "goblet"
          : TOOL[load],
      sides(e),
    );
  },

  "shoulder-raise"(e) {
    const { n, load } = e;
    if (/upright|^upright/.test(n)) {
      return load === "machine"
        ? undefined
        : say("upright", TOOL[load], /rope/.test(n) && "rope", sides(e));
    }
    if (/claps/.test(n)) {
      return "raise side overhead";
    }
    if (/crucifix|isometric/.test(n)) {
      return "raise side dumbbells hold";
    }
    if (
      /incline shoulder raise|straight raises|prone|side plank|partials|drivers|pirate|d2|t\/y|lying|suspension|incline|leaning|high-cable|back \(cable\)|behind/.test(
        n,
      )
    ) {
      return;
    }
    if (load === "machine") {
      return "raise side seated machine";
    }
    return say(
      /scaption/.test(n) ? "raise scap" : "raise side",
      SEATED.test(n) && "seated",
      TOOL[load],
      /full|dumbbell raise$/.test(n) && "overhead",
      sides(e),
    );
  },

  "rear-raise"(e) {
    const { n, load } = e;
    if (
      /scapular|external rotation|sled|ytwl|combo|snow|trap-3|w-raise|ytw|bend over face|bent over dumbbell face|dumbbell bent over face|scarecrow|split|w fly|lying single-arm|cross-body/.test(
        n,
      )
    ) {
      return;
    }
    if (load === "suspension") {
      return;
    }
    if (load === "machine") {
      return /single/.test(n) ? undefined : "Reverse fly";
    }
    if (/apart/.test(n)) {
      return "facepull apart";
    }
    if (/face pull/.test(n)) {
      return say(
        "facepull",
        /kneel/.test(n) ? "kneel" : SEATED.test(n) && "seated",
        TOOL[load],
      );
    }
    if (load === "band") {
      return /high face/.test(n) ? "facepull band" : "raise rear band";
    }
    if (/row/.test(n)) {
      return load === "cable" ? undefined : say("row bent", TOOL[load], "wide");
    }
    if (/y-t/.test(n)) {
      return "raise y prone";
    }
    if (/y-raise/.test(n)) {
      return "raise y prone dumbbells";
    }
    if (load === "cable") {
      return say("raise rear", /bent/.test(n) && "bent", "cable", sides(e));
    }
    return say(
      "raise rear",
      /chest-supported|incline|lying/.test(n)
        ? "prone"
        : /seated/.test(n)
          ? "seated"
          : "bent",
      TOOL[load],
    );
  },

  "front-raise"(e) {
    const { n, load } = e;
    if (/pullover/.test(n)) {
      return load === "dumbbell" ? "free raisepull dumbbells" : undefined;
    }
    if (/lateral-to|side/.test(n)) {
      return load === "cable" ? "raise front cable" : undefined;
    }
    return say(
      "raise front",
      /incline/.test(n) && "incline",
      TOOL[load],
      /head/.test(n) && "overhead",
      sides(e),
    );
  },

  shrug(e) {
    const { n, load } = e;
    if (
      /trap press|snatch|lying|mid trap|middle back|cable 30/.test(n) ||
      load === "machine"
    ) {
      return;
    }
    return say(
      "shrug",
      SEATED.test(n) && "seated",
      TOOL[load],
      /behind/.test(n) && "behind",
      /kelso|silverback/.test(n) && "bent",
    );
  },

  "shoulder-rotation"(e) {
    const { n, load } = e;
    if (load === "body" || load === "barbell" || /drills|pendular/.test(n)) {
      return;
    }
    return say("rotate", /internal/.test(n) && "in", TOOL[load]);
  },

  squat(e) {
    const { n, load } = e;
    // With bands it is still the bar that is lifted.
    const tool = /with bands|reverse band/.test(n) ? "barbell" : TOOL[load];
    if (
      /turkish|dragon|shrimp|jefferson|side slides|side squat|single-leg barbell|kneeling|hack|zercher|pendulum|1 leg box|single-leg high|single-arm overhead|landmine squat to|squat row|weighted jump|coordination/.test(
        n,
      )
    ) {
      return;
    }
    if (/jump/.test(n)) {
      return load === "body" ? "jump" : undefined;
    }
    if (/step-down/.test(n)) {
      return "stepup";
    }
    if (load === "machine") {
      if (/single-leg/.test(n)) {
        return;
      }
      if (/leg press/.test(n) && !/smith/.test(n)) {
        return "Leg press";
      }
      return;
    }
    if (/wall sit/.test(n)) {
      return "squat wall hold";
    }
    if (/pistol/.test(n)) {
      return load === "suspension" || load === "smith"
        ? undefined
        : say("squat pistol", load === "kettlebell" && "goblet");
    }
    if (load === "suspension") {
      return /single-leg/.test(n) ? undefined : "squat straps";
    }
    if (/leg press/.test(n)) {
      return;
    }
    if (load === "plate") {
      return "squat plate";
    }
    return say(
      "squat",
      pick(n, [
        [/goblet/, "goblet"],
        [/sumo/, load === "dumbbell" ? "goblet" : tool],
        [/./, tool],
      ]),
      pick(n, [
        [/overhead/, load === "kettlebell" ? undefined : "overhead"],
        [/front|frankenstein/, "front"],
      ]),
      pick(n, [
        [/sumo/, "sumo"],
        [/narrow|cyclist/, "narrow"],
        [/wide/, "wide"],
      ]),
      pick(n, [
        [/box|bench/, "box"],
        [/sissy/, "sissy"],
        [/heel elev|cyclist/, "heels"],
        [/prisoner/, "prisoner"],
        [/deep|hindu|olympic/, "deep"],
      ]),
      /hold|isometric/.test(n) && "hold",
    );
  },

  hinge(e) {
    const { n, load } = e;
    const tool = /with bands|reverse band/.test(n) ? "barbell" : TOOL[load];
    if (
      /windmill|airplane|arabesque|leg swings|elephant|pancake|reach|touch|car |rickshaw|sledge|cross body|side deadlift|seated/.test(
        n,
      )
    ) {
      return;
    }
    if (/swing/.test(n)) {
      return /single|vertical/.test(n) ? undefined : "swing bell";
    }
    if (/pull.through/.test(n)) {
      return say("pullthrough", load === "band" && "band");
    }
    if (load === "suspension" || load === "machine" || load === "smith") {
      return;
    }
    if (/single-leg/.test(n)) {
      return say("singlehinge", tool, load && load !== "body" && "one");
    }
    if (/good morning|hip hinge drill/.test(n)) {
      return load === "body" || load === "barbell"
        ? say("hinge morning", tool)
        : undefined;
    }
    const kind = pick(n, [
      [/sumo/, "sumo"],
      [/romanian|rdl|hip hinge/, /kickstand/.test(n) ? "stagger" : "rdl"],
      [/stiff/, "stiff"],
      [/rack/, "rack"],
      [/./, "floor"],
    ]);
    if (kind === "sumo") {
      return say(
        "hinge sumo",
        load === "kettlebell" || load === "dumbbell" ? "bell" : tool,
      );
    }
    return say("hinge", kind === "rdl" ? undefined : kind, tool);
  },

  lunge(e) {
    const { n, load } = e;
    const tool = TOOL[load];
    if (
      /turkish|jumps|sprint|twist|sliding|foot-elevated|pass through|crossing|barbell side/.test(
        n,
      )
    ) {
      return;
    }
    if (load === "suspension" || load === "machine") {
      return;
    }
    const held = /goblet/.test(n)
      ? "goblet"
      : /front rack/.test(n)
        ? "barbell front"
        : tool;
    if (/step-?up/.test(n)) {
      return say(
        "stepup",
        /knee/.test(n) && "knee",
        /high/.test(n) && "high",
        held,
      );
    }
    if (/\blateral/.test(n)) {
      return say("sidelunge", held);
    }
    if (/curtsy/.test(n)) {
      return say("curtsy", load === "kettlebell" ? "goblet" : held);
    }
    if (/walking/.test(n)) {
      return say("lunge forward", held);
    }
    return say(
      "lunge",
      pick(n, [
        [/bulgarian/, "bulgarian"],
        [/reverse|back lunge|rear/, "reverse"],
        [/split squat/, "split"],
        [/./, "forward"],
      ]),
      held,
      /hold/.test(n) && "hold",
    );
  },

  "hip-extension"(e) {
    const { n, load } = e;
    const one = /single-leg|b-stance/.test(n) && "one";
    if (
      /downward|flutter|happy|pidgeon|figure|side glute|physio|feet.elevated|suspension|machine|drive|donkey|leg lift/.test(
        n,
      )
    ) {
      return;
    }
    if (/quadruped/.test(n)) {
      return "legback bent";
    }
    if (/hip extension with/.test(n)) {
      return "legback band";
    }
    if (/glute extension/.test(n)) {
      return "legback cable";
    }
    if (/frog/.test(n)) {
      return load === "body" ? "bridge frog" : undefined;
    }
    if (/thrust/.test(n)) {
      return load === "body" ? say("thrust", one) : undefined;
    }
    if (load === "cable") {
      return "legback cable";
    }
    return say("bridge", one, TOOL[load]);
  },

  "knee-flexion"(e) {
    const { n, load } = e;
    if (/ball leg curl/.test(n)) {
      return "slide ball";
    }
    if (/slid|glider/.test(n)) {
      return "slide";
    }
    if (/reverse nordic/.test(n)) {
      return "nordic back";
    }
    if (/nordic|glute.ham/.test(n)) {
      return "nordic";
    }
    if (load === "machine") {
      return /standing|single/.test(n) ? undefined : "Lying leg curl";
    }
  },

  "knee-extension"({ n, load }) {
    if (load === "machine") {
      return /single/.test(n) ? undefined : "Leg extension";
    }
  },

  "calf-raise"(e) {
    const { n, load } = e;
    if (/eversion|plantarflex|donkey|balance|squat|horizontal|hack/.test(n)) {
      return;
    }
    if (/press/.test(n)) {
      return "Leg press calf raise";
    }
    if (/seated/.test(n)) {
      return load === "machine" ? "Seated calf raise" : undefined;
    }
    if (load === "machine") {
      return;
    }
    return say(
      "calf",
      /bent/.test(n) && "bent",
      /single|left|right/.test(n) && "one",
      TOOL[load],
    );
  },

  "shin-raise"({ n, load }) {
    return load === "body" && /tibialis/.test(n) ? "shin" : undefined;
  },

  "hip-abduction"({ n, load }) {
    if (/reverse|seated|horse|supine/.test(n) || load === "machine") {
      return;
    }
    if (/clamshell/.test(n)) {
      return say("clamshell", TOOL[load]);
    }
    if (/hydrant/.test(n)) {
      return "legout fours";
    }
    return say("legout", TOOL[load]);
  },

  "hip-adduction"({ load }) {
    return load === "cable" || load === "band"
      ? say("legout in", TOOL[load])
      : undefined;
  },

  "trunk-flexion"(e) {
    const { n, load } = e;
    if (/air bike|bicycle|elbow to knee/.test(n)) {
      return "bicycle";
    }
    if (
      /3008|janda|otis|sit outs|teaser|sphinx|roman|side crunch|bosu|seated|twists|standing rope|suspended|levitation|splinter|elbow thrust|booklet|cable reverse|band/.test(
        n,
      )
    ) {
      return;
    }
    if (load === "machine") {
      return;
    }
    if (/press sit-up/.test(n)) {
      return "situp press";
    }
    if (/v-up/.test(n)) {
      return "vup";
    }
    if (/cocoon|tuck/.test(n)) {
      return "tuck";
    }
    if (/heel/.test(n)) {
      return;
    }
    if (/reverse crunch/.test(n)) {
      return /decline/.test(n) ? undefined : "hipraise";
    }
    if (load === "medicine-ball") {
      return "crunch ball";
    }
    const plus = load === "dumbbell" ? "goblet" : undefined;
    if (/sit-?up|negative/.test(n)) {
      return say(
        "situp",
        pick(n, [
          [/decline/, "decline"],
          [/butterfly|frog/, "butterfly"],
        ]),
        plus,
      );
    }
    if (/standing side/.test(n)) {
      return "crunch standing cross";
    }
    return say(
      "crunch",
      pick(n, [
        [/exercise ball crunch|ball crunches/, "ball"],
        [/legs/, "up"],
        [/decline/, "decline"],
      ]),
      /cross-body|oblique/.test(n) && "cross",
      /overhead/.test(n) ? "overhead" : /reach/.test(n) ? "reach" : plus,
    );
  },

  "hip-flexion"(e) {
    const { n, load } = e;
    if (load === "suspension" || load === "band" || load === "smith") {
      return;
    }
    if (load === "dumbbell") {
      return;
    }
    if (/captain|parallel bars\)$|on parallel/.test(n) && !/l-sit/.test(n)) {
      return say("hangraise", /oblique/.test(n) ? "side" : "knees", "chair");
    }
    if (/l-sit/.test(n)) {
      return say(
        "lsit",
        /tuck/.test(n) ? "tuck" : /straddle/.test(n) && "straddle",
      );
    }
    if (/hanging|toes-to-bar|garhammer/.test(n)) {
      return say(
        "hangraise",
        pick(n, [
          [/knee|garhammer/, "knees"],
          [/pike|toes/, "toes"],
          [/./, "straight"],
        ]),
        ALT.test(n) && "alt",
      );
    }
    if (/^knee raises$/.test(n)) {
      return "hangraise knees";
    }
    if (/bent-knee hip/.test(n)) {
      return "hipraise";
    }
    if (/bottoms|butt-up/.test(n)) {
      return "hipraise straight";
    }
    if (/scissors/.test(n)) {
      return "flutter cross";
    }
    if (/knee tuck|leg tucks|leg pull-in/.test(n)) {
      return say("tuck", /bench/.test(n) && "bench");
    }
    if (/toe taps|abdominal press|ball|jackknife/.test(n)) {
      return;
    }
    return say(
      "legraise",
      /bench/.test(n) ? "bench" : /standing/.test(n) && "standing",
    );
  },

  "trunk-rotation"(e) {
    const { n, load } = e;
    if (/pallof/.test(n)) {
      return say(
        "pallof",
        load === "band" && "band",
        /rotation/.test(n) && "turn",
      );
    }
    if (/chop|cable lift/.test(n)) {
      return say(
        "chop",
        /reverse|low to high|lift/.test(n) ? "low" : "high",
        load === "band" ? "band" : "cable",
      );
    }
    if (/trunk rotation|core rotation/.test(n)) {
      return load === "cable" ? "chop level cable" : undefined;
    }
    if (/russian|full twist|plate twist/.test(n) && load !== "cable") {
      return say(
        "twist",
        { plate: "plate", "medicine-ball": "ball", dumbbell: "goblet" }[load],
      );
    }
    if (/landmine/.test(n)) {
      return "landmine";
    }
  },

  brace(e) {
    const { n, load } = e;
    if (load === "suspension" || load === "kettlebell") {
      return;
    }
    if (/^ab (roller|wheel)/.test(n)) {
      return "rollout";
    }
    if (/rollout/.test(n)) {
      return /bench/.test(n) ? undefined : "rollout barbell";
    }
    if (
      /copenhagen|draw-in|breathing|stabilization|dragon|lever|pelvic|walking|touch$/.test(
        n,
      )
    ) {
      return;
    }
    if (/dead ?bug/.test(n)) {
      return say("deadbug", load === "dumbbell" && "dumbbells");
    }
    if (/bird|quadriped/.test(n)) {
      return "birddog";
    }
    if (/cat plank|cow-cat/.test(n)) {
      return "catcow";
    }
    if (/saw/.test(n)) {
      return "plank saw";
    }
    if (/hollow/.test(n)) {
      return "hollow hold";
    }
    if (/side plank/.test(n)) {
      return load === "dumbbell"
        ? undefined
        : say("sideplank", /dynamic/.test(n) ? "lift" : "hold");
    }
    if (/spider/.test(n)) {
      return "plank hands spider";
    }
    if (/jacks/.test(n)) {
      return "plank jacks";
    }
    if (/shoulder taps/.test(n)) {
      return "pushup tap";
    }
    if (/reach/.test(n)) {
      return "plank hands reach";
    }
    if (/leg lift/.test(n)) {
      return "plank leg";
    }
    return say("plank", /hand/.test(n) && "hands", "hold");
  },

  "trunk-extension"(e) {
    const { n, load } = e;
    if (/superman/.test(n)) {
      return /kneeling/.test(n)
        ? "birddog"
        : /towel/.test(n) || load === "dumbbell"
          ? undefined
          : "superman";
    }
    if (
      /side bend|reverse|no hyper|single-leg|ball/.test(n) ||
      load === "machine"
    ) {
      return;
    }
    return say("backext", load === "dumbbell" && "goblet");
  },

  "side-bend"({ n, load }) {
    if (/ball|machine|high-pulley/.test(n)) {
      return;
    }
    return say("sidebend", TOOL[load]);
  },

  carry({ n, load }) {
    if (load === "other") {
      return;
    }
    return say("walk", TOOL[load], /suitcase/.test(n) && "one");
  },
};

/** Stretches share few words, so each movement lists the exercises it shows by name. */
const SHOWS = {
  "run walk": ["Rucking"],
  "jump tuck": ["High knee jumps"],
  squat: ["Squat -> stand coordination"],
  backext: ["Machine 45 degree back extension"],
  "free neckpress": ["Neck press", "Barbell guillotine bench press"],
  "free jm": ["JM press"],
  "free svend": ["Svend press"],
  "free bandbench": ["Reverse band bench press"],
  "free shoulderraise barbell": ["Barbell incline shoulder raise"],
  "free shoulderraise dumbbells": ["Dumbbell incline shoulder raise"],
  "free shoulderraise smith": ["Smith incline shoulder raise"],
  "free standcrunch": ["Standing rope crunch"],
  "free twistcrunch": ["Kneeling cable crunch with alternating oblique twists"],
  "free backraise": [
    "Behind the back cable lateral raise",
    "Side lateral raise, back (cable)",
  ],
  "free highraise": ["High-cable lateral raise"],
  "free cablewrist": [
    "Cable wrist curl",
    "Seated two-arm palms-up low-pulley wrist curl",
  ],
  "free squatcalf": ["Squat to calf raise"],
  "free highsplit": ["Front-foot-elevated split squat"],
  "free onebox": ["1 leg box squat"],
  "free sumosmith": ["Smith machine sumo Romanian deadlift"],
  "free clamreverse": ["Reverse clamshell"],
  "free backabduct": ["Supine hip abduction"],
  "free sphinx": ["Sphinx"],
  "free pancake": ["Seated pancake good morning"],
  "squat sumo deep hold": ["Horse stance (side splits)"],
  "free ytw": ["YTW raises", "Hyper Y W combo"],
  "free ytw dumbbells": ["YTWL exercise"],
  "free tyi": ["Arm raises (T/Y/i)"],
  "free retract": ["Prone scapular retraction, arms at side"],
  "free angel": ["Reverse snow angel"],
  "free leaning": ["Leaning single-arm lateral raise"],
  "free sidefront": [
    "Side laterals to front raise",
    "Shoulder raise side and front dumbbell",
  ],
  "free frontside": ["Lateral-to-front raises"],
  "free cuban": ["Cuban press"],
  "free bradford": ["Bradford/rocky presses"],
  "free bradford dumbbells": ["Dumbbell Bradford press"],
  "free openers": ["Band pull-apart with external rotation"],
  "free worlds": ["Around the worlds"],
  "free zottman": ["Zottman curl"],
  "free zottman preacher": ["Zottman preacher curl"],
  "free curlpress": ["Dumbbell biceps curl to press"],
  "free dropcurl": ["Drop curl"],
  "free lyingcurl": ["Lying dumbbell curls", "Lying supine dumbbell curl"],
  "free pronated": ["Dumbbell triceps extension -pronated grip"],
  "free pulldownback": ["Lat pull dumbbell"],
  "free backshrug": ["Middle back shrug"],
  "free snatchshrug": ["Snatch shrug"],
  "free deficit": ["Deficit push-ups"],
  "free seatedcalf dumbbells": ["Seated calf raise"],
  "free deficit bars": ["Push-ups | parallettes"],
  "free archer": [
    "Archer push-up",
    "Side to side push-ups",
    "Isometric wipers",
  ],
  "free onearm": ["Single-arm push-up"],
  "free oneleg": ["Shoulder width three-point push-up"],
  "free ball": ["Push-ups feet on exercise ball"],
  "free handstand": ["Handstand push-ups"],
  "free handstand free": ["Handstand"],
  "free boxhandstand": ["Box handstand push-up"],
  "free hindu": ["Hindu push-ups"],
  "free mixedgrip": ["Mixed grip chin"],
  "free sidetoside": ["Side to side chins", "Typewriter pull-ups"],
  "free archerpull": ["Archer pull-up"],
  "free gorilla": ["Gorilla chin/crunch"],
  "free gironda": ["Gironda sternum chins"],
  "free lever": ["Front lever"],
  "free lever tuck": ["Front lever tuck"],
  "free lever pull": ["Front lever pull-up"],
  "free heeltouch": ["Heel touches", "Alternate heel touchers"],
  "free wipers": ["Windshield wipers"],
  "free dragonflag": ["Dragon flag (bench-anchored)", "Dragon-flag"],
  "free toetap": ["Toe taps"],
  "free legpress": ["Double-leg abdominal press"],
  "free tilt": ["Posterior pelvic tilt"],
  "free torsotwist": ["Torso twist"],
  "free torsotwist barbell": ["Seated barbell twist"],
  "free superman dumbbells": ["Dumbbell Superman"],
  "free raisedplank": ["Side plank lateral raise"],
  "free raisedplank hold": ["Dumbbell side plank"],
  "free windmill": ["Kettlebell windmill"],
  "free windmill dumbbell": ["Dumbbell windmill"],
  "free windmill two": ["Double kettlebell windmill"],
  "free swing": ["Single-arm kettlebell swings"],
  "free morning dumbbells": ["Dumbbell good morning"],
  "free morning band": ["Band good morning"],
  "free morning seated": ["Seated good mornings"],
  "free morning body wide": [
    "Standing pancake",
    "Standing pancake good morning",
  ],
  "free toetouch": ["Toe touch"],
  "free seatedcalf barbell": ["Barbell seated calf raise"],
  "free seatedcalf dumbbells one": ["Dumbbell seated single-leg calf raise"],
  "free kneelsquat": ["Kneeling squat"],
  "free jumpsquat": ["Weighted jump squat"],
  "free legcurl seated": ["Seated band hamstring curl"],
  "free legcurl band": ["Band leg curl", "Leg curl with elastic"],
  "free kneeraise": ["Hip flexion with band"],
  "free wallslide": ["Wall slides", "Wall angels"],
  "free donkeycalf": ["Bodyweight donkey calf raise"],
  punch: ["Punches"],
  "curl spider dumbbells": ["Dumbbell prone incline curl"],
  "curl spider ez": ["Lying high bench barbell curl"],
  "pulldown hold": ["Lat pulldown isometric"],
  "pushdown hold": ["Triceps pushdown isometric"],
  "overhead barbell hold": ["Overhead press isometric"],
  "jump split": ["Alternating split squat jumps"],
  "lunge bulgarian barbell": ["Single-leg barbell squat"],
  situp: ["Janda sit-up"],
  "situp press": ["Otis-up"],
  "sidebend dumbbells": ["Side crunch"],
  "situp cross": ["Sit-up elbow thrust"],
  "twist up": ["Core rotation"],
  "raise side dumbbells": ["Power partials"],
  "raise rear prone dumbbells": ["Prone lateral raises"],
  "raise rear prone dumbbells one": [
    "Lying single-arm lateral raise",
    "Dumbbell lying single-arm rear lateral raise",
  ],
  "curl incline dumbbells wide": ["Seated W curl"],
  "facepull seated cable": ["Low pulley row to neck"],
  "row bent barbell": ["Straight bar bench mid rows"],
  "raise front prone barbell": ["Straight raises on incline bench"],
  "fly bent cable down": ["Bent over cable fly"],
  "sidelunge barbell": ["Barbell side split squat"],
  "lunge split smith": ["Smith machine lunge"],
  "overhead kettlebells one": [
    "Single-arm kettlebell military press to side",
    "Single-arm kettlebell para press",
  ],
  "squat kettlebells overhead one": ["Single-arm overhead kettlebell squats"],
  "stepup high": ["Single-leg high box squat"],
  "row bent cable": ["Cable row bar standing row"],
  "row cable under": ["Cable supinating row"],
  "row bent cable one": ["Single-arm bent row"],
  "row cable one": ["Shotgun row"],
  "curl preacher dumbbells hold": ["Preacher curl isometric"],
  "pullover band": ["Band pullover"],
  crunch: ["Levitation crunch", "3008 abdominal crunch"],
  "curl dumbbells reverse alt": ["Kong curl"],
  "bridge frog": ["Frog pump"],
  "curl barbell narrow": ["Close-grip barbell curl"],
  "curl cable behind one": ["Bayesian curl"],
  "curl cable high": ["High cable curls"],
  "curl dumbbells cross alt": ["Cross-body hammer curl"],
  "hinge floor": ["Bodyweight deadlift"],
  "hinge floor cable": ["Cable deadlifts"],
  "hinge stiff smith": ["Smith machine stiff-legged deadlift"],
  "hinge stagger dumbbells": ["Kickstand dumbbell Romanian deadlift"],
  "overhead kettlebells push one": ["Single-arm kettlebell push press"],
  "press flat goblet": ["Single dumbbell close-grip bench press"],
  "raise front barbell overhead": ["Standing front barbell raise over head"],
  "row bent dumbbells one": [
    "Dumbbell row unilateral",
    "Kroc row",
    "Single-arm heavy row",
  ],
  "row cable above alt": ["Alternating high cable row"],
  "row kneel cable above": ["Kneeling high pulley row"],
  "row kneel cable above one": ["Kneeling single-arm high pulley row"],
  "row landmine one": ["Meadows row", "Bent over single-arm long bar row"],
  "row prone barbell": [
    "Seal row",
    "Incline bench pull",
    "Lying cambered barbell row",
  ],
  "row seated cable wide": ["Wide-grip seated cable row"],
  "squat pistol goblet": ["Kettlebell pistol squat"],
  "squat plate sissy": ["Weighted sissy squat"],
  "gym hack": ["Machine hack squat", "Pause hack squats"],
  "gym hack narrow": ["Narrow stance hack squats"],
  "gym hack reverse": ["Reverse hack squat", "Reverse v-squat"],
  "gym hack calf": [
    "Calf raise using hack squat machine",
    "Calf raises on hackenschmitt machine",
  ],
  "gym calves": ["Standing calf raise (machine)"],
  "gym belt": ["Belt squat"],
  "gym abduction": [
    "Machine hip abduction",
    "Seated hip abduction",
    "Thigh abductor",
  ],
  "gym adduction": [
    "Machine hip adduction",
    "Seated hip adduction",
    "Thigh adductor",
  ],
  "gym extension": ["Single-leg leg extension"],
  "gym lyingcurl": [
    "Machine single-leg lying leg curl",
    "Single-leg hamstring curl",
  ],
  "gym standcurl": ["Standing leg curl"],
  "gym back": ["Machine back extension"],
  "gym crunch": ["Machine crunch"],
  "gym thrust": ["Machine hip thrust", "Glute drive"],
  "gym kickback": ["Glute kickback machine", "Machine glute extension"],
  "gym assisted": ["Assisted dip machine"],
  "gym dip": ["Machine dips"],
  "gym decline": [
    "Decline machine chest press",
    "Hammerstrength decline chest press",
  ],
  "gym highrow": ["Hammer strength high row"],
  "gym highrow one": ["Single-arm hammer strength high row"],
  "gym press one": ["Lever incline single-arm chest press"],
  "gym pullover": ["Machine lat pullover"],
  "trx atomic": ["Suspension atomic push-up"],
  "trx clock": ["Suspension clock press"],
  "trx pushup": ["Suspension feet-elevated push-up"],
  "trx press one": ["Suspension single-arm chest press"],
  "trx press leg": ["Suspension single-leg chest press"],
  "trx jump": ["Suspension assisted jump squat"],
  "trx pistol": ["Suspension assisted single-leg squat"],
  "trx squatrow": ["Suspension squat row"],
  "trx row": ["Suspension power pull"],
  "trx row one": ["Suspension single-arm row"],
  "trx hinge": ["Suspension assisted hip hinge"],
  "trx hinge one": ["Suspension assisted single-leg hinge"],
  "trx hips": ["Suspension hip press"],
  "trx curl": ["Suspension inverted biceps curl", "TRX gorilla biceps curl"],
  "trx reverse": ["Suspension reverse biceps curl"],
  "trx curl one": ["Suspension single-arm biceps curl"],
  "trx hammer": ["TRX hammer curl"],
  "trx triceps": ["Suspension kneeling triceps extension"],
  "trx tuck": ["Suspended reverse crunch", "Suspension knee tuck"],
  "trx fallout": ["Suspended fallout", "TRX roll out"],
  "trx plank": ["Suspension high plank"],
  "trx rollout": ["Suspension kneeling rollout"],
  "trx climber": ["Suspension mountain climber"],
  "trx face": ["Suspension face pull"],
  "trx scarecrow": ["Suspension shoulder scarecrow"],
  "trx split": ["Suspension split fly"],
  "trx t": ["Suspension T fly"],
  "trx w": ["Suspension W fly"],
  "trx y": ["Suspension Y raise"],
  "trx i": ["Suspension i raise"],
  "trx side": ["Suspension assisted lateral lunge"],
  "trx lunge": ["Suspension assisted reverse lunge"],
  "trx cross": ["Suspension crossing balance lunge"],
  "trx legcurl": ["Suspension hamstring curl"],
  "trx pike": ["Suspension pike"],
  "trx fly": ["Suspended crossess", "Suspension chest fly"],
  bridge: ["Pelvic tilt into bridge"],
  catcow: ["Cat-camel", "Yoga exercise: cow-cat"],
  "catcow cat": ["Cat stretch"],
  flutter: ["Scissor kick"],
  "legback fours": ["Rear leg raises"],
  "pullup hang": ["Dead hang"],
  sidelunge: ["Cossack squat"],
  "sidelunge goblet": ["Dumbbell cossack squat"],
  "squat goblet deep hold": ["Prying goblet squat", "Goblet squat prying hold"],
  "squat half": ["Sit squats"],
  "stretch across": [
    "Bretzel stretch",
    "Knee across the body",
    "Lying crossover",
  ],
  "stretch across straight": ["Windmills", "IT band and glute stretch"],
  "stretch ankle": ["Seated ankle circles"],
  "stretch armcircle": ["Arm circles (front & back)"],
  "stretch arms": ["Supine shoulder flexion (arms overhead to the floor)"],
  "stretch armswing": ["Dynamic back stretch"],
  "stretch armswing open": ["Dynamic chest stretch"],
  "stretch aside": ["Intermediate groin stretch"],
  "stretch balance": ["Single-leg balance (ankle proprioception)"],
  "stretch balance reach": ["Single-leg balance reach"],
  "stretch behind": [
    "Seated shoulder extension stretch",
    "Seated biceps",
    "Seated front deltoid",
  ],
  "stretch blades": ["Seated scapular retraction"],
  "stretch book": ["Open book rotation"],
  "stretch butterfly": ["Groin and back stretch"],
  "stretch butterfly side": ["Seated overhead stretch"],
  "stretch calfpull": [
    "Seated hamstring and calf stretch",
    "Sitting calf stretch (dorsiflexion)",
    "Seated calf stretch",
  ],
  "stretch calfstep": ["Step calf stretch"],
  "stretch calfwall": [
    "Standing calf stretch",
    "Calf stretch hands against wall",
    "Standing gastrocnemius calf stretch",
  ],
  "stretch calfwall elbows": ["Calf stretch elbows against wall"],
  "stretch camel": ["Looking at ceiling"],
  "stretch chest": [
    "Seated thoracic extension (chest opener)",
    "Behind head chest stretch",
  ],
  "stretch child": ["Child's pose"],
  "stretch child wide": ["Frog rock-backs"],
  "stretch clasp": ["Standing biceps stretch"],
  "stretch cobra": [
    "Abdominals stretch variation one",
    "Spinal extension mobility (prone press-up)",
  ],
  "stretch cross": [
    "Shoulder stretch",
    "Triceps side stretch",
    "Cross-body stretch",
    "Delt stretch",
  ],
  "stretch elbowcircle": ["Elbow circles"],
  "stretch elbowsback": ["Elbows back"],
  "stretch figure": [
    "Lying glute",
    "Lying figure four stretch",
    "Ankle on the knee",
  ],
  "stretch flexor": ["Kneeling hip flexor", "Half-kneeling hip flexor rock"],
  "stretch fold": ["Sit & reach", "Seated hamstring", "Upper back-leg grab"],
  "stretch fold one": [
    "Seated floor hamstring stretch",
    "Single-leg hamstring stretch",
  ],
  "stretch forearm": ["Kneeling forearm stretch"],
  "stretch glute": ["Seated glute"],
  "stretch hamstand": ["Elevated hamstring stretch"],
  "stretch hamstring": [
    "90/90 hamstring",
    "Hamstring stretch",
    "Leg-up hamstring stretch",
    "Lying hamstring",
  ],
  "stretch hamstring free": ["Straight leg hamstring stretch"],
  "stretch heelslide": ["Knee flexion / extension range of motion"],
  "stretch hipcircle": ["Hip circles (prone)"],
  "stretch hiprotation": [
    "Seated hip rotation (internal/external rotation range)",
  ],
  "stretch knee": ["Knee to chest stretch", "One knee to chest"],
  "stretch knee both": ["Hug knees to chest"],
  "stretch kneehug": ["Walking knee hugs"],
  "stretch kneeround": ["Knee circles"],
  "stretch kneewall": [
    "Knee-to-wall test (weight-bearing ankle dorsiflexion lunge)",
  ],
  "stretch legout": ["Chair leg extended stretch"],
  "stretch legswing": [
    "Front leg raises",
    "Leg swings",
    "Leg swings (front-to-back)",
  ],
  "stretch lunge": ["Spiderman stretch"],
  "stretch lunge turn": ["Worlds greatest stretch"],
  "stretch lungeturn": ["Reverse lunge with torso rotation"],
  "stretch neck": ["Seated lateral neck flexion (hold)", "Side neck stretch"],
  "stretch neck down": ["Chin to chest stretch"],
  "stretch open": ["Lying bent leg groin"],
  "stretch overhead": ["Upward stretch", "Overhead stretch"],
  "stretch pelvis": ["Seated pelvic tilt (anterior / posterior)"],
  "stretch pelvis standing": ["Standing pelvic tilt"],
  "stretch prayer": ["Butchers block stretch", "Elevated prayer stretch"],
  "stretch quad": ["Lying prone quadriceps"],
  "stretch quad lift": [
    "One half locust",
    "Intermediate hip flexor and quad stretch",
  ],
  "stretch quadstand": ["Standing elevated quad stretch"],
  "stretch roll calves": ["Calves foam roller", "Calves-smr"],
  "stretch roll glutes": ["Foam roller gluteus"],
  "stretch roll hamstrings": ["Hamstring-smr"],
  "stretch roll lower": ["Lower back-smr"],
  "stretch roll quads": ["Foam roller quadriceps", "Quadriceps-smr"],
  "stretch roll upper": [
    "Rhomboids-smr",
    "Thoracic extension over foam roller",
  ],
  "stretch rotate": ["Quadruped thoracic rotation"],
  "stretch round": ["Upper back stretch"],
  "stretch shoulders": ["Shoulder raise"],
  "stretch shoulders round": ["Shoulder circles"],
  "stretch side": ["Standing lateral stretch"],
  "stretch side chair": ["Chair lower back stretch"],
  "stretch side plain": ["Quadratus lumborum stretch"],
  "stretch sidequad": ["On your side quad stretch", "Quad stretch"],
  "stretch skyreach": ["Squat sky reach stretch"],
  "stretch squatstand": ["Bodyweight squat to stand"],
  "stretch stagger": ["Standing hip flexors"],
  "stretch stagger heel": [
    "Standing soleus and achilles stretch",
    "Standing soleus stretch",
  ],
  "stretch straddle": ["The straddle"],
  "stretch sweep": ["Romanian deadlift hamstring sweeps"],
  "stretch toes": ["Standing toe touches"],
  "stretch toes rolled": ["Bodyweight spinal Jefferson curl"],
  "stretch toes rolled barbell": ["Barbell spinal Jefferson curl"],
  "stretch toes rolled bell": ["Kettlebell spinal Jefferson curl"],
  "stretch toes rolled dumbbells": ["Dumbbell spinal Jefferson curl"],
  "stretch triceps": [
    "Triceps stretch",
    "Triceps stretch left",
    "Triceps stretch right",
    "Overhead triceps",
  ],
  "stretch turn": ["Torso rotation stretch", "Middle back stretch"],
  "stretch turn ball": ["Torso rotation"],
  "stretch turn chair": ["Spinal stretch"],
  "stretch wallchest": [
    "Standing biceps stretch left",
    "Standing biceps stretch right",
    "Horizontal shoulder flexion stretch",
    "Standing wall shoulder opening stretch",
  ],
  "stretch wallchest bent": [
    "Doorway pectoral stretch",
    "Single-arm against wall",
  ],
  "stretch wallflex": ["Shoulder flexion wall stretch"],
  "stretch wide": ["Adductor/groin"],
  "stretch wrist down": ["Seated wrist extensor stretch"],
  "stretch wrist up": ["Seated wrist flexor stretch"],
  "stretch wristcircle": ["Wrist circles"],
  superman: ["Lower back curl"],
  "free onechin": ["Single-arm chin-up"],
  "free onereverse": ["Single-arm reverse pec deck"],
  "free onelegpress": ["Single-leg press", "Single-leg 45° leg press"],
  "free snatchgrip": ["Snatch-grip deadlift"],
  "free rings": ["Ring dips"],
  "free twistfly": ["Incline dumbbell fly with a twist"],
  "free tate": ["Tate press", "Dumbell Tate press"],
  "free behindwrist": ["Standing palms-up barbell behind the back wrist curl"],
  "free flutterprone": ["Flutter kicks"],
  "free monster": ["Banded monster walk"],
  "free halo": ["Kettlebell halo", "Dumbbell halo"],
  "free hack": ["Barbell hack squat"],
  "free lungetwist": ["Walking lunge with twist"],
  "free hipcircles": ["Hip circles"],
  "free leancable": ["Leaning cable lateral raise"],
  "free crossdown": ["Cross-body cable triceps extension"],
  "free hipbell": ["Dumbbell hip thrust"],
  "free hipbell one": ["Dumbbell single-leg hip thrust"],
  "free legcurlbench": ["Dumbbell leg curl", "Hamstring curl"],
  "free gorillarow": ["Alternative dumbbell gorilla rows"],
  "free gorillarow kettlebells": ["Kettlebell gorilla row"],
  "free support": [
    "Parallel bar hold",
    "Parallel support hold (chairs or parallel bars)",
  ],
  "free crosscables": ["High-cable cross triceps extention, nb"],
  "free shrugcables": ["Cable 30 degree shrug"],
  "free ironcables": ["Cable iron cross"],
  "free turnedfly": ["Reverse fly with external rotation"],
  "free highrow": ["Dumbbell bent over face pull"],
  "free chairsmith": ["Chair squat"],
  "free dumbbellswing": ["Vertical swing"],
  "free squeeze": ["Isometric chest squeezes"],
  "free straplunge": ["Suspended split squat", "Suspension lunge"],
  "free siderotate": [
    "External rotation",
    "Shoulder external rotation with dumbbell",
  ],
  "free buttup": ["Butt-ups"],
  "free planchehold": ["Planche lean hold"],
  "free situpbell": ["Dumbbell sit-up"],
  "raise y prone dumbbells": ["Trap-3 raise"],
  deadbug: ["Dead bug breathing"],
  "free isorow": ["Single-arm hammer strength iso-lateral row"],
  "free tricepsmachine": ["Machine triceps extension", "Triceps on machine"],
  "free cableconcentration": ["Cable concentration curl"],
  "free lyingcablecurl": ["Lying cable curl"],
  "free inclinepushdown": ["Cable incline pushdown"],
  "free crosspull": ["Unilateral cross body cable pulldown"],
  "free drivers": ["Bus drivers", "Car drivers"],
  "free renegade": ["Kettlebell renegade rows", "Alternating renegade row"],
  "free closebell": ["Close-grip push-up off a dumbbell"],
  "free pseudoplanche": ["Pseudo planche push-up"],
  "free commando": ["Commando pull-ups"],
  "free onehang": ["One handed hang"],
  "free muscleup": ["Muscle-up"],
  "free zercher": ["Zercher squat"],
  "free sidesquat": ["Dumbbell side squat"],
  "free curtsygoblet": [
    "Dumbbell goblet alternating curtsy lunge",
    "Kettlebell alternating curtsy lunge",
  ],
  "free sissy": ["Sissy squat"],
  "free smithpistol": ["Smith machine pistol squat"],
  "free smithshin": ["Smith machine reverse calf raises"],
  "free legbehind": ["Leg lift"],
  "free legturned": ["Standing leg lift with external rotation"],
  "free crossrdl": ["Dumbbell cross body Romanian deadlift"],
  "free getup": [
    "Kettlebell Turkish get-up",
    "Kettlebell Turkish get-up (lunge style)",
  ],
  "free getup dumbbell": ["Turkish get-up (dumbbell)"],
  "free pronekick": ["Prone leg kickback"],
  "free ballthrust": ["Physioball hip bridge"],
  "free stepjack": ["Step jack"],
  "free bandpoint": ["Exercise band plantarflexion"],
  "free copenhagen": ["Copenhagen plank"],
  "free touchers": ["Toe touchers"],
  "free bodysaw": ["Suspension body saw"],
  "free ballpull": ["Exercise ball pull-in"],
  "free declineraise": ["Decline reverse crunch"],
  "free updown": ["Plank-to-elbow extension"],
  "free ezupright": ["EZ bar upright row"],
  "free sumopull": ["Kettlebell sumo high pull"],
  "free feetbridge": ["Dumbbell feet elevated glute bridge"],
  "free feetthrust": ["Dumbbell feet-elevated hip thrust"],
  "free bellthrust": ["Kettlebell hip thrust"],
  "free bridgepress": ["Glute bridge single-arm press"],
  "free inclinecurl": ["Barbell curls lying against an incline"],
  "free altclean": [
    "Alternating hang clean",
    "Double kettlebell alternating hang clean",
  ],
  "free sidelift": ["Single-arm side deadlift"],
  "free haloextend": ["Kettlebell halo with overhead extension"],
  "free widepull": ["Wide-grip decline barbell pullover"],
  "free presscrush": ["Decline close-grip bench to skull crusher"],
  "free cablereverse": ["Cable reverse crunch"],
  "free cabletwist": ["Cable Russian twists"],
  "free seatcrunch": ["Cable seated crunch"],
  "free kneeband": ["Band terminal knee extension"],
  "free bandtoes": ["Banded eccentric tibialis raise"],
  "free highcurl": ["Lying close-grip bar curl on high pulley"],
  "free sidecable": ["Single-arm high-pulley cable side bends"],
  "free seatshrug": ["Seated cable mid trap shrug"],
  "free turnpushup": ["Push-up rotations", "Push-up to side plank"],
  "free floordip": ["Floor dips"],
  "free bodytriceps": ["Body triceps press"],
  "free tuckplanche": ["Tuck planche"],
  "free towel": ["Towel pull-up"],
  "free towel hang": ["Towel hang"],
  "free barlegs": ["Weighted parallel-bar straight-leg raise"],
  "free chairside": ["Captain's chair oblique knee raise"],
  "free shrimp": ["Shrimp squat"],
  "free donkeybell": ["Dumbbell donkey kick"],
  "free slidelunge": ["Sliding lateral lunge"],
  "free onebutt": ["Single-leg butt kick"],
  "free onesidehop": ["Single-leg lateral hop"],
  "free skip": ["Fast skipping", "High knee skips"],
  "free retro": ["Retro treadmill walking"],
  "free stickover": ["Broomstick pass-throughs"],
  "free bandover": ["Band shoulder dislocates"],
  "free needle": ["Thread the needle"],
  "free seatturn": ["Seated spinal twist"],
  "free groiner": ["Groiners"],
  "curl plate reverse": ["Reverse plate curls"],
  "gym reversehyper": ["Reverse hyperextension"],
  "free pike": ["Pike hold (floor)"],
  sidebend: ["Standing side crunches"],
  vup: ["Teaser"],
  stairs: ["Climbmill", "Step mill"],
  "row cable above wide one": ["Cable single-arm rear delt row"],
  "free runner": ["Runner's stretch"],
  "free neckback": ["Neck extension"],
  "free neckfront": ["Isometric neck exercise, front and back"],
  "free neckside": ["Isometric neck exercise, sides"],
};
/** What the rules cannot see from the name. */
const EXACT = {
  "45° roman chair side bend (oblique hyperextension)": null,
  "Alternating hang clean": null,
  "Butterfly Superman": null,
  "Glute kickback": "legback bent",
  "Kneeling kickbacks": "legback fours",
  "Oblique crunches, on the floor": null,
  "Rubber band glute kickback": "legback band",
  "Crossbody leg swings": "stretch legswing side",
  "Mb throw": "toss chest",
  "Supine press": "press flat barbell narrow",
  "Reverse wood chops": "chop low band",
  "Active hang": "pullup scap",
  "Cable rope rear-delt rows": "row cable above wide",
  // A body curl, where the row that looks nearest works the back.
  "Bodyweight biceps curl": null,
  // Only the shoulder blade works, and the muscle that moves it has no name.
  "Trap press": null,
};

const NAMED = {
  ...EXACT,
  ...Object.fromEntries(
    Object.entries(SHOWS).flatMap(([key, names]) =>
      names.map((name) => [name, key]),
    ),
  ),
};

const CHECKED = new URL("checked.json", import.meta.url);

/** The movement that shows this exercise, whether or not it has been checked. */
export function moveOf({ name, ...exercise }) {
  if (name in NAMED) {
    return NAMED[name] ?? undefined;
  }
  const { movement, kind } = exercise;
  const n = name.toLowerCase();
  return RULES[movement ?? kind]?.({ ...exercise, n }) || undefined;
}

/** The movements the check in body/fit.swift found no fault with. */
export const checked = new Set(JSON.parse(await readFile(CHECKED, "utf8")));

// On its own it lists every movement to check, or takes the ones that passed.
if (process.argv[1] === import.meta.filename) {
  if (process.argv[2] === "-checked") {
    const passed = (await text(process.stdin)).split("\n").filter(Boolean);
    await writeFile(CHECKED, `${JSON.stringify(passed.toSorted(), null, 2)}\n`);
    process.stdout.write(`${passed.length} movements checked\n`);
  } else {
    const all = JSON.parse(
      await readFile(new URL("exercises.json", import.meta.url), "utf8"),
    );
    const moves = new Set(
      all.map((e) => MOVES[e.id] ?? moveOf(e)).filter(Boolean),
    );
    process.stdout.write([...moves].join("\n"));
  }
}
