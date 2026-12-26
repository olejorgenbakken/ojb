import { expect, test } from "@playwright/test";
import type { Page, WebSocketRoute } from "@playwright/test";

import { openSignedIn, sendChange, testScreens } from "./harness";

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

async function open(
  page: Page,
  onJoin?: (socket: WebSocketRoute, topic: string) => void,
) {
  await openSignedIn(
    page,
    "/subscriptions",
    { subscription_totals_nok: totals, subscriptions_nok: list },
    onJoin,
  );
  await expect(page.getByRole("table")).toBeVisible();
}

testScreens("subscriptions", (page) => open(page));

test("shows a change in the database without a reload", async ({ page }) => {
  const joined = Promise.withResolvers<[WebSocketRoute, string]>();
  await open(page, (...join) => {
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
  sendChange(socket, topic, "subscriptions");
  await refetch;
  await expect(page.getByRole("table"), "hidden while fetching").toBeVisible();

  answer.resolve();
  await expect(page.getByText("Changed elsewhere")).toBeVisible();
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

test("keeps the list when a later read fails", async ({ page }) => {
  const joined = Promise.withResolvers<[WebSocketRoute, string]>();
  await open(page, (...join) => {
    joined.resolve(join);
  });
  const [socket, topic] = await joined.promise;
  await page.waitForLoadState("networkidle");

  await page.route("**/rest/v1/subscriptions_nok*", (route) =>
    route.fulfill({
      status: 400,
      headers: { "access-control-allow-origin": "*" },
      json: { code: "57014", message: "canceling statement" },
    }),
  );
  sendChange(socket, topic, "subscriptions");
  await expect(page.getByRole("alert")).toHaveText(
    "Read subscriptions_nok failed: canceling statement (57014)",
  );
  await expect(page.getByRole("table")).toBeVisible();
});
