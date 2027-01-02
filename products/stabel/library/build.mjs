// Merges three open sources to one library with no duplicates: node build.mjs
// The sources are downloaded once to build/, and exercises.json is what the app has.
import { mkdir, readFile, writeFile } from "node:fs/promises";
import {
  EMPTY,
  FAMILIES,
  JOINED,
  LOADED,
  LOADS,
  MOVES,
  MUSCLES,
  NAMED_LOADS,
  NEEDS,
  NOT_ONE,
  SAME,
  TOLD_LOADS,
  TRAINS,
  USUAL,
  namedNeeds,
} from "./words.mjs";
import { equipmentFor, tiedIds } from "./equipment.mjs";
import { facts, helpsIn, LEVELS } from "./facts.mjs";
import { checked, moveOf } from "./moves.mjs";
import { missing } from "./pictures.mjs";

const here = new URL(".", import.meta.url);

/** Instructions by source id; own/ entries are written independently. */
// What was read by hand, where the sources are wrong or say nothing.
const corrected = JSON.parse(
  await readFile(new URL("corrected.json", here), "utf8"),
);
const short = JSON.parse(await readFile(new URL("short.json", here), "utf8"));
const previous = JSON.parse(
  await readFile(new URL("exercises.json", here), "utf8"),
);
const previousBySource = new Map(
  previous.flatMap((exercise) =>
    exercise.sources.map((key) => [key, exercise]),
  ),
);
const previousIds = new Set(previous.map((exercise) => exercise.id));

async function source(file, url) {
  const path = new URL(`build/${file}`, here);
  try {
    return JSON.parse(await readFile(path, "utf8"));
  } catch {
    const answer = await fetch(url);
    if (!answer.ok) {
      throw new Error(`${url} answered ${answer.status}`);
    }
    const text = await answer.text();
    await mkdir(new URL("build/", here), { recursive: true });
    await writeFile(path, text);
    return JSON.parse(text);
  }
}

function word(list, name, what) {
  const key = name.toLowerCase();
  if (!(key in list)) {
    throw new Error(`${what} "${name}" is not in words.mjs`);
  }
  return list[key];
}
const unique = (list) => [...new Set(list.filter(Boolean))];

