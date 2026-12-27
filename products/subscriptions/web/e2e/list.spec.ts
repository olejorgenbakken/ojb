import { expect, test } from "@playwright/test";
import type { Page, WebSocketRoute } from "@playwright/test";

import { openSignedIn, sendChange, testScreens } from "./harness";
import { list, rows, sections } from "./lists";

async function open(
  page: Page,
  onJoin?: (socket: WebSocketRoute, topic: string) => void,
) {
  await openSignedIn(
    page,
    "/games",
    { sections, read_list: list },
    (socket, topic, table) => {
      if (table === "game_wishlist") {
        onJoin?.(socket, topic);
      }
    },
  );
  await expect(page.getByRole("table")).toBeVisible();
}

testScreens("list", (page) => open(page));

test("shows a change in the database without a reload", async ({ page }) => {
  const joined = Promise.withResolvers<[WebSocketRoute, string]>();
  await open(page, (...join) => {
    joined.resolve(join);
  });
  const [socket, topic] = await joined.promise;
  await page.waitForLoadState("networkidle");

  const answer = Promise.withResolvers<void>();
  await page.route("**/rest/v1/rpc/read_list", async (route) => {
    await answer.promise;
    await route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: { ...list, rows: [{ ...rows[0], game: "Changed elsewhere" }] },
    });
  });
  const refetch = page.waitForRequest("**/rest/v1/rpc/read_list");
  sendChange(socket, topic, "game_wishlist");
  await refetch;
  await expect(page.getByRole("table"), "hidden while fetching").toBeVisible();

  answer.resolve();
  await expect(page.getByText("Changed elsewhere")).toBeVisible();
});

test("reads twice, not once per row, when many rows change", async ({
  page,
}) => {
  await page.clock.install();
  const joined = Promise.withResolvers<[WebSocketRoute, string]>();
  await open(page, (...join) => {
    joined.resolve(join);
  });
  const [socket, topic] = await joined.promise;
  await page.waitForLoadState("networkidle");

  let reads = 0;
  page.on("request", (request) => {
    if (
      request.method() === "POST" &&
      request.url().endsWith("/rest/v1/rpc/read_list")
    ) {
      reads += 1;
    }
  });
  for (let row = 0; row < 20; row += 1) {
    sendChange(socket, topic, "game_wishlist");
  }
  await page.waitForTimeout(500);
  expect(reads, "during the import").toBe(1);

  await page.clock.runFor("00:10");
  await expect.poll(() => reads, "after the pause").toBe(2);
  await page.clock.runFor("00:30");
  expect(reads, "with nothing new").toBe(2);
});

test("fetches again after the connection was lost", async ({ page }) => {
  const joined = Promise.withResolvers<WebSocketRoute>();
  let joins = 0;
  await open(page, (socket) => {
    joins += 1;
    joined.resolve(socket);
  });
  const socket = await joined.promise;
  await page.waitForLoadState("networkidle");

  await page.route("**/rest/v1/rpc/read_list", (route) =>
    route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: {
        ...list,
        rows: [{ ...rows[0], game: "Changed while offline" }],
      },
    }),
  );
  await socket.close({ code: 1011 });
  await expect(page.getByRole("alert")).toContainText("Live updates failed");

  await expect(page.getByText("Changed while offline")).toBeVisible();
  await expect(page.getByRole("alert")).toBeHidden();
  expect(joins).toBe(2);
});

test("keeps the list when a later read fails", async ({ page }) => {
  const joined = Promise.withResolvers<[WebSocketRoute, string]>();
  await open(page, (...join) => {
    joined.resolve(join);
  });
  const [socket, topic] = await joined.promise;
  await page.waitForLoadState("networkidle");

  await page.route("**/rest/v1/rpc/read_list", (route) =>
    route.fulfill({
      status: 400,
      headers: { "access-control-allow-origin": "*" },
      json: { code: "57014", message: "canceling statement" },
    }),
  );
  sendChange(socket, topic, "game_wishlist");
  await expect(page.getByRole("alert")).toHaveText(
    "Read Wishlist failed: canceling statement (57014)",
  );
  await expect(page.getByRole("table")).toBeVisible();
});

