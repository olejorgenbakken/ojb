import { expect, test } from "@playwright/test";

import { openSignedIn, openSignedOut, testScreens } from "./harness";
import { profiles, ranking, recordTypes, sections, shelves } from "./lists";

const home = { sections, record_pages: recordTypes, read_list: ranking };
const music = { ...home, read_shelves: shelves };

testScreens("signed-out", openSignedOut);
testScreens("home", async (page) => {
  await openSignedIn(page, "/", home);
  await expect(
    page.getByRole("heading", { name: "Music", exact: true }),
  ).toBeVisible();
});
testScreens("section", async (page) => {
  await openSignedIn(page, "/music", music);
  await expect(page.getByRole("heading", { name: "Artists" })).toBeVisible();
});
testScreens("profiles", async (page) => {
  await openSignedIn(page, "/profiles", { ...home, read_shelves: profiles });
  await expect(page.getByRole("heading", { name: "Sources" })).toBeVisible();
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
  await openSignedIn(page, "/profiles", { ...home, read_shelves: profiles });
  await page.getByRole("link", { name: "An artist with" }).focus();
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

test("a shelf leads to its kind of media, and from there to a list", async ({
  page,
}) => {
  await openSignedIn(page, "/", music);
  const main = page.getByRole("main");
  await main.getByRole("link", { name: "Music", exact: true }).click();
  await expect(page).toHaveURL("/music");
  await expect(page).toHaveTitle("Music");
  await main.getByRole("link", { name: "Artists", exact: true }).click();
  await expect(page).toHaveURL("/music/artists");
  await expect(page).toHaveTitle("Artists");
  await expect(page.getByRole("link", { name: "Artists" })).toHaveAttribute(
    "aria-current",
    "page",
  );
});

test("the three places are at the bottom of a phone", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 900 });
  await openSignedIn(page, "/", music);
  const links = page.getByRole("navigation").getByRole("link");
  await expect(links).toHaveText(["Home", "Updates", "Profiles"]);
  await expect(links.first()).toBeInViewport();
  await links.last().click();
  await expect(page).toHaveURL("/profiles");
});

for (const width of [375, 1440]) {
  test(`the lists in an open section are in reach at ${width}`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height: 900 });
    await openSignedIn(page, "/music/artists", music);
    const lists = page.getByRole("list", { name: "Music" });
    await expect(lists.getByRole("link")).toHaveText([
      "Music",
      "Artists",
      "Tracks",
    ]);
    const tracks = lists.getByRole("link", { name: "Tracks" });
    await expect(tracks).toBeInViewport();
    await tracks.click();
    await expect(page).toHaveURL("/music/tracks");
    await expect(tracks).toHaveAttribute("aria-current", "page");
    await page.getByRole("link", { name: "Home" }).click();
    await expect(lists).toHaveCount(0);
  });
}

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