function plain(name) {
  let text = name.toLowerCase().replaceAll(/[’']/g, "");
  for (const [from, to] of SAME) {
    text = text.replace(from, to);
  }
  return text
    .replaceAll(/[^a-z0-9/-]+/g, " ")
    .replaceAll(/\s-+\s|\s+/g, " ")
    .trim();
}
const singular = (token) =>
  token.length > 3 &&
  /[^s]s$/.test(token) &&
  !/^(triceps|biceps|abs)$/.test(token)
    ? token.replace(/(ch|sh|ss|x)es$/, "$1").replace(/s$/, "")
    : token;
const OF_LOAD =
  /^(barbell|dumbbell|kettlebell|cable|machine|smith|ezbar|trapbar|band|banded|suspension|lever|leverage|bodyweight|landmine|plate|pulley)$/;

/** The words that tell this exercise from others, in no order and without the resistance. */
function gist(name) {
  const text = plain(name);
  let tokens = unique(text.split(/[\s/-]+/).map(singular)).filter(
    (token) => !EMPTY.has(token) && !OF_LOAD.test(token),
  );
  // Bands on a loaded bar make another exercise.
  if (/\bband/.test(text) && named(name) !== "band") {
    tokens.push("banded");
  }
  const has = (token) => tokens.includes(token);
  const drop = (...gone) =>
    (tokens = tokens.filter((token) => !gone.includes(token)));
  if (has("curl") && !has("leg") && !has("hamstring")) {
    drop("biceps", "standing", "arm");
  }
  if (has("pushdown") || has("kickback") || has("skullcrusher")) {
    drop("lying", "standing");
  }
  if (has("pushdown") || has("skullcrusher")) {
    drop("triceps");
  }
  if (has("shoulderpress") || has("lateralraise") || has("shrug")) {
    drop("standing", "shoulder");
  }
  if (has("row") && has("bentover")) {
    drop("standing");
  }
  if (has("fly")) {
    drop("chest", "pec", "standing");
  }
  if (has("lunge") || has("chop") || has("abduction") || has("extension")) {
    drop("standing");
  }
  if (has("face") || has("crunch")) {
    drop("rope");
  }
  if (has("row") && text.includes("suspension")) {
    drop("inverted");
  }
  if (has("oneleg")) {
    drop("leg");
  }
  if (has("behindneck") && has("press")) {
    drop("press", "standing");
    tokens.push("shoulderpress");
  }
  if (has("squat")) {
    drop("back", "full");
  }
  if (has("situp") || has("crunch")) {
    drop("abdominal", "ab");
  }
  return tokens.toSorted((a, b) => a.localeCompare(b, "en")).join(" ");
}
const wgerMuscles = (list) =>
  unique(list.map((m) => word(MUSCLES, m.name, "Muscle")));
const named = (name) =>
  NAMED_LOADS.find(([, form]) => form.test(plain(name)))?.[0];

const familyOf = (name, main) => {
  const form = plain(name);
  return FAMILIES.find(
    ([, test, on]) =>
      test.test(form) && (!on || on.some((m) => main.includes(m))),
  )?.[0];
};

function record(from, id, name, fields) {
  const { equipment = [], load, ...rest } = fields;
  const all = equipment.map((item) => item.toLowerCase());
  for (const item of all) {
    if (!(item in LOADS) && !(item in NEEDS)) {
      throw new Error(`Equipment "${item}" is not in words.mjs`);
    }
  }
  const loads = unique(all.map((item) => LOADS[item]));
  const heavy = loads.find((item) => item !== "body");
  const needs = unique(all.map((item) => NEEDS[item]));
  return {
    from,
    id: String(id),
    name: name.trim(),
    aliases: [],
    load:
      named(name) ??
      load ??
      heavy ??
      loads[0] ??
      (needs.length > 0 && (from === "movekit" || !needs.includes("bench"))
        ? "body"
        : null) ??
      USUAL[familyOf(name, rest.main)] ??
      Object.keys(TOLD_LOADS).find((key) =>
        TOLD_LOADS[key].test(name.trim().replaceAll(" - ", ", ")),
      ) ??
      (rest.kind === "stretch" || rest.kind === "cardio" ? "body" : null),
    needs,
    ...rest,
    ...(TRAINS[`${from}/${id}`] && { main: TRAINS[`${from}/${id}`] }),
  };
}

const [free, kit, cross, wger] = await Promise.all([
  source(
    "free-exercise-db.json",
    "https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json",
  ),
  source(
    "movekit.json",
    "https://raw.githubusercontent.com/movekit-dev/exercise-database/main/data/exercises.json",
  ),
  source(
    "movekit-crosswalk.json",
    "https://raw.githubusercontent.com/movekit-dev/exercise-database/main/data/crosswalk-free-exercise-db.json",
  ),
  source(
    "wger.json",
    "https://wger.de/api/v2/exerciseinfo/?limit=2000&format=json",
  ),
]);

/** The licences of wger that can be shared under CC BY-SA 4.0, by their id there. */
const LICENCES = {
  1: "https://creativecommons.org/licenses/by-sa/3.0/",
  2: "https://creativecommons.org/licenses/by-sa/4.0/",
  3: "https://creativecommons.org/publicdomain/zero/1.0/",
};
const CC0 = 3;
/** Credit names people, not their addresses. */
const credited = (by) => by.replaceAll(/<?([\w.+-]+)@[\w.-]+>?/g, "$1").trim();

const KINDS = {
  strength: "strength",
  powerlifting: "strength",
  strongman: "strength",
  "olympic weightlifting": "power",
  plyometrics: "power",
  cardio: "cardio",
  stretching: "stretch",
};

const records = [
  ...kit.exercises.map((e) =>
    record("movekit", e.slug, e.name, {
      aliases: e.aliases ?? [],
      equipment: e.equipment,
      main: unique(e.primaryMuscles.map((m) => word(MUSCLES, m, "Muscle"))),
      helps: unique(e.secondaryMuscles.map((m) => word(MUSCLES, m, "Muscle"))),
      kind: e.movementPattern.includes("Stretch")
        ? "stretch"
        : e.movementPattern.includes("Mobility")
          ? "mobility"
          : e.movementPattern.includes("Cardio")
            ? "cardio"
            : e.movementPattern.includes("Plyometric")
              ? "power"
              : "strength",
      pattern: e.movementPattern
        .map((p) => p.toLowerCase().replace(" ", "-"))
        .find(
          (p) =>
            ![
              "isolation",
              "stretch",
              "mobility",
              "cardio",
              "plyometric",
            ].includes(p),
        ),
      joints: e.mechanic,
      level: e.difficulty && word(LEVELS, e.difficulty, "Level"),
      oneSided: e.isUnilateral ?? undefined,
    }),
  ),
  ...free.map((e) =>
    record("free-exercise-db", e.id, e.name, {
      equipment: e.equipment ? [e.equipment] : [],
      main: unique(e.primaryMuscles.map((m) => word(MUSCLES, m, "Muscle"))),
      helps: unique(e.secondaryMuscles.map((m) => word(MUSCLES, m, "Muscle"))),
      kind: word(KINDS, e.category, "Category"),
      joints: e.mechanic ?? undefined,
      level: e.level && word(LEVELS, e.level, "Level"),
    }),
  ),
  ...(wger.results ?? wger).flatMap((e) => {
    const english = e.translations.find((t) => t.language === 2);
    if (!english || NOT_ONE.test(english.name.toLowerCase())) {
      return [];
    }
    // The text has a licence of its own, which is not always that of the exercise.
    const licence = e.license.id === CC0 ? english.license : e.license.id;
    if (!(licence in LICENCES && english.license in LICENCES)) {
      throw new Error(`wger/${e.id} has a licence that is not in LICENCES`);
    }
    const writer = credited(english.license_author || e.license_author);
    const by = writer || credited(english.author_history.join(", "));
    return record("wger", e.id, english.name, {
      aliases: (english.aliases ?? []).map((a) => a.alias),
      equipment: e.equipment.map((item) => item.name),
      main: wgerMuscles(e.muscles),
      helps: wgerMuscles(e.muscles_secondary),
      kind: /stretch|foam roll/i.test(english.name)
        ? "stretch"
        : e.category.name === "Cardio"
          ? "cardio"
          : "strength",
      licence: english.license === CC0 ? "CC0" : undefined,
      by: by || undefined,
      credit: {
        name: english.name.trim(),
        by: by || undefined,
        url: `https://wger.de/en/exercise/${e.id}/view/`,
        licence: LICENCES[licence],
        // The name comes from the text, which has a licence of its own.
        nameLicence:
          english.license === licence ? undefined : LICENCES[english.license],
        isFromHistory: (by && !writer) || undefined,
      },
    });
  }),
];

const previousOrder = new Map(
  previous.map((exercise, index) => [exercise.id, index]),
);
records.sort((a, b) => {
  const first = previousBySource.get(`${a.from}/${a.id}`);
  const second = previousBySource.get(`${b.from}/${b.id}`);
  return (
    (previousOrder.get(first?.id) ?? Infinity) -
      (previousOrder.get(second?.id) ?? Infinity) ||
    (first?.sources.indexOf(`${a.from}/${a.id}`) ?? 0) -
      (second?.sources.indexOf(`${b.from}/${b.id}`) ?? 0) ||
    `${a.from}/${a.id}`.localeCompare(`${b.from}/${b.id}`, "en")
  );
});

// Groups of the same exercise. Joined by their own names first, then by what a source says is
// the same, and never when the resistance differs.
const group = new Map(records.map((r) => [r, [r]]));
const only = (list) => unique(list.map((r) => r.load));
function join(a, b, sure) {
  const [x, y] = [group.get(a), group.get(b)];
  if (x === y) {
    return;
  }
  if (unique([...only(x), ...only(y)]).length > 1) {
    return;
  }
  // A second entry from the same source is another exercise, unless they have the same name.
  if (
    !sure &&
    x.some((r) => r.from !== "wger" && y.some((s) => s.from === r.from))
  ) {
    return;
  }
  x.push(...y);
  for (const r of y) {
    group.set(r, x);
  }
}
const byGist = Map.groupBy(records, (r) => gist(r.name));
for (const same of byGist.values()) {
  const known = Map.groupBy(
    same.filter((r) => r.load),
    (r) => r.load,
  );
  for (const list of known.values()) {
    for (const r of list) {
      join(list[0], r, true);
    }
  }
  // One that does not tell its resistance is the most common of those that do.
  const usual = (known.get("body") ??
    [...known.values()].toSorted((a, b) => b.length - a.length)[0])?.[0];
  const unknown = same.filter((r) => !r.load);
  for (const r of unknown) {
    join(usual ?? unknown[0], r, true);
  }
}
const at = new Map(records.map((r) => [`${r.from}/${r.id}`, r]));
for (const [a, b] of JOINED) {
  if (!at.has(a) || !at.has(b)) {
    throw new Error(`"${at.has(a) ? b : a}" is not in the sources`);
  }
  join(at.get(a), at.get(b), true);
}
for (const [id, match] of Object.entries(cross.byLegacyId)) {
  if (match.confidence === "close") {
    continue;
  }
  const [a, b] = [
    at.get(`movekit/${match.movekitSlug}`),
    at.get(`free-exercise-db/${id}`),
  ];
  if (a && b) {
    join(a, b, false);
  }
}
for (const r of records) {
  for (const alias of r.aliases) {
    const load = named(alias) ?? r.load;
    for (const other of byGist.get(gist(alias)) ?? []) {
      if (other !== r && (!other.load || other.load === load)) {
        join(r, other, false);
      }
    }
  }
}

const RANK = ["movekit", "free-exercise-db", "wger"];
const KEEP =
  /^(EZ|TRX|JM|SMR|IT|T-bar|V-bar|Arnold|Zottman|Bulgarian|Romanian|Russian|Turkish|Pallof|Nordic|Swiss|Cuban|Bradford|Tate|Svend|Smith|Copenhagen|Jefferson|Zercher|Pendlay|Superman|L-sit|Y-raise|W|Y|T|V|L|II|III)$/i;
const KEPT = new Map(
  KEEP.source
    .slice(2, -2)
    .split("|")
    .map((w) => [w.toLowerCase(), w]),
);
/** Written the way the app writes: only the first letter is large. */
function title(name) {
  const clean = name
    .replaceAll(/\s*\((custom|hd|mp)\)|\bHD\b|\s-\s?MP\b/gi, "")
    .replaceAll(/\bDB\b/g, "dumbbell")
    .replaceAll(/\bBB\b/g, "barbell")
    .replaceAll(/\bKB\b/g, "kettlebell")
    .replaceAll(/\bSZ-?bar\b|\bE-?Z[- ]bar\b/gi, "EZ bar")
    .replaceAll(/\bflyes?\b/gi, "fly")
    .replaceAll(/\b(one|single)[- ](arm|leg)(ed|ged)?\b/gi, "single-$2")
    .replaceAll(/\b(push|pull|chin|sit|step)[- ]?up(s?)\b/gi, "$1-up$2")
    .replaceAll(/\b(close|wide|neutral|reverse)[- ]grip\b/gi, "$1-grip")
    .replaceAll(/\bpull down/gi, "pulldown")
    .replaceAll(/\btricep\b/gi, "triceps")
    .replaceAll(/\bbicep\b/gi, "biceps")
    .replaceAll(/\s+-\s+/g, ", ")
    .replaceAll(/[\s:|.]+$/g, "")
    .replaceAll(/\s+/g, " ")
    .trim();
  const lower = clean.replaceAll(
    /[A-Za-z][A-Za-z-]*/g,
    (w) =>
      KEPT.get(w.toLowerCase()) ??
      (/^[A-Z]{3,4}$/.test(w) && /[a-z]/.test(name) ? w : w.toLowerCase()),
  );
  return lower.charAt(0).toUpperCase() + lower.slice(1);
}
const slug = (name) =>
  name
    .toLowerCase()
    .replaceAll(/[^a-z0-9]+/g, "-")
    .replaceAll(/^-|-$/g, "");

const left = [];
const guessed = [];
const taken = new Set();
const exercises = [...new Set(group.values())]
  .map((list) => {
    const earlier = unique(
      list.map((r) => previousBySource.get(`${r.from}/${r.id}`)),
    );
    if (earlier.length > 1) {
      throw new Error(
        `Sources now merge existing exercises: ${earlier.map((e) => e.id).join(", ")}`,
      );
    }
    const old = earlier[0];
    const position = (r) => {
      const index = old?.sources.indexOf(`${r.from}/${r.id}`) ?? -1;
      return index < 0 ? Infinity : index;
    };
    return {
      old,
      list: list.toSorted(
        (a, b) =>
          RANK.indexOf(a.from) - RANK.indexOf(b.from) ||
          position(a) - position(b) ||
          a.id.localeCompare(b.id, "en"),
      ),
    };
  })
  .toSorted(
    (a, b) =>
      b.list.length - a.list.length ||
      `${a.list[0].from}/${a.list[0].id}`.localeCompare(
        `${b.list[0].from}/${b.list[0].id}`,
        "en",
      ),
  )
  .flatMap(({ list, old }) => {
    const first = (field) =>
      list.map((r) => r[field]).find((v) => (Array.isArray(v) ? v.length : v));
    const main = first("main");
    if (!main) {
      left.push(list[0].name);
      return [];
    }
    const muscles = list.find((r) => r.main.length);
    const name = title(list[0].name);
    const family = familyOf(list[0].name, main) ?? name;
    const own = list.find((r) => short[`own/${r.from}/${r.id}`]);
    const withheld = list.some((r) => short[`own/${r.from}/${r.id}`] === null);
    if (own && withheld) {
      throw new Error(`Conflicting instruction decisions for "${name}"`);
    }
    const told =
      own ??
      (withheld
        ? undefined
        : list.find((r) => short[`${r.from}/${r.id}`] && r.licence === "CC0"));
    let id = old?.id ?? slug(name);
    if (!old) {
      for (let n = 2; taken.has(id) || previousIds.has(id); n += 1) {
        id = `${slug(name)}-${n}`;
      }
    }
    if (taken.has(id)) {
      throw new Error(`Existing exercise "${id}" split into several groups`);
    }
    taken.add(id);
    const kind =
      corrected.facts[id]?.kind ??
      (family === "Stretch"
        ? "stretch"
        : family === "Foam rolling"
          ? "mobility"
          : list[0].kind);
    const load = only(list)[0] ?? "other";
    const level = first("level");
    let more = { level };
    if (kind === "strength" || kind === "power") {
      const { guessed: isGuess, ...found } = facts({
        name,
        family,
        main,
        load,
        level,
      });
      more = found;
      if (isGuess) {
        guessed.push(name);
      }
    }
    return {
      id,
      name,
      also: unique(
        list.flatMap((r) => [title(r.name), ...r.aliases.map(title)]),
      ).filter((n) => n !== name),
      family,
      kind,
      main,
      helps: muscles.helps.filter((m) => !main.includes(m)),
      load,
      needs: unique([
        ...list.flatMap((r) => r.needs),
        ...namedNeeds(name, load),
      ]),
      joints: first("joints") ?? more.joints,
      movement: more.movement,
      bends: more.bends,
      support: more.support,
      back: more.back,
      level: more.level,
      length: more.length,
      isHeld: more.isHeld,
      oneSided: first("oneSided"),
      move: MOVES[id],
      how: told && short[`${own ? "own/" : ""}${told.from}/${told.id}`],
      howFrom: told && {
        source: told.from,
        id: told.id,
        own: own ? true : undefined,
        licence: own ? undefined : told.licence,
        by: own ? undefined : told.by,
      },
      sources: list.map((r) => `${r.from}/${r.id}`),
      credits: list.some((r) => r.credit)
        ? list.flatMap((r) => r.credit ?? [])
        : undefined,
    };
  })
  .toSorted((a, b) => a.name.localeCompare(b.name, "en"));

for (const id of previousIds) {
  if (!taken.has(id)) {
    throw new Error(`Existing exercise "${id}" is missing from the sources`);
  }
}

const unchecked = new Set();
for (const exercise of exercises) {
  const move = exercise.move ?? moveOf(exercise);
  exercise.move = checked.has(move) ? move : undefined;
  if (move && !exercise.move) {
    unchecked.add(move);
  }
  // After the movement, which shows what the hands are on.
  if (
    exercise.family === "Push-up" &&
    ["dumbbell", "kettlebell"].includes(exercise.load)
  ) {
    exercise.needs.unshift(exercise.load);
    exercise.load = "body";
  }
  exercise.load = LOADED[exercise.id] ?? exercise.load;
  exercise.needs = equipmentFor(exercise);
  if (corrected.oneSided.includes(exercise.id)) {
    exercise.oneSided = true;
  }
  if (corrected.bothSides.includes(exercise.id)) {
    exercise.oneSided = undefined;
  }
  Object.assign(exercise, corrected.facts[exercise.id]);
  // The movement does not say that the arms are overhead, or hold the body up.
  const isOverhead =
    exercise.movement === "elbow-extension" && exercise.length === "long";
  if (isOverhead || corrected.shoulders.includes(exercise.id)) {
    exercise.bends = [...new Set(["shoulder", ...(exercise.bends ?? [])])];
  }
  exercise.helps = corrected.helps[exercise.id] ?? exercise.helps;
  exercise.helps = helpsIn(exercise);
}

for (const id of [
  ...Object.keys({
    ...MOVES,
    ...LOADED,
    ...corrected.helps,
    ...corrected.facts,
  }),
  ...corrected.oneSided,
  ...corrected.bothSides,
  ...corrected.shoulders,
  ...Object.keys(corrected.names),
  ...tiedIds,
]) {
  if (!taken.has(id)) {
    throw new Error(
      `"${id}" is in words.mjs, equipment.mjs or corrected.json, but is not in the library`,
    );
  }
}
// Last, since the movement is read from the name. The old one is still found by a search.
for (const exercise of exercises) {
  const name = corrected.names[exercise.id];
  if (name) {
    exercise.also = unique([exercise.name, ...exercise.also]).filter(
      (n) => n !== name,
    );
    exercise.name = name;
  }
}
exercises.sort((a, b) => a.name.localeCompare(b.name, "en"));
await writeFile(
  new URL("exercises.json", here),
  `${JSON.stringify(exercises, null, 1)}\n`,
);

const count = (list) =>
  Object.entries(Object.groupBy(list, (v) => v))
    .map(([name, of]) => `${name} ${of.length}`)
    .join(", ");

process.stdout.write(
  `${records.length} records are ${exercises.length} exercises in ${new Set(exercises.map((e) => e.family)).size} families
Kinds: ${count(exercises.map((e) => e.kind))}
Resistance: ${count(exercises.map((e) => e.load))}
In several sources: ${exercises.filter((e) => e.sources.length > 1).length}
With instructions: ${exercises.filter((e) => e.how).length}, with a movement: ${exercises.filter((e) => e.move).length}
Left without one because it fails the check, or has not been through it: ${unchecked.size}
Movements without a picture, until body/pictures.sh has run: ${missing(exercises).length}
Movement taken from the muscle alone: ${guessed.length}${guessed.length > 0 ? ` (${guessed.join(", ")})` : ""}
Left out because no source names a muscle: ${left.length}
`,
);
