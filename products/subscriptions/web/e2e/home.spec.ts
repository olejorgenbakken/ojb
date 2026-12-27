import { expect, test } from "@playwright/test";

import {
  openExamples,
  openSignedIn,
  openSignedOut,
  testScreens,
} from "./harness";
import {
  diary,
  looks,
  profiles,
  ranking,
  record,
  recordTypes,
  sections,
  shelves,
} from "./lists";

const home = {
  sections,
  record_pages: recordTypes,
  read_list: ranking,
  read_record: record,
};
const music = { ...home, read_shelves: shelves };

testScreens("signed-out", openSignedOut);
testScreens("home", async (page) => {
  await openExamples(page, "/");
  await expect(page.getByRole("heading", { name: "Podcasts" })).toBeVisible();
  await expect(page.getByRole("link", { name: "Politisk" })).toBeVisible();
});
for (const [name, path, heading] of [
  ["games", "/games", "Achievements"],
  ["books", "/books", "Books"],
  ["updates", "/updates", "Updates"],
  ["youtube", "/youtube", "Suggested"],
] as const) {
  testScreens(name, async (page) => {
    await openExamples(page, path);
    await expect(
      page.getByRole("main").getByRole("heading", { name: heading }),
    ).toBeVisible();
    await expect(page.getByRole("main").locator("img").first()).toBeVisible();
  });
}
testScreens("section", async (page) => {
  await openSignedIn(page, "/music", music);
  await expect(page.getByRole("heading", { name: "Artists" })).toBeVisible();
});
testScreens("looks", async (page) => {
  await openSignedIn(page, "/music", { ...home, read_shelves: looks });
  await expect(page.getByRole("img", { name: "40 percent" })).toBeVisible();
});
testScreens("diary", async (page) => {
  await openSignedIn(page, "/music/artists", { ...home, read_list: diary });
  await expect(
    page.getByRole("rowheader", { name: "20 December 2026" }),
  ).toBeVisible();
});
testScreens("profiles", async (page) => {
  await openExamples(page, "/profiles");
  await expect(page.getByRole("link", { name: "327 videos" })).toBeVisible();
  await expect(page.getByRole("link", { name: /need you/u })).toBeVisible();
});

test("counts lead to what they count, and not to what is hidden", async ({
  page,
}) => {
  await openSignedIn(page, "/profiles", { ...home, read_shelves: profiles });
  const main = page.getByRole("main");
  await expect(main.getByText("books")).toBeHidden();
  await main.getByRole("link", { name: /artists$/u }).click();
  await expect(page).toHaveURL("/music/artists");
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
  await page.getByRole("main").getByRole("link", { name: "Settings" }).focus();
  await page.keyboard.press("Enter");
  await expect(page).toHaveURL("/profiles/settings");
  await page.getByRole("button", { name: "Sign out" }).focus();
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

test("the menu is over the page on a phone, and closes when a link is followed", async ({
  page,
}) => {
  await page.setViewportSize({ width: 375, height: 900 });
  await openExamples(page, "/");
  const menu = page.getByRole("navigation");
  const podcasts = menu.getByRole("link", { name: "Podcasts" });
  await expect(podcasts).toBeHidden();
  await menu.getByRole("button", { name: "Menu" }).click();
  await podcasts.click();
  await expect(page).toHaveURL("/podcasts");
  await expect(menu.getByRole("link")).toHaveText(["Podcasts"]);
});

test("a list on a phone has the way back to its section over it", async ({
  page,
}) => {
  await page.setViewportSize({ width: 375, height: 900 });
  await openExamples(page, "/music/tracks");
  await page.getByRole("navigation").getByRole("link").click();
  await expect(page).toHaveURL("/music");
});

for (const width of [375, 1440]) {
  test(`the lists in an open section are in reach at ${width}`, async ({
    page,
  }) => {
    await page.setViewportSize({ width, height: 900 });
    await openSignedIn(page, "/music/artists", music);
    const lists = page.getByRole("list", { name: "Music" });
    const openMenu = async () => {
      if (width < 960) {
        await page.getByRole("button", { name: "Menu" }).click();
      }
    };
    await openMenu();
    await expect(lists.getByRole("link")).toHaveText([
      "Music",
      "Artists",
      "Tracks",
    ]);
    const tracks = lists.getByRole("link", { name: "Tracks" });
    await expect(tracks).toBeInViewport();
    await tracks.click();
    await expect(page).toHaveURL("/music/tracks");
    await openMenu();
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
  await page.goto("/games");
  await expect(page.getByRole("alert")).toHaveText(
    "Read sections failed: canceling statement (57014)",
  );
});
