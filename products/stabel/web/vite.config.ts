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
        // A file in `public` is copied as it is. The build for Vercel stops when it is also made as a page.
        ignoreUnprefixedPublicAssets: true,
        routes: ["/", "/404.html"],
      },
      hooks: {
        // No page does anything with a script, and `_headers` does not let one run.
        // Cloudflare would also use one to show the e-mail address, so it is told to leave it.
        "prerender:generate"(page) {
          if (page.contents) {
            page.contents = page.contents
              .replaceAll(
                /<script\b.*?<\/script>|<link [^>]*rel="modulepreload"[^>]*>/gsu,
                "",
              )
              .replaceAll(
                /<a href="mailto:.*?<\/a>/gsu,
                "<!--email_off-->$&<!--/email_off-->",
              );
          }
        },
      },
      routeRules: { "/features": { redirect: "/#highlights" } },
    }),
  ],
});
