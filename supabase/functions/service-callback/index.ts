import { createClient } from "jsr:@supabase/supabase-js@2";

import { ask } from "../_shared/ask.ts";
import type { Connections } from "../_shared/database.ts";
import { connect, stateOf } from "./connect.ts";

// Open to everyone, as a service sends him here. What lets him in is the state:
// it is random, lasts ten minutes and works once.
const url = Deno.env.get("SUPABASE_URL")!;
const db = createClient(
  url,
  JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default ??
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

const goTo = (address: string, name: string, value: string) =>
  new Response(null, {
    status: 302,
    headers: {
      Location: `${address}?${new URLSearchParams({ [name]: value })}`,
      "Cache-Control": "no-store",
    },
  });

Deno.serve(async (request) => {
  if (request.method !== "GET") {
    return new Response("GET only", { status: 405 });
  }
  const here = new URL(request.url);
  const { data: signIn } = await db
    .rpc("take_sign_in", { wanted_state: stateOf(here) })
    .maybeSingle<{
      provider: string;
      code_verifier: string;
      return_to: string;
    }>();
  if (!signIn) {
    return new Response(
      "This sign-in is too old. Start it again from the app.",
      { status: 400 },
    );
  }

  try {
    const { data, error } = await db
      .rpc("read_connections")
      .single<Connections>();
    if (error) {
      throw new Error("Could not read the connections");
    }

    const connections = await connect(
      signIn.provider,
      {
        parameters: here.searchParams,
        verifier: signIn.code_verifier,
        callback: `${url}/functions/v1/service-callback`,
        secrets: data.secrets,
        google: {
          id: Deno.env.get("GOOGLE_CLIENT_ID") ?? "",
          secret: Deno.env.get("GOOGLE_CLIENT_SECRET") ?? "",
        },
      },
      ask,
    );
    for (const connection of connections) {
      const { error: problem } = await db.rpc("save_connection", connection);
      if (problem) {
        throw new Error("Could not save the connection");
      }
    }
    return goTo(signIn.return_to, "connected", signIn.provider);
  } catch (error) {
    const message = error instanceof Error ? error.message : "It failed";
    console.error("Could not connect:", signIn.provider, message);
    return goTo(signIn.return_to, "problem", message);
  }
});
