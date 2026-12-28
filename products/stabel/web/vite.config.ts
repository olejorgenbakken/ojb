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
      routeRules: { "/features": { redirect: "/#highlights" } },
    }),
  ],
});
