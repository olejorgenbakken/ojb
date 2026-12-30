// App Store Connect, for register-stabel.mjs and release-notes.mjs. The key is in the secrets of
// .github/workflows/stabel.yml, and is never printed.
import { sign } from "node:crypto";

export function stop(...lines) {
  console.error(lines.join("\n"));
  process.exit(1);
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

/** Asks Apple. With data it is a POST, or a PATCH when that is the method. */
export async function apple(path, data, method = "POST") {
  const answer = await fetch(
    `https://api.appstoreconnect.apple.com/v1/${path}`,
    {
      // A new one each time, since it lasts five minutes and Apple can be slower than that.
      headers: {
        Authorization: `Bearer ${token()}`,
        "Content-Type": "application/json",
      },
      ...(data && { method, body: JSON.stringify({ data }) }),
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

export async function needed(what, path, data, method) {
  const { data: result, error } = await apple(path, data, method);
  return error ? stop(`${what} failed.`, error) : result;
}
