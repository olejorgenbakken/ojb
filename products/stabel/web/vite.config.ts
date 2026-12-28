import { solidStart } from "@solidjs/start/config";
import { nitro } from "nitro/vite";
import { defineConfig } from "vite";

export default defineConfig({
  plugins: [
    solidStart(),
    nitro({
      static: true,
      prerender: {
        crawlLinks: true,
        failOnError: true,
        routes: ["/", "/404.html"],
      },
      hooks: {
        // No page does anything with a script, and `_headers` does not let one run.
        "prerender:generate"(page) {
          if (page.contents) {
            page.contents = page.contents.replaceAll(
              /<script\b.*?<\/script>|<link [^>]*rel="modulepreload"[^>]*>/gsu,
              "",
            );
          }
        },
      },
      routeRules: { "/features": { redirect: "/#highlights" } },
    }),
  ],
});
