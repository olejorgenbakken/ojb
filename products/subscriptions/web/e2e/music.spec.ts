import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

import { openSignedIn, testScreens } from "./harness";

const views = {
  listening_periods: [
    { period: "last_30_days" },
    { period: "all_time" },
    { period: "2026" },
  ],
  top_artists_by_period: [
    { artist: "An artist with quite a long name", play_count: 12_345 },
    { artist: "Second", play_count: 67 },
  ],
  top_tracks_by_period: [
    {
      title: "A track title that is long enough to wrap",
      artist: "An artist with quite a long name",
      play_count: 1234,
    },
    { title: "Short", artist: "Second", play_count: 5 },
  ],
};

async function open(page: Page) {
  await openSignedIn(page, "/music", views);
  await expect(page.getByRole("table")).toHaveCount(2);
}

testScreens("music", open);

test("hides the old ranking until the chosen period arrives", async ({
  page,
}) => {
  await open(page);
  await page.waitForLoadState("networkidle");

  const answer = Promise.withResolvers<void>();
  await page.route(
    "**/rest/v1/top_artists_by_period*period=eq.2026*",
    async (route) => {
      await answer.promise;
      await route.fulfill({
        headers: { "access-control-allow-origin": "*" },
        json: [{ artist: "Artist of the year", play_count: 1 }],
      });
    },
  );
  await page.getByLabel("Period").selectOption("2026");
  await expect(page.getByText("Fetched 0 plays")).toBeVisible();
  await expect(page.getByRole("table")).toHaveCount(0);

  answer.resolve();
  await expect(page.getByText("Artist of the year")).toBeVisible();
  await expect(page.getByLabel("Period")).toHaveValue("2026");
});
