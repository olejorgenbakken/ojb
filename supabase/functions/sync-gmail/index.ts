import { createClient } from "jsr:@supabase/supabase-js@2";

import { replayHistory } from "./replay.ts";
import type { Page } from "./replay.ts";

// sync-worker stops waiting after 120 seconds, and one request can take 20.
const BUDGET = 90_000;

// Gmail adapter. The source remains disabled unless explicitly enabled in
// app_private.sync_sources. Initial import is resumable and does not mark the
// full sync complete until the baseline history has been replayed.
const serviceKey =
  JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default ??
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ??
  "";
if (!serviceKey) throw new Error("Supabase service key is not configured");

const db = createClient(Deno.env.get("SUPABASE_URL")!, serviceKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

function constantTimeEqual(a: string, b: string): boolean {
  if (!a || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function authorized(req: Request): boolean {
  const candidates = [
    req.headers.get("apikey") ?? "",
    req.headers.get("x-sync-secret") ?? "",
    (req.headers.get("authorization") ?? "").replace(/^Bearer\s+/i, ""),
  ];
  return candidates.some((candidate) =>
    constantTimeEqual(candidate, serviceKey),
  );
}

async function accessToken(): Promise<string> {
  const id = Deno.env.get("GOOGLE_CLIENT_ID");
  const secret = Deno.env.get("GOOGLE_CLIENT_SECRET");
  let refresh = Deno.env.get("GOOGLE_REFRESH_TOKEN");
  const vaultToken = await db.rpc("get_gmail_refresh_token");
  if (
    !vaultToken.error &&
    typeof vaultToken.data === "string" &&
    vaultToken.data
  )
    refresh = vaultToken.data;
  if (!id || !secret || !refresh) throw new Error("GOOGLE_* secrets missing");

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      client_id: id,
      client_secret: secret,
      refresh_token: refresh,
      grant_type: "refresh_token",
    }),
  });
  const data = await res.json().catch(() => ({}));
  if (!res.ok || !data.access_token) {
    throw new Error(
      `Google token exchange failed (${res.status}): ${data.error ?? "unknown"}`,
    );
  }
  return data.access_token as string;
}

async function gmail(token: string, path: string): Promise<any> {
  const res = await fetch(
    `https://gmail.googleapis.com/gmail/v1/users/me/${path}`,
    {
      headers: { Authorization: `Bearer ${token}` },
      signal: AbortSignal.timeout(20_000),
    },
  );
  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    const err = new Error(
      `Gmail API ${res.status}: ${data?.error?.message ?? "unknown"}`,
    ) as Error & { status?: number };
    err.status = res.status;
    throw err;
  }
  return data;
}

async function setState(patch: Record<string, unknown>) {
  const { error } = await db.rpc("gmail_sync_set_state", {
    p_history_id: (patch.history_id as string) ?? null,
    p_status: (patch.status as string) ?? "idle",
    p_error: (patch.error as string) ?? null,
    p_last_full: !!patch.last_full_sync_at,
    p_last_incremental: !!patch.last_incremental_at,
    p_import_page_token: (patch.import_page_token as string) ?? null,
    p_import_status: (patch.import_status as string) ?? null,
    p_clear_import_page_token: !!patch.clear_import_page_token,
  });
  if (error) throw error;
}

async function recordMessage(
  token: string,
  messageId: string,
  threadId?: string | null,
  lifecycle = "active",
) {
  let payload: Record<string, unknown> = {
    message_id: messageId,
    thread_id: threadId ?? null,
  };
  let updatedAt = new Date().toISOString();

  if (lifecycle === "active") {
    const meta = await gmail(
      token,
      `messages/${encodeURIComponent(messageId)}?format=metadata&metadataHeaders=From&metadataHeaders=Subject&metadataHeaders=Date`,
    );
    const headers: Record<string, string> = {};
    for (const h of meta.payload?.headers ?? []) {
      headers[String(h.name).toLowerCase()] = String(h.value ?? "");
    }
    payload = {
      message_id: messageId,
      thread_id: meta.threadId ?? threadId ?? null,
      label_ids: meta.labelIds ?? [],
      internal_date: meta.internalDate ?? null,
      headers: {
        from: headers.from ?? null,
        subject: headers.subject ?? null,
        date: headers.date ?? null,
      },
    };
    if (meta.internalDate)
      updatedAt = new Date(Number(meta.internalDate)).toISOString();
  }

  const { error } = await db.rpc("record_external_event", {
    p_provider: "gmail",
    p_external_id: messageId,
    p_event_type: "gmail.message_imported",
    p_lifecycle_status: lifecycle,
    p_source_updated_at: updatedAt,
    p_payload: payload,
  });
  if (error) throw error;
}

