import { AxeBuilder } from "@axe-core/playwright";
import { expect, test } from "@playwright/test";
import type { Page } from "@playwright/test";

const paths = ["/", "/privacy", "/support", "/library", "/404"];

const notFound = (page: Page) =>
  page.getByRole("heading", { name: "404: Page not found" });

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
    const links = page.getByRole("link");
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
    // Only a new part of the same page has no answer.
    expect(response?.status() ?? 200, address).toBe(200);
    // oxlint-disable-next-line no-await-in-loop
    await expect(notFound(page), address).toHaveCount(0);
    const { hash } = new URL(address, baseURL);
    if (hash) {
      // oxlint-disable-next-line no-await-in-loop
      await expect(page.locator(hash), address).toHaveCount(1);
    }
    // oxlint-disable-next-line no-await-in-loop
    const links = await page
      .getByRole("link")
      .evaluateAll((all) => all.map((link) => link.getAttribute("href") ?? ""));
    for (const link of links) {
      const { origin, pathname, hash: part } = new URL(link, page.url());
      if (origin === baseURL) {
        found.add(pathname + part);
      }
    }
  }

  expect([...found]).toEqual(expect.arrayContaining(["/library", "/privacy"]));
  expect([...hosts]).toEqual([baseURL]);
  expect(await page.context().cookies()).toEqual([]);
});
