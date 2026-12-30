import { AxeBuilder } from "@axe-core/playwright";
import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

const paths = ["/", "/privacy", "/support", "/library", "/404"];

const notFound = (page: Page) =>
  page.getByRole("heading", { name: "404: Page not found" });

/** Also those in a group that is closed. */
const addresses = (page: Page) =>
  page
    .locator("a[href]")
    .evaluateAll((all) => all.map((link) => link.getAttribute("href") ?? ""));

/** Every part of a page that a link can lead to. */
const partsOf = async (page: Page, address: string) => {
  const ids = await page
    .locator("[id]")
    .evaluateAll((all) => all.map(({ id }) => id));
  return ids.map((id) => `${address}#${id}`);
};

for (const path of paths) {
  for (const width of [320, 1440]) {
    for (const colorScheme of ["light", "dark"] as const) {
      // The browser's own text size setting. WCAG 1.4.4 asks for twice the default.
      for (const textSize of [16, 32]) {
        test(`${path} ${String(width)} ${colorScheme} ${String(textSize)}`, async ({
          page,
        }) => {
          await page.setViewportSize({ width, height: 900 });
          await page.emulateMedia({ colorScheme });
          const devtools = await page.context().newCDPSession(page);
          await devtools.send("Page.enable");
          await devtools.send("Page.setFontSizes", {
            fontSizes: { standard: textSize },
          });
          await page.goto(path);
          // What is closed is not looked at otherwise.
          await page.locator("details").evaluateAll((all) => {
            for (const group of all) {
              group.setAttribute("open", "");
            }
          });

          const overflow = await page.evaluate(
            () =>
              document.documentElement.scrollWidth -
              document.documentElement.clientWidth,
          );
          expect(overflow, "content wider than the screen").toBe(0);

          const { violations } = await new AxeBuilder({ page })
            .withTags(["wcag2a", "wcag2aa", "wcag21aa", "wcag22aa"])
            .options({
              rules: { "color-contrast-enhanced": { enabled: true } },
            })
            .analyze();
          expect(violations).toEqual([]);
        });
      }
    }
  }

  test(`${path} from the keyboard`, async ({ page }) => {
    await page.goto(path);
    const links = page.locator("a[href]:visible, summary:visible");
    const count = await links.count();
    expect(count).toBeGreaterThan(0);
    for (let index = 0; index < count; index += 1) {
      const link = links.nth(index);
      // One at a time, because each press moves on from the last.
      // oxlint-disable-next-line no-await-in-loop
      await page.keyboard.press("Tab");
      // oxlint-disable-next-line no-await-in-loop
      await expect(link).toBeFocused();
      // oxlint-disable-next-line no-await-in-loop
      await expect(link).toBeInViewport();
      // oxlint-disable-next-line no-await-in-loop
      await expect(link).not.toHaveCSS("outline-style", "none");
      // oxlint-disable-next-line no-await-in-loop
      await expect(link).toHaveCSS("clip-path", "none");
    }
  });
}

test("the first link skips the menu", async ({ page }) => {
  await page.goto("/support");
  await page.keyboard.press("Tab");
  await page.keyboard.press("Enter");
  await page.keyboard.press("Tab");
  // The phone number, when the build has one, and the e-mail address when not.
  await expect(page.getByRole("main").getByRole("link").first()).toBeFocused();
});

// The build makes the 404 page in place of one that is missing, and does not stop.
test("every link leads somewhere, and nothing comes from others", async ({
  page,
  baseURL,
}) => {
  const hosts = new Set<string>();
  page.on("request", (request) => hosts.add(new URL(request.url()).origin));

  const found = new Set(["/"]);
  // A part of a page is looked for on the page, and not opened by itself. Chrome's tab crashes now
  // and then when the front page is opened many times in a row.
  const parts = new Set<string>();
  const there: Array<string> = [];
  for (const address of found) {
    // The browser downloads some files instead of showing them.
    if (address.endsWith(".json")) {
      // oxlint-disable-next-line no-await-in-loop
      const response = await page.request.get(address);
      expect(response.status(), address).toBe(200);
      continue;
    }
    // oxlint-disable-next-line no-await-in-loop
    const response = await page.goto(address);
    expect(response?.status(), address).toBe(200);
    // oxlint-disable-next-line no-await-in-loop
    await expect(notFound(page), address).toHaveCount(0);
    // oxlint-disable-next-line no-await-in-loop
    there.push(...(await partsOf(page, address)));
    // oxlint-disable-next-line no-await-in-loop
    for (const link of await addresses(page)) {
      const { origin, pathname, hash: part } = new URL(link, page.url());
      if (origin === baseURL) {
        found.add(pathname);
        if (part) {
          parts.add(pathname + part);
        }
      }
    }
  }

  for (const part of parts) {
    expect(
      there.filter((one) => one === part),
      part,
    ).toHaveLength(1);
  }
  expect(parts.size).toBeGreaterThan(0);
  expect([...found]).toEqual(expect.arrayContaining(["/library", "/privacy"]));
  expect([...hosts]).toEqual([baseURL]);
  expect(await page.context().cookies()).toEqual([]);
});
