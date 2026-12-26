import { AxeBuilder } from "@axe-core/playwright";
import { expect, test } from "@playwright/test";
import type { Page, WebSocketRoute } from "@playwright/test";

const totals = {
  monthly_price_nok: 1234,
  yearly_price_nok: 14_808,
  rate_quoted_on: "2026-12-01",
  incomplete_count: 1,
  subscription_count: 3,
};

const list = [
  {
    id: 1,
    service: "Internet provider with a long name",
    plan: "Fibre 500",
    billing_period: "monthly",
    renewal_date: "2027-01-14",
    price_nok: 999,
  },
  {
    id: 2,
    service: "Music",
    plan: "Family",
    billing_period: "yearly",
    renewal_date: "2027-09-30",
    price_nok: 12_990,
  },
  {
    id: 3,
    service: "Storage",
    plan: null,
    billing_period: null,
    renewal_date: null,
    price_nok: null,
  },
];

const session = {
  access_token: "test",
  refresh_token: "test",
  token_type: "bearer",
  expires_in: 3600,
  expires_at: 4_102_444_800,
  user: { id: "00000000-0000-0000-0000-000000000000", aud: "authenticated" },
};

type Frame = [joinRef: string, ref: string, topic: string, event: string];
type OnJoin = (socket: WebSocketRoute, topic: string) => void;

async function openSignedOut(page: Page) {
  await page.route("http://localhost:54321/**", (route) => route.abort());
  await page.goto("/");
  await expect(
    page.getByRole("button", { name: "Sign in with GitHub" }),
  ).toBeVisible();
}

function isFrame(value: unknown): value is Frame {
  return Array.isArray(value) && value.length === 5;
}

// The client only accepts the tables it asked for, in the same order.
const watched = [
  { id: 1, event: "*", schema: "public", table: "subscriptions" },
  { id: 2, event: "*", schema: "public", table: "exchange_rates" },
];

// Joins every channel, and hands over each socket the page opens.
async function serveRealtime(page: Page, onJoin?: OnJoin) {
  await page.routeWebSocket(/\/realtime\/v1\/websocket/u, (socket) => {
    socket.onMessage((message) => {
      const frame: unknown = JSON.parse(String(message));
      if (!isFrame(frame)) {
        throw new Error(`Unknown realtime message: ${String(message)}`);
      }
      const [joinRef, ref, topic, event] = frame;
      const response =
        event === "phx_join" ? { postgres_changes: watched } : {};
      socket.send(
        JSON.stringify([
          joinRef,
          ref,
          topic,
          "phx_reply",
          { status: "ok", response },
        ]),
      );
      if (event === "phx_join") {
        onJoin?.(socket, topic);
      }
    });
  });
}

async function openSignedIn(page: Page, onJoin?: OnJoin) {
  await page.addInitScript((value) => {
    localStorage.setItem("sb-localhost-auth-token", value);
  }, JSON.stringify(session));
  await serveRealtime(page, onJoin);
  await page.route("http://localhost:54321/**", (route) => {
    const { pathname } = new URL(route.request().url());
    return route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: pathname.endsWith("/subscription_totals_nok") ? totals : list,
    });
  });
  await page.goto("/");
  await expect(page.getByRole("table")).toBeVisible();
}

const views = [
  { view: "signed-out", open: openSignedOut },
  { view: "signed-in", open: openSignedIn },
];
const widths = [375, 1440];
const modes = ["light", "dark"] as const;
// The browser's own text size setting. WCAG 1.4.4 asks for twice the default.
const textSizes = [16, 32];

for (const { view, open } of views) {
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

test("every control is reached and used from the keyboard", async ({
  page,
}) => {
  await openSignedOut(page);
  await page.keyboard.press("Tab");
  await expect(
    page.getByRole("button", { name: "Sign in with GitHub" }),
  ).toBeFocused();
  await page.keyboard.press("Tab");
  await expect(
    page.getByRole("button", { name: "Sign in with Google" }),
  ).toBeFocused();

  const request = page.waitForRequest(
    /\/auth\/v1\/authorize\?provider=google/u,
  );
  await page.keyboard.press("Enter");
  await request;
});

test("signs out from the keyboard", async ({ page }) => {
  await openSignedIn(page);
  await page.keyboard.press("Tab");
  await expect(page.getByRole("button", { name: "Sign out" })).toBeFocused();
  await page.keyboard.press("Space");
  await expect(
    page.getByRole("button", { name: "Sign in with GitHub" }),
  ).toBeVisible();
});

test("shows a change in the database without a reload", async ({ page }) => {
  const joined = Promise.withResolvers<[WebSocketRoute, string]>();
  await openSignedIn(page, (...join) => {
    joined.resolve(join);
  });
  const [socket, topic] = await joined.promise;
  await page.waitForLoadState("networkidle");

  const answer = Promise.withResolvers<void>();
  await page.route("**/rest/v1/subscriptions_nok*", async (route) => {
    await answer.promise;
    await route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: [{ ...list[0], service: "Changed elsewhere" }],
    });
  });
  const refetch = page.waitForRequest("**/rest/v1/subscriptions_nok*");
  const data = {
    type: "DELETE",
    schema: "public",
    table: "subscriptions",
    commit_timestamp: "2026-12-26T12:00:00Z",
    columns: [],
    old_record: { id: 1 },
    errors: null,
  };
  socket.send(
    JSON.stringify([null, null, topic, "postgres_changes", { ids: [1], data }]),
  );
  await refetch;
  await expect(page.getByRole("table"), "hidden while fetching").toBeVisible();

  answer.resolve();
  await expect(page.getByText("Changed elsewhere")).toBeVisible();
});

test("fetches again after the connection was lost", async ({ page }) => {
  const joined = Promise.withResolvers<WebSocketRoute>();
  let joins = 0;
  await openSignedIn(page, (socket) => {
    joins += 1;
    joined.resolve(socket);
  });
  const socket = await joined.promise;
  await page.waitForLoadState("networkidle");

  await page.route("**/rest/v1/subscriptions_nok*", (route) =>
    route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: [{ ...list[0], service: "Changed while offline" }],
    }),
  );
  await socket.close({ code: 1011 });
  await expect(page.getByRole("alert")).toContainText("Live updates failed");

  await expect(page.getByText("Changed while offline")).toBeVisible();
  await expect(page.getByRole("alert")).toBeHidden();
  expect(joins).toBe(2);
});
