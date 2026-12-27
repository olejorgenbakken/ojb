import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

import { openSignedIn, testScreens } from "./harness";
import { recordTypes, sectionChoices, sections, services } from "./lists";

const views = {
  sections,
  record_pages: recordTypes,
  section_choices: sectionChoices,
  services,
};
const headers = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "*",
};

const sent = (page: Page, name: string) =>
  page.waitForRequest(
    (request) =>
      request.method() === "POST" && request.url().endsWith(`/${name}`),
  );

testScreens("services", async (page) => {
  await openSignedIn(page, "/profiles/services", views);
  await expect(page.getByRole("heading", { name: "Needs you" })).toBeVisible();
});
testScreens("services-medium", (page) =>
  openSignedIn(page, "/profiles/services/games", views),
);
testScreens("service", (page) =>
  openSignedIn(page, "/profiles/services/music/discogs", views),
);
testScreens("service-app", (page) =>
  openSignedIn(page, "/profiles/services/film-and-tv/trakt", views),
);
testScreens("settings", async (page) => {
  await openSignedIn(page, "/profiles/settings", {
    ...views,
    settings: [
      {
        hidden_sections: ["books"],
        shows_details: true,
        fetches_details: false,
        muted: ["price"],
        summary_hour: 18,
      },
    ],
  });
  await expect(page.getByRole("switch", { name: "Books" })).not.toBeChecked();
});

test("what needs him is counted, and leads to what to do about it", async ({
  page,
}) => {
  await openSignedIn(page, "/profiles", views);
  const main = page.getByRole("main");
  await main.getByRole("link", { name: "3 services need you" }).click();
  await expect(page).toHaveURL("/profiles/services");
  // One that needs him is not among the others too.
  await expect(main.getByRole("listitem")).toHaveText([
    /^Discogs.*The key is not valid.*Fix$/u,
    /^Trakt.*Connect$/u,
    /^YouTube.*Connect$/u,
    /^Games.*Steam, Wikidata.*1 off/u,
  ]);
  await main.getByRole("link", { name: "Fix Discogs" }).click();
  await expect(page).toHaveURL("/profiles/services/music/discogs");
  await expect(page.getByLabel("New key")).toBeVisible();
});

test("a kind of media leads to its services", async ({ page }) => {
  await openSignedIn(page, "/profiles/services", views);
  const main = page.getByRole("main");
  await main.getByRole("link", { name: /^Games/u }).click();
  await expect(page).toHaveURL("/profiles/services/games");
  await main.getByRole("link", { name: /^Wikidata.*Off/u }).click();
  await expect(page).toHaveURL("/profiles/services/games/wikidata");
  await main.getByRole("link", { name: "Games" }).click();
  await expect(page).toHaveURL("/profiles/services/games");
});

test("nothing asks for him when nothing needs him", async ({ page }) => {
  await openSignedIn(page, "/profiles/services", {
    ...views,
    services: services.filter(({ medium }) => medium === "Games"),
  });
  const main = page.getByRole("main");
  await expect(main.getByRole("link", { name: /^Games/u })).toBeVisible();
  await expect(main.getByRole("heading")).toHaveText(["Services"]);
});

test("signs in at the service, and comes back here", async ({ page }) => {
  await openSignedIn(page, "/profiles/services/youtube/youtube", {
    ...views,
    "service-sign-in": {
      address: "/profiles/services?connected=google",
    },
  });
  const request = sent(page, "service-sign-in");
  await page.getByRole("button", { name: "Sign in with Google" }).click();
  const asked: unknown = (await request).postDataJSON();
  expect(asked).toEqual({
    provider: "google",
    return_to: `${new URL(page.url()).origin}/profiles/services`,
  });
  await expect(page.getByText("Google is connected")).toBeVisible();
  await expect(page).toHaveURL("/profiles/services");
});

test("says why a sign-in failed, before it left and after", async ({
  page,
}) => {
  await openSignedIn(
    page,
    "/profiles/services?problem=it%20was%20cancelled",
    views,
  );
  const main = page.getByRole("main");
  await expect(main.getByRole("alert").first()).toHaveText(
    "Sign-in failed: it was cancelled",
  );
  await page.route("**/functions/v1/service-sign-in", (route) =>
    route.fulfill({
      status: route.request().method() === "OPTIONS" ? 200 : 409,
      headers,
      json: { error: "Google has no redirect address" },
    }),
  );
  await page.goto("/profiles/services/youtube/youtube");
  await page.getByRole("button", { name: "Sign in with Google" }).click();
  await expect(main.getByRole("alert").last()).toHaveText(
    "Sign-in with Google failed: Google has no redirect address (409)",
  );
});

test("turns a service off, and shows what the database says", async ({
  page,
}) => {
  const [steamRow] = services;
  let isOn = true;
  await openSignedIn(page, "/profiles/services/games/steam", views);
  await page.route("**/rpc/switch_service", (route) => {
    isOn = false;
    return route.fulfill({ headers, json: null });
  });
  await page.route("**/rpc/services", (route) =>
    route.fulfill({
      headers,
      json: [{ ...steamRow, is_on: isOn }],
    }),
  );
  const steam = page.getByRole("switch", { name: "Use Steam" });
  await expect(steam).toBeChecked();
  const request = sent(page, "switch_service");
  await steam.press("Space");
  const asked: unknown = (await request).postDataJSON();
  expect(asked).toEqual({ service_key: "steam", turn_on: false });
  await expect(steam).not.toBeChecked();
});

test("a key is sent, and not left in the field", async ({ page }) => {
  await openSignedIn(page, "/profiles/services/music/discogs", views);
  const field = page.getByLabel("New key");
  await field.fill(" secret ");
  const request = sent(page, "save_service_key");
  await field.press("Enter");
  const asked: unknown = (await request).postDataJSON();
  expect(asked).toEqual({ service_key: "discogs", new_key: "secret" });
  await expect(field).toHaveValue("");
});

test("a choice is saved, and taken back when it could not be", async ({
  page,
}) => {
  await openSignedIn(page, "/profiles/settings", views);
  await page.route("**/rest/v1/settings*", (route) =>
    route.request().method() === "POST"
      ? route.fulfill({ status: 500, headers, json: { message: "no room" } })
      : route.fallback(),
  );
  const books = page.getByRole("switch", { name: "Books" });
  const request = sent(page, "settings");
  await books.press("Space");
  const asked: unknown = (await request).postDataJSON();
  expect(asked).toEqual({ hidden_sections: ["books"] });
  await expect(page.getByRole("main").getByRole("alert")).toContainText(
    "Save settings failed: no room",
  );
  await expect(books).toBeChecked();
});

test("the appearance is kept, and is there before the page", async ({
  page,
}) => {
  await page.emulateMedia({ colorScheme: "light" });
  await openSignedIn(page, "/profiles/settings", views);
  await page.getByLabel("Appearance").selectOption("Dark");
  await page.reload({ waitUntil: "commit" });
  await expect(page.locator("html")).toHaveAttribute("data-scheme", "dark");
  await page.getByLabel("Appearance").selectOption("As the system");
  await expect(page.locator("html")).not.toHaveAttribute("data-scheme");
});
