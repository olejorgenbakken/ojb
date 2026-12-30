import { readFileSync } from "node:fs";
import { defineConfig } from "vite";

import { privacyHtml } from "../../stabel/web/src/privacy.ts";

const read = (path: string) =>
  readFileSync(new URL(path, import.meta.url), "utf8");

/** Lucide's glyph, under Apple's name. Its name is always beside it, so nothing is said. */
function glyph(name: string) {
  if (!read("public/icons.svg").includes(`<symbol id="${name}"`)) {
    throw new Error(`public/icons.svg has no ${name}`);
  }
  return `<svg aria-hidden="true"><use href="/icons.svg#${name}"/></svg>`;
}

export default defineConfig({
  build: { rolldownOptions: { input: ["index.html", "backrow/privacy.html"] } },
  plugins: [
    {
      name: "privacy",
      transformIndexHtml(html) {
        // The app shows the same text. Cloudflare would use a script to show an e-mail address, so it is told to leave it.
        return html.replace(/<!-- vite.config.ts .*?-->/u, () =>
          privacyHtml(
            read("../../backrow/ios/store/privacy.md"),
            glyph,
          ).replaceAll(
            /<a href="mailto:.*?<\/a>/gsu,
            "<!--email_off-->$&<!--/email_off-->",
          ),
        );
      },
    },
  ],
});
