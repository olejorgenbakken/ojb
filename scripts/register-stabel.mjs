// Registers the identifiers in the Xcode project with Apple, and checks that the app record exists.
// The word after it is the app: stabel, which is the default, or backrow.
// Only .github/workflows/stabel.yml runs it, since the key is in the secrets there. Safe to run again.
import { sign } from "node:crypto";
import { readFileSync } from "node:fs";
import { join } from "node:path";

const projects = {
  backrow: "products/backrow/ios/Backrow.xcodeproj",
  stabel: "products/stabel/Stabel.xcodeproj",
};
const product = process.argv[2] ?? "stabel";
if (!Object.hasOwn(projects, product)) {
  stop("The app is stabel or backrow.");
}
const xcode = join(import.meta.dirname, "..", projects[product]);
const app = `ojb.${product}`;
const shared = "com.apple.security.application-groups";
const capabilities = {
  [shared]: "APP_GROUPS",
  "com.apple.developer.healthkit": "HEALTHKIT",
};
// Not in Apple's API, so a person turns them on.
const byPerson = {
  "com.apple.developer.usernotifications.time-sensitive":
    "Time Sensitive Notifications",
  "com.apple.developer.weatherkit": "WeatherKit",
};

function stop(...lines) {
  console.error(lines.join("\n"));
  process.exit(1);
}

function wanted() {
  const project = readFileSync(join(xcode, "project.pbxproj"), "utf8");
  const found = new Map();
  for (const [, settings] of project.matchAll(
    /buildSettings = \{(.*?)\n\t\t\t\};/gs,
  )) {
    const id = settings.match(/PRODUCT_BUNDLE_IDENTIFIER = "?([^";]+)/)?.[1];
    // Everything inside the app starts with its identifier.
    if (id !== app && !id?.startsWith(`${app}.`)) {
      continue;
    }
    const file = settings.match(/CODE_SIGN_ENTITLEMENTS = "?([^";]+)/)?.[1];
    const text = file ? readFileSync(join(xcode, "..", file), "utf8") : "";
    const [, list = ""] =
      text.split(`<key>${shared}</key>`)[1]?.match(/<array>(.*?)<\/array>/s) ??
      [];
    found.set(id, {
      groups: [...list.matchAll(/<string>(.*?)<\/string>/g)].map(
        ([, group]) => group,
      ),
      manual: Object.entries(byPerson).flatMap(([right, name]) =>
        text.includes(`<key>${right}</key>`) ? [name] : [],
      ),
      rights: [...text.matchAll(/<key>(.*?)<\/key>/g)].flatMap(([, right]) =>
        right in byPerson
          ? []
          : (capabilities[right] ??
            stop(
              `${right} is not in register-stabel.mjs. Add its capability.`,
            )),
      ),
    });
  }
  if (!found.has(app)) {
    stop(`${app} is not in the Xcode project.`);
  }
  return found;
}

const part = (value) =>
  Buffer.from(JSON.stringify(value)).toString("base64url");

function token() {
  const { ASC_KEY_ID: kid, ASC_ISSUER_ID: iss, ASC_KEY_P8: key } = process.env;
  for (const [name, value] of Object.entries({
    ASC_KEY_ID: kid,
    ASC_ISSUER_ID: iss,
    ASC_KEY_P8: key,
  })) {
    if (!value) {
      stop(
        `${name} is empty. products/stabel/store/testflight.md says where it comes from.`,
      );
    }
  }
  const now = Math.floor(Date.now() / 1000);
  const text = `${part({ alg: "ES256", kid, typ: "JWT" })}.${part({ iss, iat: now, exp: now + 300, aud: "appstoreconnect-v1" })}`;
  try {
    return `${text}.${sign("sha256", Buffer.from(text), { key, dsaEncoding: "ieee-p1363" }).toString("base64url")}`;
  } catch {
    stop(
      "ASC_KEY_P8 is not a key. It is all the text in the .p8 file, with the BEGIN and END lines.",
    );
    return;
  }
}

