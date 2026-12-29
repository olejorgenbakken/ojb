// The release notes of an app, from notes.md in its store directory to "What to Test" in TestFlight.
// How they are written is in .claude/skills/taste/references/language.md.
//
//   node scripts/release-notes.mjs check stabel          stops when there is nothing new to say
//   node scripts/release-notes.mjs send stabel <build>   waits for the build, and sends "Next"
//   node scripts/release-notes.mjs send stabel           sends the newest build its own notes again
//
// Only .github/workflows/stabel.yml runs it, since the key is in the secrets there.
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { setTimeout as wait } from "node:timers/promises";
import { needed, stop } from "./apple.mjs";

export const files = {
  backrow: "products/backrow/ios/store/notes.md",
  kart: "products/kart-sketch/ios/store/notes.md",
  stabel: "products/stabel/store/notes.md",
};
const groups = ["New", "Better", "Fixed", "Try first"];
const longest = 4000;

/** The text of each build by its number, and of the coming one as "Next". */
export function sections(markdown) {
  const [, ...parts] = markdown.split(/^## /m);
  return new Map(
    parts.map((one) => {
      const [name, ...lines] = one.split("\n");
      return [name.trim(), lines.join("\n").replaceAll(/^### /gm, "").trim()];
    }),
  );
}

/** The headings there are two of. The first of them would be lost without a word. */
export function twice(markdown) {
  const names = [...markdown.matchAll(/^## (.+?)\s*$/gm)].map(
    ([, name]) => name,
  );
  return names.filter((name, at) => names.indexOf(name) !== at);
}

// Apple refuses "<" and emoji here, and only after the build is uploaded.
const refused =
  /https?:|www\.|#\d|[—·`*<~]|\]\(|\p{Extended_Pictographic}|bug fixes and improvements/iu;

/** What is wrong with a text, one line for each. */
export function faults(text) {
  const lines = text.split("\n").filter(Boolean);
  const names = lines.filter((line) => !/^(?:- |\d+\. )/.test(line));
  const order = names.map((name) => groups.indexOf(name));
  const tries = text.split(/^Try first$/m)[1]?.match(/^(?:- |\d+\. )/gm) ?? [];
  const bytes = Buffer.byteLength(text);
  return [
    ...(lines.length > 0 && names[0] !== lines[0]
      ? [`The first line has to be one of ${groups.join(", ")}.`]
      : []),
    ...names
      .filter((name) => !groups.includes(name))
      .map((name) => `"${name}" is not one of ${groups.join(", ")}.`),
    ...lines
      .filter(
        (line, at) =>
          groups.includes(line) && !/^(?:- |\d+\. )/.test(lines[at + 1] ?? ""),
      )
      .map((name) => `"${name}" has nothing under it.`),
    ...(order.some((at, index) => index > 0 && at <= order[index - 1])
      ? [`The order is ${groups.join(", ")}, each once.`]
      : []),
    ...lines
      .filter((line) => refused.test(line))
      .map((line) => `This cannot be sent, or says nothing: ${line}`),
    ...(tries.length > 5
      ? ['There are more than five under "Try first".']
      : []),
    ...(bytes > longest
      ? [`It is ${bytes} bytes, and Apple takes ${longest}.`]
      : []),
  ];
}

const changes = (text) =>
  text
    .split(/^Try first$/m)[0]
    .split("\n")
    .filter((line) => line.startsWith("- "));

/** The changes that an earlier text already told about. "Try first" may be the same again. */
export function repeated(text, earlier) {
  const before = new Set(changes(earlier));
  return changes(text).filter((line) => before.has(line));
}

async function newest(app, more = "") {
  const [build] = await needed(
    "Reading the builds",
    `builds?filter[app]=${app}&sort=-uploadedDate&limit=1${more}`,
  );
  return build;
}

const textsOf = (build) =>
  needed(
    "Reading the notes at Apple",
    `builds/${build.id}/betaBuildLocalizations`,
  );

async function check(app, next) {
  if (changes(next).length === 0) {
    stop(
      'There is nothing under "Next". Write what is new since the last build.',
    );
  }
  const last = await newest(
    app.id,
    "&filter[processingState]=VALID,PROCESSING",
  );
  const sent = last ? await textsOf(last) : [];
  const again = sent.flatMap(({ attributes }) =>
    repeated(next, attributes.whatsNew ?? ""),
  );
  if (again.length > 0) {
    stop(
      `Build ${last.attributes.version} already told about this. Give its notes that number as heading, and start a new "Next".`,
      ...new Set(again),
    );
  }
  console.log(next);
}

async function send(app, notes, number) {
  let build = await newest(app.id, number && `&filter[version]=${number}`);
  for (let tries = number ? 80 : 0; !build && tries > 0; tries -= 1) {
    console.log("Apple does not have the build yet");
    await wait(30_000);
    build = await newest(app.id, `&filter[version]=${number}`);
  }
  if (!build) {
    stop(`Apple does not have build ${number}. Run this job again later.`);
  }
  const { version } = build.attributes;
  const whatsNew = notes.get(version) ?? (number && notes.get("Next"));
  if (!whatsNew) {
    stop(`There are no notes under "${version}".`);
  }
  const texts = await textsOf(build);
  const type = "betaBuildLocalizations";
  if (texts.length === 0) {
    await needed("Sending the notes", type, {
      type,
      attributes: { locale: app.attributes.primaryLocale, whatsNew },
      relationships: { build: { data: { type: "builds", id: build.id } } },
    });
  }
  for (const { id } of texts) {
    await needed(
      "Sending the notes",
      `${type}/${id}`,
      { type, id, attributes: { whatsNew } },
      "PATCH",
    );
  }
  console.log(`Build ${version} says:\n\n${whatsNew}`);
}

if (import.meta.main) {
  const [what, product, number = ""] = process.argv.slice(2);
  if (!Object.hasOwn(files, product) || !["check", "send"].includes(what)) {
    stop("Use check or send, and then stabel, backrow or kart.");
  }
  const markdown = readFileSync(
    join(import.meta.dirname, "..", files[product]),
    "utf8",
  );
  const notes = sections(markdown);
  const wrong = [
    ...twice(markdown).map((name) => `There are two of "## ${name}".`),
    ...[...notes].flatMap(([name, text]) =>
      faults(text).map((fault) => `${name}: ${fault}`),
    ),
  ];
  if (wrong.length > 0) {
    stop(...wrong);
  }
  const apps = await needed(
    "Reading the app record",
    `apps?filter[bundleId]=ojb.${product}`,
  );
  const app = apps.find(
    ({ attributes }) => attributes.bundleId === `ojb.${product}`,
  );
  if (!app) {
    stop(`There is no app record for ojb.${product}.`);
  }
  await (what === "check"
    ? check(app, notes.get("Next") ?? "")
    : send(app, notes, number));
}
