import { AxeBuilder } from "@axe-core/playwright";
import { expect, test } from "@playwright/test";

const links = [
  ["Stabel", "https://stabel.app/"],
  ["GitHub", "https://github.com/olejorgenbakken"],
  ["LinkedIn", "https://www.linkedin.com/in/olejorgenbakken/"],
  ["hei@lmfaole.party", "mailto:hei@lmfaole.party"],
] as const;

for (const width of [320, 1440]) {
  for (const colorScheme of ["light", "dark"] as const) {
    // The browser's own text size setting. WCAG 1.4.4 asks for twice the default.
    for (const textSize of [16, 32]) {
      test(`${String(width)} ${colorScheme} ${String(textSize)}`, async ({
        page,
      }) => {
        await page.setViewportSize({ width, height: 900 });
        await page.emulateMedia({ colorScheme });
        const devtools = await page.context().newCDPSession(page);
        await devtools.send("Page.enable");
        await devtools.send("Page.setFontSizes", {
          fontSizes: { standard: textSize },
        });
        await page.goto("/");

        const overflow = await page.evaluate(
          () =>
            document.documentElement.scrollWidth -
            document.documentElement.clientWidth,
        );
        expect(overflow, "content wider than the screen").toBe(0);

        const { violations } = await new AxeBuilder({ page })
          .withTags(["wcag2a", "wcag2aa", "wcag21aa", "wcag22aa"])
          .options({ rules: { "color-contrast-enhanced": { enabled: true } } })
          .analyze();
        expect(violations).toEqual([]);

        // Attached to the run, to be looked at.
        await page.screenshot({
          path: test.info().outputPath("page.png"),
          fullPage: true,
        });
      });
    }
  }
}

test("every link is reached from the keyboard, in order", async ({ page }) => {
  await page.goto("/");
  await expect(page.getByRole("link")).toHaveCount(links.length);
  for (const [name, address] of links) {
    // One at a time, because each press moves on from the last.
    // oxlint-disable-next-line no-await-in-loop
    await page.keyboard.press("Tab");
    const link = page.getByRole("link", { name, exact: true });
    // oxlint-disable-next-line no-await-in-loop
    await expect(link).toBeFocused();
    // oxlint-disable-next-line no-await-in-loop
    await expect(link).toHaveAttribute("href", address);
  }
});
