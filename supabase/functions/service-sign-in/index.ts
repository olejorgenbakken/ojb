import { createClient } from "jsr:@supabase/supabase-js@2";

import { ask } from "../_shared/ask.ts";
import { withTmdbKey } from "../_shared/database.ts";
import type { Connections } from "../_shared/database.ts";
import { PROVIDERS, signInAddress } from "./address.ts";
import type { Provider } from "./address.ts";

const url = Deno.env.get("SUPABASE_URL")!;
const serviceKey =
  JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default ??
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

const HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Cache-Control": "no-store",
};
const answer = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: HEADERS });

const MISSING = {
  google: "The Google client is not set up on the server",
  spotify: "The Spotify app is not set up on the server",
  tmdb: "The TMDB key is not set up on the server",
  trakt: "Add the client ID from Trakt first",
  steam: "",
};

async function clientFor(provider: Provider): Promise<string | undefined> {
  if (provider === "steam") {
    return "steam";
  }
  if (provider === "google") {
    return Deno.env.get("GOOGLE_CLIENT_ID");
  }
  const { data, error } = await createClient(url, serviceKey)
    .rpc("read_connections")
    .single<Connections>();
  if (error) {
    throw new Error("Could not read the connections");
  }
  if (provider === "spotify") {
    return data.secrets.spotify_client_id;
  }
  if (provider === "trakt") {
    return data.secrets.trakt_client_id;
  }
  const key = data.secrets.tmdb_api_key;
  if (!key) {
    return undefined;
  }
  const { request_token } = await ask<{ request_token: string }>(
    ...withTmdbKey("authentication/token/new", key),
  );
  return request_token;
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response(null, { headers: HEADERS });
  }
  if (request.method !== "POST") {
    return answer({ error: "POST only" }, 405);
  }

  try {
    const body = await request.json().catch(() => ({}));
    const provider = PROVIDERS.find((name) => name === body.provider);
    if (!provider) {
      return answer({ error: "There is no such sign-in" }, 400);
    }

    // As him, so that the database decides whether he may.
    const { data, error } = await createClient(
      url,
      Deno.env.get("SUPABASE_ANON_KEY") ?? serviceKey,
      {
        global: {
          headers: {
            Authorization: request.headers.get("Authorization") ?? "",
          },
        },
      },
    )
      .rpc("begin_sign_in", { provider, return_to: String(body.return_to) })
      .single<{ state: string; code_challenge: string }>();
    if (error) {
      return answer(
        { error: error.message },
        error.code === "42501" ? 403 : 400,
      );
    }

    const client = await clientFor(provider);
    if (!client) {
      return answer({ error: MISSING[provider] }, 409);
    }
    return answer({
      address: signInAddress({
        provider,
        client,
        state: data.state,
        challenge: data.code_challenge,
        functions: `${url}/functions/v1`,
      }),
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "It failed";
    console.error("Could not start the sign-in:", message);
    return answer({ error: message }, 502);
  }
});
