import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

import { openSignedIn } from "./harness";
import { recordTypes, sections } from "./lists";

const log = {
  slug: "updates",
  title: "Updates",
  lists: ["Updates"],
  tables: ["books"],
};

const old = {
  id: "book/1",
  what: "Book added",
  title: "An old book",
  happened_at: "2026-12-20T10:00:00Z",
  is_urgent: false,
  title_link: "book/1",
};
const event = {
  id: "event/1",
  what: "Event on 28 December, 12:00",
  title: "A concert",
  happened_at: "2026-12-27T11:30:00Z",
  is_urgent: true,
  title_link: null,
};
const book = { ...old, id: "book/2", title: "A new book" };

const said = (page: Page) =>
  page.evaluate(() => {
    const kept: unknown = JSON.parse(sessionStorage.getItem("said") ?? "[]");
    return kept;
  });

/** Opens with the log as it is, and turns notifications on. */
async function open(
  page: Page,
  answer: () => Array<typeof old | typeof event>,
  settings: Array<{ muted: Array<string>; summary_hour: number | null }> = [],
) {
  await page.clock.install({ time: new Date("2026-12-27T12:00:00+01:00") });
  await page.addInitScript(() => {
    class Said extends EventTarget {
      static permission = "granted";
      static requestPermission = () => Promise.resolve("granted");
      constructor(title: string, { body }: { body: string }) {
        super();
        const kept = JSON.parse(sessionStorage.getItem("said") ?? "[]");
        sessionStorage.setItem("said", JSON.stringify([...kept, title, body]));
      }
      close() {}
    }
    Object.assign(globalThis, { Notification: Said });
  });
  await openSignedIn(page, "/profiles/settings", {
    sections: [log, ...sections],
    record_pages: recordTypes,
    settings,
  });
  await page.route("**/rest/v1/updates*", (route) =>
    route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: answer(),
    }),
  );
  const read = page.waitForResponse("**/rest/v1/updates*");
  await page
    .getByRole("main")
    .getByRole("switch", { name: "Notify in this browser" })
    .click();
  await read;
  await expect
    .poll(() => page.evaluate(() => localStorage.getItem("notified")))
    .toContain("book/1");
}

test("says what is urgent at once, and the rest once in the evening", async ({
  page,
}) => {
  let updates: Array<typeof old | typeof event> = [old];
  await open(page, () => updates);
  expect(await said(page), "nothing about what was there").toEqual([]);

  updates = [event, book, old];
  await page.clock.runFor("01:00:00");
  await expect
    .poll(() => said(page))
    .toEqual(["A concert", "Event on 28 December, 12:00"]);

  // The summary is due from the day after it was turned on.
  await page.clock.setSystemTime(new Date("2026-12-28T18:30:00+01:00"));
  await page.clock.runFor("01:00:00");
  await expect
    .poll(() => said(page))
    .toEqual([
      "A concert",
      "Event on 28 December, 12:00",
      "1 update",
      "Book added: A new book",
    ]);

  const read = page.waitForResponse("**/rest/v1/updates*");
  await page.clock.runFor("01:00:00");
  await read;
  expect(await said(page), "said once").toHaveLength(4);
});

test("says nothing of what is muted, and has no summary at no hour", async ({
  page,
}) => {
  let updates: Array<typeof old | typeof event> = [old];
  const renewal = { ...event, id: "renewal/1", title: "A renewal" };
  await open(page, () => updates, [{ muted: ["event"], summary_hour: null }]);

  updates = [renewal, event, book, old];
  await page.clock.setSystemTime(new Date("2026-12-28T00:30:00+01:00"));
  await page.clock.runFor("20:00:00");
  await expect
    .poll(() => page.evaluate(() => localStorage.getItem("notified")))
    .toContain("event/1");
  expect(await said(page)).toEqual(["A renewal", renewal.what]);
});

test("says why when notifications are not allowed", async ({ page }) => {
  await page.addInitScript(() => {
    Object.assign(globalThis, {
      Notification: {
        permission: "default",
        requestPermission: () => Promise.resolve("denied"),
      },
    });
  });
  await openSignedIn(page, "/profiles/settings", {
    sections,
    record_pages: recordTypes,
  });
  const main = page.getByRole("main");
  await main.getByRole("switch", { name: "Notify in this browser" }).click();
  await expect(main.getByRole("alert")).toHaveText(
    "Notifications failed: not allowed in the browser's settings for this site (denied)",
  );
});
