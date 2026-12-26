// Builds an app, opens it in the iPhone simulator or on this Mac, and does both
// again whenever a Swift file changes. Xcode has no command for this outside its
// own previews.
//
//   node scripts/watch-apple.mjs products/subscriptions/ios
//   node scripts/watch-apple.mjs products/subscriptions/ios --mac

import { execFileSync, spawn, spawnSync } from "node:child_process";
import { globSync, watch } from "node:fs";
import { basename, join } from "node:path";
import { parseArgs } from "node:util";

const TOKENS = "packages/tokens/apple/Sources";

const {
  values: { mac },
  positionals: [directory = "."],
} = parseArgs({
  allowPositionals: true,
  options: { mac: { type: "boolean", default: false } },
});
const [project] = globSync(`${directory}/*.xcodeproj`);
if (project === undefined) {
  console.error(
    "Usage: node scripts/watch-apple.mjs <directory with .xcodeproj> [--mac]",
  );
  process.exit(2);
}

const scheme = basename(project, ".xcodeproj");
// One each, because two builds at once cannot share it.
const derived = join(directory, ".build", mac ? "mac" : "");
const products = join(derived, "Build/Products");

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

function findSimulator() {
  const phone = findPhone();
  if (phone === undefined) {
    console.error("No iPhone simulator. Run: xcodebuild -downloadPlatform iOS");
    process.exit(1);
  }
  simctl("bootstatus", phone.udid, "-b");
  // The window that shows it. Xcode 27 calls Simulator.app this.
  execFileSync("open", ["-a", "DeviceHub"]);

  const app = join(products, "Debug-iphonesimulator", `${scheme}.app`);
  return {
    name: phone.name,
    destination: `id=${phone.udid}`,
    open() {
      const bundle = execFileSync(
        "plutil",
        ["-extract", "CFBundleIdentifier", "raw", join(app, "Info.plist")],
        { encoding: "utf8" },
      ).trim();
      simctl("install", phone.udid, app);
      simctl("launch", "--terminate-running-process", phone.udid, bundle);
    },
  };
}

function findMac() {
  const app = join(products, "Debug", `${scheme}.app/Contents/MacOS`, scheme);
  /** @type {import("node:child_process").ChildProcess | undefined} */
  let running;
  const quit = () => {
    running?.kill();
  };
  process.on("exit", quit);
  for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) {
    process.on(signal, () => process.exit());
  }
  return {
    name: "this Mac",
    destination: "platform=macOS",
    open() {
      quit();
      // Not `open`, which brings the old one forward instead of replacing it.
      running = spawn(app, { stdio: "inherit" });
    },
  };
}

function buildAndOpen() {
  const start = performance.now();
  const build = spawnSync(
    "xcodebuild",
    // prettier-ignore
    [
      "-project", project,
      "-scheme", scheme,
      "-destination", target.destination,
      "-derivedDataPath", derived,
      // The macros come from a package pinned to an exact version.
      "-skipMacroValidation",
      "-quiet",
      "build",
    ],
    { stdio: "inherit" },
  );
  if (build.status !== 0) {
    console.error("Build failed. The previous one is still open.");
    return;
  }
  target.open();
  console.log(
    `Built in ${((performance.now() - start) / 1000).toFixed(1)} s, open on ${target.name}`,
  );
}

const target = mac ? findMac() : findSimulator();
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