/**
 * Catches up from `start` and saves how far it came, also when it fails.
 * Returns whether there is more to do.
 */
async function catchUp(
  token: string,
  start: string,
  stopAt: number,
  importStatus: { more: string; done: string },
  isFirst = false,
) {
  const replay = await replayHistory(start, {
    hasTime: () => Date.now() < stopAt,
    read: async (startHistoryId, pageToken) => {
      const params = new URLSearchParams({ startHistoryId, maxResults: "500" });
      params.append("historyTypes", "messageAdded");
      params.append("historyTypes", "messageDeleted");
      if (pageToken) params.set("pageToken", pageToken);
      return (await gmail(token, `history?${params}`)) as Page;
    },
    record: async (id, threadId, lifecycle) => {
      try {
        await recordMessage(token, id, threadId, lifecycle);
      } catch (e) {
        // Deleted after this part of the history was read.
        if ((e as any)?.status !== 404) throw e;
        await recordMessage(token, id, threadId, "deleted");
      }
    },
  });

  const status = (replay.error as any)?.status;
  if (status === 404) {
    // Gmail keeps about a week. An error, so that it is seen.
    throw new Error("Gmail historyId expired; full resync required");
  }
  await setState({
    history_id: replay.cursor,
    status: replay.isDone ? "idle" : "syncing",
    clear_import_page_token: true,
    import_status: replay.isDone ? importStatus.done : importStatus.more,
    last_full_sync_at: replay.isDone && isFirst,
    last_incremental_at: replay.isDone && !isFirst,
  });
  // Too many requests this minute: the next run goes on from here.
  const isBusy = status === 429 || status === 403;
  if (replay.error && !(isBusy && replay.cursor !== start)) throw replay.error;
  return { recorded: replay.recorded, truncated: !replay.isDone };
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST")
    return json({ ok: false, error: "POST only" }, 405);
  if (!authorized(req)) return json({ ok: false, error: "unauthorized" }, 401);

  const body = await req.json().catch(() => ({}));
  const mode = body?.mode ?? "sync";
  const stopAt = Date.now() + BUDGET;

  try {
    const { data: source, error: srcErr } = await db.rpc("gmail_sync_context");
    if (srcErr) throw srcErr;

    if (mode === "test_profile") {
      const token = await accessToken();
      const profile = await gmail(token, "profile");
      return json({
        ok: true,
        mode,
        source_enabled: !!source?.enabled,
        history_id_present: !!profile.historyId,
      });
    }

    if (mode === "initial_import") {
      const dry = body?.dry_run === true;
      if (!source?.enabled && !dry) {
        return json({
          ok: true,
          skipped: true,
          reason: "gmail source disabled",
        });
      }
      const limit = body?.limit ?? 100;
      const query = body?.query ?? "";
      if (!Number.isInteger(limit) || limit < 1 || limit > 500) {
        return json({ ok: false, error: "limit must be integer 1..500" }, 400);
      }
      if (typeof query !== "string" || query.length > 200) {
        return json(
          { ok: false, error: "query must be string <=200 chars" },
          400,
        );
      }
      if (source?.import_status === "completed" && !dry) {
        return json({
          ok: true,
          mode,
          import_status: "completed",
          recorded: 0,
        });
      }

      const token = await accessToken();
      let baseline = source?.history_id ? String(source.history_id) : null;

      if (!baseline) {
        const profile = await gmail(token, "profile");
        if (!profile.historyId)
          throw new Error("Gmail profile has no historyId");
        baseline = String(profile.historyId);
        if (!dry) {
          await setState({
            history_id: baseline,
            status: "initialized",
            error: null,
            import_status: "in_progress",
          });
        }
      }

      // Once every message is listed, only the history since then is left.
      const savedToken = !dry ? String(source?.import_page_token ?? "") : "";
      const catchingUp = !dry && source?.import_status === "catching_up";
      let listed = 0;
      let recorded = 0;
      const headersPresent = { from: 0, subject: 0, date: 0 };
      let nextPage = false;

      if (!catchingUp) {
        const params = new URLSearchParams({ maxResults: String(limit) });
        if (query) params.set("q", query);
        if (!dry && savedToken && !savedToken.startsWith("history:")) {
          params.set("pageToken", savedToken);
        }
        const list = await gmail(token, `messages?${params.toString()}`);
        const messages = list.messages ?? [];
        listed = messages.length;
        if (dry)
          return json({
            ok: true,
            dry_run: true,
            listed,
            estimate: list.resultSizeEstimate ?? null,
            truncated: !!list.nextPageToken,
          });
        for (const msg of messages) {
          if (!msg.id) continue;
          const meta = await gmail(
            token,
            `messages/${encodeURIComponent(String(msg.id))}?format=metadata&metadataHeaders=From&metadataHeaders=Subject&metadataHeaders=Date`,
          );
          const headers: Record<string, string> = {};
          for (const h of meta.payload?.headers ?? []) {
            headers[String(h.name).toLowerCase()] = String(h.value ?? "");
          }
          if (headers.from) headersPresent.from++;
          if (headers.subject) headersPresent.subject++;
          if (headers.date) headersPresent.date++;

          if (!dry) {
            const ts = meta.internalDate
              ? new Date(Number(meta.internalDate)).toISOString()
              : new Date().toISOString();
            const { error } = await db.rpc("record_external_event", {
              p_provider: "gmail",
              p_external_id: String(msg.id),
              p_event_type: "gmail.message_imported",
              p_lifecycle_status: "active",
              p_source_updated_at: ts,
              p_payload: {
                message_id: String(msg.id),
                thread_id: meta.threadId ?? msg.threadId ?? null,
                label_ids: meta.labelIds ?? [],
                internal_date: meta.internalDate ?? null,
                headers: {
                  from: headers.from ?? null,
                  subject: headers.subject ?? null,
                  date: headers.date ?? null,
                },
              },
            });
            if (error) throw error;
            recorded++;
          }
        }

        nextPage = !!list.nextPageToken;
        if (dry) {
          return json({
            ok: true,
            mode,
            dry_run: true,
            source_enabled: !!source?.enabled,
            history_id_present: !!baseline,
            listed,
            recorded: 0,
            headers_present: headersPresent,
            next_page: nextPage,
            import_status: source?.import_status ?? "not_started",
          });
        }
        if (
          nextPage ||
          (listed === 0 && Number(list.resultSizeEstimate ?? 0) > 0)
        ) {
          await setState({
            status: "importing",
            error: null,
            import_page_token: String(list.nextPageToken ?? savedToken ?? ""),
            import_status: "in_progress",
          });
          return json({
            ok: true,
            mode,
            dry_run: false,
            listed,
            recorded,
            headers_present: headersPresent,
            next_page: true,
            import_status: "in_progress",
          });
        }
      }

      const caught = await catchUp(
        token,
        baseline,
        stopAt,
        { more: "catching_up", done: "completed" },
        true,
      );
      return json({
        ok: true,
        mode,
        listed,
        recorded: recorded + caught.recorded,
        catchup_pending: caught.truncated,
        import_status: caught.truncated ? "catching_up" : "completed",
      });
    }

    if (!source?.enabled) {
      return json({ ok: true, skipped: true, reason: "gmail source disabled" });
    }

    const token = await accessToken();
    if (!source?.history_id) {
      const profile = await gmail(token, "profile");
      if (!profile.historyId) throw new Error("Gmail profile has no historyId");
      await setState({
        history_id: String(profile.historyId),
        status: "initialized",
        error: null,
      });
      return json({ ok: true, initialized: true, history_id_captured: true });
    }

    const caught = await catchUp(token, String(source.history_id), stopAt, {
      more: "completed",
      done: "completed",
    });
    return json({ ok: true, ...caught });
  } catch (e) {
    const message = e instanceof Error ? e.message : String(e);
    await setState({ status: "error", error: message }).catch(() => {});
    return json({ ok: false, error: message }, 500);
  }
});
