// Builds an app, opens it in the iPhone simulator, on an iPhone or on this Mac,
// and does both again whenever a Swift file changes. Xcode has no command for this outside its
// own previews.
//
//   node scripts/watch-apple.mjs products/subscriptions/ios
//   node scripts/watch-apple.mjs products/subscriptions/ios --mac
//   node scripts/watch-apple.mjs products/subscriptions/ios --phone
//
// `--phone` signs the app, so it needs APPLE_TEAM_ID in .env.local.

import { execFileSync, spawn, spawnSync } from "node:child_process";
import { globSync, mkdtempSync, readFileSync, rmSync, watch } from "node:fs";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { parseArgs } from "node:util";

const TOKENS = "packages/tokens/apple/Sources";

const {
  values: { mac, phone },
  positionals: [directory = "."],
} = parseArgs({
  allowPositionals: true,
  options: {
    mac: { type: "boolean", default: false },
    phone: { type: "boolean", default: false },
  },
});
const [project] = globSync(`${directory}/*.xcodeproj`);
if (project === undefined) {
  console.error(
    "Usage: node scripts/watch-apple.mjs <directory with .xcodeproj> [--mac | --phone]",
  );
  process.exit(2);
}

const scheme = basename(project, ".xcodeproj");
// One each, because two builds at once cannot share it.
const derived = join(directory, ".build", mac ? "mac" : phone ? "phone" : "");
const products = join(derived, "Build/Products");

/** @param {string[]} args */
function simctl(...args) {
  return execFileSync("xcrun", ["simctl", ...args], { encoding: "utf8" });
}

/** @param {string} app */
function bundleOf(app) {
  return execFileSync(
    "plutil",
    ["-extract", "CFBundleIdentifier", "raw", join(app, "Info.plist")],
    { encoding: "utf8" },
  ).trim();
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
  const device = findPhone();
  if (device === undefined) {
    console.error("No iPhone simulator. Run: xcodebuild -downloadPlatform iOS");
    process.exit(1);
  }
  simctl("bootstatus", device.udid, "-b");
  // The window that shows it. Xcode 27 calls Simulator.app this.
  execFileSync("open", ["-a", "DeviceHub"]);

  const app = join(products, "Debug-iphonesimulator", `${scheme}.app`);
  return {
    name: device.name,
    destination: `id=${device.udid}`,
    open() {
      simctl("install", device.udid, app);
      simctl(
        "launch",
        "--terminate-running-process",
        device.udid,
        bundleOf(app),
      );
      return true;
    },
  };
}

/**
 * Its answers are read from a file, because what it prints is not a format.
 *
 * @returns {{ hardwareProperties: { platform: string, reality: string, udid: string },
 *   deviceProperties: { name: string, developerModeStatus?: string },
 *   connectionProperties: { pairingState: string } }[]}
 */
function listDevices() {
  const folder = mkdtempSync(join(tmpdir(), "devices-"));
  const file = join(folder, "devices.json");
  try {
    execFileSync(
      "xcrun",
      ["devicectl", "list", "devices", "--json-output", file],
      { stdio: "ignore" },
    );
    return JSON.parse(readFileSync(file, "utf8")).result.devices;
  } finally {
    rmSync(folder, { recursive: true });
  }
}

/** An iPhone that has been paired with this Mac, by cable or on the same network. */
function findIPhone() {
  process.loadEnvFile(".env.local");
  const team = process.env["APPLE_TEAM_ID"];
  const device = listDevices().find(
    ({ hardwareProperties, connectionProperties }) =>
      hardwareProperties.platform === "iOS" &&
      hardwareProperties.reality === "physical" &&
      connectionProperties.pairingState === "paired",
  );
  const missing =
    device === undefined
      ? "No paired iPhone. Connect it with a cable and trust this Mac."
      : device.deviceProperties.developerModeStatus === "disabled"
        ? "Developer Mode is off: Settings, Privacy & Security, Developer Mode."
        : team === undefined || team === ""
          ? "APPLE_TEAM_ID is not in .env.local."
          : undefined;
  if (device === undefined || missing !== undefined) {
    console.error(missing);
    process.exit(1);
  }

  const { udid } = device.hardwareProperties;
  const app = join(products, "Debug-iphoneos", `${scheme}.app`);
  return {
    name: device.deviceProperties.name,
    destination: `id=${udid}`,
    settings: ["-allowProvisioningUpdates", `DEVELOPMENT_TEAM=${team}`],
    open() {
      const steps = [
        ["install", "app", "--device", udid, app],
        // prettier-ignore
        ["process", "launch", "--terminate-existing", "--device", udid, bundleOf(app)],
      ];
      // A locked phone installs but does not open, and the next save tries again.
      return steps.every(
        (step) =>
          spawnSync("xcrun", ["devicectl", "device", ...step], {
            stdio: ["ignore", "ignore", "inherit"],
          }).status === 0,
      );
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
      return true;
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
      ...("settings" in target ? target.settings : []),
      "build",
    ],
    { stdio: "inherit" },
  );
  if (build.status !== 0) {
    console.error("Build failed. The previous one is still open.");
    return;
  }
  if (!target.open()) {
    console.error(`Not opened on ${target.name}. Is it unlocked?`);
    return;
  }
  console.log(
    `Built in ${((performance.now() - start) / 1000).toFixed(1)} s, open on ${target.name}`,
  );
}

const target = mac ? findMac() : phone ? findIPhone() : findSimulator();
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
