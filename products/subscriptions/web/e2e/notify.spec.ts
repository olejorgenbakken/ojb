import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

import { openSignedIn } from "./harness";
import { ranking, recordTypes, sections } from "./lists";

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
  await openSignedIn(page, "/", {
    sections: [log, ...sections],
    record_pages: recordTypes,
    read_shelves: [ranking],
  });
  await page.route("**/rest/v1/updates*", (route) =>
    route.fulfill({
      headers: { "access-control-allow-origin": "*" },
      json: answer(),
    }),
  );
  const read = page.waitForResponse("**/rest/v1/updates*");
  await page
    .getByRole("navigation")
    .getByRole("button", { name: "Turn on notifications" })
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

test("says why when notifications are not allowed", async ({ page }) => {
  await page.addInitScript(() => {
    Object.assign(globalThis, {
      Notification: {
        permission: "default",
        requestPermission: () => Promise.resolve("denied"),
      },
    });
  });
  await openSignedIn(page, "/", { sections, record_pages: recordTypes });
  const navigation = page.getByRole("navigation");
  await navigation
    .getByRole("button", { name: "Turn on notifications" })
    .click();
  await expect(navigation.getByRole("alert")).toHaveText(
    "Notifications failed: not allowed in the browser's settings for this site (denied)",
  );
});
