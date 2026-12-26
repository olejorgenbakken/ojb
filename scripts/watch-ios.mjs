// Builds an iOS app, opens it in the simulator, and does both again whenever a
// Swift file changes. Xcode has no command for this outside its own previews.
//
//   node scripts/watch-ios.mjs products/subscriptions/ios

import { execFileSync, spawnSync } from "node:child_process";
import { globSync, watch } from "node:fs";
import { basename, join } from "node:path";

const TOKENS = "packages/tokens/apple/Sources";

const [directory = "."] = process.argv.slice(2);
const [project] = globSync(`${directory}/*.xcodeproj`);
if (project === undefined) {
  console.error(
    "Usage: node scripts/watch-ios.mjs <directory with .xcodeproj>",
  );
  process.exit(2);
}

const scheme = basename(project, ".xcodeproj");
const derived = join(directory, ".build");
const app = join(
  derived,
  "Build/Products/Debug-iphonesimulator",
  `${scheme}.app`,
);

/** @param {string[]} args */
function simctl(...args) {
  return execFileSync("xcrun", ["simctl", ...args], { encoding: "utf8" });
}

/** The booted iPhone if there is one, so a chosen device stays chosen. */
function findPhone() {
  /** @type {{ devices: Record<string, { name: string, state: string, udid: string }[]> }} */
  const { devices } = JSON.parse(
    simctl("list", "devices", "available", "--json"),
  );
  const phones = Object.values(devices)
    .flat()
    .filter(({ name }) => name.startsWith("iPhone"));
  return phones.find(({ state }) => state === "Booted") ?? phones[0];
}

function buildAndOpen() {
  const start = performance.now();
  const build = spawnSync(
    "xcodebuild",
    // prettier-ignore
    [
      "-project", project,
      "-scheme", scheme,
      "-destination", `id=${phone.udid}`,
      "-derivedDataPath", derived,
      // The macros come from a package pinned to an exact version.
      "-skipMacroValidation",
      "-quiet",
      "build",
    ],
    { stdio: "inherit" },
  );
  if (build.status !== 0) {
    console.error("Build failed. The simulator still shows the previous one.");
    return;
  }
  const bundle = execFileSync(
    "plutil",
    ["-extract", "CFBundleIdentifier", "raw", join(app, "Info.plist")],
    { encoding: "utf8" },
  ).trim();
  simctl("install", phone.udid, app);
  simctl("launch", "--terminate-running-process", phone.udid, bundle);
  console.log(
    `Built in ${((performance.now() - start) / 1000).toFixed(1)} s, open on ${phone.name}`,
  );
}

const phone = findPhone();
if (phone === undefined) {
  console.error("No iPhone simulator. Run: xcodebuild -downloadPlatform iOS");
  process.exit(1);
}
simctl("bootstatus", phone.udid, "-b");
// The window that shows it. Xcode 27 calls Simulator.app this.
execFileSync("open", ["-a", "DeviceHub"]);
buildAndOpen();

/** @type {NodeJS.Timeout | undefined} */
let pending;
function rebuild() {
  // One save is several events.
  clearTimeout(pending);
  pending = setTimeout(buildAndOpen, 200);
}
watch(join(directory, "Sources"), { recursive: true }, rebuild);
watch(TOKENS, { recursive: true }, rebuild);
