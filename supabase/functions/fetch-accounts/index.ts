import { createClient } from "jsr:@supabase/supabase-js@2";

import { ask } from "../_shared/ask.ts";
import type { Connections } from "../_shared/database.ts";
import { keepTraktToken } from "../service-callback/connect.ts";
import {
  readHardcover,
  readSteam,
  readTmdb,
  readTrakt,
  readYoutube,
} from "./read.ts";
import type { ScreenItem } from "./read.ts";

const serviceKey: string =
  JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default ??
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const db = createClient(Deno.env.get("SUPABASE_URL")!, serviceKey, {
  auth: { persistSession: false },
});

function isAllowed(request: Request): boolean {
  const key = request.headers.get("apikey") ?? "";
  if (key.length !== serviceKey.length) {
    return false;
  }
  let difference = 0;
  for (let index = 0; index < key.length; index++) {
    difference |= key.charCodeAt(index) ^ serviceKey.charCodeAt(index);
  }
  return difference === 0;
}

async function call<Answer>(name: string, values?: object): Promise<Answer> {
  const { data, error } = await db.rpc(name, values);
  if (error) {
    throw new Error(`${name}: ${error.message}`);
  }
  return data;
}

interface Outcome {
  seen: number;
  changed: number;
}

// A few at a time: the database stops a question that takes too long.
async function importWatched(source: string, items: Array<ScreenItem>) {
  let changed = 0;
  for (let start = 0; start < items.length; start += 200) {
    changed += await call<number>("import_watched", {
      source_name: source,
      items: items.slice(start, start + 200),
    });
  }
  return { seen: items.length, changed };
}

async function traktToken(client: string, kept: string): Promise<string> {
  const token = JSON.parse(kept);
  if (token.expires_at > Date.now() + 3_600_000) {
    return token.access_token;
  }
  const fresh = await ask<{
    access_token: string;
    refresh_token: string;
    expires_in: number;
  }>("https://auth.trakt.tv/oauth/token", {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "refresh_token",
      refresh_token: token.refresh_token,
      client_id: client,
    }),
  });
  await call("save_connection", {
    service_key: "trakt",
    secret: keepTraktToken(fresh),
  });
  return fresh.access_token;
}

async function googleToken(refreshToken: string): Promise<string> {
  const { access_token } = await ask<{ access_token: string }>(
    "https://oauth2.googleapis.com/token",
    {
      method: "POST",
      body: new URLSearchParams({
        grant_type: "refresh_token",
        refresh_token: refreshToken,
        client_id: Deno.env.get("GOOGLE_CLIENT_ID") ?? "",
        client_secret: Deno.env.get("GOOGLE_CLIENT_SECRET") ?? "",
      }),
    },
  );
  return access_token;
}

/** Nothing when he has not connected it. */
function importFor(
  source: string,
  { secrets, steam_id }: Connections,
): (() => Promise<Outcome>) | undefined {
  const { tmdb_api_key, tmdb_session_id, trakt_client_id, trakt_token } =
    secrets;
  const { youtube_refresh_token, hardcover_token, steam_api_key } = secrets;

  if (source === "tmdb" && tmdb_api_key && tmdb_session_id) {
    return async () =>
      importWatched(
        "other",
        await readTmdb(tmdb_api_key, tmdb_session_id, ask),
      );
  }
  if (source === "trakt" && trakt_client_id && trakt_token) {
    return async () => {
      const token = await traktToken(trakt_client_id, trakt_token);
      return importWatched(
        "trakt",
        await readTrakt(trakt_client_id, token, ask),
      );
    };
  }
  if (source === "youtube_data_api" && youtube_refresh_token) {
    return async () => {
      const found = await readYoutube(
        await googleToken(youtube_refresh_token),
        ask,
      );
      return {
        seen:
          found.channels.length +
          found.likes.length +
          found.own_playlists.length,
        changed: await call<number>("import_youtube", found),
      };
    };
  }
  if (source === "hardcover" && hardcover_token) {
    return async () => {
      const items = await readHardcover(hardcover_token, ask);
      return {
        seen: items.length,
        changed: await call<number>("import_reading", { items }),
      };
    };
  }
  if (source === "steam" && steam_api_key && steam_id) {
    return async () => {
      const items = await readSteam(steam_api_key, steam_id, ask);
      return {
        seen: items.length,
        changed: await call<number>("import_playtime", { items }),
      };
    };
  }
  return undefined;
}

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return new Response("POST only", { status: 405 });
  }
  if (!isAllowed(request)) {
    return Response.json({ error: "Unauthorized" }, { status: 401 });
  }
  const { source: only } = await request.json().catch(() => ({}));
  const connections = await call<Connections>("read_connections");

  const outcomes = [];
  for (const source of connections.on ?? []) {
    const run = importFor(source, connections);
    if (!run || (only && only !== source)) {
      continue;
    }
    const run_id = await call<string>("start_import", { service_key: source });
    try {
      const { seen, changed } = await run();
      await call("finish_import", { run_id, seen, changed });
      outcomes.push({ source, seen, changed });
    } catch (error) {
      const problem = error instanceof Error ? error.message : "It failed";
      await call("finish_import", { run_id, seen: 0, changed: 0, problem });
      outcomes.push({ source, problem });
    }
  }
  return Response.json({ outcomes });
});
