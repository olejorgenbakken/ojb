import { AxeBuilder } from "@axe-core/playwright";
import { expect, test } from "@playwright/test";

const looks = [320, 1440].flatMap((width) =>
  (["light", "dark"] as const).flatMap((colorScheme) =>
    // The browser's own text size setting. WCAG 1.4.4 asks for twice the default.
    [16, 32].map((textSize) => ({ width, colorScheme, textSize })),
  ),
);

for (const { width, colorScheme, textSize } of looks) {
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
    await page.goto("/privacy");
    // Closed groups are looked at too.
    await page.evaluate(() => {
      for (const group of document.querySelectorAll("details")) {
        group.open = true;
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
      .options({ rules: { "color-contrast-enhanced": { enabled: true } } })
      .analyze();
    expect(violations).toEqual([]);
  });
}

test("a group opens from the keyboard, and nothing comes from others", async ({
  page,
}) => {
  const others: Array<string> = [];
  page.on("request", (request) => {
    if (!request.url().startsWith("http://localhost")) {
      others.push(request.url());
    }
  });
  await page.goto("/privacy");
  const group = page.locator("article > details").first();
  await page.keyboard.press("Tab");
  await page.keyboard.press("Enter");
  await expect(group).toHaveAttribute("open");
  expect(others).toEqual([]);
});
