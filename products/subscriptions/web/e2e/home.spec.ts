import { expect, test } from "@playwright/test";

import { openSignedIn, openSignedOut, testScreens } from "./harness";

testScreens("signed-out", openSignedOut);
testScreens("home", (page) => openSignedIn(page, "/", {}));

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
  await openSignedIn(page, "/", {});
  await page.getByRole("link", { name: "Music" }).focus();
  await page.keyboard.press("Tab");
  await expect(page.getByRole("button", { name: "Sign out" })).toBeFocused();
  await page.keyboard.press("Space");
  await expect(
    page.getByRole("button", { name: "Sign in with GitHub" }),
  ).toBeVisible();
});

test("a link opens its section and names the page", async ({ page }) => {
  await openSignedIn(page, "/", {});
  await page.getByRole("link", { name: "Music" }).click();
  await expect(page.getByRole("heading", { name: "Music" })).toBeVisible();
  await expect(page).toHaveTitle("Music");
  await expect(page.getByRole("link", { name: "Music" })).toHaveAttribute(
    "aria-current",
    "page",
  );
});