const identifiers = wanted();
const headers = {
  Authorization: `Bearer ${token()}`,
  "Content-Type": "application/json",
};

async function apple(path, data) {
  const answer = await fetch(
    `https://api.appstoreconnect.apple.com/v1/${path}`,
    {
      headers,
      ...(data && { method: "POST", body: JSON.stringify({ data }) }),
    },
  );
  const body = await answer.json().catch(() => ({}));
  if (answer.ok) {
    return { data: body.data };
  }
  const why = (body.errors ?? [])
    .map(({ code, detail }) => `${String(code)}: ${String(detail)}`)
    .join("\n");
  if (answer.status === 401) {
    stop("Apple does not accept the key. Check the three secrets.", why);
  }
  if (answer.status === 403) {
    stop(
      "The key is not allowed to do this. It has to be a Team Key with the role Admin, and the agreements",
      "at https://appstoreconnect.apple.com/business have to be accepted.",
      why,
    );
  }
  return { error: `${answer.status} ${why}` };
}

async function needed(what, path, data) {
  const { data: result, error } = await apple(path, data);
  return error ? stop(`${what} failed.`, error) : result;
}

const registered = await needed(
  "Reading the identifiers",
  `bundleIds?filter[identifier]=${app}&limit=200`,
);
let byHand = false;
let toGroup = false;
for (const [identifier, { rights }] of identifiers) {
  let one = registered.find(
    ({ attributes }) => attributes.identifier === identifier,
  );
  if (one) {
    console.log(`${identifier} is registered`);
  } else {
    const name = identifier.replaceAll(".", " ");
    one = await needed(`Registering ${identifier}`, "bundleIds", {
      type: "bundleIds",
      attributes: { identifier, name, platform: "IOS" },
    });
    console.log(`${identifier} is registered now`);
  }
  const has = await needed(
    "Reading the capabilities",
    `bundleIds/${one.id}/bundleIdCapabilities`,
  );
  for (const right of rights) {
    if (has.some(({ attributes }) => attributes.capabilityType === right)) {
      continue;
    }
    const { error } = await apple("bundleIdCapabilities", {
      type: "bundleIdCapabilities",
      attributes: { capabilityType: right },
      relationships: { bundleId: { data: { type: "bundleIds", id: one.id } } },
    });
    if (error) {
      byHand = true;
      console.error(
        `${right} could not be turned on for ${identifier}. ${error}`,
      );
    } else {
      toGroup ||= right === "APP_GROUPS";
      console.log(`${right} is on for ${identifier}`);
    }
  }
}
// Apple's API turns App Groups on, but cannot make a group, choose it or say which one is chosen.
for (const [identifier, { groups, manual }] of identifiers) {
  for (const name of manual) {
    console.log(
      `${identifier} has to have ${name}, which is not checked. See step 4 of products/stabel/store/testflight.md.`,
    );
  }
  for (const group of groups) {
    console.log(`${identifier} has to be in ${group}, which is not checked`);
  }
}
if (toGroup) {
  console.error(
    "Put the identifiers above in their group, as in step 4 of products/stabel/store/testflight.md.",
  );
}
if (byHand) {
  stop(
    "Turn on what failed at https://developer.apple.com/account/resources/identifiers/list, and run this again.",
  );
}
if (toGroup) {
  stop("Run this again when it is done.");
}

const apps = await needed(
  "Reading the app record",
  `apps?filter[bundleId]=${app}`,
);
if (!apps.some(({ attributes }) => attributes.bundleId === app)) {
  stop(
    "The identifiers are ready, but there is no app record, and Apple only lets a person make it.",
    `Make it at https://appstoreconnect.apple.com/apps with the bundle ID ${app}, and run this again.`,
  );
}
console.log("Ready for the first upload");
