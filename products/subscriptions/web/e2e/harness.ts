import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

import { AxeBuilder } from "@axe-core/playwright";
import { expect, test } from "@playwright/test";
import type { Page, WebSocketRoute } from "@playwright/test";

import type { Json } from "../src/database.types";
import { services } from "./lists";

const session = {
  access_token: "test",
  refresh_token: "test",
  token_type: "bearer",
  expires_in: 3600,
  expires_at: 4_102_444_800,
  user: {
    id: "00000000-0000-0000-0000-000000000000",
    aud: "authenticated",
    email: "someone@mail.test",
    user_metadata: {
      full_name: "Someone",
      avatar_url: "https://images.test/square.svg",
    },
  },
};

type Join = { config: { postgres_changes: Array<{ table: string }> } };
type Frame = [
  joinRef: string,
  ref: string,
  topic: string,
  event: string,
  payload: Partial<Join>,
];
type OnJoin = (socket: WebSocketRoute, topic: string, table: string) => void;

export async function openSignedOut(page: Page) {
  await page.route("http://localhost:54321/**", (route) => route.abort());
  await page.goto("/");
  await expect(
    page.getByRole("button", { name: "Sign in with GitHub" }),
  ).toBeVisible();
}

function isFrame(value: unknown): value is Frame {
  return Array.isArray(value) && value.length === 5;
}

// Joins every channel, and hands each one over with the first table it watches.
async function serveRealtime(page: Page, onJoin?: OnJoin) {
  await page.routeWebSocket(/\/realtime\/v1\/websocket/u, (socket) => {
    socket.onMessage((message) => {
      const frame: unknown = JSON.parse(String(message));
      if (!isFrame(frame)) {
        throw new Error(`Unknown realtime message: ${String(message)}`);
      }
      const [joinRef, ref, topic, event, payload] = frame;
      // The client only accepts the tables it asked for, in the same order.
      const response =
        event === "phx_join"
          ? {
              postgres_changes: payload.config?.postgres_changes.map(
                (change, index) => Object.assign(change, { id: index + 1 }),
              ),
            }
          : {};
      socket.send(
        JSON.stringify([
          joinRef,
          ref,
          topic,
          "phx_reply",
          { status: "ok", response },
        ]),
      );
      const table = payload.config?.postgres_changes[0]?.table;
      if (event === "phx_join" && table !== undefined) {
        onJoin?.(socket, topic, table);
      }
    });
  });
}

const PICTURE =
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2 2"><path fill="tomato" d="M0 0h2v2H0z"/><path fill="navy" d="M0 0h1v1H0zM1 1h1v1H1z"/></svg>';

/** The rows of each view. One that is missing is empty. */
type Views = Record<string, Json>;

export async function openSignedIn(
  page: Page,
  path: string,
  views: Views,
  onJoin?: OnJoin,
) {
  await page.addInitScript((value) => {
    localStorage.setItem("sb-localhost-auth-token", value);
  }, JSON.stringify(session));
  await serveRealtime(page, onJoin);
  await page.route("http://localhost:54321/**", (route) => {
    const view = new URL(route.request().url()).pathname.split("/").at(-1);
    return route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: view !== undefined && view in views ? views[view] : [],
    });
  });
  await page.route("https://images.test/**", (route) =>
    route.fulfill({ contentType: "image/svg+xml", body: PICTURE }),
  );
  await page.goto(path);
  if (path !== "about:blank") {
    await expect(page.getByRole("main")).toBeVisible();
  }
}

type Examples = {
  sections: Json;
  record_pages: Json;
  lists: Record<string, Array<{ title: string }>>;
  records: Record<string, Json>;
};

const EXAMPLES = fileURLToPath(new URL("../../examples/", import.meta.url));
// Written by us, in the form above.
// oxlint-disable-next-line typescript/no-unsafe-type-assertion
const examples = JSON.parse(
  readFileSync(`${EXAMPLES}answers.json`, "utf8"),
) as Examples;

/** Real things with their pictures, for how it looks. What a page has to cope
    with is in `lists.ts`. */
export async function openExamples(page: Page, path: string) {
  const { sections, record_pages: pages, lists, records } = examples;
  await openSignedIn(page, "about:blank", { sections, record_pages: pages });
  const headers = { "access-control-allow-origin": "*" };
  await page.route("http://localhost:54321/rest/v1/rpc/*", (route) => {
    const body: unknown = route.request().postDataJSON();
    const asked = new Map(
      Object.entries(body ?? {}).map(([name, value]) => [name, String(value)]),
    );
    const inSection = lists[asked.get("section_slug") ?? ""] ?? [];
    const answers = new Map<string, unknown>([
      ["services", services],
      ["read_shelves", inSection],
      [
        "read_list",
        inSection.find(({ title }) => title === asked.get("list_title")),
      ],
      [
        "read_record",
        records[`${String(asked.get("type_name"))}/${String(asked.get("id"))}`],
      ],
    ]);
    const name = new URL(route.request().url()).pathname.split("/").at(-1);
    return route.fulfill({ headers, json: answers.get(name ?? "") ?? null });
  });
  await page.route("https://images.test/*.jpg", (route) =>
    route.fulfill({
      path: `${EXAMPLES}pictures${new URL(route.request().url()).pathname}`,
    }),
  );
  await page.goto(path);
  await expect(page.getByRole("main")).toBeVisible();
}

/** Tells the page that a row in the first table it watches was deleted. */
export function sendChange(
  socket: WebSocketRoute,
  topic: string,
  table: string,
) {
  const data = {
    type: "DELETE",
    schema: "public",
    table,
    commit_timestamp: "2026-12-26T12:00:00Z",
    columns: [],
    old_record: { id: 1 },
    errors: null,
  };
  socket.send(
    JSON.stringify([null, null, topic, "postgres_changes", { ids: [1], data }]),
  );
}

const widths = [375, 1440];
const modes = ["light", "dark"] as const;
// The browser's own text size setting. WCAG 1.4.4 asks for twice the default.
const textSizes = [16, 32];

/** One picture and one accessibility check per width, mode and text size. */
export function testScreens(view: string, open: (page: Page) => Promise<void>) {
  for (const width of widths) {
    for (const colorScheme of modes) {
      for (const textSize of textSizes) {
        const name = `${view}-${String(width)}-${colorScheme}-${String(textSize)}`;

        test(name, async ({ page }) => {
          await page.setViewportSize({ width, height: 900 });
          await page.emulateMedia({ colorScheme });
          const devtools = await page.context().newCDPSession(page);
          await devtools.send("Page.enable");
          await devtools.send("Page.setFontSizes", {
            fontSizes: { standard: textSize },
          });
          await open(page);

          // A picture further down waits until it is scrolled to.
          await page.evaluate(async () => {
            for (const image of document.images) {
              image.loading = "eager";
            }
            await Promise.allSettled(
              [...document.images].map((image) => image.decode()),
            );
          });

          const overflow = await page.evaluate(
            () =>
              document.documentElement.scrollWidth -
              document.documentElement.clientWidth,
          );
          expect(overflow, "content wider than the screen").toBe(0);

          const { violations } = await new AxeBuilder({ page })
            .withTags(["wcag2a", "wcag2aa", "wcag21aa", "wcag22aa"])
            .options({
              rules: { "color-contrast-enhanced": { enabled: true } },
            })
            .analyze();
          expect(violations).toEqual([]);

          await expect(page).toHaveScreenshot(`${name}.png`, {
            fullPage: true,
          });
        });
      }
    }
  }
}
