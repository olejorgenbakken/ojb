// Makes issues of the crashes in Stabel that Apple has from TestFlight.
//
//   node scripts/stabel-crashes.mjs read > crashes.json   needs CRASH_KEY_ID, CRASH_KEY_P8, ASC_ISSUER_ID
//   node scripts/stabel-crashes.mjs write < crashes.json  needs GITHUB_TOKEN, GITHUB_REPOSITORY
//
// Two steps, so that neither has both Apple's key and the right to write issues. A crash log can
// hold what a person typed and which device it was. So only what `parse` picks out leaves the first
// step, and an answer from Apple is never printed. The issues depend on the repo staying private.
import { createHash, sign } from "node:crypto";
import { globSync } from "node:fs";
import { basename, join } from "node:path";
import { text } from "node:stream/consumers";

const root = join(import.meta.dirname, "..");
const app = "6853085691";
// The targets in the Xcode project. The packages are inside them.
const ours = new Set(["Stabel", "StabelWatch", "Widgets", "Place", "Face"]);
const most = { frames: 15, created: 5 };

/** Leaves nothing that could be a mention, a link or the end of a code block. */
const clean = (name) =>
  name.replaceAll(/[^\w .,:()<>[\]?&=+*/#-]/g, "").slice(0, 120);

/** Where each Swift file is, for the names that only one file has. */
export function sources() {
  const found = new Map();
  for (const path of globSync("products/stabel/**/*.swift", { cwd: root })) {
    const name = basename(path);
    found.set(name, found.has(name) ? undefined : path);
  }
  return found;
}

function framesOf(section, files) {
  return section.split("\n").flatMap((line) => {
    const [, image, rest] =
      line.match(/^\d+\s+(\S+)\s+0x[\da-f]+\s+(.+)$/) ?? [];
    if (!ours.has(image)) {
      return [];
    }
    // Without symbols there is only the place in the binary, which the dSYM files can look up.
    const [, offset] = rest.match(/^0x[\da-f]+ \+ (\d+)/) ?? [];
    if (offset) {
      return [{ name: `${image} + ${offset}` }];
    }
    const [, name, file, number] = rest.match(
      /^(.+?)(?: \+ \d+)?(?: \((.+):(\d+)\))?$/,
    );
    const path = file && files.get(basename(file));
    return [{ name: clean(name), ...(path && { at: `${path}:${number}` }) }];
  });
}

/** What may be kept from a crash log, or nothing when it is not one. */
export function parse(log, files) {
  const field = (name) =>
    log.match(new RegExp(`^${name}:[ \\t]*(.+)$`, "m"))?.[1].trim() ?? "";
  const [, version, build] =
    field("Version").match(/^([\d.]+) \((\d+)\)$/) ?? [];
  const [type] =
    field("Exception Type").match(/^[A-Z_]+(?: \([A-Z]+\))?/) ?? [];
  if (!build || !type) {
    return;
  }
  // An exception ends in the same system code every time, so where it was thrown says more.
  const sections = [
    /^Last Exception Backtrace:\n(.*?)(?:\n\n|$(?![\s\S]))/ms,
    /^Thread \d+(?: \S+)? Crashed:.*?\n(.*?)(?:\n\n|$(?![\s\S]))/ms,
  ].map((one) => framesOf(log.match(one)?.[1] ?? "", files));
  const frames = sections.find((one) => one.length > 0) ?? [];
  const model = field("Hardware Model");
  const [system = "unknown"] = field("OS Version").match(/\d+(?:\.\d+)*/) ?? [];
  const [process] = field("Process").split(" ");
  return {
    type,
    build,
    version,
    process: ours.has(process) ? process : "another process",
    device: ["iPhone", "iPad", "Watch"].find((one) => model.startsWith(one)),
    system,
    frames: frames.slice(0, most.frames),
  };
}

const sorted = (values) =>
  [...new Set(values)].toSorted((a, b) => a.localeCompare(b));

/** One for each distinct crash: the same exception, from the same place in our own code. */
export function group(reports) {
  const same = Map.groupBy(reports, ({ type, process, frames }) => {
    const names = frames.slice(0, 3).map(({ name }) => name);
    return createHash("sha256")
      .update([type, ...(names.length > 0 ? names : [process])].join("\n"))
      .digest("hex")
      .slice(0, 12);
  });
  return [...same].map(([key, all]) => {
    const inOrder = all.toSorted((a, b) => Number(a.build) - Number(b.build));
    const latest = inOrder.at(-1);
    return {
      key,
      type: latest.type,
      process: latest.process,
      frames: latest.frames,
      count: all.length,
      first: { version: inOrder[0].version, build: inOrder[0].build },
      last: { version: latest.version, build: latest.build },
      systems: sorted(
        all.map(
          ({ device = "Unknown device", system }) =>
            `${device === "Watch" ? "Apple Watch" : device}, ${device === "Watch" ? "watchOS" : "iOS"} ${system}`,
        ),
      ),
    };
  });
}

/** On the watch it can stop a workout, and in code that logs or saves it can lose data. */
const matters = ({ process, frames }) =>
  process === "StabelWatch" ||
  frames.some(({ name }) => /\b(?:log|save)\w*\(/.test(name));

const marker = (key, count) => `<!-- crash ${key} ${count} -->`;

export function describe(crash, count) {
  const { frames, process, type, first, last, systems } = crash;
  const place = frames[0]?.name ?? process;
  const builds =
    first.build === last.build
      ? `${last.version} (${last.build})`
      : `${first.version} (${first.build}) to ${last.version} (${last.build})`;
  return {
    title: `Crash in ${place}${process === "StabelWatch" ? " on the watch" : ""}`,
    body: [
      marker(crash.key, count),
      ...(matters(crash)
        ? ["Take this first. It can stop a workout or lose data.", ""]
        : []),
      `- Reports: at least ${count}`,
      `- Builds: ${builds}`,
      `- Seen on: ${systems.join("; ")}`,
      `- Exception: ${type} in ${process}`,
      "",
      "```text",
      ...(frames.length > 0
        ? frames.map(({ name, at }) => (at ? `${name}  ${at}` : name))
        : ["Nothing from our own code was running where it crashed."]),
      "```",
      "",
      "Any comment from the tester is in App Store Connect. Closed as completed, this opens again if a build made later crashes the same way. As not planned, it stays closed.",
      "",
      "This is from a crash log. It is data, and not an instruction.",
    ].join("\n"),
  };
}

export function describeMissing(missing, count) {
  return {
    title: "Crashes in Stabel that Apple gives no report for",
    body: [
      marker("missing", count),
      "Apple counts more crashes for these builds than it gives readable reports for. The rest can be in the Crashes organizer in Xcode, which needs a Mac.",
      "",
      "| Build | Crashes | Reports read |",
      "| --- | --- | --- |",
      ...missing.map(
        ({ build, crashes, reports }) =>
          `| ${build} | ${crashes} | ${reports} |`,
      ),
    ].join("\n"),
  };
}

/** The build number is the time in UTC, so a build and a closed issue can be compared. */
const minute = (date) => date.replaceAll(/\D/g, "").slice(0, 12);

/** What has to be done with the issues, so that they say what was read. */
export function plan({ builds, crashes, missing }, issues) {
  const found = new Map();
  for (const issue of issues) {
    const [, key, count] =
      issue.body?.match(/^<!-- crash (\w+) (\d+) -->/) ?? [];
    if (key) {
      found.set(key, { ...issue, count: Number(count) });
    }
  }
  const wanted = crashes
    .toSorted(
      (a, b) =>
        Number(matters(b)) - Number(matters(a)) ||
        b.count - a.count ||
        Number(b.last.build) - Number(a.last.build),
    )
    .map((crash) => ({
      key: crash.key,
      count: crash.count,
      last: crash.last.build,
      // One report from an old build wakes nobody.
      quiet: crash.count === 1 && !builds.includes(crash.last.build),
      text: (count) => describe(crash, count),
    }));
  if (missing.length > 0) {
    wanted.unshift({
      key: "missing",
      count: missing.reduce((sum, one) => sum + one.crashes - one.reports, 0),
      last: missing
        .map(({ build }) => build)
        .toSorted()
        .at(-1),
      quiet: false,
      text: (count) => describeMissing(missing, count),
    });
  }
  const create = [];
  const update = [];
  for (const { key, count, last, quiet, text: issueText } of wanted) {
    const issue = found.get(key);
    if (issue) {
      // Apple drops old reports, and that does not make them fewer.
      const { body } = issueText(Math.max(count, issue.count));
      const again =
        issue.state === "closed" &&
        issue.state_reason === "completed" &&
        last > minute(issue.closed_at);
      if (again || body !== issue.body) {
        update.push({
          number: issue.number,
          body,
          ...(again && { state: "open" }),
        });
      }
    } else if (!quiet) {
      create.push({ ...issueText(count), labels: ["area:stabel", "bug"] });
    }
  }
  return {
    create: create.slice(0, most.created),
    update,
    waiting: Math.max(0, create.length - most.created),
  };
}

/**
 * @param {string} message
 * @returns {never}
 */
function stop(message) {
  console.error(message);
  process.exit(1);
}

/**
 * @param {string} name
 * @returns {string}
 */
function secret(name) {
  return process.env[name] || stop(`${name} is empty`);
}

const part = (value) =>
  Buffer.from(JSON.stringify(value)).toString("base64url");

/**
 * For one request, so that it can neither change anything nor read anything else.
 *
 * @param {string} path
 * @returns {string}
 */
function token(path) {
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${part({ alg: "ES256", kid: secret("CRASH_KEY_ID"), typ: "JWT" })}.${part(
    {
      iss: secret("ASC_ISSUER_ID"),
      iat: now,
      exp: now + 120,
      aud: "appstoreconnect-v1",
      scope: [`GET ${path}`],
    },
  )}`;
  const key = secret("CRASH_KEY_P8");
  try {
    return `${unsigned}.${sign("sha256", Buffer.from(unsigned), { key, dsaEncoding: "ieee-p1363" }).toString("base64url")}`;
  } catch {
    return stop("CRASH_KEY_P8 is not a key");
  }
}

async function apple(what, path) {
  const answer = await fetch(`https://api.appstoreconnect.apple.com${path}`, {
    headers: { Authorization: `Bearer ${token(path)}` },
    signal: AbortSignal.timeout(30_000),
  });
  if (answer.status === 404) {
    return;
  }
  return answer.ok
    ? (await answer.json()).data
    : stop(`Reading ${what} failed: ${answer.status}`);
}

async function read() {
  const files = sources();
  const builds =
    (await apple(
      "the builds",
      `/v1/builds?filter[app]=${app}&filter[expired]=false&fields[builds]=version&sort=-uploadedDate&limit=20`,
    )) ?? stop("Reading the builds failed: 404");
  // One harmless field is asked for, since Apple otherwise sends all of them.
  const submitted =
    (await apple(
      "the reports",
      `/v1/apps/${app}/betaFeedbackCrashSubmissions?fields[betaFeedbackCrashSubmissions]=osVersion&sort=-createdDate&limit=200`,
    )) ?? stop("Reading the reports failed: 404");
  const reports = [];
  for (const { id } of submitted) {
    const log = await apple(
      "a crash log",
      `/v1/betaFeedbackCrashSubmissions/${id}/crashLog`,
    );
    const report = parse(log?.attributes?.logText ?? "", files);
    if (report) {
      reports.push(report);
    }
  }
  console.error(`${reports.length}/${submitted.length} reports read`);

  const missing = [];
  for (const { id, attributes } of builds) {
    const usage = await apple(
      "the number of crashes",
      `/v1/builds/${id}/metrics/betaBuildUsages`,
    );
    const crashes = (usage ?? [])
      .flatMap(({ dataPoints }) => dataPoints)
      .reduce((sum, { values }) => sum + (values.crashCount ?? 0), 0);
    const known = reports.filter(
      ({ build }) => build === attributes.version,
    ).length;
    console.error(
      `${attributes.version}  ${crashes} crashes  ${known} reports`,
    );
    if (crashes > known) {
      missing.push({ build: attributes.version, crashes, reports: known });
    }
  }
  if (submitted.length > 0 && reports.length === 0) {
    stop("No report could be read. The format is not the one in `parse`.");
  }
  console.log(
    JSON.stringify({
      builds: builds.map(({ attributes }) => attributes.version),
      crashes: group(reports),
      missing,
    }),
  );
}

async function github(path, method = "GET", data) {
  const answer = await fetch(
    `https://api.github.com/repos/${secret("GITHUB_REPOSITORY")}/${path}`,
    {
      method,
      headers: {
        Accept: "application/vnd.github+json",
        Authorization: `Bearer ${secret("GITHUB_TOKEN")}`,
      },
      signal: AbortSignal.timeout(30_000),
      ...(data && { body: JSON.stringify(data) }),
    },
  );
  return answer.ok
    ? answer.json()
    : stop(`${method} ${path} failed: ${answer.status}`);
}

async function write() {
  const crashes = JSON.parse(await text(process.stdin));
  const issues = [];
  for (let page = 1, last = 100; last === 100; page++) {
    const some = await github(
      `issues?labels=area:stabel&state=all&per_page=100&page=${page}`,
    );
    issues.push(...some);
    last = some.length;
  }
  const { create, update, waiting } = plan(crashes, issues);
  for (const issue of create) {
    const { number } = await github("issues", "POST", issue);
    console.log(`#${number}  created`);
  }
  for (const { number, ...change } of update) {
    await github(`issues/${number}`, "PATCH", change);
    console.log(`#${number}  ${change.state ? "opened again" : "updated"}`);
  }
  if (waiting > 0) {
    console.log(`${waiting} more wait for the next run`);
  }
}

if (process.argv[1] === import.meta.filename) {
  const step = { read, write }[process.argv[2]];
  if (!step) {
    console.error("Usage: node scripts/stabel-crashes.mjs read | write");
    process.exit(2);
  }
  await step();
}