test("opens on what it showed last, and says when that was", async ({
  page,
}) => {
  await open(page);
  await page.waitForLoadState("networkidle");
  await page.route("**/rest/v1/rpc/read_list", (route) =>
    route.fulfill({
      status: 400,
      headers: { "access-control-allow-origin": "*" },
      json: { code: "57014", message: "canceling statement" },
    }),
  );
  await page.reload();
  await expect(page.getByRole("alert")).toContainText("Read Wishlist");
  await expect(page.getByText(/^Fetched \d/u)).toBeVisible();
  await expect(page.getByRole("table")).toBeVisible();
});

test("deletes what was kept at sign-out", async ({ page }) => {
  const kept = () => page.evaluate(() => caches.keys());
  await open(page);
  await expect.poll(kept).toEqual(["answers"]);
  await page.getByRole("link", { name: "Profile" }).click();
  await page.getByRole("main").getByRole("link", { name: "Settings" }).click();
  await page.waitForLoadState("networkidle");
  await page.getByRole("button", { name: "Sign out" }).click();
  await expect(
    page.getByRole("button", { name: "Sign in with GitHub" }),
  ).toBeVisible();
  await expect.poll(kept).toEqual([]);
});

testScreens("pending", async (page) => {
  await openSignedIn(page, "/", { sections });
  await page.route("**/rest/v1/rpc/read_list", () => undefined);
  await page.goto("/games");
  await expect(page.getByLabel("Fetched 0 rows")).toBeVisible();
});

test("sorts by a column, with what is missing last", async ({ page }) => {
  await open(page);
  const names = page.getByRole("rowheader");
  await page.getByRole("link", { name: "Price" }).click();
  await expect(page).toHaveURL("/games?sort=price_nok");
  await expect(
    page.getByRole("columnheader", { name: "Price" }),
  ).toHaveAttribute("aria-sort", "ascending");
  await expect(names).toContainText(["A game", "Racing", "Unpriced"]);

  await page.getByRole("link", { name: "Price" }).click();
  await expect(page).toHaveURL("/games?sort=-price_nok");
  await expect(names).toContainText(["Racing", "A game", "Unpriced"]);
});

test("a search leaves out the sums, which are for every row", async ({
  page,
}) => {
  await open(page);
  await expect(page.getByRole("row", { name: "Total price" })).toContainText(
    "14 808 kr",
  );
  await page.getByLabel("Search").pressSequentially("playstation");
  await expect(page.getByLabel("Search")).toBeFocused();
  await expect(page.getByRole("status")).toHaveText("1 of 3 rows");
  await expect(page.getByRole("rowheader")).toHaveCount(1);
  await expect(page).toHaveURL("/games?q=playstation");
});

const names = ["Game", "Platform", "Genre", "Ownership", "Last played"];
const wideList = {
  ...list,
  columns: [
    ...names.map((label) => ({ name: label, label, kind: "text" })),
    { name: "achievements", label: "Achievements", kind: "percent" },
    { name: "hours", label: "Hours played", kind: "number" },
  ],
  rows: [
    {
      position: 1,
      ...Object.fromEntries(names.map((name) => [name, "Two longish words"])),
      achievements: 42,
      hours: 1234,
    },
  ],
  totals: null,
};

// Each side of where the sidebar appears, and of where the columns fit.
for (const width of [700, 959, 960, 1250, 1440]) {
  test(`seven columns fit at ${String(width)}px`, async ({ page }) => {
    await page.setViewportSize({ width, height: 900 });
    await openSignedIn(page, "/games", {
      sections,
      read_list: wideList,
    });
    await expect(page.getByRole("table")).toBeVisible();
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - window.innerWidth,
    );
    expect(overflow).toBeLessThanOrEqual(0);
  });
}
