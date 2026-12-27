import type { Ask } from "../_shared/ask.ts";
import { withTmdbKey } from "../_shared/database.ts";
import type { Connections } from "../_shared/database.ts";
import { GOOGLE_SERVICES } from "../service-sign-in/address.ts";

export interface Connection {
  service_key: string;
  secret: string | null;
  details: { connected_as?: string; steam_id?: string };
}

export interface Answer {
  // What the service sent him back with.
  parameters: URLSearchParams;
  verifier: string;
  callback: string;
  secrets: Connections["secrets"];
  google: { id: string; secret: string };
}

interface Token {
  access_token: string;
  refresh_token?: string;
  expires_in: number;
  scope?: string;
}

const form = (fields: { [name: string]: string }): RequestInit => ({
  method: "POST",
  body: new URLSearchParams(fields),
});

/** The state is a parameter, or the last part of the path. */
export const stateOf = (url: URL): string =>
  url.searchParams.get("state") ?? url.pathname.split("/").at(-1) ?? "";

export async function connect(
  provider: string,
  answer: Answer,
  ask: Ask,
): Promise<Array<Connection>> {
  if (answer.parameters.get("error") || answer.parameters.get("denied")) {
    throw new Error("The sign-in was cancelled");
  }
  switch (provider) {
    case "google":
      return connectGoogle(answer, ask);
    case "trakt":
      return connectTrakt(answer, ask);
    case "tmdb":
      return connectTmdb(answer, ask);
    case "steam":
      return connectSteam(answer);
    default:
      throw new Error("There is no such sign-in");
  }
}

function codeIn({ parameters }: Answer): string {
  const code = parameters.get("code");
  if (!code) {
    throw new Error("The answer had no code");
  }
  return code;
}

async function connectGoogle(answer: Answer, ask: Ask) {
  const token = await ask<Token>(
    "https://oauth2.googleapis.com/token",
    form({
      grant_type: "authorization_code",
      code: codeIn(answer),
      client_id: answer.google.id,
      client_secret: answer.google.secret,
      redirect_uri: answer.callback,
      code_verifier: answer.verifier,
    }),
  );
  if (!token.refresh_token) {
    throw new Error("Google gave no lasting access");
  }
  // He can leave out some of them on the way.
  const granted = (token.scope ?? "").split(" ");
  const secret = token.refresh_token;
  const connections = GOOGLE_SERVICES.filter(({ scope }) =>
    granted.includes(scope),
  ).map(({ key }) => ({ service_key: key, secret, details: {} }));
  if (connections.length === 0) {
    throw new Error("Nothing was allowed");
  }
  return connections;
}

async function connectTrakt(answer: Answer, ask: Ask) {
  const client = answer.secrets.trakt_client_id;
  if (!client) {
    throw new Error("The client ID from Trakt is missing");
  }
  const token = await ask<Token>(
    "https://auth.trakt.tv/oauth/token",
    form({
      grant_type: "authorization_code",
      code: codeIn(answer),
      client_id: client,
      redirect_uri: answer.callback,
      code_verifier: answer.verifier,
    }),
  );
  return [{ service_key: "trakt", secret: keepTraktToken(token), details: {} }];
}

/** The access token lasts a week, and the refresh token can be used once. */
export function keepTraktToken(token: Token, now = Date.now()): string {
  if (!token.refresh_token) {
    throw new Error("Trakt gave no lasting access");
  }
  return JSON.stringify({
    access_token: token.access_token,
    refresh_token: token.refresh_token,
    expires_at: now + token.expires_in * 1000,
  });
}

async function connectTmdb(answer: Answer, ask: Ask) {
  const key = answer.secrets.tmdb_api_key;
  const requestToken = answer.parameters.get("request_token");
  if (answer.parameters.get("approved") !== "true" || !requestToken || !key) {
    throw new Error("The sign-in was cancelled");
  }
  const [url, init] = withTmdbKey("authentication/session/new", key);
  const { session_id } = await ask<{ session_id: string }>(url, {
    method: "POST",
    headers: { ...init.headers, "Content-Type": "application/json" },
    body: JSON.stringify({ request_token: requestToken }),
  });
  const account = await ask<{ username: string }>(
    ...withTmdbKey(`account?session_id=${session_id}`, key),
  );
  return [
    {
      service_key: "tmdb",
      secret: session_id,
      details: { connected_as: account.username },
    },
  ];
}

// Steam only says who he is, so the answer is worth nothing until Steam has
// confirmed that it wrote it, for this sign-in.
async function connectSteam({ parameters, callback }: Answer) {
  const server = "https://steamcommunity.com/openid/login";
  const steamId = /^https:\/\/steamcommunity\.com\/openid\/id\/(\d{17})$/.exec(
    parameters.get("openid.claimed_id") ?? "",
  )?.[1];
  if (
    !steamId ||
    parameters.get("openid.op_endpoint") !== server ||
    !parameters.get("openid.return_to")?.startsWith(`${callback}/`)
  ) {
    throw new Error("Steam did not say who signed in");
  }
  const question = new URLSearchParams(parameters);
  question.set("openid.mode", "check_authentication");
  const response = await fetch(server, {
    method: "POST",
    body: question,
    signal: AbortSignal.timeout(20_000),
  });
  if (!/^is_valid:true$/m.test(await response.text())) {
    throw new Error("Steam did not confirm the sign-in");
  }
  return [
    { service_key: "steam", secret: null, details: { steam_id: steamId } },
  ];
}
