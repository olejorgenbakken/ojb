import { expect, test } from "@playwright/test";

import { openSignedIn, openSignedOut, testScreens } from "./harness";
import { ranking, recordTypes, sections, shelves } from "./lists";

const home = { sections, record_pages: recordTypes, read_shelves: shelves };

testScreens("signed-out", openSignedOut);
testScreens("home", async (page) => {
  await openSignedIn(page, "/", home);
  await expect(
    page.getByRole("heading", { name: "Artists" }).first(),
  ).toBeVisible();
});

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
  await openSignedIn(page, "/", home);
  await page.waitForLoadState("networkidle");
  await page.getByRole("navigation").getByRole("link").last().focus();
  await page.keyboard.press("Tab");
  await expect(
    page.getByRole("button", { name: "Turn on notifications" }),
  ).toBeFocused();
  await page.keyboard.press("Tab");
  await expect(page.getByRole("button", { name: "Sign out" })).toBeFocused();
  await page.keyboard.press("Space");
  await expect(
    page.getByRole("button", { name: "Sign in with GitHub" }),
  ).toBeVisible();
});

test("a link opens its list and names the page", async ({ page }) => {
  await openSignedIn(page, "/", { ...home, read_list: ranking });
  await page
    .getByRole("main")
    .getByRole("link", { name: "Artists", exact: true })
    .last()
    .click();
  await expect(page.getByRole("heading", { name: "Artists" })).toBeVisible();
  await expect(page).toHaveTitle("Artists");
  await expect(page).toHaveURL("/music/artists");
  await expect(page.getByRole("link", { name: "Artists" })).toHaveAttribute(
    "aria-current",
    "page",
  );
});

test("a section with several lists opens the first", async ({ page }) => {
  await openSignedIn(page, "/music", { sections, read_list: ranking });
  await expect(page).toHaveURL("/music/artists");
});

test("says so when nothing is at the address", async ({ page }) => {
  await openSignedIn(page, "/music/albums", { sections });
  await expect(page.getByText("Nothing is at /music/albums")).toBeVisible();
});

test("a phone is told when the sections cannot be read", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 900 });
  await openSignedIn(page, "/", { sections });
  await page.route("**/rest/v1/sections*", (route) =>
    route.fulfill({
      status: 400,
      headers: { "access-control-allow-origin": "*" },
      json: { code: "57014", message: "canceling statement" },
    }),
  );
  await page.goto("/subscriptions");
  await expect(page.getByRole("alert")).toHaveText(
    "Read sections failed: canceling statement (57014)",
  );
});
