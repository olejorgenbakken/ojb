import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

import { openSignedIn, testScreens } from "./harness";
import { ranking, sections } from "./lists";

async function open(page: Page) {
  await openSignedIn(page, "/music/artists", {
    sections,
    read_list: ranking,
  });
  await expect(page.getByRole("table")).toBeVisible();
}

testScreens("ranking", open);

test("hides the old ranking until the chosen period arrives", async ({
  page,
}) => {
  await open(page);
  await page.waitForLoadState("networkidle");

  const answer = Promise.withResolvers<void>();
  await page.route("**/rest/v1/rpc/read_list", async (route) => {
    await answer.promise;
    await route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: {
        ...ranking,
        rows: [{ position: 1, artist: "Artist of the year", plays: 1 }],
        choice: { ...ranking.choice, value: "2026" },
      },
    });
  });
  const request = page.waitForRequest("**/rest/v1/rpc/read_list");
  await page.getByLabel("Period").selectOption("2026");
  expect((await request).postDataJSON()).toEqual({
    section_slug: "music",
    list_title: "Artists",
    chosen: "2026",
  });
  await expect(page.getByLabel("Fetched 0 rows")).toBeVisible();
  await expect(page.getByRole("table")).toHaveCount(0);

  answer.resolve();
  await expect(page.getByText("Artist of the year")).toBeVisible();
  await expect(page.getByLabel("Period")).toHaveValue("2026");
});

testScreens("pictures", async (page) => {
  await openSignedIn(page, "/music/artists?view=pictures", {
    sections,
    read_list: ranking,
  });
  await expect(page.getByLabel("Search")).toBeVisible();
});

test("the choice of pictures is in the address", async ({ page }) => {
  await open(page);
  await page.getByRole("link", { name: "Pictures", exact: true }).click();
  await expect(page).toHaveURL("/music/artists?view=pictures");
  await expect(page.getByRole("table")).toHaveCount(0);
  await expect(
    page.getByRole("link", { name: "Pictures", exact: true }),
  ).toHaveAttribute("aria-current", "true");
});
