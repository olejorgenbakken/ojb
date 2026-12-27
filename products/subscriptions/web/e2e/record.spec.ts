import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

import { openSignedIn, testScreens } from "./harness";
import { ranking, record, recordTypes, sections } from "./lists";

const path = "/record/artist/00000000-0000-0000-0000-000000000001";
const answers = {
  sections,
  record_pages: recordTypes,
  read_record: record,
  read_list: ranking,
};

async function open(page: Page) {
  await openSignedIn(page, path, answers);
  await expect(page.getByRole("table")).toBeVisible();
}

testScreens("record", open);
testScreens("record-backdrop", async (page) => {
  const row = {
    ...record.row,
    backdrop_link: "https://images.test/square.svg",
  };
  await openSignedIn(page, path, {
    ...answers,
    read_record: { ...record, row },
  });
  await expect(page.getByRole("table")).toBeVisible();
});

test("a name in a list opens its page", async ({ page }) => {
  await openSignedIn(page, "/music/artists", answers);
  const request = page.waitForRequest("**/rest/v1/rpc/read_record");
  await page.getByRole("link", { name: "An artist" }).click();
  expect((await request).postDataJSON()).toEqual({
    type_name: "artist",
    id: "00000000-0000-0000-0000-000000000001",
  });
  await expect(page).toHaveURL(path);
  await expect(page).toHaveTitle("An artist with quite a long name");
});

test("facts lead to pages and to sites, and missing ones are left out", async ({
  page,
}) => {
  await open(page);
  await expect(page.getByRole("link", { name: "A company" })).toHaveAttribute(
    "href",
    "/record/company/00000000-0000-0000-0000-000000000002",
  );
  await expect(page.getByRole("link", { name: "example.com" })).toHaveAttribute(
    "href",
    "https://example.com",
  );
  await expect(page.getByText("Country")).toHaveCount(0);
});

test("says so when there is no such thing", async ({ page }) => {
  await openSignedIn(page, path, { ...answers, read_record: null });
  await expect(page.getByText(`Nothing is at ${path}`)).toBeVisible();
});
